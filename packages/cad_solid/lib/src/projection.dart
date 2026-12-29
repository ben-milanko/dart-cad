import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'frame.dart';
import 'mesh.dart';
import 'mesh_cut.dart';
import 'part_edges.dart';
import 'solid_outline.dart';
import 'thread.dart';

/// The directions a workshop drawing shows a part from. The front looks
/// along +Y with Z up, as in AutoCAD.
enum ViewDirection {
  front(CadVec3(1, 0, 0), CadVec3(0, 0, 1)),
  back(CadVec3(-1, 0, 0), CadVec3(0, 0, 1)),
  left(CadVec3(0, -1, 0), CadVec3(0, 0, 1)),
  right(CadVec3(0, 1, 0), CadVec3(0, 0, 1)),
  top(CadVec3(1, 0, 0), CadVec3(0, 1, 0)),
  bottom(CadVec3(1, 0, 0), CadVec3(0, -1, 0)),
  isoSouthWest(CadVec3(_h, -_h, 0), CadVec3(_s, _s, _u)),
  isoSouthEast(CadVec3(_h, _h, 0), CadVec3(-_s, _s, _u)),
  isoNorthEast(CadVec3(-_h, _h, 0), CadVec3(-_s, -_s, _u)),
  isoNorthWest(CadVec3(-_h, -_h, 0), CadVec3(_s, -_s, _u));

  const ViewDirection(this.across, this.up);

  static const _h = 0.7071067811865476; // sqrt(1/2)
  static const _s = 0.408248290463863; // sqrt(1/6)
  static const _u = 0.816496580927726; // sqrt(2/3)

  /// Unit vectors of the part that point right and up on the sheet.
  final CadVec3 across, up;

  bool get isometric => index >= isoSouthWest.index;

  /// The part's coordinates to the view's: X right, Y up and Z towards the
  /// viewer, with the same origin.
  Frame3 get frame => Frame3(CadVec3.zero, across, up, across.cross(up));
}

/// How a line of a view is drawn, the strongest first: where two fall on
/// each other, the weaker one is left out.
enum ViewLine {
  visible,

  /// The bottom of a thread, where nothing is in front of it.
  thread,

  /// Where a flat side runs smoothly into a bend, and nothing is in front.
  tangent,
  hidden,
}

/// A part drawn as lines and arcs, seen from one direction.
class PartView {
  const PartView(this.lines, this.regions, [this.owners = const []]);

  /// Lines, arcs, circles, ellipses and polylines in the view's X and Y at
  /// the part's own size, with default properties.
  final Map<ViewLine, List<CadEntity>> lines;

  /// Material that a section cuts through, to be hatched.
  final List<CutRegion> regions;

  /// Which of the pieces each of [regions] is of, for neighbours to be hatched
  /// apart. Empty when there is only one.
  final List<int> owners;
}

/// Where a section goes through what a view shows, seen along the cut: a
/// step for each depth it is at.
class SectionPath {
  const SectionPath(this.along, this.steps);

  /// The cut that goes along [points] and on past both ends. The view looks at
  /// it from the side [towards] points to. Every other side of a stepped one
  /// goes that way or back, and only gets it from one depth to the next. With
  /// [half], what is past the last point isn't cut.
  factory SectionPath.through(
    List<CadVec3> points,
    CadVec3 towards, {
    bool half = false,
  }) {
    final way = points[1] - points[0];
    final along = (way - towards * way.dot(towards)).normalized();
    final steps = <SectionStep>[];
    for (var i = 0; i + 1 < points.length; i += 2) {
      final last = i + 3 >= points.length;
      final a = points[i].dot(along), b = points[i + 1].dot(along);
      steps.add((
        from: i == 0 ? double.negativeInfinity : a,
        to: last && !half ? double.infinity : b,
        depth: points[i].dot(towards),
      ));
      if (last && half) {
        steps.add((from: b, to: double.infinity, depth: double.infinity));
      }
    }
    return SectionPath(along, steps);
  }

  /// Unit vector of the model.
  final CadVec3 along;
  final List<SectionStep> steps;
}

/// From where to where along the section, and how far towards the viewer what
/// is left reaches: distances from the origin of the model.
typedef SectionStep = ({double from, double to, double depth});

/// Draws [mesh] as seen in [view] (its X right, Y up and Z towards the
/// viewer), with the lines behind something as [ViewLine.hidden].
///
/// With [section], what is on the side its Z axis points to is taken away
/// first. For its cut faces to have their true shape, that axis has to be
/// the view's.
///
/// Where round sides turn away is found on the mesh, or on [rounds] when
/// given, which makes lines, circles and smooth curves of it. The mesh has to
/// be theirs. Its [threads] are drawn as standards have them.
PartView projectPart(
  TriMesh mesh,
  Frame3 view, {
  Frame3? section,
  RoundSides? rounds,
  List<PartThread> threads = const [],
}) => projectPieces(
  [ModelPiece(mesh, rounds: rounds, threads: threads)],
  view,
  section: section,
);

/// One of the things a view shows.
class ModelPiece {
  ModelPiece(
    this.mesh, {
    this.rounds,
    this.threads = const [],
    List<PartEdge>? edges,
  }) : edges = edges ?? partEdges(mesh),
       _cuts = const [];

  ModelPiece._(this.mesh, this.rounds, this.threads, this.edges, this._cuts);

  /// Planes that [rounds] and [threads] reach past and [mesh] doesn't, with Z towards what
  /// is gone.
  final List<Frame3> _cuts;

  final TriMesh mesh;

  /// The round sides that [mesh] is of, when they are known.
  final RoundSides? rounds;

  /// Those on it.
  final List<PartThread> threads;

  /// [mesh]'s own.
  final List<PartEdge> edges;

  /// This moved from the world's axes to those of [to]; see [TriMesh.moved].
  ModelPiece moved(Frame3 to) {
    final m = mesh.moved(to);
    // Stretched, circles are no circles and round sides aren't round. In a
    // mirror they are, but turn the other way.
    if (!m.hasShapeOf(mesh)) return ModelPiece(m);
    final threads = [for (final t in this.threads) t.moved(to)];
    return to.x.cross(to.y).dot(to.z) > 0
        ? ModelPiece(
            m,
            threads: threads,
            edges: moveEdges(edges, to),
            rounds: switch (rounds) {
              null => null,
              final r => RoundSides([
                for (final s in r.solids) s.moved(to),
              ], tolerance: r.tolerance),
            },
          )
        : ModelPiece(m, threads: threads);
  }
}

