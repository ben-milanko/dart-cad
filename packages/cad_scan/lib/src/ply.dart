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
  final sink = ScanSink(
    most: most,
    expect: math.min(points, bytes.length ~/ 6),
  );
  if (elements.any(isFace)) sink.surface();
  try {
    for (final e in elements) {
      if (e.name == 'vertex') {
        _points(e, source, sink);
      } else {
        _faces(e, source, sink, isFace(e));
      }
    }
  } on RangeError {
    // It stops short: what there is still shows.
  }
  return sink.build();
}

void _points(_Element e, _Source source, ScanSink sink) {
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
  int part(double v) => v.isFinite ? (v * scale).round().clamp(0, 255) : 0;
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
          ? part(values[r]) << 16 | part(values[g]) << 8 | part(values[b])
          : -1,
    );
  }
}

void _faces(_Element e, _Source source, ScanSink sink, bool wanted) {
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
