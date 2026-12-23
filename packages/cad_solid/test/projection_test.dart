import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// A plate 100 x 60 x 2 with a hole, a slot and flanges up, down and back
/// over itself.
final bracket = SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  radius: 3,
  holes: [
    circleLoop(30, 30, 8),
    const [
      CadPolylineVertex(80, 45),
      CadPolylineVertex(90, 45, bulge: 1),
      CadPolylineVertex(90, 51),
      CadPolylineVertex(80, 51, bulge: 1),
    ],
  ],
  flanges: [
    SheetFlange(edge: 1, length: 25, holes: [circleLoop(20, 10, 3)]),
    const SheetFlange(
      edge: 3,
      length: 25,
      flanges: [SheetFlange(edge: 2, length: 12)],
    ),
    const SheetFlange(edge: 2, length: 10, down: true, angle: math.pi / 3),
    const SheetFlange(edge: 0, length: 10, angle: math.pi, radius: 1.2),
  ],
);

Frame3 at(double x, double y, double z) =>
    Frame3(CadVec3(x, y, z), Frame3.world.x, Frame3.world.y, Frame3.world.z);

PartView viewOf(TriMesh m, ViewDirection d, {Frame3? section}) =>
    projectPart(m, d.frame, section: section);

/// Length of all of [list] but the curves that aren't circles.
double lengthOf(Iterable<CadEntity>? list) => (list ?? const []).fold(
  0,
  (sum, e) =>
      sum +
      switch (e) {
        CadLine() => (e.end - e.start).length,
        CadCircle() => 2 * math.pi * e.radius,
        CadArc() => e.radius * ((e.endAngle - e.startAngle) % (2 * math.pi)),
        _ => throw StateError('$e'),
      },
);

/// A point of [e] a [part] of the way along.
CadVec3 along(CadEntity e, double part) {
  double mix(double a, double b) => a + (b - a) * part;
  switch (e) {
    case CadLine():
      return e.start + (e.end - e.start) * part;
    case CadCircle():
      final t = mix(0, 2 * math.pi);
      return e.center + CadVec3(math.cos(t), math.sin(t)) * e.radius;
    case CadArc():
      final sweep = (e.endAngle - e.startAngle) % (2 * math.pi);
      final t = e.startAngle + sweep * part;
      return e.center + CadVec3(math.cos(t), math.sin(t)) * e.radius;
    case CadEllipse():
      final t = mix(e.startParam, e.endParam), m = e.majorAxis;
      return e.center +
          m * math.cos(t) +
          CadVec3(-m.y, m.x) * (e.ratio * math.sin(t));
    default:
      throw StateError('$e');
  }
}

/// Checks each line of [v] against [mesh] by itself: a line that shows is
/// one that has a point of an edge there with nothing in front, and the
/// other way round for one that is hidden.
void checkVisibility(TriMesh mesh, ViewDirection d, PartView v) {
  final f = d.frame;
  final tris = [
    for (var i = 0; i < mesh.triangleCount; i++)
      switch (mesh.triangle(i)) {
        (final a, final b, final c) => (f.local(a), f.local(b), f.local(c)),
      },
  ];
  final edges = [
    for (final e in partEdges(mesh))
      for (var i = 1; i < e.points.length; i++)
        (f.local(e.points[i - 1]), f.local(e.points[i])),
  ];
  // The highest edge at a point of the sheet, near enough.
  double? edgeAt(CadVec3 p) {
    double? z;
    for (final (a, b) in edges) {
      final dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
      final t = l < 1e-12
          ? 0.5
          : (((p.x - a.x) * dx + (p.y - a.y) * dy) / l).clamp(0.0, 1.0);
      final q = a + (b - a) * t;
      if ((CadVec3(q.x, q.y) - p).length > 0.02) continue;
      z = math.max(z ?? q.z, math.max(q.z, l < 1e-12 ? b.z : q.z));
    }
    return z;
  }

  double topAt(CadVec3 p) {
    var z = double.negativeInfinity;
    for (final (a, b, c) in tris) {
      final n = (b - a).cross(c - a);
      if (n.z.abs() < 1e-9 * n.length) continue;
      double side(CadVec3 s, CadVec3 e) =>
          ((e.x - s.x) * (p.y - s.y) - (e.y - s.y) * (p.x - s.x)) * n.z.sign;
      if (side(a, b) < 0 || side(b, c) < 0 || side(c, a) < 0) continue;
      z = math.max(z, a.z - (n.x * (p.x - a.x) + n.y * (p.y - a.y)) / n.z);
    }
    return z;
  }

  for (final MapEntry(key: kind, value: list) in v.lines.entries) {
    for (final e in list) {
      if (e is CadPolyline) continue;
      for (final t in [0.31, 0.67]) {
        final p = along(e, t);
        final z = edgeAt(p);
        // A rounded side that turns away isn't an edge.
        if (z == null) continue;
        // Lines along an outline are a hair to one side of it.
        final top = [
          for (final x in [-1e-3, 1e-3])
            for (final y in [-1e-3, 1e-3]) topAt(p + CadVec3(x, y)) - z,
        ];
        if (kind == ViewLine.hidden) {
          // The mesh is a little off the true curve in depth too.
          final least = e is CadLine ? 1e-4 : -0.1;
          expect(
            top.reduce(math.max),
            greaterThan(least),
            reason: '$d hidden at $p',
          );
        } else {
          expect(
            top.reduce(math.min),
            lessThan(0.1),
            reason: '$d ${kind.name} at $p',
          );
        }
      }
    }
  }
}

