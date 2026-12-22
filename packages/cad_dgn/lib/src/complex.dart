import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

/// The path of a complex chain or shape: component edges laid end to end.
///
/// A shape's edges can mix lines, arcs and curves. Lines and circular arcs
/// make one polyline. With any other curve among them, each curve stays an
/// entity of its own so it draws and snaps exactly, and the straight edges
/// between two curves join into one polyline.
class DgnPath {
  final _edges = <_Edge>[];

  /// Adds the entities of one edge; anything that isn't an edge is ignored
  /// and false is returned.
  bool add(CadEntity ent) {
    final edge = switch (ent) {
      CadLine(:final start, :final end) => _Edge(null, [
        _vertex(start),
        _vertex(end),
      ]),
      CadPolyline(:final vertices, :final closed) when vertices.isNotEmpty =>
        _Edge(null, [...vertices, if (closed) vertices.first]),
      CadEllipse() => _Edge(ent, _ellipseVertices(ent), canReverse: true),
      CadSpline() => _Edge(ent, splinePoints(ent).map(_vertex).toList()),
      _ => null,
    };
    if (edge == null || edge.vertices.isEmpty) return false;
    _edges.add(edge);
    return true;
  }

  void addAll(Iterable<CadEntity> ents) => ents.forEach(add);

  /// Arcs lose their direction when read (they always run
  /// counter-clockwise), so turn those that start at the wrong end.
  void _orient() {
    for (var i = 0; i < _edges.length; i++) {
      final e = _edges[i];
      if (!e.canReverse) continue;
      final a = e.vertices.first, b = e.vertices.last;
      if (i > 0) {
        final from = _edges[i - 1].vertices.last;
        if (_gap(from, b) < _gap(from, a)) e.reverse();
      } else if (_edges.length > 1) {
        final next = _edges[1];
        double toNext(CadPolylineVertex v) {
          final d = _gap(v, next.vertices.first);
          return next.canReverse ? math.min(d, _gap(v, next.vertices.last)) : d;
        }

        if (toNext(a) < toNext(b)) e.reverse();
      }
    }
  }

  /// The boundary as one closed loop, arcs as bulges; empty when the path
  /// has no area.
  List<CadPolylineVertex> loop() {
    _orient();
    final out = <CadPolylineVertex>[];
    for (final e in _edges) {
      _join(out, e.vertices);
    }
    if (out.length > 1 && _meet(out.last, out.first)) out.removeLast();
    final curved = out.any((v) => v.bulge != 0);
    return out.length > 2 || (curved && out.length == 2) ? out : const [];
  }

  /// The outline: polylines in [props] and the curves between them.
  List<CadEntity> outline(CadEntityProps props, {required bool closed}) {
    _orient();
    if (_rounded(props, closed) case final one?) return [one];
    final straight = _edges.every((e) => e.curve == null);
    final out = <CadEntity>[];
    var run = <CadPolylineVertex>[];
    void flush() {
      if (run.length > 1) {
        final whole = closed && straight && run.length > 2;
        if (whole && _meet(run.first, run.last)) run.removeLast();
        out.add(CadPolyline(props, vertices: run, closed: whole, is3d: true));
      }
      run = [];
    }

    for (final e in _edges) {
      final curve = e.curve;
      if (curve == null) {
        _join(run, e.vertices);
      } else {
        flush();
        out.add(curve);
      }
    }
    flush();
    return out;
  }

