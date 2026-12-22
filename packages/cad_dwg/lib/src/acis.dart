import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// The solid, surface and region data of R2013+ files, by the handle of the
/// object it belongs to: the AcDb:AcDsPrototype_1b section, where [store]
/// comes from.
///
/// The section is a run of segments. Those named `_data_` list records by
/// handle; one too big for its segment is in `blob01` segments of its own.
Map<int, Uint8List> readSolidStore(Uint8List store) {
  final d = ByteData.sublistView(store);
  int u32(int at) => d.getUint32(at, Endian.little);
  // Segments start with a mark and their name, on 16-byte boundaries. The
  // index of them isn't needed, and may be damaged.
  final data = <int>[];
  final blobs = <int, int>{}; // by segment number
  for (var i = 0; i + _segmentHeader <= store.length; i += 16) {
    if (store[i] != 0xAC || store[i + 1] != 0xD5) continue;
    switch (latin1.decode(Uint8List.sublistView(store, i + 2, i + 8))) {
      case '_data_':
        data.add(i);
      case 'blob01':
        blobs[u32(i + 8)] = i;
    }
  }

  /// The [length] bytes at [start], or null when they aren't all there.
  Uint8List? bytes(int start, int length) => start + length > store.length
      ? null
      : Uint8List.sublistView(store, start, start + length);

  Uint8List? blob(int at) {
    // The mark, the size (8 bytes), how many parts there are, the size of
    // this header and those of the parts, then each part's segment and size.
    const header = 0x28;
    if (at + header + 4 > store.length) return null;
    final parts = u32(at + 12);
    final out = BytesBuilder(copy: false);
    for (var i = 0; i < parts; i++) {
      final entry = at + header + i * 8;
      if (entry + 8 > store.length) return null;
      final segment = blobs[u32(entry)];
      if (segment == null) return null;
      final part = bytes(segment + _segmentHeader + 0x20, u32(entry + 4));
      if (part == null) return null;
      out.add(part);
    }
    return out.takeBytes();
  }

  final out = <int, Uint8List>{};
  for (final segment in data) {
    final base = segment + 16 * u32(segment + 0x24);
    for (
      var at = segment + _segmentHeader;
      at + 20 <= base && at + 20 <= store.length && u32(at) == 20;
      at += 20
    ) {
      final handle = u32(at + 8) + u32(at + 12) * 0x100000000;
      final record = base + u32(at + 16);
      if (record + 4 > store.length) continue;
      final size = u32(record);
      final found = size == 0xBB106BB1 ? blob(record) : bytes(record + 4, size);
      if (found != null) out[handle] = found;
    }
  }
  return out;
}

const _segmentHeader = 0x30;

/// A value in an [_AcisRecord].
sealed class _Token {
  const _Token();
}

class _Ref extends _Token {
  const _Ref(this.index);
  final int index;
}

class _Number extends _Token {
  const _Number(this.value, {this.isReal = false});
  final double value;
  final bool isReal;
}

class _Flag extends _Token {
  const _Flag(this.value);
  final bool value;
}

class _Text extends _Token {
  const _Text(this.value);
  final String value;
}

class _Vector extends _Token {
  const _Vector(this.value);
  final CadVec3 value;
}

/// One entity of the modelling kernel: what it is and what it holds.
class _AcisRecord {
  _AcisRecord(this.kind, this.tokens);

  /// The base class, such as `edge` or `curve`.
  final String kind;

  /// The names of its other classes and parts, most derived first.
  final names = <String>[];
  final List<_Token> tokens;

  Iterable<T> all<T extends _Token>() => tokens.whereType<T>();
}

