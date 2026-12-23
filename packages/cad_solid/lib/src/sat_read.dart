import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'assembly.dart';
import 'b_spline.dart';
import 'brep_mesh.dart';
import 'curve.dart';
import 'frame.dart';
import 'imported_parts.dart';
import 'part_source.dart';
import 'sat_file.dart';
import 'solid.dart';
import 'step_surface.dart';

/// Whether [bytes] are an ACIS file, as text (SAT) or binary (SAB).
bool isSat(Uint8List bytes) => SatFile.matches(bytes);

/// The bodies in an ACIS file, of any version from 1.6 on, as a drawing in
/// [units].
///
/// Each body is a block of faces. [name] is for one without a name.
///
/// What can't be read is left out, with a diagnostic. Throws a
/// [FormatException] when [bytes] are no ACIS file.
CadDrawing readSat(
  Uint8List bytes, {
  String name = 'Part',
  CadUnits units = CadUnits.millimeters,
}) {
  if (!isSat(bytes)) throw const FormatException('Not a SAT file.');
  return _SatReader(SatFile(bytes), name, units).read();
}

class _SatReader {
  _SatReader(this.file, this.fallback, CadUnits units)
    : _parts = ImportedParts('sat', units),
      _scale = unitsPerMm(units);

  final SatFile file;
  final String fallback;
  final ImportedParts _parts;
  final double _scale;

  late final _geometry = _SatGeometry(file);
  final _colors = <SatRecord, CadColor>{};
  final _names = <SatRecord, String>{};

  CadDrawing read() {
    file.records.values.forEach(_readAttribute);
    final bodies = <SatRecord, List<SatRecord>>{
      for (final r in file.records.values)
        if (r.kind == 'body') r: [],
    };
    // What a face says it belongs to is all it takes, so that a broken list of
    // faces loses none.
    final loops = <SatRecord, List<SatRecord>>{};
    for (final r in file.records.values) {
      if (r.kind == 'loop') (loops[_owner(r, 'face')] ??= []).add(r);
      if (r.kind != 'face') continue;
      final shell = _owner(r, 'shell');
      (bodies[_owner(_owner(shell, 'lump'), 'body')] ??= []).add(r);
    }
    for (final MapEntry(key: body, value: faces) in bodies.entries) {
      if (faces.isEmpty) {
        _parts.miss('body without faces');
        continue;
      }
      final (faces: made, :sizes) = _mesh(body, faces, loops);
      if (made.isEmpty) continue;
      final block = _parts.block(_names[body] ?? fallback, made, sizes: sizes);
      _parts.drawing.modelSpace.add(
        insertAt(const CadEntityProps(), block, Frame3.world),
      );
    }
    return _parts.finish();
  }

  /// The first record of this [kind] that [r] refers to.
  SatRecord _owner(SatRecord r, String kind) =>
      r.values.map(file.one).where((o) => o.kind == kind).firstOrNull ??
      SatRecord.none;

  void _readAttribute(SatRecord r) {
    if (r.kind != 'attrib') return;
    // It refers to the attributes before and after it, then to what it is of.
    final at = r.values.indexWhere(
      (v) => switch (file.one(v).kind) {
        '' || 'attrib' => false,
        _ => true,
      },
    );
    if (at < 0) return;
    final of = file.one(r.values[at]);
    // Others put values of their own before these.
    final rest = r.values.sublist(at + 1);
    switch (r.name) {
      case 'rgb_color':
        final rgb = rest.whereType<num>().toList();
        if (rgb.length < 3) return;
        final [red, green, blue, ...] = rgb.sublist(rgb.length - 3);
        // From 0 to 1, but some write 0 to 255.
        final most = [red, green, blue].any((v) => v > 1) ? 1 : 255;
        int part(num v) => (v * most).round().clamp(0, 255);
        _colors[of] = CadTrueColor(
          part(red) << 16 | part(green) << 8 | part(blue),
        );
      case 'truecolor':
        if (rest.whereType<num>().lastOrNull case final v?) {
          _colors[of] = CadTrueColor(v.toInt() & 0xffffff);
        }
      case 'color':
        final index = rest.whereType<num>().lastOrNull?.toInt() ?? 0;
        if (index > 0 && index < 256) _colors[of] ??= CadIndexColor(index);
      case 'string_attrib' || 'wstring_attrib' || 'name_attrib':
        // The first two can be about anything, and say what before it.
        final texts = rest.whereType<String>().toList();
        if (texts.isEmpty ||
            r.name != 'name_attrib' &&
                (texts.length < 2 ||
                    !_nameKey.hasMatch(texts[texts.length - 2]))) {
          return;
        }
        final name = texts.last.trim();
        if (name.isNotEmpty) _names[of] ??= name;
    }
  }

