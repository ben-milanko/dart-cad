import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// 100 x 60, 2 thick, with a 40 flange along the far edge.
SheetMetalPart bracket({double angle = math.pi / 2}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  flanges: [SheetFlange(edge: 2, length: 40, angle: angle)],
);

SolidFeature rod(
  CadVec3 at,
  double r,
  double h, {
  CadVec3 turn = CadVec3.zero,
}) => SolidFeature(
  kind: SolidKind.cylinder,
  sizes: {SolidSize.radius: r, SolidSize.height: h},
  position: at,
  rotation: turn,
);

/// Stands on the base.
final stud = rod(const CadVec3(30, 20, 2), 4, 15);

/// Halfway up the flange of the [bracket], sticking out.
SolidFeature boss(SheetMetalPart part) {
  final f = part.frameAt([0]);
  return rod(CadVec3.zero, 5, 10).moved(Frame3(f.at(30, 20, 2), f.x, f.y, f.z));
}

SheetMetalPart join(SheetMetalPart part, List<SolidFeature> solids) =>
    part.copyWith(
      bodies: [...part.bodies, for (final s in solids) part.bodyFrom(s)],
    );

double volume(SheetMetalPart p, {double fold = 1}) {
  final m = p.mesh(tolerance: 0.002, fold: fold);
  expect(m.isClosed, isTrue);
  return m.volume;
}

Matcher fails(String why) => throwsA(
  isA<SheetMetalException>().having((e) => e.message, 'message', contains(why)),
);

SheetHistory historyOf(SheetMetalPart p) => SheetHistory.of(p);