/// Draws [pieces] together, as [projectPart] does one. Each is cut on its
/// own, so where two touch there is a line. A [path] is a section too, in
/// place of [section]. Where it steps from one depth to another there is no
/// line, as on any drawing.
PartView projectPieces(
  Iterable<ModelPiece> pieces,
  Frame3 view, {
  Frame3? section,
  SectionPath? path,
}) {
  final regions = <CutRegion>[], owners = <int>[];
  if (section != null || path != null) {
    final left = <ModelPiece>[];
    for (final (i, p) in pieces.indexed) {
      final parts = section != null
          ? [_cutPiece(p, section, view)]
          : [for (final s in path!.steps) _cutStep(p, s, path.along, view)];
      for (final part in parts) {
        if (part == null) continue;
        left.add(part.$1);
        regions.addAll(part.$2);
        owners.addAll([for (final _ in part.$2) i]);
      }
    }
    pieces = left;
  }
  final shown = [
    for (final p in pieces)
      if (p.mesh.triangleCount > 0) p,
  ];
  return PartView(
    shown.isEmpty ? const {} : _Projector(shown, view).run(),
    regions,
    owners,
  );
}

/// What is left of [p] behind [plane], and what of it was cut through, as
/// [view] sees it. Null when nothing is left.
(ModelPiece, List<CutRegion>)? _cutPiece(
  ModelPiece p,
  Frame3 plane,
  Frame3 view,
) {
  final heights = [for (final q in p.mesh.points) plane.local(q).z];
  // One that isn't cut stays as it is.
  if (heights.every((z) => z < 0)) return (p, const []);
  if (heights.every((z) => z > 0)) return null;
  final cut = cutMesh(p.mesh, plane);
  CadPolylineVertex move(CadPolylineVertex v) {
    final q = view.local(plane.at(v.x, v.y));
    return CadPolylineVertex(q.x, q.y);
  }

  return (
    ModelPiece._(cut.mesh, p.rounds, p.threads, partEdges(cut.mesh), [
      ...p._cuts,
      plane,
    ]),
    [
      for (final r in cut.regions)
        (
          outer: [for (final v in r.outer) move(v)],
          holes: [
            for (final h in r.holes) [for (final v in h) move(v)],
          ],
        ),
    ],
  );
}

/// What [step] of a section leaves of [p]. The sides it is cut out by aren't
/// drawn.
(ModelPiece, List<CutRegion>)? _cutStep(
  ModelPiece p,
  SectionStep step,
  CadVec3 along,
  Frame3 view,
) {
  var left = p;
  final sides = <Frame3>[
    if (step.from.isFinite) frameAt(along * step.from, along * -1),
    if (step.to.isFinite) frameAt(along * step.to, along),
  ];
  for (final side in sides) {
    final part = _cutPiece(left, side, view);
    if (part == null) return null;
    left = part.$1;
  }
  final (piece, regions) = step.depth.isFinite
      ? _cutPiece(
              left,
              Frame3(view.z * step.depth, view.x, view.y, view.z),
              view,
            ) ??
            (null, const <CutRegion>[])
      : (left, const <CutRegion>[]);
  if (piece == null) return null;
  if (sides.isEmpty || identical(piece, p)) return (piece, regions);
  final near = 1e-6 * p.mesh.size;
  return (
    ModelPiece._(piece.mesh, piece.rounds, piece.threads, [
      for (final e in piece.edges)
        if (!sides.any((s) => e.points.every((q) => s.local(q).z.abs() < near)))
          e,
    ], piece._cuts),
    regions,
  );
}

/// How far a part reaches in the X and Y of [view]: [mesh] with its [edges],
/// and the solids it is of. A mesh alone falls a little short on round sides.
CadBounds viewBounds(
  TriMesh mesh,
  List<PartEdge> edges,
  Frame3 view, {
  RoundSides? rounds,
}) {
  final b = CadBounds();
  void add(CadVec3 p) => b.add(p.dot(view.x), p.dot(view.y));
  void arc(CadVec3 center, CadVec3 x, CadVec3 y, double from, double to) {
    for (final way in [view.x, view.y]) {
      final top = math.atan2(y.dot(way), x.dot(way));
      for (final t in [top, top + math.pi]) {
        final on = from + (t - from) % (2 * math.pi);
        if (on <= to) add(center + x * math.cos(on) + y * math.sin(on));
      }
    }
  }

  mesh.points.forEach(add);
  for (final e in edges) {
    if (e case RoundEdge(:final frame, :final radius, :final sweep)) {
      arc(frame.origin, frame.x * radius, frame.y * radius, 0, sweep);
    }
  }
  for (final o in rounds?.outlines(view.z) ?? const <FaceOutline>[]) {
    o.points.forEach(add);
    if (o.curve case EllipseCurve(
      :final center,
      :final x,
      :final y,
      :final a,
      :final b,
    )) {
      arc(center, x * a, y * b, o.from, o.to);
    }
  }
  return b;
}

const _none = CadEntityProps();

class _Projector {
  _Projector(List<ModelPiece> pieces, Frame3 view)
    : this._(pieces, TriMesh.joined(pieces.map((p) => p.mesh)), view);

  _Projector._(this.pieces, this.mesh, this.view)
    : points = [for (final p in mesh.points) view.local(p)] {
    final (lo, hi) = mesh.bounds;
    size = (hi - lo).length;
    near = 1e-7 * size;
    _front();
  }

  final List<ModelPiece> pieces;

  /// All of them.
  final TriMesh mesh;
  final Frame3 view;

  /// In the view's coordinates.
  final List<CadVec3> points;
  late final double size;

  /// Points closer than this are the same.
  late final double near;

  /// 1 for a triangle that faces the viewer, -1 for one that faces away and
  /// 0 for one seen edge on.
  late final Int8List facing;

