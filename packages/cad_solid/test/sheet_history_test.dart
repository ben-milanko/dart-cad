import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

SheetMetalPart plate() => SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  rule: const KFactorRule(0.4),
);

String text(SheetMetalPart p) => jsonEncode(p.toJson());

const louvre = SheetLouvre(
  x: 55,
  y: 25,
  length: 40,
  width: 16,
  depth: 5,
  angle: math.pi / 3,
);

void main() {
  /// Applies [change] to what [h] makes, checking that the history then
  /// makes the changed part.
  SheetHistory edit(
    SheetHistory h,
    SheetMetalPart Function(SheetMetalPart) change, {
    int? count,
  }) {
    final before = h.build(count: count);
    final after = change(before.part);
    final next = h.edited(before, after, count: count);
    final added = next.steps.length - h.steps.length;
    expect(
      text(next.build(count: count == null ? null : count + added).part),
      text(after),
    );
    return next;
  }

  final hole = circleLoop(20, 20, 5);
  const wall = SheetFlange(edge: 1, length: 30);

  /// Base 0, wall 1, hole 2, a lip 3 on the wall, a hole 4 in the wall.
  SheetHistory bracket() {
    var h = SheetHistory.of(plate());
    h = edit(h, (p) => p.addFlange(wall));
    h = edit(h, (p) => p.addHole(hole));
    h = edit(
      h,
      (p) => p.addFlange(const SheetFlange(edge: 2, length: 15), parent: [0]),
    );
    return edit(h, (p) => p.addHole(circleLoop(30, 12, 3), parent: [0]));
  }

  List<int> ids(SheetHistory h) => [for (final s in h.steps) s.id];

  test('lists a part\'s features, and makes it again', () {
    final part = bracket().build().part.addForm(louvre);
    final h = SheetHistory.of(part);
    expect(
      [for (final s in h.steps) s.shape.runtimeType],
      [BaseShape, HoleShape, FormShape, FlangeShape, HoleShape, FlangeShape],
    );
    expect([for (final s in h.steps) s.on], [null, 0, 0, 0, 3, 3]);
    final b = h.build();
    expect(text(b.part), text(part));
    expect(b.errors, isEmpty);
    expect(b.places[5]!.path, [0, 0]);
    expect(b.places[2], (path: b.places[0]!.path, index: 0));
    expect(b.pieceAt([0, 0]), 5);
  });

  test('knows where each feature is', () {
    final h = bracket();
    final b = h.build();
    final [under, over] = b.outline(h.step(2));
    expect(under.first, under.last);
    expect(under.every((p) => p.z == 0), isTrue);
    expect(over.every((p) => p.z == 2), isTrue);
    // The wall stands at the end of the plate, and lies flat unfolded.
    expect(b.outline(h.step(4)).first.first.z, greaterThan(10));
    expect(b.outline(h.step(4), fold: 0).first.first.z, closeTo(0, 1e-9));
    expect(b.outline(h.step(1)).first, hasLength(5));
    expect(h.suppress(2, true).build().outline(h.step(2)), isEmpty);
    final louvred = SheetHistory.of(plate().addForm(louvre));
    expect(louvred.build().outline(louvred.steps.last), hasLength(2));
  });

  test('puts what is done to the part in order', () {
    var h = bracket();
    expect(ids(h), [0, 1, 2, 3, 4]);
    expect([for (final s in h.steps) s.on], [null, 0, 0, 1, 1]);
    // In place.
    h = edit(h, (p) => p.copyWith(thickness: 1.5));
    h = edit(h, (p) => p.updateFlange([0, 0], (f) => f.copyWith(length: 20)));
    h = edit(h, (p) => p.copyWith(holes: [circleLoop(20, 20, 6)]));
    expect(ids(h), [0, 1, 2, 3, 4]);
    expect((h.step(3).shape as FlangeShape).flange.length, 20);
    // Removing.
    expect(ids(edit(h, (p) => p.copyWith(holes: const []))), [0, 1, 3, 4]);
    expect(ids(edit(h, (p) => p.removeFlange([0]))), [0, 2]);
    // One of several, with the others still told apart.
    h = edit(h, (p) => p.addFlange(const SheetFlange(edge: 3, length: 25)));
    h = edit(h, (p) => p.removeFlange([0]));
    expect(ids(h), [0, 2, 5]);
    // A flange that comes with more on it.
    h = edit(
      h,
      (p) => p.addFlange(
        SheetFlange(
          edge: 1,
          length: 60,
          holes: [circleLoop(15, 15, 4)],
          forms: const [louvre],
          flanges: const [SheetFlange(edge: 2, length: 15)],
        ),
      ),
    );
    expect([for (final s in h.steps.skip(3)) s.on], [0, 6, 6, 6]);
  });

  test('a jog takes the steps beyond it along', () {
    var h = SheetHistory.of(plate());
    h = edit(h, (p) => p.addHole(circleLoop(90, 30, 3)));
    h = h.rename(1, ' Cable ');
    h = edit(h, (p) => p.addHole(hole));
    h = edit(
      h,
      (p) => p.addJog(
        const SheetFlange(
          edge: 1,
          length: 20,
          jog: 10,
          position: FlangePosition.materialInside,
        ),
      ),
    );
    expect(ids(h), [0, 2, 3, 1]);
    expect(h.steps.last.on, 3);
    expect(h.steps.last.name, 'Cable');
  });

  test('a bend across a piece leaves what is on it in place', () {
    const fold = SheetFold(edge: 3, distance: 20);
    // The hole is in the way of the bend until it moves.
    expect(
      () => bracket().build().part.addFold(fold).mesh(),
      throwsA(isA<SheetMetalException>()),
    );
    var h = bracket().reshape(2, HoleShape(circleLoop(8, 20, 4)));
    h = edit(h, (p) => p.addFold(fold));
    expect((h.steps.last.id, h.steps.last.on), (5, 0));
    final was = h.build();
    h = h.edited(
      was,
      was.part.addFold(const SheetFold(edge: 2, distance: 11), parent: [0]),
    );
    // In the way too: the hole in the wall.
    expect(h.build().errors.keys, [6]);
    h = h.reshape(6, FoldShape(const SheetFold(edge: 2, distance: 6)));
    expect(ids(h), [0, 1, 2, 3, 4, 5, 6]);

    // What the bend turned up, and the hole on it.
    final b = h.build();
    for (final id in [2, 5]) {
      final lines = b.outline(h.step(id));
      expect(lines, hasLength(2));
      expect(
        lines.expand((l) => l).map((p) => p.z),
        everyElement(isNonNegative),
      );
      expect(
        lines[0].map((p) => p.z).reduce(math.max),
        greaterThan(5),
        reason: '$id stands up',
      );
      final (p, q) = (lines[0].first, lines[1].first);
      expect((q - p).length, closeTo(2, 1e-9));
    }

    // Changed and removed through the part.
    h = edit(h, (p) => p.copyWith(folds: [fold.copyWith(distance: 25)]));
    expect((h.step(5).shape as FoldShape).fold.distance, 25);
    h = edit(h, (p) => p.copyWith(folds: const []));
    expect(ids(h), [0, 1, 2, 3, 4, 6]);

    final again = SheetHistory.fromJson(jsonDecode(jsonEncode(h.toJson())));
    expect(text(again.build().part), text(h.build().part));
    // With a wall that has one already.
    final whole = edit(
      h,
      (p) => p.addFlange(
        const SheetFlange(
          edge: 2,
          length: 30,
          startInset: 5,
          endInset: 60,
          folds: [SheetFold(edge: 2, distance: 10)],
        ),
      ),
    );
    expect(whole.steps.last.shape, isA<FoldShape>());
    final bent = SheetHistory.of(plate().addFold(fold));
    expect(bent.steps.last.shape, isA<FoldShape>());

    // A bend left out stays on its line, until that goes.
    var part = bent.suppress(1, true);
    final sketch = part.build().part.sketchAt(const []);
    final loops = sketch.loops().first.curves;
    part = edit(part, (p) => p.withSketch(sketch));
    expect((part.step(1).shape as FoldShape).fold.edge, 3);
    final build = part.build();
    final cut = build.part.sketchAt(const []);
    expect(cut.loops().first.curves, loops);
    expect(
      part
          .reshape(1, FoldShape(const SheetFold(edge: -1, distance: 5)))
          .suppress(1, false)
          .build()
          .errors,
      {1: 'The edge it was on is gone'},
    );
  });

  test('leaves out and puts back', () {
    var h = bracket();
    final whole = text(h.build().part);
    h = h.suppress(1, true);
    final b = h.build();
    expect(b.part.flanges, isEmpty);
    expect(b.part.holes, hasLength(1));
    expect(b.places.keys, unorderedEquals([0, 2]));
    expect(b.errors, isEmpty);
    // Still there after an edit.
    h = edit(h, (p) => p.addHole(circleLoop(50, 40, 4)));
    expect(ids(h), [0, 1, 2, 3, 4, 5]);
    h = h.remove(5).suppress(1, false);
    expect(text(h.build().part), whole);
  });

  test('goes back to an earlier step, and on from there', () {
    var h = bracket();
    expect(h.build(count: 1).part.flanges, isEmpty);
    expect(h.build(count: 2).part.holes, isEmpty);
    h = edit(h, (p) => p.addHole(circleLoop(80, 20, 4)), count: 2);
    expect(ids(h), [0, 1, 5, 2, 3, 4]);
    expect(h.build().part.holes, hasLength(2));
  });

  test('moves a step no further than it can go', () {
    final h = bracket();
    expect(h.range(0), (0, 0));
    expect(h.range(1), (1, 2));
    expect(h.range(2), (1, 4));
    expect(h.range(3), (2, 4));
    expect(ids(h.move(3, 0)), [0, 1, 3, 2, 4]);
    expect(ids(h.move(1, 9)), [0, 2, 1, 3, 4]);
    expect(ids(h.move(2, 4)), [0, 1, 3, 4, 2]);
    expect(ids(h.move(0, 3)), ids(h));
    expect(h.family(1), {1, 3, 4});
    expect(ids(h.remove(1)), [0, 2]);
  });

  test('says which steps no longer fit, and makes the rest', () {
    var h = bracket();
    // Too short for its bend.
    h = h.reshape(1, FlangeShape(wall.copyWith(length: 1)));
    var b = h.build();
    expect(b.errors.keys, [1]);
    expect(b.errors[1], isNotEmpty);
    expect(b.places.keys, unorderedEquals([0, 2]));
    // An edge that isn't there.
    h = h.reshape(1, FlangeShape(wall.copyWith(edge: -1)));
    b = h.build();
    expect(b.errors[1], 'The edge it was on is gone');
    h = h.reshape(1, FlangeShape(wall));
    expect(h.build().errors, isEmpty);
    // Nothing to stand on.
    h = h.reshape(0, BaseShape(plate().copyWith(rule: const KFactorRule(-50))));
    b = h.build();
    expect(b.errors.keys, contains(1));
  });

  test('keeps flanges on their lines when the base is drawn again', () {
    var h = SheetHistory.of(plate());
    h = edit(h, (p) => p.withSketch(p.sketchAt(const [])));
    h = edit(h, (p) => p.addFlange(wall));
    h = edit(h, (p) => p.addFlange(const SheetFlange(edge: 3, length: 30)));
    h = h.suppress(1, true);
    final before = h.build().part.sketch!;
    final base = before.loops().first.curves;
    // Cut the corner between edges 0 and 1, so that the edges after it get
    // other numbers.
    final corner = (before.curve(base[0]) as SketchLine).end;
    final (after, _) = before.fillet(corner, 5);
    h = edit(h, (p) => p.withSketch(after));
    final lines = after.loops().first.curves;
    expect(
      (h.step(1).shape as FlangeShape).flange.edge,
      lines.indexOf(base[1]),
    );
    expect(h.suppress(1, false).build().errors, isEmpty);
    // A line that is gone.
    final odd = h.reshape(1, FlangeShape(wall.copyWith(edge: 99)));
    final again = edit(odd, (p) => p.withSketch(before));
    expect((again.step(1).shape as FlangeShape).flange.edge, -1);
  });

  test('a profile drives the steps that come from it', () {
    var s = Sketch.empty;
    final points = <int>[], lines = <int>[];
    for (final (x, y) in [
      (0.0, 40.0),
      (0.0, 0.0),
      (100.0, 0.0),
      (100.0, 30.0),
      (120.0, 30.0),
    ]) {
      final int p;
      (s, p) = s.addPoint(x, y);
      points.add(p);
    }
    for (var i = 1; i < points.length; i++) {
      final int l;
      (s, l) = s.addLine(points[i - 1], points[i]);
      lines.add(l);
    }
    final folded = foldSheet(s, width: 60, thickness: 2);
    var h = SheetHistory.of(folded);
    SheetFlange made(SheetHistory h, int id) =>
        (h.step(id).shape as FlangeShape).flange;
    expect(h.steps, hasLength(4));
    expect(text(h.build().part), text(folded));

    // A thicker sheet leaves less of the lines between its bends.
    final length = made(h, 1).length;
    h = edit(h, (p) => p.copyWith(thickness: 3).followProfile());
    expect(h.build().part.profile!.lines, lines.toSet());
    expect(made(h, 1).length, isNot(length));

    // One left out doesn't lose its line.
    final whole = text(h.build().part);
    final left = h.steps.lastWhere((s) => s.shape is FlangeShape).id;
    h = h.suppress(left, true);
    expect(h.build().part.flanges, isNotEmpty);
    expect(h.build().part.profile!.lines, hasLength(4));
    final out = h.build();
    expect(
      () => h.edited(out, out.part.withProfile(width: 80)),
      throwsA(isA<SheetMetalException>()),
    );
    h = edit(h, (p) => p.addHole(circleLoop(50, 30, 4)));
    h = h.remove(h.steps.last.id).suppress(left, false);
    expect(text(h.build().part), whole);

    // One deleted does, also with another left out.
    final other = h.steps.firstWhere(
      (s) => s.id != left && h.family(s.id).length == 1,
    );
    h = h.suppress(other.id, true).remove(left);
    expect(h.build().errors, isEmpty);
    h = h.suppress(other.id, false);
    final b = h.build();
    expect(b.part.profile!.lines, hasLength(h.steps.length));
    expect(b.errors, isEmpty);
    // Flanges that aren't from the profile leave it alone.
    h = edit(h, (p) => p.addFlange(const SheetFlange(edge: 0, length: 20)));
    h = h.remove(h.steps.last.id);
    expect(h.build().part.profile!.lines, hasLength(h.steps.length));

    // Nor does a base that no longer suits the profile stop a deletion.
    final base = (h.steps.first.shape as BaseShape).part;
    h = h.reshape(0, BaseShape(base.copyWith(outline: circleLoop(50, 30, 20))));
    final last = h.steps.lastWhere((s) => s.shape is FlangeShape).id;
    expect(ids(h.remove(last)), isNot(contains(last)));
  });

  test('steps in a group go together', () {
    var h = SheetHistory.of(plate());
    SheetStep dot(int id, double x) => SheetStep(
      id: id,
      on: 0,
      group: 7,
      name: 'Vents',
      shape: HoleShape(circleLoop(x, 40, 3)),
      sizes: [if (id == 1) const SheetSize('Pitch', 10)],
    );
    h = SheetHistory([
      ...h.steps,
      dot(1, 20),
      dot(2, 30),
      dot(3, 40),
      SheetStep(id: 4, on: 0, shape: FlangeShape(wall)),
    ]);
    expect([for (final s in h.run(2)) s.id], [1, 2, 3]);
    expect([for (final s in h.run(4)) s.id], [4]);
    expect(h.range(2), (1, 2));
    expect(ids(h.move(3, 9)), [0, 4, 1, 2, 3]);
    expect(ids(h.move(4, 0)), [0, 4, 1, 2, 3]);
    expect(h.rename(2, 'Slots').run(1).every((s) => s.name == 'Slots'), isTrue);
    expect(h.suppress(1, true).build().part.holes, hasLength(2));
    expect(h.suppress(1, true, all: true).build().part.holes, isEmpty);
    expect(ids(h.remove(2)), [0, 1, 3, 4]);
    expect(ids(h.remove(2, all: true)), [0, 4]);
    final back = SheetHistory.fromJson(jsonDecode(jsonEncode(h.toJson())));
    expect(back.run(1), hasLength(3));
    expect(back.step(1).sizes.single.name, 'Pitch');
  });

  test('is saved and read back', () {
    var h = bracket().rename(1, 'Wall').suppress(2, true);
    h = edit(h, (p) => p.addForm(louvre));
    h = SheetHistory([
      ...h.steps,
      const SheetStep(
        id: 9,
        on: 1,
        name: 'Gusset 1',
        shape: OtherShape('gusset', data: {'a': 1}),
        sizes: [
          SheetSize('Length', 20, expression: 'L/2'),
          SheetSize('Angle', math.pi),
        ],
      ),
    ]);
    final json = jsonEncode(h.toJson());
    final back = SheetHistory.fromJson(jsonDecode(json));
    expect(jsonEncode(back.toJson()), json);
    expect(back.steps.last.sizes.first.expression, 'L/2');
    expect(back.steps.last.isPiece, isFalse);
    expect(text(back.build().part), text(h.build().part));
    // Sizes describe what came in, so they go when it changes.
    expect(back.reshape(9, const HoleShape([])).steps.last.sizes, isEmpty);
    expect(back.rename(9, 'x').steps.last.sizes, hasLength(2));

    // In a drawing, beside one without a history.
    expect(PartSource.sheetHistory(h).id, hasLength(32));
    final source = PartSource.sheetHistory(h, id: 'a');
    final read = PartSource.decode(source.encode())!;
    expect(text(read.sheetMetal!), text(h.build().part));
    expect(read.sheetHistory!.step(1).name, 'Wall');
    final plain = PartSource.sheetMetal(h.build().part);
    expect(text(plain.sheetMetal!), text(h.build().part));
    expect(PartSource.solids(const []).sheetHistory, isNull);
  });

  test('refuses a damaged history', () {
    final good = bracket().toJson();
    Map<String, Object?> broken(void Function(List<Object?>) f) {
      final m = jsonDecode(jsonEncode(good)) as Map<String, Object?>;
      f(m['steps'] as List);
      return m;
    }

    for (final f in <void Function(List<Object?>)>[
      (s) => s.clear(),
      (s) => s.removeAt(0),
      (s) => s.removeAt(1),
      (s) => (s[2] as Map)['id'] = 1,
      (s) => (s[2] as Map)['on'] = 2,
      (s) => (s[2] as Map)['item'] = 4,
      (s) => ((s[1] as Map)['item'] as Map)['position'] = 'nowhere',
      (s) => (s[0] as Map)['suppressed'] = true,
    ]) {
      expect(() => SheetHistory.fromJson(broken(f)), throwsFormatException);
    }
    expect(() => SheetHistory.fromJson(3), throwsFormatException);
  });

  test('a bend across a piece lies flat in a part shown unfolded', () {
    final bent = SheetHistory.of(
      plate().addFold(const SheetFold(edge: 3, distance: 20)),
    );
    final h = SheetHistory([
      ...bent.steps,
      const SheetStep(id: 9, on: 0, shape: UnfoldShape()),
    ]);
    final flat = h.build();
    expect(flat.part.folds.single.unbent, isTrue);
    expect(flat.part.mesh().bounds.$2.z, closeTo(2, 1e-9));
    final next = h.edited(
      flat,
      flat.part.copyWith(
        folds: [flat.part.folds.single.copyWith(distance: 30)],
      ),
    );
    final fold = (next.step(1).shape as FoldShape).fold;
    expect((fold.distance, fold.unbent), (30, false));
  });

  test('finds the step that made what is at a point', () {
    final part =
        SheetMetalPart(
              outline: rectangleLoop(0, 0, 100, 60),
              thickness: 2,
              radius: 3,
            )
            .addFlange(const SheetFlange(edge: 1, length: 40))
            .addHole(circleLoop(50, 40, 5))
            .addHole(circleLoop(30, 15, 3), parent: const [0])
            .addForm(louvre.moved((v) => v, 0))
            .addFold(const SheetFold(edge: 3, distance: 15, down: true))
            .addFlange(
              const SheetFlange(edge: 2, length: 12, jog: 9),
              parent: const [0],
            );
    final h = SheetHistory.of(part);
    final b = h.build();
    expect(b.errors, isEmpty);
    int idOf(bool Function(SheetShape) test) =>
        h.steps.firstWhere((s) => test(s.shape)).id;
    final wall = h.steps.firstWhere((s) => s.shape is FlangeShape).id;
    final jog = idOf((s) => s is FlangeShape && s.flange.jog != null);
    expect(b.stepAt(const CadVec3(50, 55, 2)), 0);
    expect(b.stepAt(const CadVec3(50, 60, 1)), 0, reason: 'its side');
    expect(b.stepAt(const CadVec3(50, 55, 9)), isNull);
    expect(b.stepAt(const CadVec3(55, 40, 1)), idOf((s) => s is HoleShape));
    expect(b.stepAt(const CadVec3(50, 40, 1)), idOf((s) => s is HoleShape));
    expect(b.stepAt(const CadVec3(55, 25, 4)), idOf((s) => s is FormShape));
    // On its outside, halfway round, and on the way down.
    final turn = 5 * math.sqrt1_2;
    expect(b.stepAt(CadVec3(100 + turn, 30, 5 - turn)), wall);
    expect(b.stepAt(const CadVec3(105, 50, 20)), wall);
    final own = part.frameAt(const [0]);
    expect(
      b.stepAt(own.at(33, 15, 1)),
      h.steps.lastWhere((s) => s.shape is HoleShape).id,
    );
    final fold = idOf((s) => s is FoldShape);
    final bend = part.folded().bends.values.firstWhere((b) => b.fold == 0);
    final r = bend.radius + 2;
    expect(
      b.stepAt(
        bend.from.at(5, r * math.sin(0.7), -bend.radius + r * math.cos(0.7)),
      ),
      fold,
    );
    expect(b.stepAt(bend.beyond.frame.at(2, 3, 0)), 0);
    expect(b.stepAt(part.frameAt(const [0, 0]).at(20, 5, 0)), jog);
  });

  group('another edge for a bend', () {
    SheetStep bend(int id, SheetFlange flange, {int on = 0, int? group}) =>
        SheetStep(
          id: id,
          on: on,
          group: group,
          name: 'Bend by edge',
          shape: FlangeShape(flange),
        );
    final base = SheetStep(id: 0, shape: BaseShape(plate()));

    test('has the same sizes and joins the step', () {
      final h = SheetHistory([
        base,
        bend(
          1,
          const SheetFlange(
            edge: 0,
            length: 20,
            angle: 1,
            startInset: 5,
            offset: 3,
          ),
        ),
        SheetStep(id: 2, on: 0, shape: HoleShape(circleLoop(50, 30, 4))),
      ]).withFormula(1, 'length', '10 * 2').withFormula(1, 'startInset', '5+0');
      final next = h.withEdge(1, on: 0, edge: 2, startInset: 10);
      expect([for (final s in next.steps) s.id], [0, 1, 3, 2]);
      expect([for (final s in next.run(3)) s.id], [1, 3]);
      final made = next.step(3);
      expect(made.name, 'Bend by edge');
      // The inset is no longer what its formula gives.
      expect(made.formulas, {'length': '10 * 2'});
      final flange = (made.shape as FlangeShape).flange;
      expect(
        (flange.edge, flange.length, flange.angle, flange.offset),
        (2, 20, 1, 3),
      );
      expect((flange.startInset, flange.endInset), (15, 0));
      final build = next.build();
      expect(build.errors, isEmpty);
      expect(build.part.flanges, hasLength(2));
      expect(SheetHistory.fromJson(next.toJson()).run(1), hasLength(2));
      // And one more.
      expect(next.withEdge(3, on: 0, edge: 1).run(1), hasLength(3));
    });

    test('takes the length of one with its own shape', () {
      final h = SheetHistory([
        base,
        bend(
          1,
          SheetFlange(
            edge: 0,
            length: 1,
            outline: rectangleLoop(0, 0, 100, 25),
          ),
        ),
      ]).withEdge(1, on: 0, edge: 2);
      final flange = h.build().part.flanges.last;
      expect(flange.outline, isNull);
      expect((flange.length, flange.measure), (25, FlangeLength.tangent));
    });

    test('has to be there at that step', () {
      final h = SheetHistory([
        base,
        bend(1, const SheetFlange(edge: 0, length: 20)),
        bend(2, const SheetFlange(edge: 1, length: 20)),
      ]);
      expect(
        () => h.withEdge(1, on: 2, edge: 2),
        throwsA(isA<SheetMetalException>()),
      );
      expect(h.withEdge(2, on: 1, edge: 2).build().errors, isEmpty);
      expect(h.withEdge(2, on: 2, edge: 2).build().errors, isEmpty);
    });
  });
}
