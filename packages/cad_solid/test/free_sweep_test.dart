import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;
const up = CadVec3.unitZ;

BSpline through(List<CadVec3> points, {bool closed = false}) =>
    BSpline.fromEntity(
      CadSpline(
        const CadEntityProps(),
        degree: 3,
        fitPoints: points,
        closed: closed,
      ),
    )!;

/// A bent pipe's middle, all over the place.
final bent = through(const [
  CadVec3(0, 0),
  CadVec3(30, 5, 10),
  CadVec3(40, 40),
  CadVec3(10, 50, 30),
  CadVec3(0, 20, 60),
]);

double lengthOf(BSpline s) => s.sum((p, v) => v.length);

Loop bar(double w, double h) => rectangleLoop(-w / 2, -h / 2, w, h);

TriMesh mesh(Solid s) =>
    meshSolid(s, tolerance: s.bounds.diagonal / 20000, angle: pi / 60);

/// Checks that [s] is sound, and closed as a mesh with the volume [want].
/// What goes along the path of its middle has its area times that length.
void expectSolid(Solid s, double want) {
  expect(s.problems(), isEmpty);
  final m = mesh(s);
  expect(m.isClosed, isTrue);
  expect(m.volume, closeTo(want, 2e-3 * want));
}

Matcher refuses(String words) => throwsA(
  isA<SolidException>().having((e) => e.message, 'message', contains(words)),
);

