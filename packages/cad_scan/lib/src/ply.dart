import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'reader.dart';
import 'sink.dart';
import 'tokens.dart';

enum _Type {
  int8(1),
  uint8(1),
  int16(2),
  uint16(2),
  int32(4),
  uint32(4),
  float32(4),
  float64(8);

  const _Type(this.size);
  final int size;

  static const _names = {
    'char': int8,
    'int8': int8,
    'uchar': uint8,
    'uint8': uint8,
    'short': int16,
    'int16': int16,
    'ushort': uint16,
    'uint16': uint16,
    'int': int32,
    'int32': int32,
    'uint': uint32,
    'uint32': uint32,
    'float': float32,
    'float32': float32,
    'double': float64,
    'float64': float64,
  };

  static _Type of(String name) =>
      _names[name] ??
      (throw ScanException(ScanProblem.unknown, 'PLY type $name'));

  double read(ByteData d, int at, Endian e) => switch (this) {
    int8 => d.getInt8(at).toDouble(),
    uint8 => d.getUint8(at).toDouble(),
    int16 => d.getInt16(at, e).toDouble(),
    uint16 => d.getUint16(at, e).toDouble(),
    int32 => d.getInt32(at, e).toDouble(),
    uint32 => d.getUint32(at, e).toDouble(),
    float32 => d.getFloat32(at, e),
    float64 => d.getFloat64(at, e),
  };
}

class _Property {
  _Property(this.name, this.type, [this.count]);
  final String name;
  final _Type type;

  /// The type of the length of a list; null for a single value.
  final _Type? count;
}

class _Element {
  _Element(this.name, this.count);
  final String name;
  final int count;
  final properties = <_Property>[];

  int find(List<String> names) =>
      properties.indexWhere((p) => names.contains(p.name) && p.count == null);
}

/// Gives the values of one property after another.
abstract class _Source {
  double value(_Type type);

  /// After the last property of each element.
  void endElement() {}
  bool get isDone;
}

class _Binary extends _Source {
  _Binary(this.data, this.at, this.endian);
  final ByteData data;
  final Endian endian;
  int at;

  @override
  double value(_Type type) {
    final v = type.read(data, at, endian);
    at += type.size;
    return v;
  }

  @override
  bool get isDone => at >= data.lengthInBytes;
}

class _Words extends _Source {
  _Words(this.t);
  final Tokens t;

  @override
  double value(_Type type) {
    while (!t.next()) {
      if (t.isDone) return double.nan;
      t.line();
    }
    return t.number;
  }

  @override
  void endElement() => t.line();
  @override
  bool get isDone => t.isDone;
}

/// Reads PLY, text or binary, of points or a surface.
CadScan readPly(Uint8List bytes, int most) {
  final t = Tokens(bytes);
  if (!t.next() || !t.matches('ply')) {
    throw const ScanException(ScanProblem.unknown, 'Not a PLY file');
  }
  t.line();
  final elements = <_Element>[];
  var format = '';
  while (!t.isDone) {
    final words = [for (; t.next();) t.text];
    t.line();
    switch (words) {
      case ['format', final f, ...]:
        format = f;
      case ['element', final name, final count]:
        elements.add(_Element(name, int.tryParse(count) ?? 0));
      case ['property', 'list', final count, final type, final name]:
        if (elements.isEmpty) continue;
        elements.last.properties.add(
          _Property(name, _Type.of(type), _Type.of(count)),
        );
      case ['property', final type, final name] when elements.isNotEmpty:
        elements.last.properties.add(_Property(name, _Type.of(type)));
      case ['end_header', ...]:
        return _body(bytes, t.at, format, elements, most);
    }
  }
  throw const ScanException(ScanProblem.unknown, 'PLY header without an end');
}