  late final _Grid grid;

  /// Three numbers for each side of each triangle that can hide something:
  /// how much of X, of Y and of 1 make up how far inside it a point is.
  late final Float64List _sides;

  /// Flattened view-space coordinates of [points] (x, y, z per point).
  late final Float64List _pxyz;

  /// Per-triangle plane data for occlusion tests (5 doubles per triangle:
  /// px, py, pz, -nx/nz, -ny/nz; slot 3 is NaN when nz == 0).
  late final Float64List _planes;

  void _front() {
    final ptCount = points.length;
    _pxyz = Float64List(ptCount * 3);
    for (var i = 0, o = 0; i < ptCount; i++, o += 3) {
      final p = points[i];
      _pxyz[o] = p.x;
      _pxyz[o + 1] = p.y;
      _pxyz[o + 2] = p.z;
    }
    final n = mesh.triangleCount;
    facing = Int8List(n);
    final normals = mesh.normals;
    final vzx = view.z.x, vzy = view.z.y, vzz = view.z.z;
    for (var i = 0; i < n; i++) {
      // The sine of the angle to the line of sight.
      final nm = normals[i];
      final z = nm.x * vzx + nm.y * vzy + nm.z * vzz;
      facing[i] = z.abs() < 1e-6 ? 0 : z.sign.toInt();
    }
    // What hides a line in a closed mesh always faces the viewer.
    final closed = mesh.isClosed;
    final use = [
      for (var i = 0; i < n; i++)
        if (closed ? facing[i] > 0 : facing[i] != 0) i,
    ];
    grid = _Grid(_pxyz, mesh.triangles, use);
    _sides = Float64List(n * 9);
    _planes = Float64List(n * 5);
    final tris = mesh.triangles;
    for (final i in use) {
      final i3 = i * 3;
      final a0 = tris[i3] * 3;
      final a1 = tris[i3 + 1] * 3;
      final a2 = tris[i3 + 2] * 3;
      final px = _pxyz[a0], py = _pxyz[a0 + 1], pz = _pxyz[a0 + 2];
      final qx = _pxyz[a1], qy = _pxyz[a1 + 1], qz = _pxyz[a1 + 2];
      final rx = _pxyz[a2], ry = _pxyz[a2 + 1], rz = _pxyz[a2 + 2];
      final fSign = facing[i];
      final base = i * 9;
      void putSide(int offset, double sx, double sy, double ex, double ey) {
        final dx = ex - sx, dy = ey - sy;
        final l = math.sqrt(dx * dx + dy * dy) * fSign;
        if (l == 0) return;
        final inv = 1.0 / l;
        _sides[offset] = -dy * inv;
        _sides[offset + 1] = dx * inv;
        _sides[offset + 2] = (dy * sx - dx * sy) * inv;
      }

      putSide(base, px, py, qx, qy);
      putSide(base + 3, qx, qy, rx, ry);
      putSide(base + 6, rx, ry, px, py);

      final pqx = qx - px, pqy = qy - py, pqz = qz - pz;
      final prx = rx - px, pry = ry - py, prz = rz - pz;
      final nx = pqy * prz - pqz * pry;
      final ny = pqz * prx - pqx * prz;
      final nz = pqx * pry - pqy * prx;
      final po = i * 5;
      _planes[po] = px;
      _planes[po + 1] = py;
      _planes[po + 2] = pz;
      if (nz == 0) {
        _planes[po + 3] = double.nan;
      } else {
        final invNz = -1.0 / nz;
        _planes[po + 3] = nx * invNz;
        _planes[po + 4] = ny * invNz;
      }
    }
  }

  /// Where outlines end or turn back, across the sheet. A round edge goes
  /// out of sight there.
  final _turns = <CadVec3>[];

  final _straight = _Straights();
  final _round = <_RoundLine>[];

  /// [_round] by where their centres are.
  final _roundAt = <(int, int), List<_RoundLine>>{};

  Map<ViewLine, List<CadEntity>> run() {
    // Where the points and triangles of each piece start in all of them.
    var firstPoint = 0, firstTriangle = 0;
    for (final p in pieces) {
      p.edges.forEach(_edge);
      if (p.rounds case final r?) {
        for (final o in r.outlines(view.z)) {
          _outline(o, 1.5 * r.tolerance, p._cuts);
        }
      } else {
        _turning(p.mesh, firstPoint, firstTriangle);
      }
      for (final t in p.threads) {
        _thread(t, p._cuts);
      }
      firstPoint += p.mesh.points.length;
      firstTriangle += p.mesh.triangleCount;
    }
    return _collect();
  }

  /// Draws where a round side of [m] turns away from the viewer, or runs into
  /// a flat one that does.
  void _turning(TriMesh m, int firstPoint, int firstTriangle) {
    for (final MapEntry(:key, :value) in m.edgeTriangles.entries) {
      if (value.length != 2) continue;
      if (facing[firstTriangle + value[0]] ==
          facing[firstTriangle + value[1]]) {
        continue;
      }
      if (m.sharpEdges.contains(key)) continue;
      _steps(
        points[firstPoint + key.$1],
        points[firstPoint + key.$2],
        ViewLine.visible,
        free: true,
      );
    }
  }

  /// The mesh can reach past the outline [o], or not as far, so what is in
  /// front is looked for [off] outside it.
  void _outline(FaceOutline o, double off, List<Frame3> cuts) {
    var left = [o.points];
    for (final c in cuts) {
      left = [for (final l in left) ..._uncut(l, c)];
    }
    for (final points in left) {
      final beside = [
        for (final p in points) view.local(p + o.face.normal(p) * off),
      ];
      final curve = o.curve;
      _turns
        ..add(view.local(points.first))
        ..add(view.local(points.last));
      if (curve is EllipseCurve && curve.isCircle) {
        final z = curve.x.cross(curve.y);
        // Edge on, it turns back where it is widest.
        final wide = z.cross(view.z);
        if (z.dot(view.z).abs() <= 1e-6) {
          for (final w in [wide, wide * -1]) {
            _turns.add(view.local(curve.center + w * curve.a));
          }
        }
        _edge(
          RoundEdge(
            points: points,
            tangent: false,
            frame: Frame3(curve.center, curve.x, curve.y, z),
            radius: curve.a,
            sweep: o.to - o.from,
          ),
          beside,
        );
      } else {
        _edge(
          curve is LineCurve
              ? StraightEdge(points: points, tangent: false)
              : FreeEdge(points: points, tangent: false),
          beside,
        );
      }
    }
  }

