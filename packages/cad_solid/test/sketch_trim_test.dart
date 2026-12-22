import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

void main() {
  (Sketch, int) line(Sketch s, double x, double y, double u, double v) {
    final int a, b;
    (s, a) = s.addPoint(x, y);
    (s, b) = s.addPoint(u, v);
    return s.addLine(a, b);
  }

  (Sketch, int) circle(Sketch s, double x, double y, double r) {
    final (t, c) = s.addPoint(x, y);
    return t.addCircle(c, r);
  }

  Sketch solved(Sketch s) {
    final r = s.solve();
    expect(r.solved, isTrue);
    expect(r.redundant, isEmpty);
    return r.sketch;
  }

  double area(Sketch s) => loopArea(s.loops().first.loop);

  test('a notch cut into a side keeps its sizes', () {
    var s = Sketch.fromLoops([rectangleLoop(0, 0, 100, 60)]);
    final sides = s.loops().first.curves;
    final int width;
    (s, width) = s.constrain(SketchRule.distance, [sides[2]])!;
    (s, _) = s.constrain(SketchRule.distance, [sides[1]])!;
    // Three lines from above the top side, down and back up.
    final int left, floor, right;
    final int a, b, c, d;
    (s, a) = s.addPoint(40, 70);
    (s, b) = s.addPoint(40, 45);
    (s, c) = s.addPoint(60, 45);
    (s, d) = s.addPoint(60, 70);
    (s, left) = s.addLine(a, b);
    (s, floor) = s.addLine(b, c);
    (s, right) = s.addLine(c, d);
    (s, _) = s.constrain(SketchRule.vertical, [left])!;
    (s, _) = s.constrain(SketchRule.vertical, [right])!;
    (s, _) = s.constrain(SketchRule.horizontal, [floor])!;
    (s, _) = s.constrain(SketchRule.distance, [floor])!;

    s = solved(s.trim(sides[2], 50, 60));
    s = solved(s.trim(left, 40, 66));
    s = solved(s.trim(right, 60, 66));
    expect(area(s), closeTo(6000 - 300, 1e-6));
    expect(s.loops().single.curves, hasLength(8));
    expect(s.hasPoint(a) || s.hasPoint(d), isFalse);

    // The width of the whole is still held, from corner to corner.
    expect(s.hasConstraint(width), isFalse);
    final whole = s.constraints.singleWhere(
      (k) => k.rule == SketchRule.distance && k.value == 100,
    );
    s = solved(s.setValue(whole.id, 140));
    expect(area(s), closeTo(140 * 60 - 300, 1e-6));

    // On a part, a flange on that side stays on the piece with its id.
    var part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      flanges: const [SheetFlange(edge: 2, length: 20)],
    );
    part = part.withSketch(s);
    expect(s.loops().first.curves[part.flanges.single.edge], sides[2]);
    expect(part.flatPattern().bends, hasLength(1));
  });

  test('ends go back to what they cross, and what crosses nothing goes', () {
    var s = Sketch.empty;
    final int a, b, c;
    (s, a) = line(s, 0, 0, 100, 0);
    (s, b) = line(s, 30, -10, 30, 10);
    (s, c) = line(s, 80, 0, 80, 20); // stands on it
    (s, _) = s.constrain(SketchRule.distance, [a])!;
    final right = solved(s.trim(a, 90, 3));
    var l = right.curve(a) as SketchLine;
    expect(right.point(l.end).x, closeTo(80, 1e-9));
    // It shares the foot of the line standing there.
    expect(l.end, (right.curve(c) as SketchLine).start);
    expect(right.constraints, isEmpty);

    final left = solved(s.trim(a, 10, 0));
    l = left.curve(a) as SketchLine;
    expect(left.point(l.start).x, closeTo(30, 1e-9));
    expect(left.constraints.single.of, [l.start, b]);

    expect(s.trim(c, 80, 5).hasCurve(c), isFalse);
    // Parallel lines never meet.
    final (t, d) = line(s, 0, 50, 100, 50);
    expect(t.trim(d, 50, 50).hasCurve(d), isFalse);
    // Construction cuts nothing, and the frame isn't cut.
    final u = s.setConstruction(b, true).setConstruction(c, true);
    expect(u.trim(a, 10, 0).hasCurve(a), isFalse);
    final f = Sketch.empty.withFrame(rectangleLoop(0, 0, 10, 10));
    expect(f.trim(f.frameLines[0], 5, 0), same(f));
  });

  test('circles become arcs, and a keyhole closes', () {
    var s = Sketch.empty;
    final int hole, slot;
    (s, hole) = circle(s, 0, 0, 10);
    (s, _) = s.constrain(SketchRule.radius, [hole])!;
    expect(s.trim(hole, 10, 0).hasCurve(hole), isFalse);
    // A tongue 6 wide going up out of it.
    final int a, b, c, d, left, right;
    (s, a) = s.addPoint(-3, 0);
    (s, b) = s.addPoint(-3, 30);
    (s, c) = s.addPoint(3, 30);
    (s, d) = s.addPoint(3, 0);
    (s, left) = s.addLine(a, b);
    (s, slot) = s.addLine(b, c);
    (s, right) = s.addLine(c, d);
    s = solved(s.trim(hole, 0, 10));
    s = solved(s.trim(left, -3, 2));
    s = solved(s.trim(right, 3, 2));
    expect(s.curve(hole), isA<SketchArc>());
    expect(s.hasCurve(slot), isTrue);
    final half = math.asin(0.3);
    final top = 10 * math.cos(half);
    expect(
      area(s),
      closeTo(100 * (math.pi - half) + 3 * top + 6 * (30 - top), 1e-6),
    );
    // The other way about, the piece over the start of the angles.
    final lens = circle(circle(Sketch.empty, 0, 0, 10).$1, 12, 0, 10);
    var t = lens.$1;
    final [one, two] = [for (final c in t.curves) c.id];
    t = solved(t.trim(one, -10, 0));
    t = solved(t.trim(two, 22, 0));
    final h = math.acos(0.6);
    expect(area(t), closeTo(100 * (2 * h - math.sin(2 * h)), 1e-6));
  });

  test('arcs are cut like lines', () {
    var s = Sketch.empty;
    final int c, a, b, arc;
    (s, c) = s.addPoint(0, 0);
    (s, a) = s.addPoint(10, 0);
    (s, b) = s.addPoint(-10, 0);
    (s, arc) = s.addArc(c, a, b);
    (s, _) = s.constrain(SketchRule.radius, [arc])!;
    for (final x in [-4.0, 4.0]) {
      (s, _) = line(s, x, 0, x, 20);
    }
    final middle = solved(s.trim(arc, 0, 10));
    final arcs = middle.curves.whereType<SketchArc>().toList();
    expect(arcs, hasLength(2));
    final end = math.acos(0.4);
    for (final p in arcs) {
      expect(p.center, c);
      expect(middle.sweepOf(p.id), closeTo(end, 1e-9));
      expect(middle.radiusOf(p.id), closeTo(10, 1e-9));
    }
    final first = solved(s.trim(arc, 9.9, 1));
    expect(first.sweepOf(arc), closeTo(math.pi - end, 1e-9));
    final last = solved(s.trim(arc, -9.9, 1));
    expect(last.sweepOf(arc), closeTo(math.pi - end, 1e-9));
    // A line that only touches, and circles that never meet it.
    var (t, touch) = line(Sketch.empty, -20, 10, 20, 10);
    (t, _) = circle(t, 0, 0, 10);
    (t, _) = circle(t, 0, 50, 10);
    (t, _) = circle(t, 0, 0, 4);
    final r = t.trim(touch, 10, 10);
    final l = r.curve(touch) as SketchLine;
    expect(r.point(l.end).x, closeTo(0, 1e-3));
    final outer = [for (final c in t.curves) c.id][1];
    expect(t.trim(outer, 10, 0).hasCurve(outer), isFalse);
  });

  test('shows what would go', () {
    void ends(List<(double, double)> path, List<double> at) {
      final (a, b) = path.first;
      final (c, d) = path.last;
      for (final (i, v) in [a, b, c, d].indexed) {
        expect(v, closeTo(at[i], 1e-6));
      }
    }

    var s = Sketch.empty;
    final int across, round;
    (s, across) = line(s, -20, 0, 20, 0);
    (s, round) = circle(s, 0, 0, 10);
    ends(s.trimPath(across, -15, 0), [-20, 0, -10, 0]);
    ends(s.trimPath(across, 0, 0), [-10, 0, 10, 0]);
    ends(s.trimPath(across, 15, 0), [10, 0, 20, 0]);
    final top = s.trimPath(round, 0, 10);
    ends(top, [10, 0, -10, 0]);
    expect(top[top.length ~/ 2].$2, closeTo(10, 1e-6));
    ends(s.trimPath(round, 0, -10), [-10, 0, 10, 0]);
    s = s.trim(round, 0, -10);
    ends(s.trimPath(round, 0, 10), [10, 0, -10, 0]);
    (s, _) = line(s, 0, 5, 0, 15);
    ends(s.trimPath(round, 5, 8), [10, 0, 0, 10]);
    ends(s.trimPath(round, -5, 8), [0, 10, -10, 0]);
    final (t, whole) = circle(Sketch.empty, 0, 0, 10);
    ends(t.trimPath(whole, 0, 10), [10, 0, 10, 0]);
    final f = Sketch.empty.withFrame(rectangleLoop(0, 0, 10, 10));
    expect(f.trimPath(f.frameLines[0], 5, 0), isEmpty);
  });
}