  static final _nameKey = RegExp(r'name$', caseSensitive: false);

  MeshedFaces _mesh(
    SatRecord body,
    List<SatRecord> faces,
    Map<SatRecord, List<SatRecord>> loops,
  ) {
    final uses = {
      for (final f in faces)
        f: [for (final l in loops[f] ?? const <SatRecord>[]) _coedges(l)],
    };
    final surfaces = {for (final f in faces) f: _surfaceOf(f)};
    final box = Box3();
    for (final f in faces) {
      for (final c in uses[f]!.expand((l) => l)) {
        final e = _edgeOf(c.$1);
        box
          ..add(e.from)
          ..add(e.to);
        if (e.curve case EllipseCurve(:final center, :final a, :final b)) {
          box.add(center, math.max(a, b));
        }
      }
      switch (surfaces[f]?.$1) {
        case StepSphere(:final frame, :final radius):
          box.add(frame.origin, radius);
        case StepTorus(:final frame, :final radius, :final tube):
          box.add(frame.origin, radius.abs() + tube);
        default:
      }
    }
    final mesher = BrepMesher(box.diagonal);
    List<int> along(List<(SatRecord, bool)> loop) {
      final out = <int>[];
      for (final (edge, reversed) in loop) {
        final e = _edgeOf(edge);
        final points = mesher.edge(edge, () {
          int corner(Object key, CadVec3 at) => mesher.corner(key, () => at);
          return (
            start: corner(e.start, e.from),
            end: corner(e.end, e.to),
            curve: e.curve,
            forward: e.forward,
          );
        });
        final run = reversed ? points.reversed.toList() : points;
        out.addAll(run.take(run.length - 1));
      }
      return out;
    }

    for (final f in faces) {
      final at = _surfaceAt(f);
      final surface = surfaces[f];
      if (surface == null) {
        _parts.miss('face on ${file.one(f.at(at)).names.join('-')}');
        continue;
      }
      final made = mesher.face(
        surface.$1,
        [for (final l in uses[f]!) along(l)],
        same: f.reversed(at + 1) == surface.$2,
        color: _colors[f] ?? _colors[body] ?? CadColor.byLayer,
      );
      if (!made) _parts.miss('face');
    }
    final place = _placeOf(body);
    return mesher.finish(
      scale: _scale,
      place: place?.$1,
      mirrored: place?.$2 ?? false,
    );
  }

  int _surfaceAt(SatRecord face) =>
      face.values.indexWhere((v) => file.one(v).kind == 'surface');

  /// The surface of [face] and whether its normal here is the other way round
  /// from the file's.
  (StepSurface, bool)? _surfaceOf(SatRecord face) =>
      _geometry.surface(file.one(face.at(_surfaceAt(face))));

  /// The edges round [loop], each with whether it is used backwards.
  List<(SatRecord, bool)> _coedges(SatRecord loop) {
    final out = <(SatRecord, bool)>[];
    final seen = <SatRecord>{};
    var c = _owner(loop, 'coedge');
    while (c.kind == 'coedge' && seen.add(c)) {
      final at = c.values.indexWhere((v) => file.one(v).kind == 'edge');
      if (at < 0) break;
      out.add((file.one(c.values[at]), c.reversed(at + 1)));
      // The next, the one before and that of the face beside it.
      c = file.one(c.at(at - 3));
    }
    return out;
  }

  final _edges = <SatRecord, _SatEdge>{};

  _SatEdge _edgeOf(SatRecord edge) => _edges[edge] ??= () {
    final ends = [
      for (final v in edge.values)
        if (file.one(v) case final r when r.kind == 'vertex') r,
    ];
    final start = ends.firstOrNull ?? edge, end = ends.lastOrNull ?? edge;
    CadVec3 point(SatRecord v) => _geometry.point(_owner(v, 'point'));
    final at = edge.values.indexWhere((v) => file.one(v).kind == 'curve');
    final curve = _geometry.curve(file.one(edge.at(at)));
    if (at >= 0 && curve == null) {
      _parts.miss(file.one(edge.values[at]).names.join('-'));
    }
    return (
      start: start,
      end: end,
      from: point(start),
      to: point(end),
      curve: curve?.$1,
      forward: curve?.$2 == edge.reversed(at + 1),
    );
  }();