/// The edges of the ACIS body in [sab] (its binary form, "SAB"), each with
/// the properties [props]: the outline of a region, the wires of a solid.
///
/// Empty when it isn't one. Edges of an unknown kind are left out.
List<CadEntity> readAcisEdges(Uint8List sab, CadEntityProps props) {
  final records = _records(sab);
  _AcisRecord? at(_Ref r) =>
      r.index >= 0 && r.index < records.length ? records[r.index] : null;

  var place = const _Placement();
  for (final r in records) {
    if (r.kind != 'transform') continue;
    if (r.all<_Text>().firstOrNull case final t?) {
      place = _Placement.parse(t.value) ?? place;
    }
    break;
  }

  final out = <CadEntity>[];
  for (final edge in records) {
    if (edge.kind != 'edge') continue;
    // What an edge holds in between has changed from version to version, so
    // go by what it points to.
    final ends = <CadVec3>[];
    _AcisRecord? curve;
    var reversed = false;
    for (final t in edge.tokens) {
      switch (t) {
        case _Ref():
          final r = at(t);
          if (r?.kind == 'curve') curve = r;
          if (r?.kind != 'vertex') continue;
          for (final p in r!.all<_Ref>()) {
            if (at(p) case final p? when p.kind == 'point') {
              if (p.all<_Vector>().firstOrNull case final v?) {
                ends.add(v.value);
              }
            }
          }
        case _Flag(:final value) when curve != null:
          reversed = value;
        default:
      }
      if (t is _Flag && curve != null) break;
    }
    if (curve == null || ends.length < 2) continue;
    final range = [
      for (final n in edge.all<_Number>())
        if (n.isReal) n.value,
    ];
    final made = switch (curve.names.firstOrNull) {
      'straight' => CadLine(
        props,
        start: place.point(ends[0]),
        end: place.point(ends[1]),
      ),
      'ellipse' when range.length >= 2 => _ellipse(
        curve,
        // An edge against its curve counts the other way.
        reversed ? -range[1] : range[0],
        reversed ? -range[0] : range[1],
        place,
        props,
      ),
      'intcurve' => _spline(curve, place, props),
      _ => null,
    };
    if (made != null) out.add(made);
  }
  return out;
}

CadEntity? _ellipse(
  _AcisRecord curve,
  double from,
  double to,
  _Placement place,
  CadEntityProps props,
) {
  final v = [for (final t in curve.all<_Vector>()) t.value];
  final ratio = curve.all<_Number>().where((n) => n.isReal).firstOrNull?.value;
  if (v.length < 3 || ratio == null) return null;
  final major = place.vector(v[2]);
  final minor = place.vector(v[1].cross(v[2]) * ratio);
  final normal = major.cross(minor).normalized();
  if (normal.length == 0) return null;
  final center = place.point(v[0]);
  final whole = to - from >= 2 * math.pi - 1e-9;
  if ((ratio.abs() - 1).abs() > 1e-9) {
    return CadEllipse(
      props,
      center: center,
      majorAxis: major,
      ratio: minor.length / major.length,
      startParam: whole ? 0 : from,
      endParam: whole ? 2 * math.pi : to,
      normal: normal,
    );
  }
  final c = wcsToOcs(normal, center);
  final radius = major.length;
  if (whole) {
    return CadCircle(props, center: c, radius: radius, normal: normal);
  }
  final x = wcsToOcs(normal, major);
  final turn = math.atan2(x.y, x.x);
  return CadArc(
    props,
    center: c,
    radius: radius,
    startAngle: turn + from,
    endAngle: turn + to,
    normal: normal,
  );
}

/// The B-spline of an `intcurve`, which programs keep beside whatever else
/// defines the curve: `nubs`, or `nurbs` with weights, then the degree, how
/// it closes, the knots with how often each repeats, and the points.
CadEntity? _spline(_AcisRecord curve, _Placement place, CadEntityProps props) {
  final tokens = curve.tokens;
  final start = tokens.indexWhere(
    (t) => t is _Text && (t.value == 'nubs' || t.value == 'nurbs'),
  );
  if (start < 0) return null;
  final rational = (tokens[start] as _Text).value == 'nurbs';
  final numbers = [
    for (final t in tokens.skip(start + 1).takeWhile((t) => t is _Number))
      (t as _Number).value,
  ];
  var i = 0;
  double next() => i < numbers.length ? numbers[i++] : double.nan;
  final degree = next(), closed = next(), count = next();
  if (!(degree >= 1 && degree <= 25 && count >= 2 && count <= 1e6)) {
    return null;
  }
  final knots = <double>[];
  for (var k = 0; k < count; k++) {
    final value = next(), times = next();
    if (!(times >= 1 && times <= degree + 1)) return null;
    knots.addAll(List.filled(times.toInt(), value));
  }
  // The first and last knot are listed once less than they count.
  knots
    ..insert(0, knots.first)
    ..add(knots.last);
  final n = knots.length - degree.toInt() - 1;
  if (n < 2 || i + n * (rational ? 4 : 3) > numbers.length) return null;
  final points = <CadVec3>[], weights = <double>[];
  for (var k = 0; k < n; k++) {
    points.add(place.point(CadVec3(next(), next(), next())));
    if (rational) weights.add(next());
  }
  return CadSpline(
    props,
    degree: degree.toInt(),
    knots: knots,
    controlPoints: points,
    weights: weights,
    closed: closed != 0,
  );
}