  /// Draws [t] the way ISO 6410 does, seen along its axis or from the side.
  /// Seen at a slant it has no lines.
  void _thread(PartThread t, List<Frame3> cuts) {
    final along = t.seat.frame.z.dot(view.z).abs();
    for (final (from, to) in t.spans) {
      if (along > 1 - 1e-9) {
        _threadRound(t, from, to, cuts);
      } else if (along < 1e-9) {
        _threadSide(t, from, to, cuts);
      }
    }
  }

  /// Three quarters of a circle, at both ends of the thread.
  void _threadRound(PartThread t, double from, double to, List<Frame3> cuts) {
    final f = t.seat.frame, r = t.depthRadius;
    for (final c in cuts) {
      final way = c.z.dot(f.z);
      if (way.abs() < 1 - 1e-9) continue;
      final at = (c.origin - f.origin).dot(f.z);
      way > 0 ? to = math.min(to, at) : from = math.max(from, at);
    }
    if (to - from <= near) return;
    // At the end that faces the viewer it is seen where the open hole is, or
    // the space round the bar, unless the face goes on without a thread. The
    // other end is behind the material.
    final clear = t.seat.radius * (t.seat.inside ? 0.95 : 1.001) / r;
    final up = f.z.dot(view.z) > 0;
    for (final (h, open) in [(from, !up), (to, up && !t.endsAt(to))]) {
      final o = f.origin + f.z * h;
      final frame = Frame3(o, view.y, view.x * -1, view.z);
      const n = 36, sweep = 1.5 * math.pi;
      var left = [
        [
          for (var i = 0; i <= n; i++)
            frame.at(r * math.cos(sweep * i / n), r * math.sin(sweep * i / n)),
        ],
      ];
      for (final c in cuts) {
        if (c.z.dot(f.z).abs() < 1 - 1e-9) {
          left = [for (final l in left) ..._uncut(l, c)];
        }
      }
      for (final points in left) {
        _edge(
          RoundEdge(
            points: points,
            tangent: false,
            frame: frame,
            radius: r,
            sweep: sweep,
          ),
          [for (final p in points) view.local(open ? o + (p - o) * clear : p)],
          ViewLine.thread,
        );
      }
    }
  }

  /// A line at either side, and one across where a short thread ends.
  void _threadSide(PartThread t, double from, double to, List<Frame3> cuts) {
    final f = t.seat.frame, inside = t.seat.inside;
    final side = view.z.cross(f.z);
    final wide = inside ? t.depthRadius : t.seat.radius;
    // How far in front of the axis the part is cut through.
    var depth = double.infinity;
    for (final c in cuts) {
      if (c.z.dot(view.z) < 1 - 1e-9) continue;
      depth = math.min(depth, (c.origin - f.origin).dot(view.z));
    }
    if (depth <= -wide) return;
    final through = depth < wide;
    final middle = f.origin + view.z * (through ? depth : 0);
    // On a bar they are seen from in front of it.
    final clear =
        view.z *
        (through
            ? 1e-5 * size
            : inside
            ? 0
            : t.seat.radius * 1.001);
    double half(double r) =>
        !through ? r : math.sqrt(math.max(0, r * r - depth * depth));
    void line(CadVec3 a, CadVec3 b, ViewLine kind) {
      var left = [
        [a, b],
      ];
      for (final c in cuts) {
        left = [for (final l in left) ..._uncut(l, c)];
      }
      for (final l in left) {
        final p = view.local(l.first), q = view.local(l.last);
        _steps(
          p,
          q,
          kind,
          free: false,
          beside: (view.local(l.first + clear), view.local(l.last + clear)),
        );
      }
    }

    final low = middle + f.z * from, high = middle + f.z * to;
    if (half(t.depthRadius) case final r when r > near) {
      for (final out in [side * r, side * -r]) {
        line(low + out, high + out, ViewLine.thread);
      }
    }
    if (t.endsAt(to)) {
      final out = side * half(wide);
      line(high - out, high + out, ViewLine.visible);
    }
  }

  /// The stretches of a line along [points] behind the plane [s].
  List<List<CadVec3>> _uncut(List<CadVec3> points, Frame3 s) {
    final out = <List<CadVec3>>[];
    List<CadVec3>? on;
    for (final (i, p) in points.indexed) {
      final z = s.local(p).z;
      if (i > 0) {
        final before = points[i - 1], y = s.local(before).z;
        if ((z > near) != (y > near)) {
          final cross = before + (p - before) * (y / (y - z));
          if (on == null) {
            out.add(on = [cross]);
          } else {
            on.add(cross);
            on = null;
          }
        }
      }
      if (z > near) continue;
      if (on == null) out.add(on = []);
      on.add(p);
    }
    return out;
  }

  /// Draws [e]. What is in front of it is looked for along [beside] instead,
  /// when that is given, step by step.
  void _edge(PartEdge e, [List<CadVec3>? beside, ViewLine? as]) {
    final kind = as ?? (e.tangent ? ViewLine.tangent : ViewLine.visible);
    final steps = [for (final p in e.points) view.local(p)];
    final seen = beside ?? steps;
    if (e is RoundEdge) {
      final axis = CadVec3(
        e.frame.z.dot(view.x),
        e.frame.z.dot(view.y),
        e.frame.z.dot(view.z),
      );
      // Seen edge on, a circle is a straight line.
      if (axis.z.abs() > 1e-6) {
        final line = _roundLine(e, axis);
        for (var i = 1; i < steps.length; i++) {
          final from = e.angleOf(e.points[i - 1]);
          var turn = e.angleOf(e.points[i]) - from;
          if (turn < 0) turn += 2 * math.pi;
          for (final (t0, t1, hidden) in _visibility(seen[i - 1], seen[i])) {
            // Along the chord rather than the arc; the difference matters
            // only between the ends.
            double angle(double t) {
              final h = turn / 2;
              return from + h + math.atan((2 * t - 1) * math.tan(h));
            }

            line.add(hidden ? ViewLine.hidden : kind, angle(t0), angle(t1));
          }
        }
        return;
      }
    }
    for (var i = 1; i < steps.length; i++) {
      _steps(
        steps[i - 1],
        steps[i],
        kind,
        free: e is FreeEdge,
        beside: (seen[i - 1], seen[i]),
      );
    }
  }