  /// The whole outline as one polyline with arcs in it, where it has any and
  /// is made of nothing but them and straight edges, end to end on a level.
  CadPolyline? _rounded(CadEntityProps props, bool closed) {
    if (_edges.length < 2 || _edges.every((e) => e.curve == null)) return null;
    final z = _edges.first.vertices.first.z;
    final out = <CadPolylineVertex>[];
    for (final e in _edges) {
      if (out.isNotEmpty && !_meet(out.last, e.vertices.first)) return null;
      if (e.vertices.any((v) => v.z != z)) return null;
      final curve = e.curve;
      if (curve == null) {
        _join(out, e.vertices);
        continue;
      }
      if (curve is! CadEllipse || !_round(curve) || !_sameProps(curve, props)) {
        return null;
      }
      // One bulge for the arc, so that it is one segment to edit. Past three
      // quarters of a turn it takes several to be exact.
      final turn = curve.endParam - curve.startParam;
      if (turn.abs() > 1.5 * math.pi) {
        _join(out, e.vertices);
        continue;
      }
      final a = e.vertices.first, b = e.vertices.last;
      final bulge = math.tan(turn.abs() / 4) * (a.bulge < 0 ? -1 : 1);
      _join(out, [CadPolylineVertex(a.x, a.y, z: a.z, bulge: bulge), b]);
    }
    if (closed) {
      if (!_meet(out.last, out.first)) return null;
      out.removeLast();
    }
    return CadPolyline(props, vertices: out, closed: closed, elevation: z);
  }

  static bool _sameProps(CadEntity e, CadEntityProps p) =>
      e.props.layer == p.layer &&
      e.props.color == p.color &&
      e.props.lineweight == p.lineweight &&
      e.props.linetype.name == p.linetype.name &&
      e.props.linetype.isByLayer == p.linetype.isByLayer &&
      e.props.linetypeScale == p.linetypeScale;

  /// Appends [more] to [out], once where they meet.
  static void _join(List<CadPolylineVertex> out, List<CadPolylineVertex> more) {
    if (out.isNotEmpty && _meet(out.last, more.first)) out.removeLast();
    out.addAll(more);
  }

  /// Whether two ends coincide, allowing for an arc's rounding.
  static bool _meet(CadPolylineVertex a, CadPolylineVertex b) =>
      _gap(a, b) <= 1e-9 * (1 + a.x.abs() + a.y.abs());

  static double _gap(CadPolylineVertex a, CadPolylineVertex b) {
    final dx = a.x - b.x, dy = a.y - b.y, dz = a.z - b.z;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }

  static bool _round(CadEllipse e) =>
      (e.ratio - 1).abs() < 1e-9 &&
      e.normal.x.abs() < 1e-9 &&
      e.normal.y.abs() < 1e-9;

  static CadPolylineVertex _vertex(CadVec3 v) =>
      CadPolylineVertex(v.x, v.y, z: v.z);

  static List<CadPolylineVertex> _ellipseVertices(CadEllipse e) {
    final minor = e.normal.normalized().cross(e.majorAxis) * e.ratio;
    final sweep = e.endParam - e.startParam;
    // A circular arc seen square on is exact as bulges, a quarter turn at
    // most each. Anything else becomes chords of 5 degrees.
    final circular = _round(e);
    final n = (sweep.abs() / (circular ? math.pi / 2 : math.pi / 36))
        .ceil()
        .clamp(1, 720);
    final bulge = circular
        ? math.tan(sweep / n / 4) * (e.normal.z < 0 ? -1 : 1)
        : 0.0;
    return [
      for (var i = 0; i <= n; i++)
        () {
          final t = e.startParam + sweep * i / n;
          final v = e.center + e.majorAxis * math.cos(t) + minor * math.sin(t);
          return CadPolylineVertex(v.x, v.y, z: v.z, bulge: i < n ? bulge : 0);
        }(),
    ];
  }
}

class _Edge {
  _Edge(this.curve, this.vertices, {this.canReverse = false});

  /// The entity that draws this edge; null for straight ones.
  final CadEntity? curve;
  List<CadPolylineVertex> vertices;
  final bool canReverse;

  void reverse() {
    final v = vertices;
    vertices = [
      for (var i = v.length - 1; i >= 0; i--)
        CadPolylineVertex(
          v[i].x,
          v[i].y,
          z: v[i].z,
          bulge: i > 0 ? -v[i - 1].bulge : 0,
        ),
    ];
  }
}
