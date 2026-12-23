import 'dart:convert';
import 'dart:math' as math;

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
      failsWith('is on a line that was removed'),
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

    group('its outline', () {
      SheetMetalPart plain([List<SheetFlange> more = const []]) =>
          SheetMetalPart(
            outline: rectangleLoop(0, 0, 100, 60),
            thickness: 2,
            flanges: [
              SheetFlange(
                edge: 2,
                length: 40,
                measure: FlangeLength.tangent,
                flanges: more,
              ),
            ],
          );
      List<int> sides(Sketch s) => s.loops().first.curves;
      (Sketch, int) line(Sketch s, double x, double y, double u, double v) {
        final int a, b;
        (s, a) = s.addPoint(x, y);
        (s, b) = s.addPoint(u, v);
        return s.addLine(a, b);
      }

      double area(SheetMetalPart p) => loopArea(p.outlineAt([0]));

      test('follows its sizes until it is drawn otherwise', () {
        var p = plain();
        final s = p.sketchAt([0]);
        expect(sides(s), hasLength(4));
        p = p.withSketch(s, path: [0]);
        expect(p.flangeAt([0]).outline, isNull);
        expect(p.flangeAt([0]).sketched, isTrue);
        p = p.updateFlange([0], (f) => f.withLength(50)).followSketches();
        expect(p.flangeAt([0]).outline, isNull);
        expect(area(p), closeTo(5000, 1e-6));
        expect(p.flangeAt([0]).cutouts, isEmpty);
      });

      test('a notch and a cut corner stay when it is resized', () {
        var p = plain(const [SheetFlange(edge: 3, length: 20)]);
        var s = p.sketchAt([0]);
        final [_, right, top, _] = sides(s);
        // A notch 20 wide and 10 deep, 20 from the left.
        final int l, r, b;
        (s, l) = line(s, 20, 45, 20, 30);
        (s, r) = line(s, 40, 30, 40, 45);
        (s, b) = s.addLine(
          (s.curve(l) as SketchLine).end,
          (s.curve(r) as SketchLine).start,
        );
        s = s.solve().sketch;
        s = s.trim(top, 30, 40).trim(l, 20, 43).trim(r, 40, 43);
        for (final v in [l, r]) {
          (s, _) = s.constrain(SketchRule.vertical, [v])!;
        }
        (s, _) = s.constrain(SketchRule.horizontal, [b])!;
        (s, _) = s.dimension([b, s.frameLines[2]], 10);
        (s, _) = s.dimension([b]);
        (s, _) = s.dimension([l, s.frameLines[3]], 20);
        // The corner at the right, beyond the notch.
        final int cut;
        (s, cut) = line(s, 100, 25, 85, 40);
        s = s.trim(right, 100, 35);
        final end = s.curves
            .whereType<SketchLine>()
            .firstWhere((c) => !c.construction && c.points.contains(s.frame[2]))
            .id;
        s = s.trim(end, 95, 40);
        expect(s.hasCurve(cut), isTrue);
        p = p.withSketch(s, path: [0]);
        expect(area(p), closeTo(4000 - 200 - 112.5, 1e-6));
        final f = p.flangeAt([0]);
        expect(f.outline, hasLength(9));
        // The flange on the left side is still there.
        final e = f.flanges.single.edge;
        expect(f.outline![e].x, closeTo(0, 1e-9));
        expect(f.outline![(e + 1) % 9].x, closeTo(0, 1e-9));
        expect(p.flatPattern().bends, hasLength(2));

        // Longer, and on a wider plate.
        p = p.updateFlange([0], (f) => f.withLength(50)).followSketches();
        double least(SheetMetalPart p) => [
          for (final v in p.outlineAt([0]))
            if (v.x > 19 && v.x < 41) v.y,
        ].reduce(math.min);
        expect(least(p), closeTo(40, 1e-6));
        var base = p.sketchAt(const []);
        final int width;
        (base, width) = base.dimension([base.loops().first.curves[0]]);
        p = p.withSketch(base.setValue(width, 130));
        expect(p.outlineAt([0])[1].x, closeTo(130, 1e-6));
        expect(least(p), closeTo(40, 1e-6));
        expect(p.flatPattern().problems, isEmpty);

        final back = SheetMetalPart.fromJson(
          jsonDecode(jsonEncode(p.toJson())),
        );
        expect(area(back), closeTo(area(p), 1e-9));
        expect(back.followSketches(), same(back));
        // Rid of its outline, it is as its sizes make it again.
        s = p.sketchAt([0]);
        final bare = p.withSketch(s.remove({...sides(s)}), path: [0]);
        expect(bare.flangeAt([0]).outline, isNull);
        expect(area(bare), closeTo(130 * 50, 1e-6));
        expect(bare.flangeAt([0]).flanges.single.edge, 3);
      });

      test('two beside each other, and one beyond another', () {
        // Closed as a corner, each has a side of its own to follow.
        var p = SheetMetalPart(
          outline: rectangleLoop(0, 0, 100, 60),
          thickness: 2,
          flanges: const [
            SheetFlange(
              edge: 0,
              length: 30,
              flanges: [SheetFlange(edge: 2, length: 25)],
            ),
            SheetFlange(edge: 1, length: 30),
          ],
        );
        for (final path in [
          [0],
          [0, 0],
          [1],
        ]) {
          final s = p.sketchAt(path);
          p = p.withSketch(s.fillet(s.frame[2], 4).$1, path: path);
        }
        // Drawing on it again keeps loose holes.
        p = p.addHole(circleLoop(20, 10, 2), parent: [1]);
        p = p.withSketch(p.sketchAt([1]), path: [1]);
        expect(p.flangeAt([1]).cutouts, hasLength(1));
        var base = p.sketchAt(const []);
        final all = base.loops().first.curves;
        final int width, height;
        (base, width) = base.dimension([all[0]]);
        (base, height) = base.dimension([all[1]]);
        p = p.withSketch(base.setValue(width, 140).setValue(height, 90));
        expect(p.outlineAt([0])[1].x, closeTo(140, 1e-6));
        // It grows from what the rounded corner leaves.
        expect(p.outlineAt([0, 0])[1].x, closeTo(136, 1e-6));
        expect(p.outlineAt([1])[1].x, closeTo(90, 1e-6));
      });

      test('a sketch of cut-outs alone follows without one', () {
        var p = plain();
        var s = p.sketchAt([0]);
        s = s.remove({...sides(s)});
        final int middle;
        (s, middle) = s.addPoint(50, 20);
        (s, _) = s.addCircle(middle, 5);
        p = p.withSketch(s, path: [0]);
        expect(p.flangeAt([0]).sketched, isFalse);
        p = p.updateFlange([0], (f) => f.withLength(30)).followSketches();
        expect(p.flangeAt([0]).cutouts, hasLength(1));
        // Lines that only happen to meet come apart when it changes.
        s = plain().sketchAt([0]);
        final top = sides(s)[2];
        s = s.remove({top});
        (s, _) = line(s, 100, 40, 0, 40);
        final q = plain().withSketch(s, path: [0]);
        expect(
          () => q.updateFlange([0], (f) => f.withLength(50)).followSketches(),
          failsWith('open at'),
        );
      });

      test('a rounded corner', () {
        var p = plain();
        final (s, _) = p.sketchAt([0]).fillet(p.sketchAt([0]).frame[2], 8);
        p = p.withSketch(s, path: [0]);
        double gone(double r) => r * r * (1 - math.pi / 4);
        expect(area(p), closeTo(4000 - gone(8), 1e-6));
        p = p.updateFlange([0], (f) => f.withLength(30)).followSketches();
        expect(area(p), closeTo(3000 - gone(8), 1e-6));
      });

      test('drawn from nothing', () {
        const more = [SheetFlange(edge: 2, length: 20)];
        final p = plain(more);
        final empty = p.sketchAt([0]).remove({
          ...sides(p.sketchAt([0])),
        });
        Sketch shape(List<(double, double)> at) {
          var s = empty;
          final ids = <int>[];
          for (final (x, y) in at) {
            final int i;
            (s, i) = s.addPoint(x, y);
            ids.add(i);
          }
          for (var i = 0; i < ids.length; i++) {
            (s, _) = s.addLine(ids[i], ids[(i + 1) % ids.length]);
          }
          return s;
        }

        final q = p.withSketch(
          shape([(80, 40), (10, 40), (0, 0), (100, 0)]),
          path: [0],
        );
        final f = q.flangeAt([0]);
        expect(f.outline![0].y, 0);
        // The far side is in the same place, though shorter.
        expect(f.outline![f.flanges.single.edge].x, closeTo(80, 1e-9));
        expect(
          () => p.withSketch(shape([(50, 40), (0, 0), (100, 0)]), path: [0]),
          failsWith('is on a line that was removed'),
        );
        expect(
          () => plain().withSketch(
            shape([(80, 40), (20, 40), (20, 0), (80, 0)]),
            path: [0],
          ),
          failsWith('along the whole of its bend'),
        );
        final (c, o) = shape([(100, 40), (0, 40), (0, 0), (100, 0)])
            .addPoint(200, 0);
        expect(
          () => plain().withSketch(c.addCircle(o, 5).$1, path: [0]),
          failsWith('more than one outline'),
        );
      });

      test('that came without a sketch can be drawn on', () {
        final outline = [
          for (final (x, y) in [(0, 0), (100, 0), (100, 20), (60, 35), (0, 35)])
            CadPolylineVertex(x.toDouble(), y.toDouble()),
        ];
        var p = plain().updateFlange(
          [0],
          (f) => f.copyWith(
            outline: outline,
            holes: [circleLoop(20, 10, 3)],
            flanges: const [SheetFlange(edge: 3, length: 15)],
          ),
        );
        final before = area(p);
        final s = p.sketchAt([0]);
        expect(s.point(s.frame[2]).y, 35);
        p = p.withSketch(s, path: [0]);
        expect(area(p), closeTo(before, 1e-9));
        expect(p.flangeAt([0]).length, 35);
        expect(p.flangeAt([0]).holes, isEmpty);
        expect(p.flangeAt([0]).cutouts, hasLength(1));
        expect(p.flangeAt([0]).flanges.single.edge, 3);
      });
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