CadScan _body(
  Uint8List bytes,
  int at,
  String format,
  List<_Element> elements,
  int most,
) {
  final data = ByteData.sublistView(bytes);
  final source = switch (format) {
    'binary_little_endian' => _Binary(data, at, Endian.little),
    'binary_big_endian' => _Binary(data, at, Endian.big),
    'ascii' => _Words(Tokens(bytes, at)),
    _ => throw ScanException(ScanProblem.unknown, 'PLY format $format'),
  };
  bool isFace(_Element e) => e.name == 'face' && e.count > 0;
  // A count can say anything, so no more than there is room for.
  final points = elements
      .where((e) => e.name == 'vertex')
      .fold(0, (n, e) => n + e.count);
  final faces = elements.where(isFace).fold(0, (n, e) => n + e.count);
  final sink = ScanSink(
    most: most,
    expect: math.min(points, bytes.length ~/ 6),
    expectTriangles: math.min(faces, bytes.length ~/ 4),
  );
  if (elements.any(isFace)) sink.surface();
  try {
    for (final e in elements) {
      if (e.name == 'vertex') {
        _points(e, source, bytes, sink);
      } else {
        _faces(e, source, bytes, sink, isFace(e));
      }
    }
  } on RangeError {
    // It stops short: what there is still shows.
  }
  return sink.build();
}

int _clampByte(double v, double scale) {
  if (!v.isFinite) return 0;
  final c = (v * scale).round();
  return c < 0 ? 0 : (c > 255 ? 255 : c);
}

void _points(_Element e, _Source source, Uint8List bytes, ScanSink sink) {
  final all = e.properties;
  final x = e.find(['x']), y = e.find(['y']), z = e.find(['z']);
  if (x < 0 || y < 0 || z < 0) {
    throw const ScanException(ScanProblem.unknown, 'PLY without x, y and z');
  }
  final r = e.find(['red', 'r', 'diffuse_red']);
  final g = e.find(['green', 'g', 'diffuse_green']);
  final b = e.find(['blue', 'b', 'diffuse_blue']);
  final colored = r >= 0 && g >= 0 && b >= 0;
  // Whole numbers are out of the most their type holds, others out of 1.
  final scale = !colored
      ? 1.0
      : switch (all[r].type) {
          _Type.float32 || _Type.float64 => 255.0,
          _Type.uint16 || _Type.int16 => 1 / 257,
          _ => 1.0,
        };
  if (source is _Binary && all.every((p) => p.count == null)) {
    _pointsBinary(e, source, bytes, sink, x, y, z, r, g, b, colored, scale);
    return;
  }
  final values = Float64List(all.length);
  for (var i = 0; i < e.count && !source.isDone; i++) {
    for (var k = 0; k < all.length; k++) {
      final p = all[k];
      if (p.count case final count?) {
        for (var n = source.value(count); n > 0; n--) {
          source.value(p.type);
        }
      } else {
        values[k] = source.value(p.type);
      }
    }
    source.endElement();
    sink.point(
      values[x],
      values[y],
      values[z],
      colored
          ? _clampByte(values[r], scale) << 16 |
                _clampByte(values[g], scale) << 8 |
                _clampByte(values[b], scale)
          : -1,
    );
  }
}