void main() {
  test('a plate with a hole from every straight side', () {
    final m = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      holes: [circleLoop(30, 20, 8)],
    ).mesh();
    final top = viewOf(m, ViewDirection.top).lines;
    expect(top.keys, [ViewLine.visible]);
    final circle = top[ViewLine.visible]!.whereType<CadCircle>().single;
    expect(circle.radius, closeTo(8, 1e-9));
    expect((circle.center - const CadVec3(30, 20)).length, lessThan(1e-9));
    expect(top[ViewLine.visible], hasLength(5));
    expect(
      viewOf(
        m,
        ViewDirection.bottom,
      ).lines[ViewLine.visible]!.whereType<CadCircle>().single.center.y,
      closeTo(-20, 1e-9),
    );

    final front = viewOf(m, ViewDirection.front).lines;
    expect(lengthOf(front[ViewLine.visible]), closeTo(204, 1e-6));
    // The sides of the hole, where the round face turns away.
    final sides = front[ViewLine.hidden]!.cast<CadLine>();
    expect(
      sides.map((l) => l.start.x),
      unorderedEquals([closeTo(22, 1e-9), closeTo(38, 1e-9)]),
    );
    expect(sides.every((l) => (l.end.y - l.start.y).abs() > 1.999), isTrue);
    final right = viewOf(m, ViewDirection.right).lines;
    expect(lengthOf(right[ViewLine.visible]), closeTo(124, 1e-6));
    expect(viewOf(m, ViewDirection.left).lines[ViewLine.visible], hasLength(4));
    expect(viewOf(m, ViewDirection.back).lines[ViewLine.visible], hasLength(4));
  });

  test('every view of a bracket shows what is in front', () {
    final m = bracket.mesh(tolerance: 0.01);
    for (final d in ViewDirection.values) {
      checkVisibility(m, d, viewOf(m, d));
    }
  });

  test('edges of a part are whole lines and arcs', () {
    final edges = partEdges(bracket.mesh(tolerance: 0.01));
    final rounds = edges.whereType<RoundEdge>();
    // Two rims to each of the two holes.
    final full = rounds.where((e) => e.full);
    expect([for (final e in full) e.radius.round()], [8, 8, 3, 3]);
    final rim = full.first;
    expect(
      (rim.frame.origin - const CadVec3(30, 30, 2)).length,
      lessThan(1e-9),
    );
    expect(rim.points.first, rim.points.last);
    expect(rounds.every((e) => !e.tangent), isTrue);
    // Four bends of two sides, each with an inner and an outer arc at both
    // ends, and the slot.
    expect(rounds.where((e) => !e.full), hasLength(4 * 4 + 4 + 4));
    final straight = edges.whereType<StraightEdge>();
    expect(edges.whereType<FreeEdge>(), isEmpty);
    // Every bend starts and ends in a line on both sides of the sheet.
    expect(straight.where((e) => e.tangent), hasLength(5 * 4));
    final long = straight.firstWhere(
      (e) => (e.end - e.start).length > 90 && !e.tangent,
    );
    expect(long.points, [long.start, long.end]);
  });

  test('an outline that starts halfway along a side has whole sides', () {
    final m = SheetMetalPart(
      outline: const [
        CadPolylineVertex(50, 0),
        CadPolylineVertex(100, 0),
        CadPolylineVertex(100, 30),
        CadPolylineVertex(100, 60),
        CadPolylineVertex(50, 60),
        CadPolylineVertex(0, 60),
        CadPolylineVertex(0, 30),
        CadPolylineVertex(0, 0),
      ],
      thickness: 2,
    ).mesh();
    expect(
      [for (final e in partEdges(m)) (e as StraightEdge).start - e.end]
          .where((d) => d.length > 99),
      hasLength(4),
    );
  });

  test('an arc that is cut off ends at the cut', () {
    final m = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      holes: [circleLoop(30, 30, 8)],
    ).mesh();
    for (final x in [23.3, 33.0, 36.5]) {
      final rims = partEdges(
        cutMesh(m, frameAt(CadVec3(x, 0), const CadVec3(1, 0))).mesh,
      ).whereType<RoundEdge>();
      expect(rims, hasLength(2));
      for (final r in rims) {
        // On a straight step of the mesh, so not quite on the circle.
        expect(r.sweep, closeTo(2 * math.acos((30 - x) / 8), 0.02));
        expect(r.radius, closeTo(8, 1e-9));
        expect(r.points.first.x, closeTo(x, 1e-9));
        expect(r.points.last.x, closeTo(x, 1e-9));
      }
    }
  });

  test('two pipes meet in a curve of its own', () {
    final cross = meshSolid(
      uniteSolids(
        cylinderSolid(10, 60, frame: at(0, 0, -30)),
        cylinderSolid(6, 30, frame: frameAt(CadVec3.zero, const CadVec3(1, 0))),
      ),
      tolerance: 0.01,
    );
    final free = partEdges(cross).whereType<FreeEdge>().toList();
    expect(free, isNotEmpty);
    for (final p in free.expand((e) => e.points)) {
      expect(CadVec3(p.x, p.y).length, closeTo(10, 1e-6));
      expect(CadVec3(0, p.y, p.z).length, closeTo(6, 1e-6));
    }
    final v = viewOf(cross, ViewDirection.front).lines[ViewLine.visible]!;
    expect(v.whereType<CadPolyline>(), isNotEmpty);
    // Where the corner of the two outlines is, the curve starts.
    expect(
      v.whereType<CadPolyline>().any(
        (e) => e.vertices.any(
          (p) => (p.x - 10).abs() < 1e-3 && (p.y.abs() - 6).abs() < 1e-3,
        ),
      ),
      isTrue,
    );
  });

  test('bends are arcs from the side and tangent lines from above', () {
    final m = bracket.mesh(tolerance: 0.01);
    final front = viewOf(m, ViewDirection.front).lines;
    final radii = {
      for (final a in front[ViewLine.visible]!.whereType<CadArc>())
        (a.radius * 1e6).round() / 1e6,
    };
    expect(radii, {3, 5});
    final top = viewOf(m, ViewDirection.top).lines;
    final tangents = top[ViewLine.tangent]!.cast<CadLine>();
    // The one where the flange at the right starts to bend, and the one
    // under the hook at the left is hidden.
    expect(tangents.where((l) => (l.start.x - 100).abs() < 1e-6), hasLength(1));
    expect(top[ViewLine.visible]!.whereType<CadCircle>(), hasLength(1));
    expect(top[ViewLine.visible]!.whereType<CadArc>(), hasLength(2));
  });

  test('circles seen at an angle are ellipses', () {
    final m = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      holes: [circleLoop(50, 30, 20)],
    ).mesh();
    for (final d in ViewDirection.values.where((d) => d.isometric)) {
      final all = viewOf(m, d).lines;
      final e = all[ViewLine.visible]!.whereType<CadEllipse>().first;
      expect(e.majorAxis.length, closeTo(20, 1e-9));
      expect(e.majorAxis.y, closeTo(0, 1e-9));
      expect(e.ratio, closeTo(1 / math.sqrt(3), 1e-9));
      expect(e.endParam - e.startParam, closeTo(2 * math.pi, 1e-9));
      final c = d.frame.local(const CadVec3(50, 30, 2));
      expect((e.center - CadVec3(c.x, c.y)).length, lessThan(1e-9));
      // The rim below shows through the hole on one side.
      expect(all[ViewLine.visible]!.whereType<CadEllipse>(), hasLength(2));
      expect(all[ViewLine.hidden]!.whereType<CadEllipse>(), hasLength(1));
    }
  });

  test('a line is hidden only as far as something is in front', () {
    // A post on a slab hides the middle of its far edge.
    final s = uniteSolids(
      boxSolid(60, 40, 10),
      boxSolid(20, 10, 20, frame: at(20, 5, 10)),
    );
    final m = meshSolid(s);
    final v = viewOf(m, ViewDirection.front).lines;
    expect(
      v[ViewLine.visible]!.cast<CadLine>().where(
        (l) => l.start.y == 10 && l.end.y == 10,
      ),
      isNotEmpty,
    );
    for (final d in ViewDirection.values) {
      checkVisibility(m, d, viewOf(m, d));
    }
    final iso = viewOf(m, ViewDirection.isoSouthWest).lines;
    expect(iso[ViewLine.hidden], isNotEmpty);
  });

  test('round solids get their outlines', () {
    final can = meshSolid(cylinderSolid(10, 30), tolerance: 0.01);
    final front = viewOf(can, ViewDirection.front).lines;
    expect(front.keys, [ViewLine.visible]);
    expect(lengthOf(front[ViewLine.visible]), closeTo(100, 1e-3));
    final ball = meshSolid(sphereSolid(10), tolerance: 0.001);
    for (final d in [ViewDirection.front, ViewDirection.isoNorthEast]) {
      var length = 0.0;
      for (final e in viewOf(ball, d).lines[ViewLine.visible]!) {
        final p = switch (e) {
          CadPolyline() => [
            for (final v in e.vertices) CadVec3(v.x, v.y),
            if (e.closed) CadVec3(e.vertices[0].x, e.vertices[0].y),
          ],
          CadLine() => [e.start, e.end],
          _ => throw StateError('$e'),
        };
        for (var i = 1; i < p.length; i++) {
          length += (p[i] - p[i - 1]).length;
          expect(p[i].length, closeTo(10, 0.02));
        }
      }
      expect(length, closeTo(20 * math.pi, 1));
    }
  });

  test('the outline of a round side is one closed curve', () {
    final ring = meshSolid(torusSolid(20, 5), tolerance: 0.01);
    final all = viewOf(ring, ViewDirection.top).lines[ViewLine.visible]!;
    final inner = all.whereType<CadPolyline>().singleWhere((e) => e.closed);
    for (final v in inner.vertices) {
      expect(CadVec3(v.x, v.y).length, closeTo(15, 0.02));
    }
  });

  group('with exact outlines', () {
    PartView of(Solid s, ViewDirection d, {Frame3? section}) => projectPart(
      meshSolid(s, tolerance: 0.02),
      d.frame,
      section: section,
      rounds: RoundSides([s], tolerance: 0.02),
    );

    test('a ball is a circle from every side', () {
      for (final d in ViewDirection.values) {
        final v = of(sphereSolid(10), d).lines;
        expect(v.keys, [ViewLine.visible], reason: d.name);
        final c = v[ViewLine.visible]!.single as CadCircle;
        expect(c.radius, 10);
        expect(c.center.length, lessThan(1e-9));
      }
    });

    test('a ring has both its circles, and smooth curves at a slant', () {
      final ring = torusSolid(20, 5);
      final top = of(ring, ViewDirection.top).lines;
      expect(top.keys, [ViewLine.visible]);
      expect(
        top[ViewLine.visible]!.map((e) => (e as CadCircle).radius).toList()
          ..sort(),
        [15, 25],
      );
      final front = of(ring, ViewDirection.front).lines[ViewLine.visible]!;
      expect(front.whereType<CadLine>(), hasLength(2));
      expect(front.whereType<CadArc>(), hasLength(2));
      expect(lengthOf(front), closeTo(80 + 10 * math.pi, 1e-6));
      final slant = of(ring, ViewDirection.isoSouthWest).lines;
      final outer = slant[ViewLine.visible]!.whereType<CadPolyline>().first;
      expect(outer.closed, isTrue);
    });

    test('a can and a cone seen at a slant are lines and ellipses', () {
      for (final s in [
        cylinderSolid(10, 30),
        coneSolid(10, 30, topRadius: 4),
      ]) {
        final v = of(s, ViewDirection.isoSouthWest).lines;
        expect(v[ViewLine.visible]!.whereType<CadLine>(), hasLength(2));
        expect(v[ViewLine.visible]!.whereType<CadEllipse>(), hasLength(2));
        expect(v[ViewLine.visible], hasLength(4));
        expect(v[ViewLine.hidden]!.single, isA<CadEllipse>());
        // The lines end on the ellipses.
        final ends = [
          for (final e in v[ViewLine.visible]!.whereType<CadLine>()) ...[
            e.start,
            e.end,
          ],
        ];
        for (final e in v[ViewLine.visible]!.whereType<CadEllipse>()) {
          final near = ends.where((p) {
            final a = e.majorAxis.normalized(), q = p - e.center;
            final x = q.dot(a), y = a.cross(q).z;
            final r = e.majorAxis.length;
            return ((x * x) / (r * r) +
                        (y * y) / (r * r * e.ratio * e.ratio) -
                        1)
                    .abs() <
                1e-6;
          });
          expect(near, hasLength(2));
        }
      }
    });

    test('a bore is hidden, and what is in front hides a ball', () {
      final block = subtractSolids(
        boxSolid(40, 40, 20),
        cylinderSolid(
          8,
          30,
          frame: frameAt(const CadVec3(20, 20, -5), CadVec3.unitZ),
        ),
      );
      final v = of(block, ViewDirection.front).lines;
      expect(v[ViewLine.visible], hasLength(4));
      expect(v[ViewLine.hidden]!.whereType<CadLine>(), hasLength(2));

      final wall = boxSolid(
        40,
        2,
        12,
        frame: frameAt(const CadVec3(-20, -30, 0), CadVec3.unitZ),
      );
      final ball = sphereSolid(10);
      final both = projectPart(
        TriMesh.joined([
          for (final s in [wall, ball]) meshSolid(s, tolerance: 0.02),
        ]),
        ViewDirection.front.frame,
        rounds: RoundSides([wall, ball], tolerance: 0.02),
      ).lines;
      final seen = both[ViewLine.visible]!.whereType<CadArc>().single;
      expect(math.sin(seen.startAngle), closeTo(0, 1e-3));
      expect(math.sin(seen.endAngle), closeTo(0, 1e-3));
      expect(both[ViewLine.hidden]!.single, isA<CadArc>());
    });

    test('a cut through a ring keeps its outline from behind', () {
      final half = subtractSolids(
        torusSolid(20, 5),
        boxSolid(
          80,
          40,
          20,
          frame: frameAt(const CadVec3(-40, -40, -10), CadVec3.unitZ),
        ),
      );
      final v = of(half, ViewDirection.back).lines;
      expect(v[ViewLine.visible]!.whereType<CadLine>(), hasLength(2));
      for (final kind in [ViewLine.visible, ViewLine.hidden]) {
        final arcs = v[kind]!.whereType<CadArc>().toList();
        expect(arcs, hasLength(2));
        for (final a in arcs) {
          final outside = kind == ViewLine.visible;
          final middle = along(a, 0.5).x.abs();
          expect(middle, closeTo(outside ? 25 : 15, 1e-6));
          expect(lengthOf([a]), closeTo(5 * math.pi, 1e-6));
        }
      }
    });

    test('round solids are as large as they are', () {
      final askew = frameAt(
        const CadVec3(1, 2, 3),
        CadVec3.unitZ,
        const CadVec3(0.9, 0.31, 0),
      );
      for (final (s, wide, high) in [
        (cylinderSolid(26, 40, frame: askew), 52.0, 40.0),
        (torusSolid(22, 4, frame: askew), 52.0, 8.0),
        (sphereSolid(9, frame: askew), 18.0, 18.0),
      ]) {
        final m = meshSolid(s, tolerance: 0.05);
        CadBounds size(ViewDirection d) => viewBounds(
          m,
          partEdges(m),
          d.frame,
          rounds: RoundSides([s], tolerance: 0.05),
        );
        for (final d in [ViewDirection.front, ViewDirection.right]) {
          expect(size(d).width, closeTo(wide, 1e-9));
          expect(size(d).height, closeTo(high, 1e-9));
        }
        expect(size(ViewDirection.top).height, closeTo(wide, 1e-9));
      }
    });

    test('a section keeps the outlines behind it', () {
      // Cut above the middle of a can lying down, and of a ball.
      Frame3 at(ViewDirection d, double depth) {
        final f = d.frame;
        return Frame3(f.z * depth, f.x, f.y, f.z);
      }

      final ball = of(
        sphereSolid(10),
        ViewDirection.front,
        section: at(ViewDirection.front, 6),
      );
      expect(ball.regions, hasLength(1));
      final rings = ball.lines[ViewLine.visible]!.whereType<CadCircle>();
      expect(rings.map((c) => c.radius), contains(10));
      final gone = of(
        sphereSolid(10),
        ViewDirection.front,
        section: at(ViewDirection.front, -6),
      );
      expect(
        gone.lines[ViewLine.visible]!.whereType<CadCircle>().where(
          (c) => c.radius == 10,
        ),
        isEmpty,
      );
      // Across the outline: from a slant, the ring is cut level.
      final lines = of(
        cylinderSolid(10, 30),
        ViewDirection.isoSouthWest,
        section: Frame3(
          const CadVec3(0, 0, 12),
          const CadVec3(1, 0, 0),
          const CadVec3(0, 1, 0),
          CadVec3.unitZ,
        ),
      ).lines[ViewLine.visible]!.whereType<CadLine>();
      expect(lines, hasLength(2));
      for (final e in lines) {
        expect((e.end - e.start).length, closeTo(12 * math.sqrt(2 / 3), 1e-6));
      }
      final upside = of(
        cylinderSolid(10, 30),
        ViewDirection.isoSouthWest,
        section: Frame3(
          const CadVec3(0, 0, 12),
          const CadVec3(1, 0, 0),
          const CadVec3(0, -1, 0),
          CadVec3.unitZ * -1,
        ),
      ).lines[ViewLine.visible]!.whereType<CadLine>();
      expect(upside, hasLength(2));
      for (final e in upside) {
        expect((e.end - e.start).length, closeTo(18 * math.sqrt(2 / 3), 1e-6));
      }
    });
  });

  test('a closed chain can start anywhere along a side', () {
    // Two triangles, whose first edge starts halfway along a side.
    const p = [
      CadVec3(5, 0),
      CadVec3(10, 0),
      CadVec3(10, 10),
      CadVec3(0, 10),
      CadVec3(0, 0),
    ];
    final m = TriMesh(p, const [0, 1, 2, 0, 2, 3, 0, 3, 4], const [0, 0, 0]);
    final sides = partEdges(m).cast<StraightEdge>();
    expect(sides, hasLength(4));
    expect(sides.every((e) => (e.end - e.start).length == 10), isTrue);
    // Open at the back, it hides nothing of itself.
    final v = viewOf(m, ViewDirection.bottom).lines;
    expect(lengthOf(v[ViewLine.visible]), closeTo(40, 1e-9));
  });

  group('section', () {
    test('cuts the bracket and hatches the sheet', () {
      final m = bracket.mesh(tolerance: 0.01);
      final f = ViewDirection.front.frame;
      final v = viewOf(
        m,
        ViewDirection.front,
        section: Frame3(const CadVec3(0, 30), f.x, f.y, f.z),
      );
      // The hole at 30, 30 parts the sheet in two.
      expect(v.regions, hasLength(2));
      final area = v.regions.fold(0.0, (s, r) => s + loopArea(r.outer));
      final whole = cutMesh(m, Frame3(const CadVec3(0, 15), f.x, f.y, f.z));
      expect(
        area,
        closeTo(
          whole.regions.fold(0.0, (s, r) => s + loopArea(r.outer)) - 32,
          0.01,
        ),
      );
      // Bends stay arcs, also where the cut goes through their steps.
      final arcs = v.lines[ViewLine.visible]!.whereType<CadArc>();
      expect([for (final a in arcs) a.radius.round()]..sort(), [
        3,
        3,
        3,
        5,
        5,
        5,
      ]);
      for (final a in arcs) {
        expect(
          (a.endAngle - a.startAngle) % (2 * math.pi),
          closeTo(math.pi / 2, 1e-6),
        );
      }
    });

    test('leaves a closed part, with its volume halved', () {
      final m = bracket.mesh();
      for (final x in [10.0, 30.0, 50.0, 99.0]) {
        Frame3 plane(double s) => frameAt(CadVec3(x, 0), CadVec3(s, 0));
        final a = cutMesh(m, plane(1)), b = cutMesh(m, plane(-1));
        expect(a.mesh.isClosed, isTrue);
        expect(b.mesh.isClosed, isTrue);
        expect(a.mesh.volume + b.mesh.volume, closeTo(m.volume, 1e-6));
      }
    });

    test('through a pipe leaves a ring', () {
      final pipe = meshSolid(
        subtractSolids(
          cylinderSolid(10, 30),
          cylinderSolid(8, 40, frame: at(0, 0, -5)),
        ),
      );
      final cut = cutMesh(pipe, at(0, 0, 12));
      expect(cut.regions.single.holes, hasLength(1));
      final v = viewOf(pipe, ViewDirection.top, section: at(0, 0, 12));
      expect(
        [for (final c in v.lines[ViewLine.visible]!) (c as CadCircle).radius]
          ..sort(),
        [closeTo(8, 1e-6), closeTo(10, 1e-6)],
      );
      // Lengthwise it leaves two walls and nothing of the seams.
      final f = ViewDirection.front.frame;
      final long = viewOf(pipe, ViewDirection.front, section: f);
      expect(long.regions, hasLength(2));
      expect(lengthOf(long.lines[ViewLine.visible]), closeTo(160, 1e-3));
      expect(long.lines.keys, [ViewLine.visible]);
    });

    test('along a side doesn\'t cut it, and past the part leaves it', () {
      final box = meshSolid(boxSolid(10, 10, 10));
      expect(cutMesh(box, at(0, 0, 10)).regions, isEmpty);
      expect(cutMesh(box, at(0, 0, 10)).mesh.volume, closeTo(1000, 1e-9));
      expect(cutMesh(box, at(0, 0, 0)).mesh.triangleCount, 0);
      final none = viewOf(box, ViewDirection.top, section: at(0, 0, -5));
      expect(none.lines, isEmpty);
      // A cut that isn't square to the view is still drawn.
      final f = ViewDirection.front.frame;
      final iso = viewOf(
        box,
        ViewDirection.isoSouthWest,
        section: Frame3(const CadVec3(0, 5), f.x, f.y, f.z),
      );
      expect(
        loopArea(iso.regions.single.outer).abs(),
        closeTo(100 / math.sqrt(3), 1e-6),
      );
    });
  });

  test('a long row of holes is not joined up', () {
    // The triangles between such holes are hardly wider than a line, and
    // their own normals point anywhere.
    final rail = SheetMetalPart(
      outline: rectangleLoop(0, 0, 890, 120),
      thickness: 1.6,
      radius: 4,
      holes: [
        for (var i = 0; i < 15; i++) circleLoop(39 + i * 58.0, 60, 19.05),
      ],
      flanges: [
        const SheetFlange(edge: 0, length: 50),
        SheetFlange(
          edge: 2,
          length: 74,
          holes: [
            for (var i = 0; i < 14; i++) circleLoop(60 + i * 58.0, 55, 3.8),
          ],
        ),
      ],
    ).mesh(tolerance: 0.01);
    final v = viewOf(rail, ViewDirection.isoSouthWest);
    final along = CadVec3(math.cos(math.pi / 6), math.sin(math.pi / 6));
    final lines = [
      for (final e in v.lines[ViewLine.visible]!.whereType<CadLine>())
        if ((e.end - e.start).normalized().dot(along).abs() > 0.99) e,
    ];
    expect(lines, isNotEmpty);
    for (final e in lines) {
      expect((e.end - e.start).length, closeTo(890 * math.sqrt(2 / 3), 0.01));
    }
  });
}