  void _steps(
    CadVec3 a,
    CadVec3 b,
    ViewLine kind, {
    required bool free,
    (CadVec3, CadVec3)? beside,
  }) {
    if (_flat(b - a) <= near) return;
    final (p, q) = beside ?? (a, b);
    for (final (t0, t1, hidden) in _visibility(p, q)) {
      _straight.add(
        hidden ? ViewLine.hidden : kind,
        a + (b - a) * t0,
        a + (b - a) * t1,
        near: near,
        free: free,
      );
    }
  }

  static double _flat(CadVec3 v) => math.sqrt(v.x * v.x + v.y * v.y);

  /// The stretches of [a] to [b] that are hidden and those that aren't, as
  /// fractions.
  List<(double, double, bool)> _visibility(CadVec3 a, CadVec3 b) {
    final ax = a.x, ay = a.y, az = a.z;
    final dx = b.x - ax, dy = b.y - ay, dz = b.z - az;
    final len2 = dx * dx + dy * dy;
    final length = math.sqrt(len2);
    if (length <= near) return const [];
    final invLen2 = 1.0 / len2;
    final hair = near / length;
    final near10 = near * 10;
    final hidden = <(double, double)>[];
    final sides = _sides, planes = _planes, pxyz = _pxyz, tris = mesh.triangles;
    // Whether triangle [i] hides all of it; what it hides goes in [hidden].
    bool hides(int i) {
      var from = 0.0, to = 1.0;
      final base = i * 9;
      for (var k = base; k < base + 9; k += 3) {
        // How far inside this side the ends are.
        final sx = sides[k], sy = sides[k + 1], w = sides[k + 2] + near;
        final u = sx * ax + sy * ay + w;
        final v = sx * b.x + sy * b.y + w;
        if (u < 0) {
          if (v < 0) return false;
          final t = u / (u - v);
          if (t > from) from = t;
        } else if (v < 0) {
          final t = u / (u - v);
          if (t < to) to = t;
        }
      }
      if (from >= to) return false;
      final po = i * 5;
      final mx = planes[po + 3];
      if (mx.isNaN) return false;
      final i3 = i * 3;
      final a0 = tris[i3] * 3, a1 = tris[i3 + 1] * 3, a2 = tris[i3 + 2] * 3;
      // The sides are let out by a hair, which at a sharp corner reaches far
      // past it. Nothing beyond the corners is hidden.
      final s0 = ((pxyz[a0] - ax) * dx + (pxyz[a0 + 1] - ay) * dy) * invLen2;
      final s1 = ((pxyz[a1] - ax) * dx + (pxyz[a1 + 1] - ay) * dy) * invLen2;
      final s2 = ((pxyz[a2] - ax) * dx + (pxyz[a2 + 1] - ay) * dy) * invLen2;
      final loS = (s0 < s1 ? (s0 < s2 ? s0 : s2) : (s1 < s2 ? s1 : s2)) - hair;
      final hiS = (s0 > s1 ? (s0 > s2 ? s0 : s2) : (s1 > s2 ? s1 : s2)) + hair;
      if (loS > from) from = loS;
      if (hiS < to) to = hiS;
      if (from >= to) return false;
      // How far the triangle's plane is in front.
      final px = planes[po], py = planes[po + 1], pz = planes[po + 2];
      final my = planes[po + 4];
      final fx = ax + dx * from - px;
      final fy = ay + dy * from - py;
      final fz = az + dz * from - pz;
      final f = mx * fx + my * fy - fz - near10;
      final gx = ax + dx * to - px;
      final gy = ay + dy * to - py;
      final gz = az + dz * to - pz;
      final g = mx * gx + my * gy - gz - near10;
      if (f <= 0 && g <= 0) return false;
      final cross = f == g ? from : from + (to - from) * f / (f - g);
      if (f <= 0) from = cross;
      if (g <= 0) to = cross;
      if (from <= 0 && to >= 1) return true;
      if (from < to) hidden.add((from, to));
      return false;
    }

    if (grid.anyAbove(a, b, math.min(a.z, b.z) + near, hides)) {
      return const [(0, 1, true)];
    }
    hidden.sort((x, y) => x.$1.compareTo(y.$1));
    final gap = 4 * near / length;
    final out = <(double, double, bool)>[];
    var at = 0.0;
    for (final (from, to) in hidden) {
      if (to <= at) continue;
      if (from > at + gap) out.add((at, from, false));
      final start = from > at + gap ? from : at;
      if (out.isNotEmpty && out.last.$3) {
        out.last = (out.last.$1, to, true);
      } else {
        out.add((start, to, true));
      }
      at = to;
    }
    if (at < 1 - gap) {
      out.add((at, 1, false));
    } else if (out.isNotEmpty) {
      out.last = (out.last.$1, 1, out.last.$3);
    }
    return out;
  }

  _RoundLine _roundLine(RoundEdge e, CadVec3 axis) {
    final up = axis.z > 0 ? axis : axis * -1;
    final center = view.local(e.frame.origin);
    // The longest radius lies square to the axis, across the view.
    final flat = axis.z.abs() > 1 - 1e-12;
    final major = flat
        ? const CadVec3(1, 0, 0)
        : CadVec3(-up.y, up.x).normalized();
    final frame = Frame3(center, major, up.cross(major), up);
    final i = (center.x / near / 100).floor();
    final j = (center.y / near / 100).floor();
    for (final column in [i, i - 1, i + 1]) {
      for (final row in [j, j - 1, j + 1]) {
        for (final r in _roundAt[(column, row)] ?? const <_RoundLine>[]) {
          final f = r.frame;
          if (CadVec3(f.origin.x - center.x, f.origin.y - center.y).length <=
                  10 * near &&
              (r.radius - e.radius).abs() <= 10 * near &&
              (f.z - up).length < 1e-6) {
            return r..turn(e, view);
          }
        }
      }
    }
    final line = _RoundLine(frame, e.radius, flat: flat)..turn(e, view);
    _round.add(line);
    (_roundAt[(i, j)] ??= []).add(line);
    return line;
  }

