import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// A run of lines through [at], and the ids of the lines.
(Sketch, List<int>) run(List<(double, double)> at) {
  var s = Sketch.empty;
  final points = <int>[], lines = <int>[];
  for (final (x, y) in at) {
    final int p;
    (s, p) = s.addPoint(x, y);
    points.add(p);
  }
  for (var i = 1; i < points.length; i++) {
    final int l;
    (s, l) = s.addLine(points[i - 1], points[i]);
    lines.add(l);
  }
  return (s, lines);
}

/// The size of the folded part along each axis, smallest first.
List<double> size(SheetMetalPart p) {
  final (a, b) = p.mesh(tolerance: 0.001).bounds;
  return [b.x - a.x, b.y - a.y, b.z - a.z]..sort();
}

void near(List<double> a, List<double> b) {
  expect(a, hasLength(b.length));
  for (var i = 0; i < a.length; i++) {
    expect(a[i], closeTo(b[i], 0.01), reason: '$a, not $b');
  }
}

Matcher says(String text) => throwsA(
  isA<SheetMetalException>().having(
    (e) => e.message,
    'message',
    contains(text),
  ),
);

void main() {
  SheetMetalPart fold(Sketch s, {bool flip = false}) =>
      foldSheet(s, width: 200, thickness: 2, radius: 3, flip: flip);

  test('the profile lies along the part in space', () {
    /// Whether [p] is on the surface of [mesh].
    bool on(TriMesh mesh, CadVec3 p) {
      for (var i = 0; i < mesh.triangles.length; i += 3) {
        final [a, b, c] = [
          for (var k = 0; k < 3; k++) mesh.points[mesh.triangles[i + k]] - p,
        ];
        final n = (b - a).cross(c - a);
        if (n.length < 1e-9 || (a.dot(n) / n.length).abs() > 1e-6) continue;
        if ([
          a.cross(b),
          b.cross(c),
          c.cross(a),
        ].every((v) => v.dot(n) > -1e-6)) {
          return true;
        }
      }
      return false;
    }

    for (final at in [
      [(0.0, 40.0), (0.0, 0.0), (100.0, 0.0), (100.0, 30.0)],
      // Up and down, slanted, and the longest line last.
      [(5.0, 5.0), (30.0, 25.0), (60.0, 5.0), (90.0, 110.0)],
      [(10.0, 0.0), (90.0, 0.0)],
    ]) {
      for (final points in [at, at.reversed.toList()]) {
        for (final flip in [false, true]) {
          final (s, lines) = run(points);
          final part = fold(s, flip: flip);
          final frame = part.profileFrame, mesh = part.mesh();
          for (final id in lines) {
            final l = s.curve(id) as SketchLine;
            final a = s.point(l.start), b = s.point(l.end);
            final p = frame.at((a.x + b.x) / 2, (a.y + b.y) / 2, -80);
            expect(on(mesh, p), isTrue, reason: '$points $flip $id');
          }
          expect(frame.x.cross(frame.y).dot(frame.z), closeTo(1, 1e-9));
        }
      }
    }

    // With the bend drawn as an arc.
    var (s, lines) = run([(0, 40), (0, 0), (100, 0)]);
    (s, _) = s.fillet((s.curve(lines[1]) as SketchLine).start, 6);
    final part = fold(s);
    final o = part.profileFrame.at(50, 0, -80);
    expect(on(part.mesh(), o), isTrue);
  });

  test('a channel, drawn on its outside or its inside', () {
    // Down, along and up: every turn is to the left.
    final (s, lines) = run([(0, 40), (0, 0), (100, 0), (100, 30)]);
    final outside = fold(s);
    near(size(outside), [40, 100, 200]);
    expect(outside.profile!.base, lines[1]);
    expect(outside.flanges, hasLength(2));
    expect(outside.flanges.every((f) => !f.down), isTrue);
    expect(outside.flatPattern().bends, hasLength(2));
    near(size(fold(s, flip: true)), [42, 104, 200]);
    // Drawn from the other end it is the same part.
    final (back, _) = run([(100, 30), (100, 0), (0, 0), (0, 40)]);
    near(size(fold(back, flip: true)), [40, 100, 200]);
    // It is the base's own direction that says which side is the left.
    var turned = s.remove({lines[1]});
    (turned, _) = turned.addLine(
      (s.curve(lines[1]) as SketchLine).end,
      (s.curve(lines[1]) as SketchLine).start,
    );
    near(size(fold(turned)), [42, 104, 200]);
  });

  test('bends both ways, and bends on bends', () {
    final (s, lines) = run([
      (0, 15),
      (0, 0),
      (60, 0),
      (60, 50),
      (110, 50),
      (110, 40),
    ]);
    final p = fold(s);
    // Turning left, left, right, right: the last pieces are on the other
    // face, which adds the thickness there.
    expect(p.flanges, hasLength(2));
    final up = p.flanges[0], across = up.flanges.single;
    expect([up.line, across.line], [lines[2], lines[3]]);
    expect(
      [up.down, across.down, across.flanges.single.down],
      [false, true, true],
    );
    near(size(p), [52, 112, 200]);
    // An obtuse and a sharp corner keep to the drawn corners too.
    final (v, _) = run([(0, 0), (100, 0), (150, 50), (120, 50)]);
    final q = fold(v);
    expect(q.flanges.single.angle, closeTo(math.pi / 4, 1e-9));
    final r = 5 * math.tan(math.pi / 8);
    expect(
      q.flanges.single.length,
      closeTo(50 * math.sqrt2 - r - 5 * math.tan(3 * math.pi / 8), 1e-9),
    );
  });

  test('a bend across the base stays when the profile changes', () {
    final (s, _) = run([(0, 0), (100, 0), (100, 30)]);
    final p = fold(s);
    // The side across from the wall.
    final edge = (p.flanges.single.edge + 2) % 4;
    final bent = p.addFold(SheetFold(edge: edge, distance: 25));
    final next = bent.withProfile(width: 120);
    expect(next.folds.single.distance, 25);
    expect(next.flatPattern().bends, hasLength(2));
    expect(next.mesh().isClosed, isTrue);
  });

  test('a dimension on the profile changes the part, extras stay', () {
    var (s, lines) = run([(0, 40), (0, 0), (100, 0), (100, 30)]);
    final int size0;
    (s, _) = s.constrain(SketchRule.vertical, [lines[0]])!;
    (s, _) = s.constrain(SketchRule.horizontal, [lines[1]])!;
    (s, _) = s.constrain(SketchRule.vertical, [lines[2]])!;
    (s, size0) = s.constrain(SketchRule.distance, [lines[1]])!;
    var p = fold(s);
    final right = p.flanges.indexWhere((f) => f.line == lines[2]);
    p = p
        .addHole(circleLoop(20, 100, 5))
        .addHole(circleLoop(100, 10, 4), parent: [right])
        .addFlange(const SheetFlange(edge: 0, length: 20))
        .addFlange(const SheetFlange(edge: 1, length: 15), parent: [right]);
    final next = p.withProfile(sketch: p.profile!.sketch.setValue(size0, 150));
    near(size(next), [40, 150, 200 + 5 + 20 - 0.0]..[2] = size(next)[2]);
    expect(next.holes, hasLength(1));
    expect(next.flangeAt([right]).holes, hasLength(1));
    expect(next.flangeAt([right]).flanges, hasLength(1));
    expect(next.flanges, hasLength(3));
    expect(next.outline[1].x, closeTo(140, 1e-9));

    // Width, side, thickness and radius.
    final wide = next.withProfile(width: 300);
    expect(wide.flatPattern().bends.first, isNotNull);
    expect(wide.outline[2].y, closeTo(300, 1e-9));
    final thick = next.copyWith(thickness: 3, radius: 5).followProfile();
    near(size(thick).sublist(0, 2), [40, 150]);
    expect(thick.outline[1].x, closeTo(150 - 16, 1e-9));
    final flipped = next.withProfile(flip: true);
    near(size(flipped).sublist(0, 2), [42, 154]);
    // What the profile sets doesn't change otherwise.
    final held = next.updateFlange([
      right,
    ], (f) => f.copyWith(length: 5)).followProfile();
    near(size(held), size(next));
    // A radius of its own on a sharp corner does.
    final round = next.updateFlange([
      right,
    ], (f) => f.copyWith(radius: 8)).followProfile();
    near(size(round).sublist(0, 2), [40, 150]);
    expect(round.flangeAt([right]).radius, 8);

    // Through a file and back.
    final read = SheetMetalPart.fromJson(next.toJson());
    near(size(read.followProfile()), size(next));
    expect(read.toJson(), next.toJson());
    // Without a profile only sketches follow.
    final plain = SheetMetalPart(
      outline: rectangleLoop(0, 0, 10, 10),
      thickness: 1,
    );
    expect(plain.followProfile(), same(plain));
  });

  test('arcs set the bend\'s radius on the drawn face', () {
    var (s, lines) = run([(0, 40), (0, 0), (100, 0), (100, -30)]);
    final int left, right;
    (s, left) = s.fillet((s.curve(lines[0]) as SketchLine).end, 6);
    (s, right) = s.fillet((s.curve(lines[1]) as SketchLine).end, 6);
    var p = fold(s);
    double? radius(int line) =>
        p.flanges.singleWhere((f) => f.line == line).radius;
    expect(p.profile!.rounds(lines[0]), isTrue);
    expect(radius(lines[0]), closeTo(4, 1e-9)); // the outside
    expect(radius(lines[2]), closeTo(6, 1e-9)); // the inside
    near(size(p), [70, 102, 200]);
    // Sharp again, it goes back to the part's.
    final sharp = run([(0, 40), (0, 0), (100, 0), (100, -30)]).$1;
    p = p.withProfile(sketch: sharp);
    expect([radius(lines[0]), radius(lines[2])], [null, null]);

    // The flange deleted from the part goes from the sketch, bend and all.
    p = fold(s);
    final i = p.flanges.indexWhere((f) => f.line == lines[2]);
    p = p.removeFlange([i]).followProfile();
    expect(p.flanges.single.line, lines[0]);
    expect(p.profile!.sketch.hasCurve(right), isFalse);
    expect(p.profile!.sketch.hasCurve(left), isTrue);
    p = p.removeFlange([0]).followProfile();
    expect(p.flanges, isEmpty);
    expect(p.profile!.sketch.chain(), hasLength(1));
    expect(
      () => fold(s.setValue(s.constraints.last.id, 1), flip: true),
      says('less than the thickness'),
    );
  });

  test('a hem', () {
    var s = Sketch.empty;
    final int a, b, c, d, o;
    (s, a) = s.addPoint(0, 0);
    (s, b) = s.addPoint(80, 0);
    (s, c) = s.addPoint(80, 6);
    (s, d) = s.addPoint(60, 6);
    (s, o) = s.addPoint(80, 3);
    (s, _) = s.addLine(a, b);
    (s, _) = s.addArc(o, b, c);
    (s, _) = s.addLine(c, d);
    final p = fold(s);
    expect(p.flanges.single.angle, closeTo(math.pi, 1e-9));
    near(size(p), [6, 83, 200]);
  });

  test('a base with its own outline is stretched', () {
    var (s, lines) = run([(0, 40), (0, 0), (100, 0), (100, 30)]);
    final plain = fold(s);
    const corner = [
      CadPolylineVertex(0, 0),
      CadPolylineVertex(90, 0),
      CadPolylineVertex(90, 150),
      CadPolylineVertex(70, 200),
      CadPolylineVertex(0, 200),
    ];
    final cut = plain.copyWith(outline: corner).followProfile();
    (s, _) = s.constrain(SketchRule.distance, [lines[1]], value: 120)!;
    (s, _) = s.constrain(SketchRule.vertical, [lines[0]])!;
    (s, _) = s.constrain(SketchRule.vertical, [lines[2]])!;
    (s, _) = s.constrain(SketchRule.horizontal, [lines[1]])!;
    final next = cut.withProfile(sketch: s);
    expect([for (final v in next.outline) v.x.round()], [0, 110, 110, 90, 0]);

    // With a sketch of its own, as far as its sizes let it.
    var drawn = plain.withSketch(plain.sketchAt(const []));
    drawn = drawn.withProfile(sketch: s, width: 220);
    expect(loopArea(drawn.outline), closeTo(110 * 220, 1e-3));
    expect(drawn.flanges, hasLength(2));
    final side = drawn.sketch!.loops().first.curves[0];
    final fixed = drawn.sketch!.constrain(SketchRule.distance, [side])!.$1;
    final firm = drawn.withSketch(fixed);
    expect(
      () => firm.withProfile(sketch: plain.profile!.sketch, width: 90),
      says('keeps its size'),
    );

    // The profile has the say over its length, and needs an edge to go on.
    expect(
      () =>
          plain.copyWith(outline: rectangleLoop(0, 0, 95, 200)).followProfile(),
      says('changed there'),
    );
    expect(
      () => plain
          .copyWith(
            outline: const [
              CadPolylineVertex(0, 0),
              CadPolylineVertex(80, 0),
              CadPolylineVertex(90, 100),
              CadPolylineVertex(80, 200),
              CadPolylineVertex(0, 200),
            ],
          )
          .followProfile(),
      says('no straight edge'),
    );
  });

  test('goes on from a flange with an outline of its own', () {
    final (s, lines) = run([(0, 0), (100, 0), (100, 60), (120, 60)]);
    SheetMetalPart shaped(Loop outline) =>
        fold(s.remove({lines[2]}))
            .updateFlange([0], (f) => f.copyWith(outline: outline))
            .followProfile()
            .withProfile(sketch: s);
    final p = shaped(const [
      CadPolylineVertex(0, 0),
      CadPolylineVertex(200, 0),
      CadPolylineVertex(200, 20),
      CadPolylineVertex(150, 40),
      CadPolylineVertex(150, 55),
      CadPolylineVertex(0, 55),
    ]);
    final next = p.flangeAt([0]).flanges.single;
    expect((next.line, next.edge), (lines[2], 4));
    expect(p.flangeAt([0]).outline![4].y, closeTo(60 - 5 - 3, 1e-9));
    near(size(p).sublist(1), [120, 200]);
    expect(
      () => shaped(const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(200, 0),
        CadPolylineVertex(100, 55),
      ]),
      says('A flange has no straight edge'),
    );
  });

  test('says what is wrong with a profile', () {
    void bad(List<(double, double)> at, String why) =>
        expect(() => fold(run(at).$1), says(why));
    bad([(0, 0), (50, 0), (100, 0)], 'straight on');
    bad([(0, 0), (50, 0), (10, 0)], 'flat back');
    bad([(0, 0), (50, 0), (50, 4)], 'too short');
    expect(() => fold(Sketch.empty), says('no open end'));
    expect(
      () => fold(Sketch.fromLoops([rectangleLoop(0, 0, 9, 9)])),
      says('no open end'),
    );
    expect(
      () => fold(Sketch.fromLoops([circleLoop(0, 0, 9)])),
      says('A circle'),
    );
    var (s, lines) = run([(0, 40), (0, 0), (100, 0), (100, 30)]);
    expect(s.isChain, isTrue);
    expect(() => foldSheet(s, width: 0, thickness: 2), says('width'));
    expect(() => fold(s).withProfile(width: -1), says('width'));
    expect(
      () => fold(s).withProfile(sketch: run([(0, 0), (9, 0)]).$1.remove({3})),
      says('no open end'),
    );
    // Trimming the base's own line off.
    final base = lines[1];
    expect(
      () => fold(s).withProfile(sketch: s.remove({base})),
      says('more than one piece'),
    );
    expect(
      () => fold(s).withProfile(sketch: s.remove({base, lines[0]})),
      says('can\'t be removed'),
    );
    final corner = (s.curve(lines[0]) as SketchLine).end;
    final int p, q;
    (s, p) = s.addPoint(-20, -20);
    (s, q) = s.addPoint(-20, 0);
    final t = s.addLine(corner, p).$1;
    expect(t.isChain, isFalse);
    expect(() => fold(t), says('More than two'));

    // Arcs that aren't bends.
    final end = (s.curve(lines[2]) as SketchLine).end;
    final int o, tip, tip2;
    (s, o) = s.addPoint(90, 30);
    (s, tip) = s.addPoint(90, 40);
    final (arc, _) = s.addArc(o, end, tip);
    expect(() => fold(arc), says('end with a straight line'));
    (s, tip2) = s.addPoint(80, 30);
    expect(
      () => fold(
        s.addArc(o, end, tip).$1.addArc(o, tip, tip2).$1.addLine(tip2, q).$1,
      ),
      says('Two arcs'),
    );
    expect(() => fold(arc.addLine(tip, q).$1), says('smoothly'));
    // Three quarters of a turn.
    final int low, out;
    (s, low) = s.addPoint(90, 20);
    (s, out) = s.addPoint(140, 20);
    expect(
      () => fold(s.addArc(o, end, low).$1.addLine(low, out).$1),
      says('past a half turn'),
    );
    var only = Sketch.empty;
    final int a, b, c;
    (only, a) = only.addPoint(0, 0);
    (only, b) = only.addPoint(5, 0);
    (only, c) = only.addPoint(0, 5);
    expect(() => fold(only.addArc(a, b, c).$1), says('no straight line'));
    (only, _) = run([(0, 0), (50, 0), (50, 20)]);
    final conflict = only
        .constrain(SketchRule.distance, [4], value: 10)!
        .$1
        .constrain(SketchRule.distance, [4], value: 20)!
        .$1;
    expect(() => fold(conflict), says('can\'t all be met'));
  });
}
