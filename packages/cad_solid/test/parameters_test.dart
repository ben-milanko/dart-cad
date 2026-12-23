import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;

Matcher failsWith(String text) => throwsA(
  isA<FormulaException>().having((e) => e.message, 'message', contains(text)),
);

final names = Parameters.none
    .set('width', '40')
    .set('flange', 'width / 2 - 1.5')
    .set('tilt', '60');

/// A rectangle [w] by 20 from the origin, its width and height given.
(Sketch, int) plate(double w) {
  var s = Sketch.fromLoops([rectangleLoop(0, 0, w, 20)]);
  final lines = s.curves.whereType<SketchLine>().toList();
  SketchLine side(bool Function(SketchPoint, SketchPoint) at) =>
      lines.firstWhere((l) => at(s.point(l.start), s.point(l.end)));
  final low = side((a, b) => a.y == 0 && b.y == 0);
  final left = side((a, b) => a.x == 0 && b.x == 0);
  final int d;
  (s, d) = s.constrain(SketchRule.distance, [low.id])!;
  (s, _) = s.constrain(SketchRule.distance, [left.id])!;
  return (s.solve().sketch, d);
}

SheetHistory history() {
  final (sketch, d) = plate(40);
  final part = SheetMetalPart(
    outline: rectangleLoop(0, 0, 40, 20),
    thickness: 2,
  ).withSketch(sketch.setFormula(d, 'width', 40));
  final edge = part.sketch!.loops().first.loop.indexWhere(
    (v) => v.x == 0 && v.y == 0,
  );
  return SheetHistory([
    SheetStep(id: 0, shape: BaseShape(part)),
    SheetStep(
      id: 1,
      on: 0,
      shape: FlangeShape(SheetFlange(edge: edge, length: 10)),
      sizes: const [SheetSize('Length', 10)],
    ),
    SheetStep(id: 2, on: 0, shape: HoleShape(circleLoop(10, 10, 2))),
  ], parameters: names);
}

SheetHistory again(SheetHistory h) {
  final back = SheetHistory.fromJson(jsonDecode(jsonEncode(h.toJson())));
  expect(jsonEncode(back.toJson()), jsonEncode(h.toJson()));
  return back;
}