  Map<ViewLine, List<CadEntity>> _collect() {
    final out = {for (final k in ViewLine.values) k: <CadEntity>[]};
    final tolerance = pieces.fold(
      0.0,
      (most, p) => math.max(most, p.rounds?.tolerance ?? 0),
    );
    for (final r in _round) {
      r.collect(out, near, _turns, tolerance);
    }
    _straight.collect(out, near);
    out.removeWhere((_, list) => list.isEmpty);
    return out;
  }
}

/// Everything drawn along one circle or ellipse.
class _RoundLine {
  _RoundLine(this.frame, this.radius, {required this.flat});

  final Frame3 frame;
  final double radius;

  /// Seen square on, so that it is a circle.
  final bool flat;
  final spans = {for (final k in ViewLine.values) k: <(double, double)>[]};

  double _from = 0;
  double _way = 1;

  /// The most one straight step of the mesh turns.
  double _step = 0;

  /// Gets ready for angles counted from the start of [e].
  void turn(RoundEdge e, Frame3 view) {
    CadVec3 seen(CadVec3 v) =>
        CadVec3(v.dot(view.x), v.dot(view.y), v.dot(view.z));
    final x = seen(e.frame.x);
    _from = math.atan2(x.dot(frame.y), x.dot(frame.x));
    _way = seen(e.frame.z).dot(frame.z) > 0 ? 1 : -1;
    _step = math.max(_step, e.sweep / (e.points.length - 1));
  }

  void add(ViewLine kind, double a, double b) {
    final from = _from + _way * (_way > 0 ? a : b);
    final start = from % (2 * math.pi), end = start + (b - a);
    spans[kind]!.add((start, math.min(end, 2 * math.pi)));
    if (end > 2 * math.pi) spans[kind]!.add((0, end - 2 * math.pi));
  }

  void collect(
    Map<ViewLine, List<CadEntity>> out,
    double near,
    List<CadVec3> turns,
    double tolerance,
  ) {
    final gap = math.max(1e-6, 10 * near / radius);
    var taken = <(double, double)>[];
    var all = <(ViewLine, double, double)>[];
    for (final k in ViewLine.values) {
      final own = _less(_union(spans[k]!, gap), taken, gap);
      taken = _union([...taken, ...own], gap);
      // The start of the circle isn't an end.
      if (own.length > 1 &&
          own.first.$1 < gap &&
          own.last.$2 > 2 * math.pi - gap) {
        final last = own.removeLast();
        own.first = (last.$1, own.first.$2 + 2 * math.pi);
      }
      all.addAll([for (final (a, b) in own) (k, a, b)]);
    }
    all = _settled(_steadied(all, gap), turns, tolerance, gap);
    for (final (k, a, b) in all) {
      out[k]!.add(_entity(a, b, gap));
    }
  }

  /// [all] without the flicker of an edge that lies on the round side of
  /// another part, a pin in its hole say, whose mesh is now before it and now
  /// behind. It is seen.
  List<(ViewLine, double, double)> _steadied(
    List<(ViewLine, double, double)> all,
    double gap,
  ) {
    if (all.length < 5) return all;
    final sorted = [...all]..sort((x, y) => x.$2.compareTo(y.$2));
    final out = <(ViewLine, double, double)>[];
    for (var i = 0; i < sorted.length;) {
      var end = i;
      while (end < sorted.length &&
          sorted[end].$3 - sorted[end].$2 < 1.01 * _step + gap &&
          (end == i ||
              sorted[end].$1 != sorted[end - 1].$1 &&
                  sorted[end].$2 - sorted[end - 1].$3 < 2 * gap)) {
        end++;
      }
      if (end - i < 5) {
        out.add(sorted[i++]);
        continue;
      }
      final seen = sorted
          .sublist(i, end)
          .map((s) => s.$1)
          .reduce((a, b) => a.index < b.index ? a : b);
      out.add((seen, sorted[i].$2, sorted[end - 1].$3));
      i = end;
    }
    // Onto what was seen of it before.
    return [
      for (final k in ViewLine.values)
        for (final (a, b) in _union([
          for (final s in out)
            if (s.$1 == k) (s.$2, s.$3),
        ], gap))
          (k, a, b),
    ];
  }

  /// [all] with the places where one kind takes over from another moved to
  /// the nearest of [turns] when that is close, because the mesh only shows
  /// roughly where they are.
  List<(ViewLine, double, double)> _settled(
    List<(ViewLine, double, double)> all,
    List<CadVec3> turns,
    double tolerance,
    double gap,
  ) {
    if (all.length < 2) return all;
    final stops = <double>[];
    for (final t in turns) {
      final d = CadVec3(t.x - frame.origin.x, t.y - frame.origin.y);
      final x = d.dot(frame.x) / radius;
      final y = d.dot(CadVec3(-frame.x.y, frame.x.x)) / radius / frame.z.z;
      if ((x * x + y * y - 1).abs() < 1e-5) stops.add(math.atan2(y, x));
    }
    if (stops.isEmpty) return all;
    double turned(double v) => math.atan2(math.sin(v), math.cos(v));
    // A step of the mesh, or as far as a curve takes to leave its tangent.
    final far = math.max(0.12, 2 * math.sqrt(2 * tolerance / radius));
    double settle(double v) {
      final by = stops
          .map((s) => turned(s - v))
          .reduce((a, b) => a.abs() < b.abs() ? a : b);
      return by.abs() < far ? v + by : v;
    }

    final sorted = [...all]..sort((x, y) => x.$2.compareTo(y.$2));
    final n = sorted.length;
    bool meet(int i) =>
        turned(sorted[i % n].$3 - sorted[(i + 1) % n].$2).abs() < 2 * gap;
    final moved = <(ViewLine, double, double)>[
      for (final (i, (k, a, b)) in sorted.indexed)
        (k, meet(i + n - 1) ? settle(a) : a, meet(i) ? settle(b) : b),
    ]..removeWhere((s) => s.$3 - s.$2 < gap);
    return moved..sort((x, y) => x.$1.index.compareTo(y.$1.index));
  }

