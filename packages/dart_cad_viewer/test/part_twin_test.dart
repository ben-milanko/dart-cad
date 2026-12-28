// MIRROR and SCALE on parts: they get a design of their own and stay
// editable.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

final wedge = PartSource.solids(const [
  SolidFeature(
    kind: SolidKind.wedge,
    sizes: {SolidSize.length: 30, SolidSize.width: 20, SolidSize.height: 10},
    position: CadVec3(4, 5, 6),
    rotation: CadVec3(0.3, -0.8, 2.1),
  ),
], units: CadUnits.millimeters).copyWith(name: 'Chock', material: 'Oak');

final bracket = PartSource.sheetMetal(
  SheetMetalPart(
    outline: rectangleLoop(0, 0, 60, 40),
    thickness: 2,
    radius: 2,
    holes: [circleLoop(12, 9, 3)],
    flanges: const [SheetFlange(edge: 1, length: 25, angle: 1.2)],
  ),
  units: CadUnits.millimeters,
).copyWith(name: 'Bracket');

/// Somewhere askew.
final at = Frame3(
  const CadVec3(100, -20, 30),
  const CadVec3(0, 0.6, 0.8),
  const CadVec3(1, 0),
  const CadVec3(0, 0.8, -0.6),
);

CadViewController ctl(
  CadBlock block, {
  int count = 1,
  CadFormat format = CadFormat.dxf,
}) {
  final c = CadViewController(
    CadDrawing(
      format: format,
      layers: const {'0': CadLayer('0')},
      units: CadUnits.millimeters,
      blocks: {block.name: block},
      modelSpace: [
        for (var i = 0; i < count; i++)
          insertAt(
            _p,
            block.name,
            Frame3(at.origin + CadVec3(0, 90.0 * i), at.x, at.y, at.z),
            block.basePoint,
          ),
      ],
    ),
  );
  c.attachViewport(const Size(800, 800));
  c.osnapOn = false;
  c.select(c.entities);
  return c;
}

/// The part that [e] shows, and the corners of its shape in the drawing.
(PartSource, List<CadVec3>) shown(CadViewController c, CadEntity e) {
  final insert = e as CadInsert, block = c.drawing.block(insert.block)!;
  final source = PartSource.decode(block.source)!;
  final place = placeOfInsert(insert, block.basePoint)!;
  return (source, [for (final p in source.mesh()!.points) place.movePoint(p)]);
}

void same(List<CadVec3> a, List<CadVec3> b) {
  expect(b, isNotEmpty);
  for (final (from, to) in [(a, b), (b, a)]) {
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
  final skew = CadTransforms.reflect(
    const CadVec3(3, -2, 5),
    const CadVec3(1, 2, -0.7),
  );

  for (final part in [wedge, bracket]) {
    test('the other hand of a ${part.name} is a part', () {
      final c = ctl(part.block('A')!, count: 2);
      final was = [for (final e in c.entities) shown(c, e).$2];
      c.transformSelection(skew, copy: true);
      expect(c.entities, hasLength(4));
      // Both show one new design.
      final names = {
        for (final e in c.entities.skip(2)) (e as CadInsert).block,
      };
      expect(names, {'PART1'});
      for (var i = 0; i < 2; i++) {
        final (source, now) = shown(c, c.entities[2 + i]);
        same(was[i].map(skew.map).toList(), now);
        expect(source.id, isNot(part.id));
        expect(source.kind, part.kind);
        expect(source.name, part.name);
        expect(source.material, part.material);
      }
      c.undo();
      expect(c.entities, hasLength(2));
      expect(c.drawing.block('PART1'), isNull);
    });
  }

  test('MIRROR turns a part over in place', () {
    final c = ctl(bracket.block('A')!);
    final was = shown(c, c.entities.single).$2;
    for (final i in ['MIRROR', '0,0', '0,10', 'Y']) {
      expect(c.commandInput(i), isTrue, reason: i);
    }
    expect(c.selection, c.entities);
    final (source, now) = shown(c, c.entities.single);
    same([for (final p in was) CadVec3(-p.x, p.y, p.z)], now);
    expect(source.sheetHistory, isNotNull);
  });

  group('scaled', () {
    final twice = CadTransforms.resize(const CadVec3(10, 0, 5), 2);

    test('a solid keeps its block and id when it is shown once', () {
      final c = ctl(wedge.block('A')!);
      final was = shown(c, c.entities.single).$2;
      c.transformSelection(twice);
      expect((c.entities.single as CadInsert).block, 'A');
      final (source, now) = shown(c, c.entities.single);
      same(was.map(twice.map).toList(), now);
      expect(source.id, wedge.id);
      expect(source.solids!.single.sizes[SolidSize.length], 60);
      c.undo();
      same(was, shown(c, c.entities.single).$2);
    });

    test('and gets another when others show it', () {
      final c = ctl(wedge.block('A')!, count: 2);
      c.select([c.entities.first]);
      final was = [for (final e in c.entities) shown(c, e).$2];
      c.transformSelection(twice);
      final a = c.entities.firstWhere((e) => (e as CadInsert).block != 'A');
      final b = c.entities.firstWhere((e) => (e as CadInsert).block == 'A');
      same(was[0].map(twice.map).toList(), shown(c, a).$2);
      same(was[1], shown(c, b).$2);
      expect(shown(c, a).$1.id, isNot(wedge.id));
    });

    test('sheet metal keeps its size, and a note says so', () {
      final c = ctl(bracket.block('A')!);
      final was = c.entities.single;
      c.transformSelection(twice);
      expect(c.entities.single, unchanged(was));
      expect(c.history.last, startsWith("Sheet metal isn't scaled"));
      expect(c.canUndo, isFalse);
    });
  });

  test('a part that can only be shown is mirrored as an insert', () {
    final odd = CadBlock(
      'A',
      entities: const [CadLine(_p, start: CadVec3.zero, end: CadVec3(10, 0))],
    );
    final c = ctl(odd);
    c.transformSelection(skew);
    final e = c.entities.single as CadInsert;
    expect(e.block, 'A');
    expect(placeOfInsert(e, CadVec3.zero), isNull);
  });

  test('and so is any in a DGN drawing, which holds no designs', () {
    final c = ctl(wedge.block('A')!, format: CadFormat.dgnV8);
    c.transformSelection(skew);
    expect((c.entities.single as CadInsert).block, 'A');
  });
}

Matcher unchanged(Object o) => predicate((x) => identical(x, o), 'unchanged');
