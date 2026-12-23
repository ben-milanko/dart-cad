import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;

SolidFeature box(double l, double w, double h) => SolidFeature(
  kind: SolidKind.box,
  sizes: {SolidSize.length: l, SolidSize.width: w, SolidSize.height: h},
);

SolidFeature extrusion(
  Loop outline, {
  double height = 10,
  List<Loop> holes = const [],
}) => SolidFeature(
  kind: SolidKind.extrusion,
  sizes: {SolidSize.height: height, SolidSize.taper: 0},
  outline: outline,
  holes: holes,
);

SolidFeature revolution(Loop outline, (CadVec3, CadVec3) axis) => SolidFeature(
  kind: SolidKind.revolution,
  sizes: const {SolidSize.angle: 2 * pi},
  outline: outline,
  axis: axis,
);

SolidFeature resized(SolidFeature f, SolidSize size, double v) =>
    f.copyWith(sizes: {...f.sizes, size: v});

/// [f] with part [i] changed, and what is sketched on it moved along.
SolidFeature changed(
  SolidFeature f,
  int i,
  SolidFeature Function(SolidFeature) by,
) => f.copyWith(parts: [...f.parts]..[i] = by(f.parts[i])).followFaces();

int faceTowards(SolidFeature f, CadVec3 way) => f.build().faces.indexWhere(
  (s) => s.surface is PlaneSurface && s.normal(CadVec3.zero).dot(way) > 0.999,
);

SolidFeature again(SolidFeature f) {
  final back = SolidFeature.fromJson(jsonDecode(jsonEncode(f.toJson())));
  expect(jsonEncode(back.toJson()), jsonEncode(f.toJson()));
  return back;
}

/// A circle [x], [y] from the lower left corner of the face, by dimensions.
Sketch hole(Sketch s, double x, double y, double r) {
  final int c;
  (s, c) = s.addPoint(x, y);
  (s, _) = s.addCircle(c, r);
  (s, _) = s.constrain(SketchRule.distanceX, [s.frame[0], c])!;
  (s, _) = s.constrain(SketchRule.distanceY, [s.frame[0], c])!;
  return s;
}

const up = CadVec3.unitZ;

/// The corners of a box round it, exactly: a solid's own can be larger.
(CadVec3, CadVec3) boxOf(SolidFeature f) =>
    meshFeature(f, tolerance: 0.01).bounds;