void main() {
  test('typing a new name with its formula', () {
    final (f, p) = names.typed(' depth = width + 2 ');
    expect(f, 'depth');
    expect(p.valueOf('depth'), 42);
    expect(names.typed(' width*2 '), ('width*2', names));
    expect(() => names.typed('width = 3'), failsWith('already is'));
    expect(() => names.typed('a = b'), failsWith('no size called b'));
    expect(() => names.typed('b'), failsWith('no size called b'));
  });

  test('two tables become one unless they disagree', () {
    final other = Parameters.none.set('width', '40').set('x', 'width + 1');
    expect(names.joined(other)!.valueOf('x'), 41);
    expect(names.joined(Parameters.none), same(names));
    expect(names.joined(other.set('width', '41')), isNull);
  });

  group('a sketch', () {
    test('follows the names', () {
      final (s, d) = plate(40);
      final f = s.setFormula(d, 'width', 40);
      expect(f.formulas, ['width']);
      expect(f.recalculated(names), same(f));
      final wide = f.recalculated(names.set('width', '50'));
      expect(wide.constraint(d).value, 50);
      expect(loopArea(wide.loops().single.loop), closeTo(1000, 1e-6));
      expect(Sketch.fromJson(wide.toJson()).constraint(d).formula, 'width');
      // One that can't be calculated stays as it is.
      expect(f.recalculated(Parameters.none), same(f));
      expect(f.setValue(d, 45).formulas, isEmpty);
      expect(f.scaled(2).formulas, isEmpty);
      expect(f.withFormulas((f) => '$f*1').formulas, ['width*1']);
      expect(s.withFormulas((f) => 'x'), same(s));
    });

    test('has its angles in degrees, and says when it can\'t be', () {
      var s = Sketch.fromLoops([rectangleLoop(0, 0, 10, 10)]);
      final int a, b, l, d;
      (s, a) = s.addPoint(0, 20);
      (s, b) = s.addPoint(10, 25);
      (s, l) = s.addLine(a, b);
      final low = s.curves.whereType<SketchLine>().first.id;
      (s, d) = s.constrain(SketchRule.angle, [low, l])!;
      s = s.setFormula(d, 'tilt', pi / 3);
      final turned = s.recalculated(names.set('tilt', '45'));
      expect(turned.constraint(d).value, closeTo(pi / 4, 1e-12));
      expect(s.recalculated(names), same(s));
      expect(
        () => s.recalculated(names.set('tilt', '-45')),
        throwsA(isA<SketchException>()),
      );
      (s, _) = s.constrain(SketchRule.parallel, [low, l])!;
      expect(
        () => s.recalculated(names.set('tilt', '30')),
        throwsA(
          isA<SketchException>().having((e) => e.message, 'm', contains('met')),
        ),
      );
    });
  });

  group('sheet metal', () {
    test('every size can be changed by its name', () {
      final f = SheetFlange(
        edge: 0,
        length: 10,
        jog: 5,
        radius: 1,
        relief: const BendRelief(
          shape: ReliefShape.rectangular,
          width: 1,
          depth: 2,
        ),
      );
      final folded = foldSheet(
        Sketch.fromLoops([rectangleLoop(0, 0, 40, 20)]).remove({
          Sketch.fromLoops([rectangleLoop(0, 0, 40, 20)]).curves.last.id,
        }),
        width: 30,
        thickness: 1,
        rule: const KFactorRule(0.4),
      );
      for (final shape in [
        BaseShape(folded),
        FlangeShape(f),
        HoleShape(circleLoop(5, 5, 2)),
        HoleShape(rectangleLoop(1, 1, 5, 5)),
        FormShape(
          SheetStamp(outline: rectangleLoop(1, 1, 5, 5), depth: 2, radius: 1),
        ),
        const FormShape(
          SheetLouvre(x: 1, y: 2, length: 20, width: 5, depth: 2, radius: 1),
        ),
        FoldShape(SheetFold(edge: 0, distance: 5, radius: 1)),
        FormShape(
          SheetBead.straight(x: 1, y: 2, length: 20, width: 5, depth: 2),
        ),
        const StiffenerShape(SheetStiffener(position: 5, width: 4, length: 9)),
      ]) {
        final sizes = sizesOf(shape);
        expect(sizes, isNotEmpty);
        for (final MapEntry(:key, :value) in sizes.entries) {
          final v = (value.value ?? 0) + 0.25;
          expect(
            sizesOf(value.apply(v))[key]!.value,
            closeTo(v, 1e-9),
            reason: key,
          );
        }
      }
      expect(sizesOf(const OtherShape('x')), isEmpty);
      expect(
        () => sizesOf(FlangeShape(f))['endMiter']!.apply(90),
        throwsA(isA<SheetMetalException>()),
      );
      expect(
        () => sizesOf(BaseShape(folded))['width']!.apply(0),
        throwsA(isA<SheetMetalException>()),
      );
    });

    test('follows its table, sketches too', () {
      final h = history()
          .withFormula(1, 'length', 'flange')
          .withFormula(2, 'x', 'width / 4');
      double lengthOf(SheetHistory h) =>
          (h.step(1).shape as FlangeShape).flange.length;
      expect(lengthOf(h), 18.5);
      final wide = again(h).withParameters(names.set('width', '60'));
      expect(lengthOf(wide), 28.5);
      expect(sizesOf(wide.step(2).shape)['x']!.value, 15);
      final part = wide.build().part;
      expect(loopArea(part.outline), closeTo(1200, 1e-6));
      expect(part.flanges.single.length, 28.5);
      expect(wide.recalculated().steps, wide.steps);
      // Another shape's own change doesn't take formulas away.
      final both = wide.edited(wide.build(), part.copyWith(thickness: 1));
      expect(both.step(1).formulas, {'length': 'flange'});
      expect(both.parameters, same(wide.parameters));
    });

    test('the opposite hand keeps its names', () {
      final h = history()
          .withFormula(1, 'length', 'flange')
          .withFormula(2, 'x', 'width / 4');
      final other = again(h.mirrored);
      expect(other.step(1).formulas, {'length': 'flange'});
      final wide = other.withParameters(names.set('width', '60'));
      expect(
        jsonEncode(wide.build().part.toJson()),
        jsonEncode(
          h
              .withParameters(names.set('width', '60'))
              .build()
              .part
              .mirrored
              .toJson(),
        ),
      );
    });

    test('a formula goes when its size is typed', () {
      final h = history().withFormula(1, 'length', 'flange');
      final f = (h.step(1).shape as FlangeShape).flange;
      final other = h.reshape(1, FlangeShape(f.copyWith(angle: 1)));
      expect(other.step(1).formulas, {'length': 'flange'});
      final typed = h.reshape(1, FlangeShape(f.withLength(12)));
      expect(typed.step(1).formulas, isEmpty);
    });

    test('refuses to lose a name in use, but not one that is not', () {
      final h = history().withFormula(1, 'length', 'flange');
      expect(
        () => h.withParameters(names.remove('flange')),
        failsWith('no size called flange'),
      );
      expect(h.withParameters(names.remove('tilt')).parameters.names, [
        'width',
        'flange',
      ]);
      expect(() => h.withFormula(1, 'length', 'x'), failsWith('called x'));
      // Broken before, so no reason to refuse.
      final broken = SheetHistory(h.steps);
      expect(
        broken.withParameters(Parameters.none.set('a', '1')).steps,
        h.steps,
      );
    });

    test('a name is changed everywhere', () {
      final h = history()
          .withFormula(1, 'length', 'width - 1')
          .withNameChanged('width', 'w');
      expect(h.parameters.names, ['w', 'flange', 'tilt']);
      expect(h.step(1).formulas, {'length': 'w - 1'});
      expect((h.step(0).shape as BaseShape).part.sketch!.formulas, ['w']);
      expect(h.step(2).formulas, isEmpty);
      final wide = h.withParameters(h.parameters.set('w', '60'));
      expect(loopArea(wide.build().part.outline), closeTo(1200, 1e-6));
      expect(() => h.withNameChanged('w', 'tilt'), failsWith('already is'));
    });

    test('a left out piece catches up when it is back', () {
      var h = history();
      final build = h.build();
      var s = build.part.sketchAt([0]);
      final int c, r;
      (s, c) = s.addPoint(20, 3);
      (s, _) = s.addCircle(c, 1);
      (s, r) = s.constrain(SketchRule.diameter, [
        s.curves.whereType<SketchCircle>().single.id,
      ])!;
      h = h.edited(
        build,
        build.part.withSketch(s.setFormula(r, 'tilt / 30', 2), path: [0]),
      );
      double size(SheetHistory h) =>
          (h.step(1).shape as FlangeShape).flange.sketch!.constraint(r).value!;
      expect(size(h.withParameters(names.set('tilt', '90'))), 3);
      final out = h.suppress(1, true).withParameters(names.set('tilt', '90'));
      expect(size(out), 2);
      expect(size(out.suppress(1, false)), 3);
      expect(size(h.withNameChanged('tilt', 't')), 2);
      // Too large a hole: it stays as it was.
      final huge = out.withParameters(names.set('tilt', '-60'));
      expect(huge.suppress(1, false).step(1).suppressed, isFalse);
    });

    test('a hole can\'t have no size', () {
      expect(
        () => sizesOf(HoleShape(circleLoop(0, 0, 1)))['width']!.apply(0),
        throwsA(isA<SheetMetalException>()),
      );
    });

    test('a profile follows', () {
      var s = Sketch.empty;
      final int a, b, c, l, m, d;
      (s, a) = s.addPoint(0, 0);
      (s, b) = s.addPoint(40, 0);
      (s, c) = s.addPoint(40, 20);
      (s, l) = s.addLine(a, b);
      (s, m) = s.addLine(b, c);
      (s, _) = s.constrain(SketchRule.horizontal, [l])!;
      (s, _) = s.constrain(SketchRule.vertical, [m])!;
      (s, d) = s.constrain(SketchRule.distance, [m])!;
      final part = foldSheet(
        s.setFormula(d, 'flange', 18.5).solve().sketch,
        width: 30,
        thickness: 1,
      );
      final h = SheetHistory(
        SheetHistory.of(part).steps,
        parameters: names,
      ).withFormula(0, 'width', 'width');
      expect(h.build().part.profile!.width, 40);
      final next = h.withParameters(names.set('width', '60'));
      final made = next.build().part;
      expect(made.profile!.width, 60);
      expect(made.profile!.sketch.constraint(d).value, 28.5);
      expect(
        made.flanges.single.length - h.build().part.flanges.single.length,
        closeTo(10, 1e-6),
      );
      expect(
        next
            .withNameChanged('flange', 'f')
            .build()
            .part
            .profile!
            .sketch
            .formulas,
        ['f'],
      );
      expect(
        () => h.withParameters(names.set('flange', '-1')),
        throwsA(isA<SheetMetalException>()),
      );
    });
  });

  group('solids', () {
    SolidFeature box(double l, {CadVec3 at = CadVec3.zero}) => SolidFeature(
      kind: SolidKind.box,
      sizes: {SolidSize.length: l, SolidSize.width: 10, SolidSize.height: 10},
      position: at,
    );

    test('a plain number takes the place of a formula', () {
      final f = box(10).withFormula('length', 'flange', names);
      expect(f.formulas, {'length': 'flange'});
      final plain = f.withFormula('length', '18.5', names);
      expect(plain.formulas, isEmpty);
      expect(plain.sizes[SolidSize.length], 18.5);
    });

    test('follow the names', () {
      final (s, d) = plate(40);
      final plateUp = SolidFeature(
        kind: SolidKind.extrusion,
        sizes: const {SolidSize.height: 5, SolidSize.taper: 0},
      ).withSketch(s.setFormula(d, 'width', 40));
      final f = SolidFeature(
        kind: SolidKind.union,
        sizes: const {},
        parts: [
          plateUp.withFormula('taper', 'tilt / 60', names),
          box(10)
              .withFormula('length', 'flange', names)
              .withFormula('z', 'width / 8', names)
              .withFormula('rotationZ', 'tilt', names),
        ],
      ).fitted();
      expect(f.parts[1].rotation.z, closeTo(pi / 3, 1e-12));
      expect(f.recalculated(names), same(f));
      expect(f.allFormulas, hasLength(5));
      final back = SolidFeature.fromJson(jsonDecode(jsonEncode(f.toJson())));
      final wide = back.recalculated(names.set('width', '60')).fitted();
      expect(wide.parts[1].sizes[SolidSize.length], 28.5);
      expect(wide.parts[1].position.z, 7.5);
      expect(loopArea(wide.parts[0].outline), closeTo(1200, 1e-6));
      expect(f.recalculated(Parameters.none), same(f));
      expect(f.withFormulas((_) => '1').allFormulas, everyElement('1'));
      expect(f.withoutFormulas().allFormulas, isEmpty);
      expect(box(1).withFormulas((_) => '1'), isA<SolidFeature>());
      expect(box(1).withoutFormulas().allFormulas, isEmpty);
      expect(
        () => f.recalculated(names.set('width', '-1')),
        throwsA(isA<SolidException>()),
      );
    });

    test('every number can be changed by its name', () {
      final loft = SolidFeature(
        kind: SolidKind.loft,
        sizes: const {},
        sections: [
          (outline: rectangleLoop(0, 0, 10, 10), height: 0),
          (outline: rectangleLoop(0, 0, 5, 5), height: 10),
        ],
      );
      for (final f in [box(5), loft]) {
        for (final MapEntry(:key, :value) in f.numbers.entries) {
          final next = f
              .withFormula(key, 'tilt', names)
              .withNumber(key, value + 1);
          expect(next.numbers[key], closeTo(value + 1, 1e-9), reason: key);
          expect(next.formulas, isEmpty);
        }
      }
    });

    test('combined parts bring their names along', () {
      PlacedSolids placed(Parameters names, double x) {
        final s = PartSource.solids([
          box(40).withFormula('length', 'width', names),
        ], parameters: names);
        final block = s.block('A')!;
        return PlacedDesign.of(
              CadDrawing(blocks: {'A': block}),
              CadInsert(
                const CadEntityProps(),
                block: 'A',
                position: CadVec3(x, 0),
              ),
            )!
            as PlacedSolids;
      }

      final a = placed(names, 0);
      final b = placed(Parameters.none.set('width', '40').set('b', '1'), 20);
      final c = placed(Parameters.none.set('width', '30'), 40);
      final whole = combineParts(SolidKind.union, [a, b, c]);
      expect(whole.parameters.names, ['width', 'flange', 'tilt', 'b']);
      expect(whole.solids!.single.allFormulas, ['width', 'width']);
    });

    test('a cut in sheet metal takes formulas of the sheet', () {
      final sheet = SheetHistory(
        history().steps.take(1).toList(),
        parameters: names,
      );
      final d = CadDrawing(
        blocks: {
          'S': PartSource.sheetHistory(sheet).block('S')!,
          'A': PartSource.solids([
            box(
              5,
              at: const CadVec3(5, 5, -5),
            ).withFormula('length', 'q', names.set('q', '5')),
          ], parameters: names.set('q', '5')).block('A')!,
        },
      );
      PlacedDesign placed(String block) => PlacedDesign.of(
        d,
        CadInsert(const CadEntityProps(), block: block, position: CadVec3.zero),
      )!;
      final made = cutSheetPart(placed('S') as PlacedSheet, [
        placed('A') as PlacedSolids,
      ]).sheetHistory!;
      final cut = made.steps.last;
      expect(made.parameters.names, names.names);
      expect((cut.shape as CutShape).cut.solid.allFormulas, isEmpty);
      final h = again(made.withFormula(cut.id, 'length', 'width / 4'));
      double hole(SheetHistory h) =>
          loopArea(h.build().part.flatPattern().holes.single).abs();
      expect(hole(h), closeTo(100, 1e-6));
      expect(
        hole(h.withParameters(names.set('width', '60'))),
        closeTo(150, 1e-6),
      );
    });
  });
}