void _pointsBinary(
  _Element e,
  _Binary source,
  Uint8List bytes,
  ScanSink sink,
  int x,
  int y,
  int z,
  int r,
  int g,
  int b,
  bool colored,
  double scale,
) {
  final all = e.properties;
  var stride = 0;
  var xOff = 0, yOff = 0, zOff = 0, rOff = 0, gOff = 0, bOff = 0;
  for (var k = 0; k < all.length; k++) {
    if (k == x) xOff = stride;
    if (k == y) yOff = stride;
    if (k == z) zOff = stride;
    if (k == r) rOff = stride;
    if (k == g) gOff = stride;
    if (k == b) bOff = stride;
    stride += all[k].type.size;
  }
  final d = source.data;
  final endian = source.endian;
  var at = source.at;
  final avail = stride == 0 ? e.count : (bytes.length - at) ~/ stride;
  final count = math.min(e.count, math.max(0, avail));
  final xType = all[x].type, yType = all[y].type, zType = all[z].type;
  if (xType == _Type.float32 &&
      yType == _Type.float32 &&
      zType == _Type.float32) {
    if (!colored) {
      for (var i = 0; i < count; i++, at += stride) {
        sink.point(
          d.getFloat32(at + xOff, endian),
          d.getFloat32(at + yOff, endian),
          d.getFloat32(at + zOff, endian),
        );
      }
    } else if (all[r].type == _Type.uint8 &&
        all[g].type == _Type.uint8 &&
        all[b].type == _Type.uint8) {
      for (var i = 0; i < count; i++, at += stride) {
        sink.point(
          d.getFloat32(at + xOff, endian),
          d.getFloat32(at + yOff, endian),
          d.getFloat32(at + zOff, endian),
          bytes[at + rOff] << 16 | bytes[at + gOff] << 8 | bytes[at + bOff],
        );
      }
    } else {
      final rType = all[r].type, gType = all[g].type, bType = all[b].type;
      for (var i = 0; i < count; i++, at += stride) {
        sink.point(
          d.getFloat32(at + xOff, endian),
          d.getFloat32(at + yOff, endian),
          d.getFloat32(at + zOff, endian),
          _clampByte(rType.read(d, at + rOff, endian), scale) << 16 |
              _clampByte(gType.read(d, at + gOff, endian), scale) << 8 |
              _clampByte(bType.read(d, at + bOff, endian), scale),
        );
      }
    }
  } else if (colored) {
    final rType = all[r].type, gType = all[g].type, bType = all[b].type;
    for (var i = 0; i < count; i++, at += stride) {
      sink.point(
        xType.read(d, at + xOff, endian),
        yType.read(d, at + yOff, endian),
        zType.read(d, at + zOff, endian),
        _clampByte(rType.read(d, at + rOff, endian), scale) << 16 |
            _clampByte(gType.read(d, at + gOff, endian), scale) << 8 |
            _clampByte(bType.read(d, at + bOff, endian), scale),
      );
    }
  } else {
    for (var i = 0; i < count; i++, at += stride) {
      sink.point(
        xType.read(d, at + xOff, endian),
        yType.read(d, at + yOff, endian),
        zType.read(d, at + zOff, endian),
      );
    }
  }
  source.at = at;
  if (count < e.count) throw RangeError('PLY vertex data truncated');
}

void _faces(
  _Element e,
  _Source source,
  Uint8List bytes,
  ScanSink sink,
  bool wanted,
) {
  if (source is _Binary && e.properties.length == 1) {
    final p = e.properties.first;
    final countType = p.count;
    if (wanted &&
        countType != null &&
        (p.name == 'vertex_indices' || p.name == 'vertex_index') &&
        (countType == _Type.uint8 || countType == _Type.int8) &&
        (p.type == _Type.int32 || p.type == _Type.uint32)) {
      final d = source.data;
      final endian = source.endian;
      final len = bytes.length;
      final signed = p.type == _Type.int32;
      final countSigned = countType == _Type.int8;
      var at = source.at;
      for (var i = 0; i < e.count && at < len; i++) {
        final rawN = bytes[at++];
        final n = countSigned && rawN >= 128 ? rawN - 256 : rawN;
        if (n <= 0) continue;
        if (at + n * 4 > len) {
          source.at = len;
          throw RangeError('PLY face data truncated');
        }
        if (n == 3) {
          final a = signed ? d.getInt32(at, endian) : d.getUint32(at, endian);
          final b = signed
              ? d.getInt32(at + 4, endian)
              : d.getUint32(at + 4, endian);
          final c = signed
              ? d.getInt32(at + 8, endian)
              : d.getUint32(at + 8, endian);
          at += 12;
          sink.triangle(a, b, c);
        } else {
          final first = signed
              ? d.getInt32(at, endian)
              : d.getUint32(at, endian);
          at += 4;
          var before = signed
              ? d.getInt32(at, endian)
              : d.getUint32(at, endian);
          at += 4;
          for (var k = 2; k < n; k++, at += 4) {
            final cur = signed
                ? d.getInt32(at, endian)
                : d.getUint32(at, endian);
            sink.triangle(first, before, cur);
            before = cur;
          }
        }
      }
      source.at = at;
      return;
    }
  }
  int index(double v) => v.isFinite ? v.toInt() : -1;
  for (var i = 0; i < e.count && !source.isDone; i++) {
    for (final p in e.properties) {
      if (p.count case final count?) {
        final corners =
            wanted && (p.name == 'vertex_indices' || p.name == 'vertex_index');
        final n = source.value(count);
        var first = -1, before = -1;
        for (var k = 0; k < n; k++) {
          final v = source.value(p.type);
          if (!corners) continue;
          if (k == 0) {
            first = index(v);
          } else {
            if (k > 1) sink.triangle(first, before, index(v));
            before = index(v);
          }
        }
      } else {
        source.value(p.type);
      }
    }
    source.endElement();
  }
}
