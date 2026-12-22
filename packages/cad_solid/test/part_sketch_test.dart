import 'dart:convert';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// A 100 x 60 plate with a round hole, and flanges on its right and top.
SheetMetalPart bracket() => SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  holes: [circleLoop(20, 30, 5)],
  thickness: 2,
  flanges: const [
    SheetFlange(edge: 1, length: 30),
    SheetFlange(edge: 2, length: 20, startInset: 10, endInset: 10),
  ],
);

Matcher failsWith(String text) => throwsA(
  isA<SheetMetalException>().having((e) => '$e', 'message', contains(text)),
);

extension on Sketch {
  (Sketch, int) dimension(List<int> of, [double? value]) =>
      constrain(SketchRule.distance, of, value: value)!;
}

void main() {
  test('a dimension of the sketch changes the part and its flanges', () {
    var p = bracket();
    var s = p.sketchAt(const []);
    final before = p.flatPattern();
    p = p.withSketch(s);
    expect(p.holes, isEmpty);
    expect(p.cutouts, hasLength(1));
    expect(p.flatPattern().area, closeTo(before.area, 1e-9));

    final sides = s.loops().first.curves;
    final int width, hole;
    (s, width) = s.dimension([sides[0]]);
    final circle = s.curves.whereType<SketchCircle>().single;
    (s, hole) = s.constrain(SketchRule.diameter, [circle.id])!;
    (s, _) = s.dimension([sides[1]]);
    (s, _) = s.dimension([circle.center, sides[1]]);
    p = p.withSketch(s);
    p = p.withSketch(p.sketch!.setValue(width, 150).setValue(hole, 24));
    expect(loopArea(p.outline), closeTo(150 * 60, 1e-6));
    // The hole keeps its distance from the right side.
    final h = p.cutouts.single;
    expect(h[1].x - h[0].x, closeTo(24, 1e-9));
    expect((h[0].x + h[1].x) / 2, closeTo(70, 1e-6));
    expect(p.flatPattern().bends.map((b) => b.length), [
      closeTo(60, 1e-6),
      closeTo(130, 1e-6),
    ]);
    expect(p.mesh().isClosed, isTrue);
  });

  test('flanges stay on their sides when corners come and go', () {
    var p = bracket().withSketch(bracket().sketchAt(const []));
    var s = p.sketch!;
    final sides = s.loops().first.curves;
    final corner = (s.curve(sides[0]) as SketchLine).end;
    (s, _) = s.fillet(corner, 5);
    p = p.withSketch(s);
    expect(p.outline, hasLength(5));
    expect(p.flanges.map((f) => f.edge), [2, 3]);
    expect(p.flatPattern().bends.first.length, closeTo(55, 1e-9));

    expect(
      () => p.withSketch(s.remove({sides[1]})),
      failsWith('outline is open'),
    );
    // The right side drawn again is another line.
    final line = s.curve(sides[1]) as SketchLine;
    final again = s.remove({sides[1]});
    expect(again.hasPoint(line.start) && again.hasPoint(line.end), isTrue);
    expect(
      () => p.withSketch(again.addLine(line.start, line.end).$1),
      failsWith('grows from a line that was removed'),
    );
  });

  test('refuses sketches that make no plate', () {
    final p = bracket();
    final s = p.sketchAt(const []);
    expect(() => p.withSketch(Sketch.empty), failsWith('no closed outline'));
    Sketch circle(Sketch s, double x, double y, double r) {
      final (n, c) = s.addPoint(x, y);
      return n.addCircle(c, r).$1;
    }

    expect(
      () => p.withSketch(circle(s, 200, 0, 5)),
      failsWith('more than one outline'),
    );
    expect(() => p.withSketch(circle(s, 24, 30, 4)), failsWith('overlap'));
    expect(() => p.withSketch(circle(s, 20, 30, 2)), failsWith('overlap'));
    final side = s.loops().first.curves[0];
    final (one, _) = s.dimension([side]);
    final (two, _) = one.dimension([side], 90);
    expect(() => p.withSketch(two), failsWith('can\'t all be met'));
  });

  group('on a flange', () {
    test('cut-outs keep their distance from its edges', () {
      var p = bracket();
      p = p.addHole(circleLoop(30, 15, 3), parent: [0]);
      var s = p.sketchAt([0]);
      final piece = p.outlineAt([0]);
      expect(s.frame, hasLength(4));
      expect(s.point(s.frame[2]).y, piece[2].y);
      final c = s.curves.whereType<SketchCircle>().single;
      // 6 from the far edge, halfway along.
      (s, _) = s.dimension([c.center, s.frameLines[2]], 6);
      final int middle;
      (s, middle) = s.addPoint(30, 5);
      (s, _) = s.constrain(SketchRule.midpoint, [middle, s.frameLines[2]])!;
      (s, _) = s.constrain(SketchRule.vertical, [middle, c.center])!;
      p = p.withSketch(s, path: [0]);
      expect(p.flangeAt([0]).holes, isEmpty);

      void check(SheetMetalPart p) {
        final piece = p.outlineAt([0]);
        final hole = p.flangeAt([0]).cutouts.single;
        expect(hole[0].y, closeTo(piece[2].y - 6, 1e-6));
        expect(
          (hole[0].x + hole[1].x) / 2,
          closeTo((piece[2].x + piece[3].x) / 2, 1e-6),
        );
        expect(p.flatPattern().problems, isEmpty);
      }

      check(p);
      p = p.updateFlange([
        0,
      ], (f) => f.copyWith(length: 50, endInset: 12)).followSketches();
      check(p);
      expect(p.followSketches(), same(p));
      // The plate's own sketch moves it too.
      s = p.sketchAt(const []);
      final int height;
      (s, height) = s.dimension([s.loops().first.curves[1]]);
      p = p.withSketch(s.setValue(height, 90));
      check(p);
      expect(p.outlineAt([0])[2].x, closeTo(78, 1e-6));

      final text = jsonEncode(p.toJson());
      final back = SheetMetalPart.fromJson(jsonDecode(text));
      expect(jsonEncode(back.toJson()), text);
      check(back);
    });

    test('that gets too small for them is refused', () {
      var p = bracket();
      var s = p.sketchAt([0]);
      final int a, b;
      (s, a) = s.addPoint(20, 5);
      (s, b) = s.addPoint(20, 20);
      (s, _) = s.constrain(SketchRule.coincident, [a, s.frameLines[0]])!;
      (s, _) = s.constrain(SketchRule.coincident, [b, s.frameLines[2]])!;
      (s, _) = s.dimension([a, b], 30);
      p = p.withSketch(s, path: [0]);
      expect(
        () =>
            p.updateFlange([0], (f) => f.copyWith(length: 60)).followSketches(),
        failsWith('flange\'s sketch'),
      );
    });

    test('a frame of another shape keeps what still has a place', () {
      var s = Sketch.empty.withFrame(rectangleLoop(0, 0, 10, 10));
      final sides = s.frameLines;
      final (t, d) = s.dimension([sides[3]]);
      s = t.withFrame(const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(10, 0),
        CadPolylineVertex(5, 10),
      ]);
      expect(s.frameLines, sides.take(3));
      expect(s.hasConstraint(d), isFalse);
      s = s.withFrame(rectangleLoop(0, 0, 20, 10));
      expect(s.frame, hasLength(4));
      expect(s.frameLines.toSet(), hasLength(4));
      expect(s.solve().freedom, 0);
      expect(s.remove({...s.frame, ...s.frameLines}).frameLines, hasLength(4));
      final json = jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>;
      expect(Sketch.fromJson(json).frame, s.frame);
      json['frame'] = [999];
      expect(() => Sketch.fromJson(json), throwsFormatException);
    });
  });

  test('a jog takes the cut-outs beyond it along as plain holes', () {
    const jog = SheetFlange(
      edge: 1,
      length: 40,
      jog: 12,
      position: FlangePosition.materialInside,
    );
    for (final onFlange in [false, true]) {
      var p = SheetMetalPart(
        outline: rectangleLoop(0, 0, 100, 60),
        holes: onFlange
            ? const []
            : [circleLoop(20, 30, 5), circleLoop(85, 30, 5)],
        thickness: 2,
        flanges: [
          if (onFlange)
            SheetFlange(
              edge: 2,
              length: 60,
              holes: [circleLoop(20, 30, 5), circleLoop(85, 30, 5)],
            ),
        ],
      );
      final parent = [if (onFlange) 0];
      p = p.withSketch(p.sketchAt(parent), path: parent);
      p = p.addJog(jog, parent: parent);
      final (cutouts, sketch, jogged) = onFlange
          ? (
              p.flangeAt([0]).cutouts,
              p.flangeAt([0]).sketch,
              p.flangeAt([0, 0]),
            )
          : (p.cutouts, p.sketch, p.flangeAt([0]));
      expect(cutouts, hasLength(1));
      expect(sketch!.curves.whereType<SketchCircle>(), hasLength(1));
      expect(jogged.holes, hasLength(1));
      expect(p.flatPattern().problems, isEmpty);
      expect(p.mesh().isClosed, isTrue);
    }
  });

  test('damaged sketches in a part file', () {
    final p = bracket().withSketch(bracket().sketchAt(const []));
    final json = jsonDecode(jsonEncode(p.toJson())) as Map<String, Object?>;
    final s = p.sketch!;
    json['sketch'] = s.remove({s.loops().first.curves[0]}).toJson();
    expect(() => SheetMetalPart.fromJson(json), throwsFormatException);
  });
}