Matcher failsWith(String text) => throwsA(
  isA<SolidException>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  group('a sketch in a solid', () {
    test('its dimensions change an extrusion', () {
      final f = extrusion(
        rectangleLoop(0, 0, 20, 10),
        holes: [circleLoop(5, 5, 2)],
      );
      expect(f.canSketch, isTrue);
      expect(box(1, 1, 1).canSketch, isFalse);
      var s = f.drawing;
      final bottom = s.curves.whereType<SketchLine>().firstWhere(
        (l) => s.point(l.start).y == 0 && s.point(l.end).y == 0,
      );
      final int d;
      (s, d) = s.constrain(SketchRule.distance, [bottom.start, bottom.end])!;
      final next = f.withSketch(s.setValue(d, 30).solve().sketch);
      expect(next.volume, closeTo((300 - 4 * pi) * 10, 1e-6));
      expect(next.drawing, same(next.sketch));
      expect(boxOf(again(next)).$2.x, closeTo(30, 1e-6));
    });

    test('several outlines, some with holes, make one solid', () {
      final f = extrusion(rectangleLoop(0, 0, 1, 1)).withSketch(
        Sketch.fromLoops([
          circleLoop(50, 5, 3),
          rectangleLoop(0, 0, 20, 10),
          circleLoop(5, 5, 2),
          circleLoop(5, 5, 1),
        ]),
      );
      expect(f.outlines.map((o) => o.holes.length), [1, 0, 0]);
      const area = 200 - 4 * pi + 9 * pi + pi;
      expect(f.volume, closeTo(area * 10, 1e-6));
      expect(f.build().lumps, hasLength(3));
      expect(again(f).volume, closeTo(area * 10, 1e-6));
      expect(f.copyWith().outlines, hasLength(3));
    });

    test('a revolution turns about its construction line', () {
      final f = revolution(rectangleLoop(5, 0, 10, 4), (
        CadVec3.zero,
        const CadVec3(0, 1),
      ));
      var s = f.drawing;
      final axis = s.curves.whereType<SketchLine>().singleWhere(
        (l) => l.construction,
      );
      expect(s.point(axis.start).x, closeTo(0, 1e-12));
      expect(f.withSketch(s).volume, closeTo(f.volume, 1e-6));
      expect(s.solve().redundant, isEmpty);
      s = s.remove({
        for (final c in s.constraints)
          if (c.of.contains(axis.id)) c.id,
      });
      s = s.moved(points: {axis.start: (2, 0), axis.end: (2, 9)});
      expect(f.withSketch(s).volume, closeTo(2 * pi * 8 * 40, 1e-6));
      expect(
        () => f.withSketch(s.remove({axis.id})),
        failsWith('construction line'),
      );
    });

    test('axes that are level or slanted', () {
      for (final (from, to) in const [
        (CadVec3(0, -3), CadVec3(9, -3)),
        (CadVec3(0, 20), CadVec3(1, 21)),
      ]) {
        final f = revolution(rectangleLoop(5, 0, 10, 4), (from, to));
        expect(f.withSketch(f.drawing).volume, closeTo(f.volume, 1e-6));
      }
    });

    test('refuses what makes no outline', () {
      final f = extrusion(rectangleLoop(0, 0, 1, 1));
      expect(() => f.withSketch(Sketch.empty), failsWith('no closed outline'));
      expect(
        () => f.withSketch(
          Sketch.fromLoops([
            rectangleLoop(0, 4, 20, 2),
            rectangleLoop(4, 0, 2, 20),
          ]),
        ),
        failsWith('cross'),
      );
      var (s, a) = Sketch.empty.addPoint(5, 5);
      (s, _) = s.addLine(Sketch.origin, a);
      expect(() => f.withSketch(s), failsWith('open'));
    });
  });

  group('a sketch on a face', () {
    test('starts from the face, level, its corner at zero', () {
      final b = box(30, 20, 10);
      for (final (way, wide, high) in const [
        (up, 30, 20),
        (CadVec3(0, 0, -1), 30, 20),
        (CadVec3(1, 0), 20, 10),
        (CadVec3(-1, 0), 20, 10),
        (CadVec3(0, 1), 30, 10),
        (CadVec3(0, -1), 30, 10),
      ]) {
        final (:frame, :sketch) = b.sketchOn(faceTowards(b, way))!;
        expect((frame.z - way).length, closeTo(0, 1e-12));
        expect(frame.x.z, closeTo(0, 1e-12));
        final corners = sketch.frame.map(sketch.point);
        expect(corners.map((p) => p.x).reduce(math.min), closeTo(0, 1e-9));
        expect(corners.map((p) => p.y).reduce(math.min), closeTo(0, 1e-9));
        expect(corners.map((p) => p.x).reduce(math.max), closeTo(wide, 1e-9));
        expect(corners.map((p) => p.y).reduce(math.max), closeTo(high, 1e-9));
      }
    });

    test('is in the middle of a round face, and not on a curved one', () {
      final c = SolidFeature(
        kind: SolidKind.cylinder,
        sizes: const {SolidSize.radius: 8, SolidSize.height: 10},
        position: const CadVec3(3, 4),
      );
      final (:frame, :sketch) = c.sketchOn(faceTowards(c, up))!;
      expect((frame.origin - const CadVec3(3, 4, 10)).length, lessThan(1e-9));
      expect(sketch.frame, isEmpty);
      final side = c.build().faces.indexWhere(
        (f) => f.surface is! PlaneSurface,
      );
      expect(c.sketchOn(side), isNull);
    });

    test('has corners on arcs, but not on other curves', () {
      final slot = extrusion(const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(20, 0, bulge: 1),
        CadPolylineVertex(20, 10),
        CadPolylineVertex(0, 10),
      ]);
      expect(slot.sketchOn(1)!.sketch.frame, hasLength(4));
      // A cylinder cut off at a slant.
      final cut = SolidFeature(
        kind: SolidKind.subtraction,
        sizes: const {},
        parts: [
          SolidFeature(
            kind: SolidKind.cylinder,
            sizes: const {SolidSize.radius: 8, SolidSize.height: 40},
          ),
          box(100, 100, 100).copyWith(
            position: const CadVec3(-50, -50, 20),
            rotation: const CadVec3(0.3, 0, 0),
          ),
        ],
      );
      final slant = cut.build().faces.indexWhere((f) {
        final z = f.normal(CadVec3.zero).z;
        return f.surface is PlaneSurface && z > 0.5 && z < 0.999;
      });
      expect(cut.sketchOn(slant)!.sketch.frame, isEmpty);
    });

    test('adds and cuts, one list for several cuts', () {
      final b = box(30, 20, 10);
      final top = faceTowards(b, up);
      final (:frame, :sketch) = b.sketchOn(top)!;
      final boss = b.withSketchOn(
        top,
        frame,
        hole(sketch, 10, 5, 3),
        height: 4,
      );
      expect(boss.kind, SolidKind.union);
      expect(boss.volume, closeTo(6000 + 36 * pi, 1));
      expect(boxOf(boss).$2.z, closeTo(14, 1e-9));
      expect(boss.followFaces(), same(boss));

      var cut = b.withSketchOn(
        top,
        frame,
        hole(sketch, 10, 5, 3),
        height: 10,
        cut: true,
      );
      expect(cut.volume, closeTo(6000 - 90 * pi, 1));
      final side = faceTowards(cut, const CadVec3(1, 0));
      final on = cut.sketchOn(side)!;
      cut = cut.withSketchOn(
        side,
        on.frame,
        hole(on.sketch, 4, 5, 2),
        height: 5,
        cut: true,
      );
      expect(cut.parts, hasLength(3));
      expect(cut.parts.last.face!.part, 0);
      expect(cut.volume, closeTo(6000 - 90 * pi - 20 * pi, 1));

      // On the floor of a pocket, which belongs to what cut it.
      final (sketch: drawn, frame: at) = b.sketchOn(top)!;
      var pocket = b.withSketchOn(
        top,
        at,
        drawn.withCurve(drawn.curve(drawn.frameLines.first)).withFrameOutline(),
        height: 2,
        cut: true,
      );
      expect(pocket.volume, closeTo(4800, 1e-3));
      pocket = b.withSketchOn(
        top,
        at,
        hole(drawn, 10, 10, 5),
        height: 4,
        cut: true,
      );
      final floor = pocket.build().faces.indexWhere(
        (f) =>
            f.surface is PlaneSurface &&
            (f.uses.first.at(0).z - 6).abs() < 1e-9,
      );
      final low = pocket.sketchOn(floor)!;
      pocket = pocket.withSketchOn(
        floor,
        low.frame,
        low.sketch.addCircle(Sketch.origin, 1).$1,
        height: 6,
        cut: true,
      );
      expect(pocket.parts.last.face!.part, 1);
      pocket = changed(pocket, 1, (p) => resized(p, SolidSize.height, -5));
      expect(pocket.parts.last.position.z, closeTo(5, 1e-9));
    });

    test('follows the face, and its dimensions the face\'s edges', () {
      final b = box(30, 20, 10);
      final top = faceTowards(b, up);
      final (:frame, :sketch) = b.sketchOn(top)!;
      // From the far corner.
      var (s, c) = sketch.addPoint(25, 15);
      (s, _) = s.addCircle(c, 2);
      final far = s.frame.firstWhere(
        (p) => s.point(p).x > 29 && s.point(p).y > 19,
      );
      (s, _) = s.constrain(SketchRule.distanceX, [c, far])!;
      (s, _) = s.constrain(SketchRule.distanceY, [c, far])!;
      final boss = b.withSketchOn(top, frame, s, height: 4);
      var f = changed(boss, 0, (p) => resized(p, SolidSize.height, 25));
      expect(f.parts.last.position.z, closeTo(25, 1e-9));
      f = changed(f, 0, (p) => resized(p, SolidSize.length, 50));
      final (lo, hi) = boxOf(f.parts.last);
      expect(hi.x, closeTo(47, 1e-6));
      expect(lo.z, closeTo(25, 1e-9));
      expect(boxOf(again(f).followFaces()).$2.z, closeTo(29, 1e-9));
      // The base turned on its side takes it along.
      f = changed(
        f,
        0,
        (p) => p.copyWith(rotation: const CadVec3(pi / 2, 0, 0)),
      );
      expect(boxOf(f).$1.y, closeTo(-29, 1e-6));
      // A nest is followed as well.
      final whole = SolidFeature(
        kind: SolidKind.union,
        sizes: const {},
        parts: [boss, box(5, 5, 5)],
      );
      final tall = whole.copyWith(
        parts: [
          boss.copyWith(
            parts: [resized(b, SolidSize.height, 12), boss.parts.last],
          ),
          whole.parts.last,
        ],
      );
      expect(boxOf(tall.followFaces()).$2.z, closeTo(16, 1e-9));
    });

    test('scales with its sizes, and still follows', () {
      final b = box(30, 20, 10);
      final top = faceTowards(b, up);
      final (:frame, :sketch) = b.sketchOn(top)!;
      var s = hole(sketch, 10, 5, 3);
      (s, _) = s.constrain(SketchRule.radius, [s.curves.last.id])!;
      (s, _) = s.constrain(
        SketchRule.angle,
        [s.frameLines[0], s.frameLines[1]],
        label: (3, 3),
      )!;
      final boss = b.withSketchOn(top, frame, s, height: 4);
      var f = boss.scaled(2).followFaces();
      expect(f.volume, closeTo(boss.volume * 8, 1));
      expect(f.parts.last.sketch!.solve().sketch.size, closeTo(60, 1e-9));
      f = changed(f, 0, (p) => resized(p, SolidSize.height, 50));
      expect(boxOf(f).$2.z, closeTo(58, 1e-9));
      final many = extrusion(rectangleLoop(0, 0, 1, 1)).withSketch(
        Sketch.fromLoops([
          rectangleLoop(0, 0, 20, 10),
          circleLoop(50, 5, 3),
          circleLoop(50, 5, 1),
        ]),
      );
      expect(many.scaled(2).volume, closeTo(many.volume * 8, 1e-6));
    });

    test('cuts right through, whatever the thickness', () {
      final b = box(30, 20, 10);
      final top = faceTowards(b, up);
      final (:frame, :sketch) = b.sketchOn(top)!;
      var f = b
          .withSketchOn(
            top,
            frame,
            hole(sketch, 10, 5, 3),
            height: 1,
            cut: true,
            through: true,
          )
          .followFaces();
      expect(f.volume, closeTo(6000 - 90 * pi, 1));
      expect(f.followFaces(), same(f));
      f = again(changed(f, 0, (p) => resized(p, SolidSize.height, 35)));
      expect(f.volume, closeTo(21000 - 315 * pi, 3));
      expect(f.scaled(2).followFaces().parts.last.through, isTrue);
      expect(f.separate().last.through, isFalse);
      f = f.copyWith(
        parts: [
          f.parts.first,
          resized(f.parts.last.copyWith(through: false), SolidSize.height, -4),
        ],
      );
      expect(f.followFaces().volume, closeTo(21000 - 36 * pi, 1));
    });

    test('refuses a size that would break the sketch', () {
      final b = box(30, 20, 10);
      final top = faceTowards(b, up);
      final (:frame, :sketch) = b.sketchOn(top)!;
      var s = sketch;
      final left = s.frame.firstWhere((p) => s.point(p).x < 1);
      final right = s.frame.firstWhere((p) => s.point(p).x > 29);
      final int c;
      (s, c) = s.addPoint(15, 10);
      (s, _) = s.addCircle(c, 2);
      (s, _) = s.constrain(SketchRule.distanceX, [left, c])!;
      (s, _) = s.constrain(SketchRule.distanceX, [c, right])!;
      final boss = b.withSketchOn(top, frame, s, height: 4);
      expect(
        () => changed(boss, 0, (p) => resized(p, SolidSize.length, 40)),
        failsWith('can\'t all be met'),
      );
    });

    test('keeps to its face when others come and go', () {
      final plate = extrusion(rectangleLoop(0, 0, 30, 20));
      final f0 = plate.withSketchOn(
        1,
        plate.sketchOn(1)!.frame,
        hole(plate.sketchOn(1)!.sketch, 10, 5, 3),
        height: 4,
      );
      // One more corner and taller at once: the end is known as the end.
      const five = [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(30, 0),
        CadPolylineVertex(30, 10),
        CadPolylineVertex(20, 20),
        CadPolylineVertex(0, 20),
      ];
      var f = changed(f0, 0, (p) => extrusion(five, height: 15));
      expect(f.parts.last.position.z, closeTo(15, 1e-9));
      expect(f.parts.last.face!.count, 7);
      expect(f.parts.last.sketch!.frame, hasLength(5));

      // The same on a side: found by its place.
      const front = CadVec3(0, -1);
      final side = faceTowards(plate, front);
      final on = plate.sketchOn(side)!;
      final g = plate.withSketchOn(
        side,
        on.frame,
        hole(on.sketch, 10, 5, 3),
        height: 4,
      );
      f = changed(g, 0, (p) => extrusion(five));
      expect(f.parts.last.face!.lost, isFalse);
      expect(f.parts.last.position, g.parts.last.position);

      // Gone: it stays put and says so, until there is one again.
      f = changed(
        g,
        0,
        (p) => p.withSketch(Sketch.fromLoops([circleLoop(10, 10, 10)])),
      );
      expect(f.parts.last.face!.lost, isTrue);
      expect(f.parts.last.position, g.parts.last.position);
      expect(f.followFaces(), same(f));
      expect(again(f).parts.last.face!.lost, isTrue);
      f = changed(f, 0, (_) => plate);
      expect(f.parts.last.face!.lost, isFalse);
    });

    test('loses its face with the part it is on', () {
      final b = box(30, 20, 10);
      final top = faceTowards(b, up);
      final (:frame, :sketch) = b.sketchOn(top)!;
      final boss = b.withSketchOn(
        top,
        frame,
        hole(sketch, 10, 5, 3),
        height: 4,
      );
      final onBoss = faceTowards(boss.parts.last, up);
      final high = boss.build().faces.indexWhere(
        (f) =>
            f.surface is PlaneSurface &&
            (f.uses.first.at(0).z - 14).abs() < 1e-9,
      );
      final at = boss.sketchOn(high)!;
      final tower = boss.withSketchOn(
        high,
        at.frame,
        at.sketch.addCircle(Sketch.origin, 1).$1,
        height: 3,
      );
      expect(tower.parts.last.face!.part, 1);
      expect(tower.parts.last.face!.index, onBoss);
      var f = tower.withoutPart(1).followFaces();
      expect(f.parts.last.face!.lost, isTrue);
      expect(f.parts.last.position.z, closeTo(14, 1e-9));
      f = SolidFeature(
        kind: SolidKind.union,
        sizes: const {},
        parts: [
          box(1, 1, 1),
          ...[
            for (final p in tower.parts)
              if (p.face case final m?)
                SolidFeature.fromJson({
                  ...p.toJson(),
                  'face': {
                    ...(p.toJson()['face']! as Map<String, Object?>),
                    'part': m.part + 1,
                  },
                })
              else
                p,
          ],
        ],
      );
      expect(f.withoutPart(0).parts.last.face!.part, 1);
      expect(tower.separate().map((p) => p.face), everyElement(isNull));
    });
  });

  test('damaged ones are not read', () {
    final f = extrusion(rectangleLoop(0, 0, 1, 1));
    expect(
      () => SolidFeature.fromJson({
        ...f.toJson(),
        'others': [<Object?>[]],
      }),
      throwsFormatException,
    );
  });
}