void main() {
  group('a helix', () {
    test('is where it should be', () {
      const frame = Frame3(
        CadVec3(1, 2, 3),
        CadVec3(0, 1),
        CadVec3(0, 0, 1),
        CadVec3(1, 0),
      );
      for (final left in [false, true]) {
        final h = HelixCurve.of(
          radius: 10,
          topRadius: 6,
          height: 30,
          turns: 2.5,
          leftHand: left,
          frame: frame,
        );
        for (final t in [0.0, 0.1, 4.0, 11.3, 5 * pi]) {
          final k = t / (5 * pi), r = 10 - 4 * k;
          final p = frame.at(
            r * math.cos(t),
            r * math.sin(t) * (left ? -1 : 1),
            30 * k,
          );
          expect((h.at(t) - p).length, lessThan(1e-7));
        }
        final m = turnAbout(const CadVec3(5, 0), up, 1);
        final moved = h.moved(m);
        expect((moved.at(2) - m.movePoint(h.at(2))).length, lessThan(1e-9));
        expect(moved.axis.origin, isNot(h.axis.origin));
      }
    });
  });

  group('along a helix', () {
    HelixCurve coil({double turns = 2, double? top, bool left = false}) =>
        HelixCurve.of(
          radius: 10,
          topRadius: top,
          height: 6 * turns,
          turns: turns,
          leftHand: left,
        );

    test('a spring', () {
      for (final left in [false, true]) {
        final h = coil(left: left);
        final s = sweep(circleLoop(0, 0, 1), helixPath(h));
        expectSolid(s, pi * lengthOf(h.spline));
        // Two sides for each quarter turn, and the ends.
        expect(s.faces, hasLength(18));
        expect(s.locate(h.at(3)), Containment.inside);
        expect(s.locate(CadVec3.zero), Containment.outside);
      }
    });

    test('a narrowing one', () {
      final h = coil(top: 5);
      expectSolid(
        sweep(circleLoop(0, 0, 1), helixPath(h)),
        pi * lengthOf(h.spline),
      );
    });

    test('turns with it', () {
      final h = coil(turns: 1);
      final s = sweep(bar(2, 4), helixPath(h), side: const CadVec3(1, 0));
      expectSolid(s, 8 * lengthOf(h.spline));
      // The inside keeps facing the axis, 9 away from it.
      for (final f in s.faces.where((f) => f.surface is SplineSurface)) {
        final [a, b, ...] = [for (final u in f.uses) u.edge];
        final p = f.fromChart(
          (f.toChart(a.middle) + f.toChart(f.uses.elementAt(2).at(0.5))) * 0.5,
        );
        final away = CadVec3(p.x, p.y);
        expect(b.curve, isA<SplineCurve>());
        if ((away.length - 9).abs() < 1e-6) {
          expect(f.normal(p).dot(away.normalized()), closeTo(-1, 1e-6));
        }
      }
    });

    test('is refused when its turns touch', () {
      final h = coil();
      expectSolid(
        sweep(bar(2, 5.8), helixPath(h), side: const CadVec3(1, 0)),
        11.6 * lengthOf(h.spline),
      );
      expect(
        () => sweep(bar(2, 6.2), helixPath(h), side: const CadVec3(1, 0)),
        refuses('into itself'),
      );
      expect(
        () => sweep(bar(2, 6.2), helixPath(coil(top: 9.5))),
        refuses('into itself'),
      );
    });

    test('cuts a thread', () {
      final rod = cylinderSolid(10, 20);
      final h = HelixCurve.of(
        radius: 10,
        height: 9,
        turns: 1.5,
        frame: const Frame3(
          CadVec3(0, 0, 5),
          CadVec3(1, 0),
          CadVec3(0, 1),
          CadVec3.unitZ,
        ),
      );
      final groove = sweep(bar(2, 2), helixPath(h), side: const CadVec3(1, 0));
      final cut = subtractSolids(rod, groove);
      expect(cut.problems(), isEmpty);
      expect(
        mesh(cut).volume + mesh(intersectSolids(rod, groove)).volume,
        closeTo(2000 * pi, 3),
      );
    });
  });

  group('along a free curve', () {
    test('in space', () {
      final pipe = sweep(
        circleLoop(0, 0, 3),
        splinePath(bent),
        holes: [circleLoop(0, 0, 2)],
      );
      expectSolid(pipe, 5 * pi * lengthOf(bent));
      expect(pipe.locate(bent.at(20).$1), Containment.outside);
      final s = sweep(bar(4, 6), splinePath(bent));
      expectSolid(s, 24 * lengthOf(bent));
      // All of it keeps its distance from the path.
      for (final e in s.edges.where((e) => e.curve is SplineCurve)) {
        final p = e.at(0.3), q = bent.at(bent.nearest(p)).$1;
        expect((p - q).length, closeTo(math.sqrt(13), 1e-5));
      }
    });

    test('that joins lines and arcs', () {
      final path = outlinePath(
        outlinesOf([
          const CadLine(
            CadEntityProps(),
            start: CadVec3.zero,
            end: CadVec3(20, 0),
          ),
          CadSpline(
            const CadEntityProps(),
            degree: 3,
            fitPoints: const [CadVec3(20, 0), CadVec3(35, 10), CadVec3(20, 20)],
            startTangent: const CadVec3(1, 0),
            endTangent: const CadVec3(-1, 0),
          ),
          const CadLine(
            CadEntityProps(),
            start: CadVec3(20, 20),
            end: CadVec3(0, 20),
          ),
          const CadArc(
            CadEntityProps(),
            center: CadVec3(0, 10),
            radius: 10,
            startAngle: pi / 2,
            endAngle: 3 * pi / 2,
          ),
        ]).loops.single,
        closed: true,
      );
      expect(path.map((p) => p.curve), contains(isA<SplineCurve>()));
      final long = [
        for (final p in path)
          switch (p.curve) {
            SplineCurve(:final spline) => lengthOf(spline),
            EllipseCurve(:final a) => a * (p.to - p.from),
            _ => p.to - p.from,
          },
      ].fold(0.0, (a, b) => a + b);
      final s = sweep(circleLoop(0, 0, 2), path);
      expectSolid(s, 4 * pi * long);
      expect(s.faces.where((f) => f.surface is PlaneSurface), isEmpty);
    });

    test('is refused where it can\'t be right', () {
      expect(
        () => sweep(circleLoop(0, 0, 30), splinePath(bent)),
        refuses('too wide'),
      );
      final corner = BSpline(
        1,
        const [0, 0, 1, 2, 2],
        const [CadVec3(0, 0), CadVec3(20, 0), CadVec3(20, 20)],
      );
      expect(
        () => sweep(circleLoop(0, 0, 1), splinePath(corner)),
        refuses('corner'),
      );
      final still = BSpline(
        2,
        const [0, 0, 0, 1, 1, 1],
        const [CadVec3(0, 0), CadVec3(0, 0), CadVec3(20, 5)],
      );
      expect(
        () => sweep(circleLoop(0, 0, 1), splinePath(still)),
        refuses('stands still'),
      );
      expect(
        () => sweep(circleLoop(0, 0, 1), [
          ...linePath(const [CadVec3(0, -9), CadVec3.zero]),
          ...splinePath(bent),
        ]),
        refuses('run on smoothly'),
      );
      const ellipse = EllipseCurve(
        CadVec3.zero,
        CadVec3(1, 0),
        CadVec3(0, 1),
        20,
        10,
      );
      expect(
        () => sweep(circleLoop(0, 0, 1), const [
          (curve: ellipse, from: 0, to: 1),
        ]),
        refuses('A path can only have'),
      );
    });

    test('keeps free outlines as they are', () {
      final oval = outlinesOf([
        const CadEllipse(
          CadEntityProps(),
          center: CadVec3.zero,
          majorAxis: CadVec3(3, 0),
          ratio: 0.5,
        ),
      ]).loops.single;
      expectSolid(sweep(oval, splinePath(bent)), 4.5 * pi * lengthOf(bent));
    });
  });

  group('its sides', () {
    final s = sweep(circleLoop(0, 0, 3), splinePath(bent));
    final sides = [
      for (final f in s.faces)
        if (f.surface case final SplineSurface t) (f, t),
    ];

    test('find the nearest point', () {
      for (final (f, t) in sides) {
        for (final (a, b) in [(0.1, 0.2), (0.5, 0.5), (0.9, 0.3), (0.4, 1.0)]) {
          final u = t.fromU + (t.toU - t.fromU) * a;
          final v = t.fromV + (t.toV - t.fromV) * b;
          final p = t.at(u, v).p, n = t.normal(p);
          for (final off in [0.0, 0.5, -0.5]) {
            final q = p + n * off;
            expect(t.distance(q), closeTo(off, 1e-9));
            final (x, y) = t.foot(q);
            expect(x, closeTo(u, 1e-6));
            expect(y, closeTo(v, 1e-6 * t.toV));
          }
          expect((t.fromChart(t.toChart(p)) - p).length, lessThan(1e-9));
          expect(f.normal(p).dot(n), closeTo(1, 1e-12));
        }
        // Straight on beyond the end.
        final e = t.at(t.toU / 2, t.toV);
        final q = t.at(t.toU / 2, t.toV + 1);
        expect((q.p - e.p - e.v).length, lessThan(1e-9));
        expect(t.distance(q.p).abs(), lessThan(1e-9));
      }
    });

    test('have the slopes they say', () {
      final t = sides.first.$2;
      const h = 1e-4;
      final u = 0.3 * t.toU, v = 0.37 * t.toV;
      final m = t.at(u, v);
      final a = t.at(u + h, v), b = t.at(u - h, v);
      final c = t.at(u, v + h), d = t.at(u, v - h);
      const k = 1 / (2 * h);
      expect(((a.p - b.p) * k - m.u).length, lessThan(1e-5));
      expect(((c.p - d.p) * k - m.v).length, lessThan(1e-5));
      expect(((a.u - b.u) * k - m.uu).length, lessThan(1e-4));
      expect(((c.u - d.u) * k - m.uv).length, lessThan(1e-4));
      expect(((c.v - d.v) * k - m.vv).length, lessThan(1e-4));
      // Lines on it.
      final across = t.across(2)[1], along = t.along(2)[1];
      final half = t.at(t.toU / 2, (t.fromV + t.toV) / 2).p;
      expect((across.at(t.toU / 2).$1 - half).length, lessThan(1e-9));
      expect(
        (along.at((t.fromV + t.toV) / 2).$1 - half).length,
        lessThan(1e-9),
      );
    });

    test('are cut and joined', () {
      final whole = mesh(s).volume;
      final box = boxSolid(
        30,
        30,
        30,
        frame: const Frame3(
          CadVec3(20, 15, -10),
          CadVec3(1, 0),
          CadVec3(0, 1),
          CadVec3.unitZ,
        ),
      );
      final less = subtractSolids(s, box), both = intersectSolids(s, box);
      for (final r in [less, both, uniteSolids(s, box)]) {
        expect(r.problems(), isEmpty);
        expect(mesh(r).isClosed, isTrue);
      }
      expect(
        mesh(less).volume + mesh(both).volume,
        closeTo(whole, 1e-3 * whole),
      );
    });

    test('have outlines', () {
      for (final d in [up, const CadVec3(1, 0), const CadVec3(1, 2, 0.5)]) {
        final all = faceOutlines(s, d);
        expect(all, isNotEmpty);
        for (final o in all) {
          for (final p in o.points) {
            expect(o.face.surface.distance(p).abs(), lessThan(1e-5));
            expect(
              o.face.surface.normal(p).dot(d.normalized()).abs(),
              lessThan(1e-3),
            );
          }
        }
      }
    });

    test('are in STEP files as they are', () {
      final round = encodeStep([(name: 'a', solid: s)]);
      expect(round, contains('RATIONAL_B_SPLINE_SURFACE(((1.0,'));
      final flat = encodeStep([
        (name: 'a', solid: sweep(bar(2, 2), splinePath(bent))),
      ]);
      expect(flat, contains("B_SPLINE_SURFACE_WITH_KNOTS('',1,5,"));
    });
  });

  test('a spring from above has its inner and outer edge', () {
    final s = sweep(
      circleLoop(0, 0, 1),
      helixPath(HelixCurve.of(radius: 10, height: 6, turns: 1)),
    );
    final all = faceOutlines(s, up);
    expect(all, hasLength(8));
    for (final o in all) {
      for (final p in o.points) {
        final away = (CadVec3(p.x, p.y).length - 10).abs();
        expect(away, closeTo(1, 1e-6));
      }
    }
  });

  test('outlines that start and end at one edge, or nowhere', () {
    final s = sweep(
      const [
        CadPolylineVertex(-2, -1.6),
        CadPolylineVertex(2, -1.2, bulge: 0.5),
        CadPolylineVertex(1, 2),
        CadPolylineVertex(-1.4, 1.6, bulge: 0.3),
      ],
      helixPath(
        HelixCurve.of(radius: 10.1635, height: 38.3296, turns: 0.98928),
      ),
    );
    final d = const CadVec3(0.44652, 0.61984, 0.6453).normalized();
    final sides = [
      for (final f in s.faces)
        if (f.surface is SplineSurface) f,
    ];
    final all = faceOutlines(s, d);
    // Wherever a side turns away, a line is close by.
    for (final f in sides) {
      final t = f.surface as SplineSurface;
      double facing(CadVec3 p) => t.normal(p).dot(d);
      final near = [
        for (final o in all)
          if (f.uses.any((u) => o.face.uses.any((v) => v.edge == u.edge)))
            ...o.points,
      ];
      for (var i = 0; i < 20; i++) {
        for (var j = 1; j < 20; j++) {
          CadVec3 at(int i) =>
              t.at(t.toU * i / 20, t.fromV + (t.toV - t.fromV) * j / 20).p;
          final p = at(i), q = at(i + 1);
          if (facing(p) < 0 == facing(q) < 0) continue;
          final m = (p + q) * 0.5;
          expect(
            near.map((o) => (o - m).length).reduce(math.min),
            lessThan(1.5),
          );
        }
      }
    }

    // The steep side of a bump, seen from a little above.
    final bump = SplineSurface(
      3,
      const [0, 0, 0, 0, 1, 2, 3, 4, 4, 4, 4],
      3,
      const [0, 0, 0, 0, 1, 2, 3, 4, 4, 4, 4],
      [
        for (var i = 0; i < 7; i++)
          [
            for (var j = 0; j < 7; j++)
              CadVec3(i + 0.0, j + 0.0, i == 3 && j == 3 ? 6 : 0),
          ],
      ],
    );
    final corners = [
      for (final (x, y) in [(0.0, 0.0), (6.0, 0.0), (6.0, 6.0), (0.0, 6.0)])
        SolidVertex(CadVec3(x, y)),
    ];
    final sheet = SolidFace(bump, [
      [
        for (var i = 0; i < 4; i++)
          EdgeUse(SolidEdge.line(corners[i], corners[(i + 1) % 4])),
      ],
    ]);
    final [ring] = faceOutlines(
      Solid([
        SolidLump(SolidShell([sheet])),
      ]),
      const CadVec3(1, 0, 0.5),
    );
    expect(ring.points.first, same(ring.points.last));
    expect(ring.points.length, greaterThan(20));
  });

  test('it can be moved', () {
    final s = sweep(bar(2, 3), splinePath(bent));
    final m = turnAbout(const CadVec3(1, 2, 3), const CadVec3(1, 1, 1), 2);
    final t = s.moved(m);
    expectSolid(t, 6 * lengthOf(bent));
    for (final (i, f) in s.faces.indexed) {
      final p = f.uses.first.at(0.5);
      expect(t.faces[i].surface.distance(m.movePoint(p)).abs(), lessThan(1e-9));
    }
  });

  group('a feature', () {
    SolidFeature feature({BSpline? rail, Coil? coil}) => SolidFeature(
      kind: SolidKind.sweep,
      sizes: const {},
      outline: [
        for (final (x, y) in [(-1.0, -1.0), (2.0, -1.0), (-1.0, 1.0)])
          CadPolylineVertex(x, y),
      ],
      rail: rail,
      coil: coil,
      position: const CadVec3(3, 4, 5),
      rotation: const CadVec3(0.2, 0.3, 0.4),
    );
    const coil = Coil(radius: 10, height: 8, turns: 1.2, topRadius: 8);

    for (final (name, f) in [
      ('with a coil', feature(coil: coil)),
      ('with a free path', feature(rail: bent)),
    ]) {
      test(name, () {
        expectSolid(f.build(), f.volume);
        final again = SolidFeature.fromJson(jsonDecode(jsonEncode(f.toJson())));
        expect(jsonEncode(again.toJson()), jsonEncode(f.toJson()));
        final marked = f.withProblem('Too wide').withProblem(null);
        expect(jsonEncode(marked.toJson()), jsonEncode(f.toJson()));
        expect(f.scaled(2).volume, closeTo(8 * f.volume, 1e-2 * f.volume));
        final plane = MirrorPlane(
          const CadVec3(1, 0, 2),
          const CadVec3(1, 2, 3),
        );
        final s = f.build(), m = f.mirrored(plane).build();
        expect(m.vertices.length, s.vertices.length);
        for (final v in s.vertices) {
          final p = plane.point(v.point);
          expect(
            m.vertices.map((w) => (w.point - p).length).reduce(math.min),
            lessThan(1e-6),
          );
        }
        final p = s.edges.firstWhere((e) => e.curve is SplineCurve).at(0.4);
        expect(
          m.edges.map((e) => e.distance(plane.point(p))).reduce(math.min),
          lessThan(1e-6),
        );
      });
    }

    test('changes the sizes of its helix, with formulas', () {
      final f = feature(coil: coil);
      expect(f.numbers, containsPair('coilTurns', 1.2));
      for (final (name, value, of) in [
        ('coilRadius', 12.0, (Coil c) => c.radius),
        ('coilTopRadius', 9.0, (Coil c) => c.topRadius),
        ('coilHeight', 11.0, (Coil c) => c.height),
        ('coilTurns', 2.0, (Coil c) => c.turns),
      ]) {
        final next = f.withNumber(name, value);
        expect(of(next.coil!), value);
        expect(next.numbers, {...f.numbers, name: value});
      }
      final linked = f.withFormula('coilHeight', '4 * 5', Parameters.none);
      expect(linked.coil!.height, 20);
      expect(linked.withNumber('coilTurns', 3).formulas, linked.formulas);
      expect(linked.withNumber('coilHeight', 3).formulas, isEmpty);
    });

    test('lies as drawn on a path that starts straight up', () {
      final f = SolidFeature(
        kind: SolidKind.sweep,
        sizes: const {},
        outline: feature().outline,
        rail: BSpline(
          3,
          const [0, 0, 0, 0, 1, 1, 1, 1],
          const [
            CadVec3.zero,
            CadVec3(0, 0, 10),
            CadVec3(0, 0, 20),
            CadVec3(20, 0, 40),
          ],
        ),
      );
      final low = f.build().vertices.where((v) => v.point.z.abs() < 1e-9);
      expect(low.map((v) => v.point.x).reduce(math.max), closeTo(2, 1e-9));
      expect(low.map((v) => v.point.y).reduce(math.max), closeTo(1, 1e-9));
    });

    group('a helix is known again', () {
      void same(BSpline curve, Coil coil, [double near = 1e-6]) {
        final (found, at) = Coil.of(curve)!;
        expect(found.radius, closeTo(coil.radius, near));
        expect(found.topRadius, closeTo(coil.topRadius, near));
        expect(found.height, closeTo(coil.height, near));
        expect(found.turns, closeTo(coil.turns, near));
        expect(found.leftHand, coil.leftHand);
        expect(
          (found.curve(at).spline.start - curve.start).length,
          lessThan(near),
        );
        expect((found.curve(at).spline.end - curve.end).length, lessThan(near));
      }

      const sizes = [
        coil,
        Coil(radius: 5, height: 30, turns: 40),
        Coil(radius: 5, height: 3, turns: 0.1, leftHand: true),
        Coil(radius: 5, topRadius: 20, height: 0, turns: 4),
        Coil(radius: 5, height: -12, turns: 3, leftHand: true),
      ];
      test('where it was made', () {
        for (final c in sizes) {
          same(c.curve(Frame3.world).spline, c);
        }
      });

      test('moved, turned and scaled', () {
        final turn = turnAbout(
          const CadVec3(1000, 2000, 30),
          const CadVec3(1, 2, 3),
          0.8,
        );
        for (final c in sizes) {
          same(c.curve(turn).spline.map((p) => p * 2), c.scaled(2), 1e-5);
        }
        // Lying down it goes up its axis either way.
        same(
          coil.curve(frameAt(CadVec3.zero, const CadVec3(1, 0))).spline,
          coil,
        );
      });

      test('but nothing else is', () {
        expect(Coil.of(bent), isNull);
        final h = coil.curve(Frame3.world).spline;
        expect(Coil.of(h.map((p) => CadVec3(p.x, p.y * 1.1, p.z))), isNull);
        // A straight line has no axis.
        expect(
          Coil.of(
            BSpline(1, const [0, 0, 1, 1], const [CadVec3.zero, CadVec3(5, 0)]),
          ),
          isNull,
        );
        // Far too many turns.
        expect(
          Coil.of(
            BSpline(h.degree, [for (final k in h.knots) k * 1e6], h.poles),
          ),
          isNull,
        );
      });
    });

    test('needs a helix that is one', () {
      for (final c in const [
        Coil(radius: 0, height: 8, turns: 1),
        Coil(radius: 5, topRadius: -1, height: 8, turns: 1),
        Coil(radius: 5, height: 8, turns: 0),
        Coil(radius: 5, height: 8, turns: 1e9),
        Coil(radius: 5, height: double.nan, turns: 1),
      ]) {
        expect(() => feature(coil: c).build(), refuses('helix needs'));
      }
    });
  });
}