  /// How [body] is moved, and whether that mirrors it. Null when it isn't.
  (CadVec3 Function(CadVec3), bool)? _placeOf(SatRecord body) {
    final t = _owner(body, 'transform');
    // Binary files have them as text too.
    final n = [
      for (final v in t.values)
        ...switch (v) {
          final num n => [n.toDouble()],
          final String s => s.split(' ').map(double.tryParse).nonNulls,
          _ => const <double>[],
        },
    ];
    // An unused number can be before them, and names after them.
    final from = n.length - 13;
    if (from < 0) return null;
    CadVec3 row(int i) =>
        CadVec3(n[from + i], n[from + i + 1], n[from + i + 2]);
    final size = n[from + 12] == 0 ? 1.0 : n[from + 12];
    final x = row(0) * size, y = row(3) * size, z = row(6) * size;
    final move = row(9) * file.unit;
    return ((p) => x * p.x + y * p.y + z * p.z + move, x.cross(y).dot(z) < 0);
  }
}

/// An edge between two vertices. [forward] is whether it runs as its curve.
typedef _SatEdge = ({
  SatRecord start,
  SatRecord end,
  CadVec3 from,
  CadVec3 to,
  Curve3? curve,
  bool forward,
});

/// Reads curves and surfaces, in millimetres.
class _SatGeometry {
  _SatGeometry(this.file);

  final SatFile file;

  double get _unit => file.unit;

  /// Where the values of [r] start that are its own.
  int _from(SatRecord r) {
    final brace = r.values.indexOf(SatBrace.open);
    return r.values.lastIndexWhere(
          (v) => v is SatRef,
          brace < 0 ? null : brace,
        ) +
        1;
  }

  CadVec3 point(SatRecord r) => r.triple(_from(r)) * _unit;

  final _curves = <SatRecord, (Curve3, bool)?>{};

  /// The curve [r] and whether the file means it backwards.
  (Curve3, bool)? curve(SatRecord r) => _curves[r] ??= _curve(r);

  (Curve3, bool)? _curve(SatRecord r) {
    final i = _from(r);
    switch (r.name) {
      case 'straight':
        final along = r.triple(i + 3);
        if (along.length == 0) return null;
        return (LineCurve(r.triple(i) * _unit, along.normalized()), false);
      case 'ellipse':
        final normal = r.triple(i + 3), major = r.triple(i + 6);
        final a = major.length * _unit, b = a * r.number(i + 9);
        if (!(a > 0 && b != 0 && normal.length > 0)) return null;
        final x = major.normalized();
        final y = normal.normalized().cross(x) * b.sign;
        return (EllipseCurve(r.triple(i) * _unit, x, y, a, b.abs()), false);
      case 'intcurve':
        for (final (values, at) in _splines(r)) {
          final s = _spline(values, at);
          if (s == null) continue;
          final open = r.values.indexOf(SatBrace.open);
          return (SplineCurve(s), r.reversed(open - 1));
        }
    }
    return null;
  }

  /// The surface [r] and whether the file means its normal the other way.
  (StepSurface, bool)? surface(SatRecord r) {
    final i = _from(r);
    switch (r.name) {
      case 'plane':
        final normal = r.triple(i + 3);
        if (normal.length == 0) return null;
        return (StepPlane(frameAt(r.triple(i) * _unit, normal)), false);
      case 'cone':
        final normal = r.triple(i + 3), major = r.triple(i + 6);
        final ratio = r.number(i + 9);
        // The part of the ellipse that counts may follow.
        var at = i + 10;
        for (var k = 0; k < 2; k++) {
          switch (r.at(at)) {
            case 'I' || false:
              at++;
            case 'F' || true:
              at += 2;
          }
        }
        final sine = r.number(at), cosine = r.number(at + 1);
        if (normal.length == 0 || major.length == 0 || ratio == 0) return null;
        // As good as flat.
        if (cosine.abs() < 1e-9) return null;
        return (
          StepCone(
            frameAt(r.triple(i) * _unit, normal, major),
            major.length * _unit,
            sine / cosine,
            ratio.abs(),
          ),
          // Out from the axis, or towards it.
          cosine < 0,
        );
      case 'sphere':
        final radius = r.number(i + 3) * _unit;
        if (radius == 0) return null;
        final x = r.triple(i + 4), z = r.triple(i + 7);
        return (
          StepSphere(
            frameAt(
              r.triple(i) * _unit,
              z.length == 0 ? CadVec3.unitZ : z,
              x.length == 0 ? null : x,
            ),
            radius.abs(),
          ),
          radius < 0,
        );
      case 'torus':
        final normal = r.triple(i + 3);
        final radius = r.number(i + 6) * _unit, tube = r.number(i + 7) * _unit;
        if (normal.length == 0 || tube == 0) return null;
        return (
          StepTorus(frameAt(r.triple(i) * _unit, normal), radius, tube.abs()),
          tube < 0,
        );
      case 'spline':
        final open = r.values.indexOf(SatBrace.open);
        // Before it there can be others that it is made from.
        for (final (values, at) in _splines(r).toList().reversed) {
          final s = _splineSurface(values, at);
          if (s != null) return (s, r.reversed(open - 1));
        }
    }
    return null;
  }

