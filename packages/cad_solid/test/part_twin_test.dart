import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

import 'sheet_recognize_test.dart' show askew, surfaces;

final bracket = SheetMetalPart(
  outline: rectangleLoop(0, 0, 60, 40),
  thickness: 2,
  radius: 2,
  holes: [circleLoop(12, 9, 3)],
  flanges: const [SheetFlange(edge: 1, length: 25, angle: 1.2)],
);

/// Expects that [twin] at its place shows [part] at [place] after [map].
void expectTwin(
  PartTwin twin,
  PartSource part,
  Frame3 place,
  CadVec3 Function(CadVec3) map,
) {
  final at = twin.at(place, map);
  expect(at.x.cross(at.y).dot(at.z), closeTo(1, 1e-9));
  final was = [for (final p in part.mesh()!.points) map(place.movePoint(p))];
  final now = [for (final p in twin.source.mesh()!.points) at.movePoint(p)];
  for (final (from, to) in [(was, now), (now, was)]) {
    for (final p in from) {
      expect(
        to.map((q) => (p - q).length).reduce(math.min),
        lessThan(1e-6),
        reason: '$p',
      );
    }
  }
}

void main() {
  final plane = MirrorPlane(const CadVec3(3, -2, 5), const CadVec3(1, 2, -0.7));
  final solid = PartSource.solids(const [
    SolidFeature(
      kind: SolidKind.wedge,
      sizes: {SolidSize.length: 30, SolidSize.width: 20, SolidSize.height: 10},
      position: CadVec3(4, 5, 6),
      rotation: CadVec3(0.3, -0.8, 2.1),
    ),
  ], units: CadUnits.millimeters);

  test('a part whose design is not where its block is', () {
    for (final part in [
      PartSource.sheetMetal(
        bracket,
        units: CadUnits.millimeters,
      ).copyWith(frame: askew),
      solid.copyWith(frame: askew),
    ]) {
      final twin = PartTwin.mirrored(part)!;
      expect(twin.source.id, isNot(part.id));
      expectTwin(twin, part, askew, plane.point);
    }
  });

  test('what is left out or rolled back stays so', () {
    final box = solid.solids!.single, shape = box.build();
    final rounded = SolidFeature(
      kind: SolidKind.fillet,
      sizes: const {SolidSize.radius: 2},
      parts: [box.copyWith(name: 'Chock')],
      edges: [EdgeMark.of(shape, shape.edges.first)],
      name: 'Soft',
      suppressed: true,
    );
    final part = PartSource.solids([rounded], units: CadUnits.millimeters);
    final twin = PartTwin.mirrored(part)!;
    final f = twin.source.solids!.single;
    expect(
      (f.name, f.suppressed, f.parts.single.name),
      ('Soft', true, 'Chock'),
    );
    expectTwin(twin, part, askew, plane.point);
    final sheet = PartSource.sheetMetal(bracket, units: CadUnits.millimeters);
    final early = PartSource(
      id: 'e',
      kind: sheet.kind,
      units: sheet.units,
      data: {...SheetHistory.of(bracket).toJson(), 'end': 1},
    );
    final other = PartTwin.mirrored(early)!;
    expect(other.source.sheetEnd, 1);
    expectTwin(other, early, askew, plane.point);
  });

  test('only solids get another size', () {
    CadVec3 half(CadVec3 p) => p * 0.5;
    final twin = PartTwin.scaled(solid, 0.5)!;
    expect(twin.source.id, isNot(solid.id));
    expectTwin(twin, solid, askew, half);
    expect(PartTwin.scaled(solid, 0.5, same: true)!.source.id, solid.id);
    final sheet = PartSource.sheetMetal(bracket, units: CadUnits.millimeters);
    expect(PartTwin.scaled(sheet, 2), isNull);
  });

  test('an insert that is hardly turned is not turned', () {
    const x = CadVec3(1, -1e-16), y = CadVec3(1e-16, 1);
    final e = insertAt(
      const CadEntityProps(),
      'A',
      const Frame3(CadVec3.zero, x, y, CadVec3.unitZ),
    );
    expect(e.rotation, 0);
  });

  test('a view has no other hand', () {
    final view = PartSource(
      id: 'v',
      kind: 'view',
      units: CadUnits.millimeters,
      data: const {},
    );
    expect(PartTwin.mirrored(view), isNull);
  });

  test('a solid from another program is recognised first', () {
    final block = CadBlock(
      'A',
      readSurfaces: () => surfaces(bracket.mesh(tolerance: 0.05), at: askew),
    );
    final (part, :squared) = recognizeBlock(block, CadUnits.millimeters);
    expect(squared, isFalse);
    expect(part.sheetMetal!.thickness, closeTo(2, 1e-6));
    expectTwin(PartTwin.mirrored(part)!, part, Frame3.world, plane.point);
    final ball = const SolidFeature(
      kind: SolidKind.sphere,
      sizes: {SolidSize.radius: 8},
    );
    final other = CadBlock(
      'B',
      readSurfaces: () => surfaces(
        PartSource.solids([ball], units: CadUnits.millimeters).mesh()!,
      ),
    );
    expect(
      () => recognizeBlock(other, CadUnits.millimeters),
      throwsA(isA<SheetMetalException>()),
    );
  });
}
