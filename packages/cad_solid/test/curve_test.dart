import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// A thin cylinder along X through a thicker one along Z: points on their
/// crossing on the +X side, going once around.
CrossingCurve crossing({bool closed = true, int steps = 24}) {
  final thin = CylinderSurface(
    frameAt(CadVec3.zero, const CadVec3(1, 0, 0), const CadVec3(0, 1, 0)),
    1,
  );
  const thick = CylinderSurface(Frame3.world, 2);
  final n = closed ? steps : steps ~/ 2;
  final points = [
    for (var i = 0; i < n; i++)
      () {
        final t = 2 * math.pi * i / steps;
        final y = math.cos(t), z = math.sin(t);
        return CadVec3(math.sqrt(4 - y * y), y, z);
      }(),
  ];
  if (closed) points.add(points.first);
  return CrossingCurve(thin, thick, points, closed: closed);
}

void main() {
  final frame = frameAt(const CadVec3(1, 2, 3), const CadVec3(1, 1, 2));

  void follows(Curve3 c, double from, double to) {
    for (var i = 0; i <= 20; i++) {
      final t = from + (to - from) * i / 20, p = c.at(t);
      expect((c.at(c.nearest(p)) - p).length, lessThan(1e-9));
      final d = c.derivative(t).normalized();
      final e = c.at(t + 1e-5) - c.at(t - 1e-5);
      expect(d.dot(e.normalized()), closeTo(1, 1e-6));
      final m = c.moved(frame);
      expect((m.at(t) - frame.movePoint(p)).length, lessThan(1e-9));
    }
  }

  test('ellipses', () {
    const c = EllipseCurve(
      CadVec3(1, 1, 1),
      CadVec3(1, 0, 0),
      CadVec3.unitZ,
      5,
      2,
    );
    follows(c, -3, 3);
    // Nearest to points well off the curve, against a dense search.
    for (final p in [
      const CadVec3(1.5, 0, 1.1),
      const CadVec3(-6, 3, 9),
      const CadVec3(4, 1, 1),
      const CadVec3(1, 1, 1),
    ]) {
      var best = double.infinity;
      for (var i = 0; i < 20000; i++) {
        best = math.min(best, (c.at(i * math.pi / 10000) - p).length);
      }
      expect((c.at(c.nearest(p)) - p).length, closeTo(best, 1e-6));
    }
  });

  test('crossings of surfaces are exact between their points', () {
    for (final c in [crossing(), crossing(closed: false)]) {
      follows(c, 0.01, c.length - 0.01);
      for (var i = 0; i <= 50; i++) {
        final p = c.at(c.length * i / 50);
        expect(c.a.distance(p).abs(), lessThan(1e-12));
        expect(c.b.distance(p).abs(), lessThan(1e-12));
      }
    }
    final loop = crossing();
    expect(loop.period, loop.length);
    expect(
      (loop.at(-0.1) - loop.at(loop.length - 0.1)).length,
      closeTo(0, 1e-9),
    );
    expect(crossing(closed: false).period, isNull);
    // Before the first and after the last point.
    final open = crossing(closed: false);
    expect((open.at(-0.1) - open.at(0)).length, closeTo(0.1, 1e-3));
    expect(open.nearest(const CadVec3(1.7, 1, -5)), 0);
  });

  test('nothing lies on two parallel planes', () {
    const a = PlaneSurface(Frame3.world);
    final b = PlaneSurface(frameAt(const CadVec3(0, 0, 1), CadVec3.unitZ));
    expect(ontoBoth(a, b, CadVec3.zero), isNull);
    // Nor on two spheres apart.
    const c = SphereSurface(Frame3.world, 1);
    final d = SphereSurface(frameAt(const CadVec3(5, 0), CadVec3.unitZ), 1);
    expect(ontoBoth(c, d, const CadVec3(0.9, 0.5)), isNull);
  });

  test('a plate with an elliptical end, and one cut by a crossing', () {
    // Flat face bounded by an ellipse, extruded by hand.
    const e = EllipseCurve(
      CadVec3.zero,
      CadVec3(1, 0, 0),
      CadVec3(0, 1, 0),
      3,
      1,
    );
    final a = SolidVertex(e.at(0)), b = SolidVertex(e.at(math.pi));
    final half = SolidEdge(e, 0, math.pi, a, b);
    final face = SolidFace(const PlaneSurface(Frame3.world), [
      [EdgeUse(half), EdgeUse(SolidEdge.line(b, a))],
    ]);
    expect(half.bounds.hi.y, greaterThanOrEqualTo(1));
    expect(half.nearest(const CadVec3(2, -4)), 0);
    expect(half.nearest(const CadVec3(-2, -4)), math.pi);
    expect(face.locate(const CadVec3(0, 0.9999), 1e-9), Containment.inside);
    expect(face.locate(const CadVec3(0, 1), 1e-9), Containment.boundary);
    expect(face.locate(const CadVec3(0, 1.0001), 1e-9), Containment.outside);
    final sheet = Solid([
      SolidLump(SolidShell([face])),
    ]);
    final m = meshSolid(sheet, tolerance: 1e-4);
    expect(m.area, closeTo(1.5 * math.pi, 1e-3));
    expect(m.isClosed, isFalse);
    expect(sheet.problems(), isNotEmpty);
    final file = encodeStep([(name: 'e', solid: sheet)]);
    expect(file, matches(RegExp(r"ELLIPSE\('',#\d+,3\.0,1\.0\)")));

    final c = crossing();
    final p = SolidVertex(c.at(0)), q = SolidVertex(c.at(c.length / 2));
    final cap = Solid([
      SolidLump(
        SolidShell([
          SolidFace(c.b, [
            [
              EdgeUse(SolidEdge(c, 0, c.length / 2, p, q)),
              EdgeUse(SolidEdge(c, c.length / 2, c.length, q, p)),
            ],
          ]),
        ]),
      ),
    ]);
    // Area of the thick cylinder within the thin one.
    var area = 0.0;
    const n = 20000;
    for (var i = 0; i < n; i++) {
      final y = -1 + (i + 0.5) * 2 / n;
      area += 2 * math.sqrt(1 - y * y) * 2 / math.sqrt(4 - y * y) * 2 / n;
    }
    expect(
      meshSolid(cap, tolerance: 1e-5, angle: 0.02).area,
      closeTo(area, 1e-3),
    );
    expect(
      encodeStep([(name: 'c', solid: cap)]),
      contains('B_SPLINE_CURVE_WITH_KNOTS'),
    );
  });

  test('two curves almost touching are kept apart in the mesh', () {
    // A wall far thinner than the steps its arcs are drawn with, which
    // don't start at the same angles inside and out.
    CadPolylineVertex third(int i) {
      final t = 2 * math.pi * i / 3 + 0.05;
      return CadPolylineVertex(
        9.99 * math.cos(t),
        9.99 * math.sin(t),
        bulge: math.tan(math.pi / 6),
      );
    }

    final s = extrude(
      circleLoop(0, 0, 10),
      1,
      holes: [
        [third(0), third(1), third(2)],
      ],
    );
    final m = meshSolid(s);
    expect(m.isClosed, isTrue);
    expect(m.volume, closeTo(math.pi * (100 - 9.99 * 9.99), 0.1));
  });

  test('roots', () {
    List<(double, bool)>? roots(
      double Function(double) f, [
      double zero = 1e-9,
    ]) => functionRoots(
      f,
      -1,
      2,
      zero,
    )?.map((r) => ((r.at * 1e6).round() / 1e6, r.touching)).toList();
    expect(roots((t) => t - 0.3), [(0.3, false)]);
    expect(roots((t) => (t - 0.3) * (t - 0.3)), [(0.3, true)]);
    expect(roots((t) => (t - 0.3) * (t - 0.3) + 1), isEmpty);
    expect(roots((t) => 1e-12), isNull);
    // Both between two samples, on either side of one.
    expect(roots((t) => (t - 0.301) * (t - 0.305)), [
      (0.301, false),
      (0.305, false),
    ]);
    expect(roots((t) => (t - 0.321) * (t - 0.325)), [
      (0.321, false),
      (0.325, false),
    ]);
    // So shallow that they are one touch.
    expect(roots((t) => (t - 0.301) * (t - 0.305), 1e-4), [(0.303, true)]);
    // At the ends and exactly on a sample.
    expect(roots((t) => (t + 1) * (t - 2) * (t - 0.5)), [
      (-1, false),
      (0.5, false),
      (2, false),
    ]);
  });

  test('frames move there and back', () {
    const p = CadVec3(4, -5, 6);
    expect((frame.local(frame.movePoint(p)) - p).length, lessThan(1e-12));
  });

  test('boxes', () {
    final a = Box3()..add(CadVec3.zero, 1);
    final b = Box3()..add(const CadVec3(3, 0), 1);
    expect(a.touches(b), isFalse);
    expect(a.touches(b, 1), isTrue);
    a.addBox(Box3());
    expect(a.hi, const CadVec3(1, 1, 1));
  });

  test('damaged solids are found out', () {
    final s = boxSolid(1, 1, 1);
    final f = s.faces;
    Solid of(List<SolidFace> f) => Solid([SolidLump(SolidShell(f))]);
    String wrong(List<SolidFace> f) => of(f).problems().join();
    expect(wrong(f.skip(1).toList()), contains('join two faces'));
    expect(wrong([f[0].flipped().flipped(), ...f.skip(1)]), isEmpty);
    expect(
      wrong([SolidFace(f[0].surface, f[0].flipped().loops), ...f.skip(1)]),
      contains('wrong way'),
    );
    expect(
      wrong([SolidFace(f[1].surface, f[0].loops), ...f.skip(1)]),
      contains('off its face'),
    );
    expect(
      wrong([
        SolidFace(f[0].surface, [f[0].loops[0].skip(1).toList(), []]),
        ...f.skip(1),
      ]),
      allOf(contains('does not close'), contains('empty')),
    );
    final e = s.edges.first;
    expect(
      wrong([
        SolidFace(f[0].surface, [
          [EdgeUse(SolidEdge(e.curve, e.from, e.to + 1, e.start, e.end))],
        ]),
      ]),
      contains('end at its corners'),
    );
  });
}