  /// Where B-splines start in what [r] has in braces: its own, not those of
  /// other curves and surfaces inside it.
  Iterable<(SatRecord, int)> _splines(SatRecord r) sync* {
    final part = file.braced(r, 0);
    if (part == null) return;
    final (of, open) = part;
    var depth = 0;
    for (var i = open; i < of.values.length; i++) {
      switch (of.values[i]) {
        case SatBrace.open:
          depth++;
        case SatBrace.close:
          if (--depth == 0) return;
        case 'nubs' || 'nurbs' when depth == 1:
          yield (of, i);
      }
    }
  }

  /// [count] different knots at [i], each with how often it repeats, which is
  /// once less than it counts for the first and last.
  static List<double>? _knots(SatRecord r, int i, int count, int degree) {
    final out = <double>[];
    for (var k = 0; k < count; k++) {
      final value = r.at(i + 2 * k), times = r.at(i + 2 * k + 1);
      if (value is! num || times is! num) return null;
      if (!(times >= 1 && times <= degree + 1)) return null;
      if (out.isNotEmpty && !(value > out.last)) return null;
      out.addAll(List.filled(times.toInt(), value.toDouble()));
    }
    return [out.first, ...out, out.last];
  }

  static bool _isDegree(double d) => d >= 1 && d <= 25;
  static bool _isCount(double n) => n >= 2 && n <= 1e6;

  /// The points at [i], and their weights when it is [rational].
  (List<CadVec3>, List<double>)? _poles(
    SatRecord r,
    int i,
    int count,
    bool rational,
  ) {
    final each = rational ? 4 : 3;
    if (i + count * each > r.values.length) return null;
    for (var k = i; k < i + count * each; k++) {
      if (r.values[k] is! num) return null;
    }
    return (
      [for (var k = 0; k < count; k++) r.triple(i + k * each) * _unit],
      [
        if (rational)
          for (var k = 0; k < count; k++) r.number(i + k * each + 3),
      ],
    );
  }

  /// `nubs`, or `nurbs` with weights, then the degree, how it closes, how many
  /// knots there are, the knots and the points.
  BSpline? _spline(SatRecord r, int i) {
    final rational = r.at(i) == 'nurbs';
    final degree = r.number(i + 1), count = r.number(i + 3);
    if (!_isDegree(degree) || !_isCount(count)) return null;
    final p = degree.toInt(), n = count.toInt();
    final knots = _knots(r, i + 4, n, p);
    if (knots == null) return null;
    final many = knots.length - p - 1;
    final poles = many <= p ? null : _poles(r, i + 4 + 2 * n, many, rational);
    if (poles == null) return null;
    return BSpline.fromEntity(
      CadSpline(
        const CadEntityProps(),
        degree: p,
        knots: knots,
        controlPoints: poles.$1,
        weights: poles.$2,
      ),
    );
  }

  /// As a curve, with all of it twice. Weights say in which directions they
  /// are, and then how it closes and where it comes to a point.
  StepSurface? _splineSurface(SatRecord r, int i) {
    final rational = r.at(i) == 'nurbs';
    final du = r.number(i + 1), dv = r.number(i + 2);
    final at = i + (rational ? 8 : 7);
    final nu = r.number(at), nv = r.number(at + 1);
    if (![du, dv].every(_isDegree) || ![nu, nv].every(_isCount)) return null;
    final p = du.toInt(), q = dv.toInt(), n = nu.toInt(), m = nv.toInt();
    final ku = _knots(r, at + 2, n, p);
    final kv = _knots(r, at + 2 + 2 * n, m, q);
    if (ku == null || kv == null) return null;
    final wide = ku.length - p - 1, tall = kv.length - q - 1;
    if (wide <= p || tall <= q) return null;
    final all = _poles(r, at + 2 + 2 * n + 2 * m, wide * tall, rational);
    if (all == null) return null;
    final (points, weights) = all;
    // Row by row, each along u.
    List<List<T>> grid<T>(List<T> flat) => [
      for (var a = 0; a < wide; a++)
        [for (var b = 0; b < tall; b++) flat[b * wide + a]],
    ];
    return StepSpline.clamped(
      p,
      ku,
      q,
      kv,
      grid(points),
      rational ? grid(weights) : null,
    );
  }
}
