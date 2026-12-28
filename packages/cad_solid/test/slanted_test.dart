import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;
const lean = CadVec3(0.5, 0.3);

/// A rounded plate with a curve in it.
final plate = outlinesOf([
  const CadPolyline(
    CadEntityProps(),
    vertices: [
      CadPolylineVertex(0, 20),
      CadPolylineVertex(0, 0),
      CadPolylineVertex(30, 0, bulge: 0.8),
      CadPolylineVertex(30, 20),
    ],
  ),
  const CadSpline(
    CadEntityProps(),
    degree: 3,
    fitPoints: [
      CadVec3(30, 20),
      CadVec3(18, 26),
      CadVec3(8, 17),
      CadVec3(0, 20),
    ],
  ),
]).loops.single;
final hole = circleLoop(12, 9, 4);
final area = loopArea(plate).abs() - 16 * pi;

double volume(Solid s) =>
    meshSolid(s, tolerance: s.bounds.diagonal / 20000, angle: pi / 60).volume;

void expectSolid(Solid s, double want) {
  expect(s.problems(), isEmpty);
  final m = meshSolid(s, tolerance: s.bounds.diagonal / 20000, angle: pi / 60);
  expect(m.isClosed, isTrue);
  expect(m.volume, closeTo(want, 1e-3 * want));
}

Matcher refuses(String words) => throwsA(
  isA<SolidException>().having((e) => e.message, 'message', contains(words)),
);

void main() {
  final frame = turnAbout(const CadVec3(1, 2, 3), const CadVec3(1, 1, 0), 0.7);

  test('goes up or down along a slanting line', () {
    for (final h in [10.0, -10.0]) {
      final s = extrude(plate, h, holes: [hole], lean: lean, frame: frame);
      expectSolid(s, area * 10);
      // The outline is where it was drawn, and the far end aside from it.
      for (final (x, y) in [(5.0, 3.0), (29.0, 3.0), (12.0, 14.0)]) {
        for (final z in [0.01, 5.0, 9.99]) {
          final k = z * h.sign;
          final p = frame.at(x + lean.x * k, y + lean.y * k, k);
          expect(s.locate(p), Containment.inside);
        }
        expect(s.locate(frame.at(x, y, -0.01 * h)), Containment.outside);
      }
      final k = h / 2;
      expect(
        s.locate(frame.at(12 + lean.x * k, 9 + lean.y * k, k)),
        Containment.outside,
      );
    }
  });

  test('has flat sides, and round ones along the slant', () {
    final s = extrude(circleLoop(0, 0, 5), 8, lean: lean);
    // Halves would be too wide for one side.
    final sides = [
      for (final f in s.faces)
        if (f.surface case final ExtrudedSurface t) t,
    ];
    expect(sides, hasLength(4));
    final way = const CadVec3(0.5, 0.3, 1).normalized();
    for (final t in sides) {
      expect((t.frame.z - way).length, lessThan(1e-12));
    }
    final box = extrude(rectangleLoop(0, 0, 3, 4), 8, lean: lean);
    expect(box.faces, hasLength(6));
    expect(box.faces.map((f) => f.surface), everyElement(isA<PlaneSurface>()));
    expect(volume(box), closeTo(96, 1e-9));
  });

  test('is cut across in the curves of its outline', () {
    final s = extrude(plate, 10, holes: [hole], lean: lean);
    final slab = boxSolid(
      100,
      100,
      50,
      frame: const Frame3(
        CadVec3(-30, -30, 4),
        CadVec3(1, 0),
        CadVec3(0, 1),
        CadVec3.unitZ,
      ),
    );
    final low = subtractSolids(s, slab), high = intersectSolids(s, slab);
    expectSolid(low, area * 4);
    expectSolid(high, area * 6);
    expect(
      low.edges.map((e) => e.curve),
      isNot(contains(isA<CrossingCurve>())),
    );
    expectSolid(uniteSolids(low, high), area * 10);
    // Straight across the hole.
    final pin = cylinderSolid(
      1,
      60,
      frame: const Frame3(
        CadVec3(-10, 12, 5),
        CadVec3(0, 1),
        CadVec3(0, 0, 1),
        CadVec3(1, 0),
      ),
    );
    final drilled = subtractSolids(s, pin);
    expect(drilled.problems(), isEmpty);
    expect(
      volume(drilled) + volume(intersectSolids(s, pin)),
      closeTo(area * 10, 1e-3 * area * 10),
    );
  });

  test('can\'t have a taper as well, or lie flat', () {
    expect(
      () => extrude(plate, 5, lean: lean, taper: 0.1),
      refuses('but not both'),
    );
    for (final x in [1000.0, double.nan]) {
      expect(() => extrude(plate, 5, lean: CadVec3(x, 0)), refuses('flat'));
    }
  });

  test('a feature keeps it', () {
    final f = SolidFeature(
      kind: SolidKind.extrusion,
      sizes: const {SolidSize.height: 10, SolidSize.taper: 0},
      outline: plate,
      holes: [hole],
      lean: lean,
      position: const CadVec3(1, 2, 3),
      rotation: const CadVec3(0.2, 0.3, 0.4),
    );
    expectSolid(f.build(), f.volume);
    final again = SolidFeature.fromJson(jsonDecode(jsonEncode(f.toJson())));
    expect(jsonEncode(again.toJson()), jsonEncode(f.toJson()));
    expect(again.lean, isNot(CadVec3.zero));
    expectSolid(f.scaled(2).build(), 8 * f.volume);
    final plane = MirrorPlane(const CadVec3(1, 0, 2), const CadVec3(1, 2, 3));
    final s = f.build(), m = f.mirrored(plane).build();
    for (final v in s.vertices) {
      final p = plane.point(v.point);
      expect(
        m.vertices.map((w) => (w.point - p).length).reduce(math.min),
        lessThan(1e-9),
      );
    }
    expect(f.copyWith(position: CadVec3.zero).lean, f.lean);
    expect(f.moved(frame).lean, f.lean);
    expect(f.withProblem('Too long').lean, f.lean);
  });

  test('its slant is a size', () {
    final f = SolidFeature(
      kind: SolidKind.extrusion,
      sizes: const {SolidSize.height: 10, SolidSize.taper: 0},
      outline: plate,
    );
    expect(f.numbers['slant'], 0);
    expect(f.numbers, isNot(contains('slantDirection')));
    expect(f.withNumber('slantDirection', 30).lean.x, 0);
    final leaning = f.withNumber('slant', 45);
    expect(leaning.lean.x, closeTo(1, 1e-12));
    final turned = leaning
        .withFormula('slant', '40 + 5', Parameters.none)
        .withNumber('slantDirection', 120);
    expect(turned.numbers['slant'], closeTo(45, 1e-9));
    expect(turned.numbers['slantDirection'], closeTo(120, 1e-9));
    expect(turned.formulas, {'slant': '40 + 5'});
    expect(turned.withNumber('slant', 20).formulas, isEmpty);
    expect(turned.lean.x, closeTo(-0.5, 1e-9));
    for (final v in [-1.0, 90.0, 100.0]) {
      expect(() => f.withNumber('slant', v), refuses('from 0'));
    }
    expect(
      const SolidFeature(kind: SolidKind.box, sizes: {}).numbers,
      isNot(contains('slant')),
    );
  });
}