  CadEntity _entity(double a, double b, double gap) {
    final full = b - a > 2 * math.pi - gap;
    final c = CadVec3(frame.origin.x, frame.origin.y);
    if (!flat) {
      return CadEllipse(
        _none,
        center: c,
        majorAxis: CadVec3(frame.x.x, frame.x.y) * radius,
        ratio: frame.z.z,
        startParam: full ? 0 : a,
        endParam: full ? 2 * math.pi : b,
      );
    }
    return full
        ? CadCircle(_none, center: c, radius: radius)
        : CadArc(
            _none,
            center: c,
            radius: radius,
            startAngle: a,
            endAngle: b % (2 * math.pi),
          );
  }
}

/// [spans] sorted, with those that touch joined.
List<(double, double)> _union(List<(double, double)> spans, double gap) {
  final out = <(double, double)>[];
  for (final (a, b) in [...spans]..sort((x, y) => x.$1.compareTo(y.$1))) {
    if (out.isNotEmpty && a <= out.last.$2 + gap) {
      out.last = (out.last.$1, math.max(out.last.$2, b));
    } else {
      out.add((a, b));
    }
  }
  return out;
}

/// What of [spans] isn't in [taken]. Both are sorted and don't overlap.
List<(double, double)> _less(
  List<(double, double)> spans,
  List<(double, double)> taken,
  double gap,
) {
  final out = <(double, double)>[];
  for (final (a, b) in spans) {
    var at = a;
    for (final (c, d) in taken) {
      if (d <= at) continue;
      if (c >= b) break;
      if (c > at + gap) out.add((at, c));
      at = math.max(at, d);
    }
    if (b > at + gap) out.add((at, b));
  }
  return out;
}

/// Everything drawn along one straight line of the sheet.
class _Straight {
  _Straight(this.origin, this.way);

  final CadVec3 origin, way;
  final spans = {for (final k in ViewLine.values) k: <(double, double)>[]};

  /// Whether all of it is steps of curves.
  bool free = true;
}

class _Straights {
  final _lines = <_Straight>[];
  final _near = <(int, int), List<_Straight>>{};

  void add(
    ViewLine kind,
    CadVec3 a,
    CadVec3 b, {
    required double near,
    required bool free,
  }) {
    final px = a.x, py = a.y, qx = b.x, qy = b.y;
    var wx = qx - px, wy = qy - py;
    final wLen = math.sqrt(wx * wx + wy * wy);
    if (wLen > 0) {
      wx /= wLen;
      wy /= wLen;
    }
    if (wx < -1e-9 || (wx < 1e-9 && wy < 0)) {
      wx = -wx;
      wy = -wy;
    }
    // Sorted by direction, and by how far the line passes from the origin.
    final turn = (math.atan2(wy, wx) / 1e-3).round();
    final off = ((wx * py - wy * px) / (near * 1e5)).floor();
    final near10 = 10 * near;
    _Straight? line;
    for (var t = turn - 1; t <= turn + 1; t++) {
      for (var o = off - 1; o <= off + 1; o++) {
        final bucket = _near[(t, o)];
        if (bucket == null) continue;
        for (var i = 0; i < bucket.length; i++) {
          final l = bucket[i];
          final lx = l.way.x, ly = l.way.y;
          final ox = l.origin.x, oy = l.origin.y;
          final d = (lx * (py - oy) - ly * (px - ox)).abs();
          final e = (lx * (qy - oy) - ly * (qx - ox)).abs();
          if (d <= near10 && e <= near10) {
            line = l;
          }
        }
      }
    }
    if (line == null) {
      line = _Straight(CadVec3(px, py), CadVec3(wx, wy));
      _lines.add(line);
      (_near[(turn, off)] ??= []).add(line);
    }
    if (!free) line.free = false;
    final lx = line.way.x, ly = line.way.y;
    final ox = line.origin.x, oy = line.origin.y;
    final s = (px - ox) * lx + (py - oy) * ly;
    final t = (qx - ox) * lx + (qy - oy) * ly;
    line.spans[kind]!.add(s < t ? (s, t) : (t, s));
  }

  void collect(Map<ViewLine, List<CadEntity>> out, double near) {
    final gap = 10 * near;
    final steps = {for (final k in ViewLine.values) k: <(CadVec3, CadVec3)>[]};
    for (final l in _lines) {
      var taken = <(double, double)>[];
      for (final k in ViewLine.values) {
        final own = _less(_union(l.spans[k]!, gap), taken, gap);
        taken = _union([...taken, ...own], gap);
        for (final (s, t) in own) {
          final a = l.origin + l.way * s, b = l.origin + l.way * t;
          if (l.free) {
            steps[k]!.add((a, b));
          } else {
            out[k]!.add(CadLine(_none, start: a, end: b));
          }
        }
      }
    }
    for (final k in ViewLine.values) {
      out[k]!.addAll(_joined(steps[k]!, gap));
    }
  }