/// Where a body is: points as rows, times a matrix, plus a move.
class _Placement {
  const _Placement([
    this.x = const CadVec3(1, 0, 0),
    this.y = const CadVec3(0, 1, 0),
    this.z = CadVec3.unitZ,
    this.move = CadVec3.zero,
  ]);

  final CadVec3 x, y, z, move;

  /// From nine numbers of rotation, three of translation and the scale.
  static _Placement? parse(String text) {
    final n = [
      for (final s in text.trim().split(RegExp(r'\s+')).take(13))
        ?double.tryParse(s),
    ];
    if (n.length < 13) return null;
    CadVec3 row(int i) => CadVec3(n[i], n[i + 1], n[i + 2]);
    final s = n[12];
    return _Placement(row(0) * s, row(3) * s, row(6) * s, row(9));
  }

  CadVec3 vector(CadVec3 v) => x * v.x + y * v.y + z * v.z;
  CadVec3 point(CadVec3 p) => vector(p) + move;
}

/// Splits [sab] into its records, up to the first damage. References count
/// them from 0.
List<_AcisRecord> _records(Uint8List sab) {
  final out = <_AcisRecord>[];
  const magic = 15;
  if (sab.length < magic + 16) return out;
  final name = latin1.decode(Uint8List.sublistView(sab, 0, magic));
  if (!name.startsWith('ACIS Binary') && !name.startsWith('ASM Binary')) {
    return out;
  }
  // Newer files can have 8-byte integers, and say so.
  final wide = name.endsWith('8');
  final d = ByteData.sublistView(sab);
  var p = magic;
  int integer() {
    final v = d.getInt32(p, Endian.little);
    p += wide ? 8 : 4;
    return v;
  }

  double real() {
    final v = d.getFloat64(p, Endian.little);
    p += 8;
    return v;
  }

  String text(int length) {
    final s = latin1.decode(Uint8List.sublistView(sab, p, p + length));
    p += length;
    return s;
  }

  // Version, number of records, number of bodies and flags.
  for (var i = 0; i < 4; i++) {
    integer();
  }
  // Three strings on where it comes from, then the units and tolerances.
  var header = 6;
  var tokens = <_Token>[];
  final names = <String>[];
  String? kind;
  try {
    while (p < sab.length) {
      final tag = sab[p++];
      _Token? token;
      switch (tag) {
        case 2:
          p++;
        case 3:
          token = _Number(d.getInt16(p, Endian.little).toDouble());
          p += 2;
        case 4 || 21:
          token = _Number(integer().toDouble());
        case 5:
          token = _Number(d.getFloat32(p, Endian.little), isReal: true);
          p += 4;
        case 6:
          token = _Number(real(), isReal: true);
        case 7:
          token = _Text(text(sab[p++]));
        case 8:
          final n = d.getUint16(p, Endian.little);
          p += 2;
          token = _Text(text(n));
        case 9 || 18:
          final n = d.getUint32(p, Endian.little);
          p += 4;
          token = _Text(text(n));
        case 10 || 11:
          token = _Flag(tag == 10);
        case 12:
          token = _Ref(integer());
        case 13:
          // The last part of the record's name, or a name inside it.
          final s = text(sab[p++]);
          if (kind == null) {
            kind = s;
          } else {
            token = _Text(s);
          }
        case 14:
          final s = text(sab[p++]);
          if (kind == null) names.add(s);
        case 15 || 16:
          break; // braces
        case 17:
          out.add(_AcisRecord(kind ?? '', tokens)..names.addAll(names));
          tokens = [];
          names.clear();
          kind = null;
          continue;
        case 19 || 20:
          token = _Vector(CadVec3(real(), real(), real()));
        case 22:
          p += 16;
        default:
          return out; // the end mark has no meaning of its own
      }
      if (token == null) continue;
      if (header > 0 && kind == null) {
        header--;
      } else {
        tokens.add(token);
      }
    }
  } on RangeError {
    // Cut short.
  }
  return out;
}