void main() {
  test('a stud stands on the base and leaves the flat pattern alone', () {
    final plain = bracket(), p = join(plain, [stud]);
    expect(p.bodies.single.path, isEmpty);
    p.check();
    expect(volume(p) - volume(plain), closeTo(16 * math.pi * 15, 0.5));
    final solid = solidOfSheetMetal(p);
    expect(solid.lumps, hasLength(1));
    expect(solid.problems(), isEmpty);
    final (a, b) = (p.flatPattern(), plain.flatPattern());
    expect(a.outline.length, b.outline.length);
    expect(a.holes, isEmpty);
  });

  test('it goes along with the flange it is on', () {
    final p = join(bracket(), [boss(bracket())]);
    expect(p.bodies.single.path, [0]);
    CadVec3 middle(SheetMetalPart p, {double fold = 1}) =>
        p.solidOfBody(0, fold: fold).bounds.center;
    final open = p.updateFlange([0], (f) => f.copyWith(angle: math.pi / 3));
    for (final q in [p, open]) {
      expect((middle(q) - q.frameAt([0]).at(30, 20, 7)).length, lessThan(1e-6));
      q.check();
    }
    // Upright on the flat sheet.
    expect(middle(p, fold: 0).z, closeTo(7, 1e-6));
    for (final fold in [0.0, 0.4]) {
      final folding = p.folding().mesh(fold), mesh = p.mesh(fold: fold);
      expect(folding.volume, closeTo(mesh.volume, 1));
      final (a, b) = (folding.bounds, mesh.bounds);
      expect((a.$1 - b.$1).length + (a.$2 - b.$2).length, lessThan(0.1));
    }
  });

  test('it is on the side of a bend across the piece that it touches', () {
    final sheet = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
    ).addFold(const SheetFold(edge: 1, distance: 50));
    final up = sheet.frameAt(const [], near: const CadPolylineVertex(80, 30));
    final down = sheet.frameAt(const [], near: const CadPolylineVertex(20, 30));
    for (final f in [up, down]) {
      final x = identical(f, up) ? 80.0 : 20.0;
      final p = join(sheet, [
        rod(CadVec3.zero, 5, 10).moved(Frame3(f.at(x, 30, 2), f.x, f.y, f.z)),
      ]);
      p.check();
      expect(p.bodies.single.at.x, closeTo(x, 6));
      expect(p.solidOfBody(0, fold: 0).bounds.center.z, closeTo(7, 1e-6));
    }
  });

  test('one that doesn\'t touch is refused', () {
    final p = join(bracket(), [rod(const CadVec3(30, 20, 5), 4, 15)]);
    expect(p.check, fails('doesn\'t touch'));
    expect(
      () => bracket().bodyFrom(
        SolidFeature(
          kind: SolidKind.intersection,
          sizes: const {},
          parts: [stud, rod(const CadVec3(80, 20, 0), 4, 15)],
        ),
      ),
      throwsException,
    );
  });

  test('a later cut goes through it, an earlier one doesn\'t', () {
    final bore = SheetCut(rod(const CadVec3(30, 20, -5), 2, 50));
    final cutFirst = join(bracket().copyWith(cuts: [bore]), [stud]);
    final cutLast = join(bracket(), [stud]).copyWith(cuts: [bore]);
    final hole = 4 * math.pi;
    expect(volume(cutFirst) - volume(cutLast), closeTo(hole * 15, 0.5));
    expect(cutLast.flatPattern().holes, hasLength(1));

    // Only through the stud, then through nothing, then all of it.
    final top = SheetCut(rod(const CadVec3(30, 20, 10), 2, 50));
    final some = join(bracket(), [stud]).copyWith(cuts: [top]);
    expect(volume(cutLast) - volume(some), closeTo(-hole * 10, 0.5));
    expect(some.flatPattern().holes, isEmpty);
    final beside = SheetCut(rod(const CadVec3(70, 20, 10), 2, 50));
    expect(
      join(bracket(), [stud]).copyWith(cuts: [beside]).check,
      fails('does not go through'),
    );
    final all = SheetCut(rod(const CadVec3(30, 20, 1.5), 9, 50));
    expect(
      join(bracket(), [stud]).copyWith(cuts: [all]).check,
      fails('Nothing is left'),
    );
  });

  test('a sheet that can\'t be made exact gets it as a shape of its own', () {
    // Flanges that run through each other.
    final odd = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      flanges: const [
        SheetFlange(edge: 0, length: 70, angle: 0.75 * math.pi),
        SheetFlange(edge: 2, length: 70, angle: 0.75 * math.pi),
      ],
    );
    expect(() => solidOfSheetMetal(odd), throwsException);
    final p = join(odd, [stud]);
    p.check();
    expect(volume(p) - volume(odd), closeTo(16 * math.pi * 15, 0.5));
  });

  test('a file with a damaged one is refused', () {
    final json = join(bracket(), [stud]).toJson();
    json['bodies'] = [
      {'solid': stud.toJson()},
    ];
    expect(() => SheetMetalPart.fromJson(json), throwsFormatException);
  });

  test('the opposite hand has it on the other side', () {
    final p = join(bracket(), [boss(bracket()), stud]);
    final m = p.mirrored;
    m.check();
    expect(volume(m), closeTo(volume(p), 0.5));
    final a = p.mesh().bounds, b = m.mesh().bounds;
    expect(b.$1.z, closeTo(2 - a.$2.z, 1e-6));
    expect(b.$2.y, closeTo(a.$2.y, 1e-6));
    final h = historyOf(p).mirrored.build();
    expect(h.errors, isEmpty);
    expect(volume(h.part), closeTo(volume(p), 0.5));
  });

  test('it is a step on its piece, in order with the cuts', () {
    final bore = SheetCut(rod(const CadVec3(30, 20, -5), 2, 50));
    final p = join(join(bracket(), [boss(bracket())]).copyWith(cuts: [bore]), [
      stud,
    ]);
    final h = SheetHistory.fromJson(
      jsonDecode(jsonEncode(historyOf(p).toJson())),
    );
    expect(
      [for (final s in h.steps) s.shape.runtimeType],
      [BaseShape, FlangeShape, BodyShape, CutShape, BodyShape],
    );
    expect(h.steps[2].on, 1);
    final made = h.build();
    expect(made.errors, isEmpty);
    expect([for (final b in made.part.bodies) b.after], [0, 1]);
    expect(volume(made.part), closeTo(volume(p), 1e-6));
    final again = SheetMetalPart.fromJson(jsonDecode(jsonEncode(p.toJson())));
    expect(again.bodies.first.path, [0]);
    expect(volume(again), closeTo(volume(p), 1e-6));

    // Its size, what is at a point, and lines around it.
    final stud2 = sizesOf(h.steps[4].shape)['height']!.apply(20);
    expect((stud2 as BodyShape).body.solid.numbers['height'], 20);
    expect(made.stepAt(const CadVec3(34, 20, 9)), h.steps[4].id);
    expect(made.stepAt(const CadVec3(80, 20, 2)), h.steps[0].id);
    expect(made.outline(h.steps[4]), isNotEmpty);

    // Changes elsewhere leave it, and it goes with its flange.
    final wider = h.edited(
      made,
      made.part.updateFlange([0], (f) => f.copyWith(length: 50)),
    );
    expect(wider.build().part.bodies, hasLength(2));
    final without = h.edited(made, made.part.copyWith(flanges: []));
    expect(without.build().part.bodies, hasLength(1));
    expect(without.build().errors, isEmpty);
    expect(
      () => SheetHistory.of(p.copyWith(flanges: const [])),
      throwsFormatException,
    );
  });

  test('a step that no longer touches says so', () {
    final h = historyOf(join(bracket(), [stud]));
    final small = SheetHistory([
      SheetStep(id: 0, shape: BaseShape(bracket().copyWith(thickness: 1))),
      ...h.steps.skip(1),
    ]);
    final made = small.build();
    expect(made.errors[h.steps.last.id], contains('doesn\'t touch'));
    expect(made.part.bodies, isEmpty);
  });

  test('parts in a drawing are joined, threads and all', () {
    final sheet = PartSource.sheetMetal(bracket());
    final pin = rod(CadVec3.zero, 4, 15).build();
    final bolt = PartSource.solids([
      SolidFeature(
        kind: SolidKind.thread,
        sizes: const {SolidSize.diameter: 8, SolidSize.pitch: 1.25},
        parts: [rod(CadVec3.zero, 4, 15)],
        edges: [
          for (final e in pin.edges)
            if (e.curve is EllipseCurve && e.middle.z > 14) EdgeMark.of(pin, e),
        ],
      ),
    ]);
    final d = CadDrawing(
      blocks: {
        for (final b in [sheet.block('S')!, bolt.block('B')!]) b.name: b,
      },
      modelSpace: const [
        CadInsert(CadEntityProps(), block: 'S', position: CadVec3(5, 0)),
        CadInsert(CadEntityProps(), block: 'B', position: CadVec3(35, 20, 2)),
      ],
    );
    final [s, b] = [
      for (final e in d.modelSpace) PlacedDesign.of(d, e as CadInsert)!,
    ];
    final made = joinToSheetPart(s as PlacedSheet, [b as PlacedSolids]);
    expect(made.id, sheet.id);
    final part = made.sheetMetal!;
    expect(
      (part.solidOfBody(0).bounds.center - const CadVec3(30, 20, 9.5)).length,
      lessThan(1e-6),
    );
    expect(made.threads, hasLength(1));
    expect(made.block('S')!.entities.whereType<CadPolyline>(), hasLength(1));
    final bore = SheetCut(rod(const CadVec3(20, 20, 10), 9, 2));
    expect(part.copyWith(cuts: [bore]).threads, isEmpty);
    expect(joinToSheetPart(s, [b], separate: true).id, isNot(sheet.id));
  });
}