  /// Steps of curves, end to end as polylines.
  static Iterable<CadEntity> _joined(
    List<(CadVec3, CadVec3)> steps,
    double near,
  ) sync* {
    final cells = <(int, int), List<(int, CadVec3)>>{};
    (int, int) cell(CadVec3 p) =>
        ((p.x / near / 4).round(), (p.y / near / 4).round());
    for (final (i, (a, b)) in steps.indexed) {
      (cells[cell(a)] ??= []).add((i, b));
      (cells[cell(b)] ??= []).add((i, a));
    }
    final used = List.filled(steps.length, false);
    (int, CadVec3)? next(CadVec3 p, CadVec3 from) {
      final (x, y) = cell(p);
      final found = [
        for (var i = x - 1; i <= x + 1; i++)
          for (var j = y - 1; j <= y + 1; j++)
            for (final (k, q) in cells[(i, j)] ?? const <(int, CadVec3)>[])
              if (!used[k]) (k, q),
      ];
      // Round a gentle bend only, and not where three meet.
      if (found.length != 1) return null;
      final turn = _bend(p - from, found[0].$2 - p);
      return turn < math.pi / 6 ? found[0] : null;
    }

    for (var i = 0; i < steps.length; i++) {
      if (used[i]) continue;
      used[i] = true;
      var chain = [steps[i].$1, steps[i].$2];
      for (var end = 0; end < 2; end++) {
        var on = next(chain.last, chain[chain.length - 2]);
        while (on != null) {
          used[on.$1] = true;
          chain.add(on.$2);
          on = next(chain.last, chain[chain.length - 2]);
        }
        chain = chain.reversed.toList();
      }
      if (chain.length == 2) {
        yield CadLine(_none, start: chain[0], end: chain[1]);
        continue;
      }
      final closed = (chain.first - chain.last).length <= 4 * near;
      if (closed) chain.removeLast();
      yield CadPolyline(
        _none,
        vertices: [for (final p in chain) CadPolylineVertex(p.x, p.y)],
        closed: closed,
      );
    }
  }

  static double _bend(CadVec3 a, CadVec3 b) =>
      math.atan2(a.cross(b).length, a.dot(b));
}

/// Finds the triangles a line may pass behind.
class _Grid {
  _Grid(Float64List pxyz, List<int> triangles, List<int> use)
    : _seen = Int32List(triangles.length ~/ 3),
      _boxes = Float64List(triangles.length ~/ 3 * 5) {
    var minX = double.infinity, minY = double.infinity;
    var maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (var i = 0; i < pxyz.length; i += 3) {
      final x = pxyz[i], y = pxyz[i + 1];
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
    _x = minX;
    _y = minY;
    _n = math.sqrt(use.length).ceil().clamp(1, 256);
    _w = math.max(maxX - minX, 1e-300) / _n;
    _h = math.max(maxY - minY, 1e-300) / _n;
    for (final t in use) {
      final t3 = t * 3;
      final a0 = triangles[t3] * 3;
      final a1 = triangles[t3 + 1] * 3;
      final a2 = triangles[t3 + 2] * 3;
      final px = pxyz[a0], py = pxyz[a0 + 1], pz = pxyz[a0 + 2];
      final qx = pxyz[a1], qy = pxyz[a1 + 1], qz = pxyz[a1 + 2];
      final rx = pxyz[a2], ry = pxyz[a2 + 1], rz = pxyz[a2 + 2];
      final b = t * 5;
      _boxes[b] = px < qx ? (px < rx ? px : rx) : (qx < rx ? qx : rx);
      _boxes[b + 1] = px > qx ? (px > rx ? px : rx) : (qx > rx ? qx : rx);
      _boxes[b + 2] = py < qy ? (py < ry ? py : ry) : (qy < ry ? qy : ry);
      _boxes[b + 3] = py > qy ? (py > ry ? py : ry) : (qy > ry ? qy : ry);
      _boxes[b + 4] = pz > qz ? (pz > rz ? pz : rz) : (qz > rz ? qz : rz);
    }
    // Every cell has the triangles nearest the viewer first.
    use.sort((s, t) => _boxes[t * 5 + 4].compareTo(_boxes[s * 5 + 4]));
    _cells = List.generate(_n * _n, (_) => []);
    for (final t in use) {
      final left = _column(_boxes[t * 5], -1);
      final right = _column(_boxes[t * 5 + 1], 1);
      final top = _row(_boxes[t * 5 + 3], 1);
      for (var j = _row(_boxes[t * 5 + 2], -1); j <= top; j++) {
        for (var i = left; i <= right; i++) {
          _cells[j * _n + i].add(t);
        }
      }
    }
  }

  late final double _x, _y, _w, _h;
  late final int _n;
  late final List<List<int>> _cells;
  final Int32List _seen;

  /// The least and most X, the least and most Y and the most Z of each
  /// triangle.
  final Float64List _boxes;
  int _query = 0;

  // A little to the side of a cell's edge counts as in both.
  int _column(double x, int side) =>
      ((x - _x) / _w + side * 1e-3).floor().clamp(0, _n - 1);
  int _row(double y, int side) =>
      ((y - _y) / _h + side * 1e-3).floor().clamp(0, _n - 1);

  /// Whether [test] says yes to one of the triangles near the line from [a]
  /// to [b] that reach above [z]. No more are looked at then.
  bool anyAbove(CadVec3 a, CadVec3 b, double z, bool Function(int) test) {
    _query++;
    final (lo, hi) = a.y <= b.y ? (a, b) : (b, a);
    final first = _row(lo.y, -1), last = _row(hi.y, 1);
    final slope = hi.y == lo.y ? 0.0 : (hi.x - lo.x) / (hi.y - lo.y);
    // What misses the line's own box by this much isn't near it.
    final dx = _w * 1e-3, dy = _h * 1e-3;
    final left = math.min(a.x, b.x) - dx, right = math.max(a.x, b.x) + dx;
    final bottom = lo.y - dy, top = hi.y + dy;
    for (var j = first; j <= last; j++) {
      // The stretch of the line in this row of cells.
      var x0 = lo.x, x1 = hi.x;
      if (last > first) {
        final y0 = math.max(lo.y, _y + (j - 0.01) * _h);
        final y1 = math.min(hi.y, _y + (j + 1.01) * _h);
        x0 = lo.x + (y0 - lo.y) * slope;
        x1 = lo.x + (y1 - lo.y) * slope;
      }
      final from = _column(math.min(x0, x1), -1);
      final to = _column(math.max(x0, x1), 1);
      for (var i = from; i <= to; i++) {
        for (final t in _cells[j * _n + i]) {
          if (_boxes[t * 5 + 4] <= z) break;
          if (_seen[t] == _query) continue;
          _seen[t] = _query;
          if (_boxes[t * 5] <= right &&
              _boxes[t * 5 + 1] >= left &&
              _boxes[t * 5 + 2] <= top &&
              _boxes[t * 5 + 3] >= bottom &&
              test(t)) {
            return true;
          }
        }
      }
    }
    return false;
  }
}
