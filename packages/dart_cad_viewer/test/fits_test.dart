// Parts that are fitted together stay so when a command, a handle or a grip
// moves one of them.
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

PartSource _cut(Loop outline, double thickness, String id) =>
    PartSource.sheetMetal(
      SheetMetalPart(outline: outline, thickness: thickness),
      id: id,
      units: CadUnits.millimeters,
    );

/// A plate with a block standing on it at 20, 10, and a line. The faces are
/// fitted, so the block can slide on the plate.
CadViewController _ctl({bool fixed = false}) {
  final d = CadDrawing(
    layers: {'0': const CadLayer('0')},
    units: CadUnits.millimeters,
    blocks: {
      'A': _cut(rectangleLoop(0, 0, 80, 60), 5, 'a').block('A')!,
      'B': _cut(rectangleLoop(0, 0, 10, 10), 30, 'b').block('B')!,
    },
    modelSpace: [
      const CadInsert(_p, block: 'A', position: CadVec3.zero),
      const CadInsert(_p, block: 'B', position: CadVec3(20, 10, 5)),
      const CadLine(_p, start: CadVec3(0, 90), end: CadVec3(10, 90)),
    ],
  );
  var (a, plate) = DrawingAssembly.of(d)
      .having(d, d.modelSpace[0] as CadInsert);
  final (b, block) = a.having(d, d.modelSpace[1] as CadInsert);
  var all = b.assembly.addMate(
    MateKind.touch,
    MateEnd(block, const MateAnchor.plane(CadVec3.zero, CadVec3(0, 0, -1))),
    MateEnd(plate, const MateAnchor.plane(CadVec3(0, 0, 5), CadVec3.unitZ)),
  );
  if (fixed) all = all.replace(all.part(plate)!.copyWith(held: true));
  final kept = b.withAssembly(all).block(d)!;
  d.blocks[kept.name] = kept;
  return CadViewController(d)
    ..attachViewport(const Size(800, 800))
    ..osnapOn = false
    ..polarOn = false;
}

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

/// Where the plate and the block are.
List<CadVec3> _places(CadViewController c) => [
  for (final n in ['A', 'B'])
    placeOfInsert(
      c.entities.whereType<CadInsert>().singleWhere((e) => e.block == n),
      CadVec3.zero,
    )!.origin,
];

void _at(CadViewController c, CadVec3 plate, CadVec3 block) {
  final [a, b] = _places(c);
  expect((a - plate).length, lessThan(1e-6), reason: '$a');
  expect((b - block).length, lessThan(1e-6), reason: '$b');
}

int _mates(CadViewController c) =>
    DrawingAssembly.of(c.drawing).assembly.mates.length;

void main() {
  test('3DMOVE takes along what stands on a part', () {
    final c = _ctl();
    c.select([c.entities[0], c.entities[2]]);
    _type(c, ['3DMOVE', '0,0', '@0,0,40']);
    _at(c, const CadVec3(0, 0, 40), const CadVec3(20, 10, 45));
    expect((c.entities[2] as CadLine).start, const CadVec3(0, 90, 40));
    expect(c.history.last, 'Fitted parts moved along: 1');
    // Only what was chosen is selected.
    expect(c.selection, [c.entities[0], c.entities[2]]);
    expect(_mates(c), 1);
    c.undo();
    _at(c, CadVec3.zero, const CadVec3(20, 10, 5));
    expect(c.canUndo, isFalse);
    c.redo();
    c.select([c.entities[0]]);
    _type(c, ['3DMOVE', '0,0', '@0,0,-40']);
    _at(c, CadVec3.zero, const CadVec3(20, 10, 5));
  });

  test('what can slide stays, and nothing is said', () {
    final c = _ctl();
    c.select([c.entities[1]]);
    final lines = c.history.length;
    c.transformSelection(CadMatrix.translation(7, 3));
    _at(c, CadVec3.zero, const CadVec3(27, 13, 5));
    expect(c.history, hasLength(lines));
    expect(_mates(c), 1);
  });

  test('turning a part turns the others with it', () {
    final c = _ctl();
    c.select([c.entities[0]]);
    _type(c, ['3DROTATE', '0,0', 'X', '90']);
    _at(c, CadVec3.zero, const CadVec3(20, -5, 10));
    expect(_mates(c), 1);
  });

  test('something fixed keeps a part on it', () {
    final c = _ctl(fixed: true);
    c.select([c.entities[1]]);
    _type(c, ['MOVE', '0,0', '@0,0,40']);
    final [plate, block] = _places(c);
    expect(plate.length, 0);
    expect(block.z, closeTo(5, 1e-6));
    expect(c.history.last, startsWith('The fits kept it'));
  });

  test('copies leave everything where it is', () {
    final c = _ctl();
    c.select([c.entities[0]]);
    _type(c, ['COPY', '0,0', '@0,0,40', '']);
    expect(c.entities, hasLength(4));
    expect((c.entities[1] as CadInsert).position, const CadVec3(20, 10, 5));
  });

  test('changing where an insert is does the same', () {
    final c = _ctl();
    final plate = c.entities[0] as CadInsert;
    c.replaceEntity(
      plate,
      const CadInsert(_p, block: 'A', position: CadVec3(0, 0, 9)),
    );
    _at(c, const CadVec3(0, 0, 9), const CadVec3(20, 10, 14));
    // A colour moves nothing.
    c.replaceEntity(
      c.entities[0],
      const CadInsert(
        CadEntityProps(layer: 'Red'),
        block: 'A',
        position: CadVec3(0, 0, 9),
      ),
    );
    _at(c, const CadVec3(0, 0, 9), const CadVec3(20, 10, 14));
    expect(_mates(c), 1);
  });

  test('a mirrored part loses its fits, and a note says so', () {
    final c = _ctl();
    c.select([c.entities[1]]);
    c.transformSelection(
      CadTransforms.reflect(CadVec3.zero, const CadVec3(1, 0)),
    );
    expect(_mates(c), 0);
    expect(c.history.last, 'Parts that lost their fits: 1');
  });

  test('the preview shows what comes along', () {
    final c = _ctl();
    c.select([c.entities[0]]);
    final up = CadMatrix.translation(0, 0, 40);
    final moves = c.movesWith(up);
    expect(moves.map((m) => m.$1.single), [c.entities[0], c.entities[1]]);
    final (_, by) = moves.last;
    expect(
      (by.map(CadVec3.zero) - const CadVec3(0, 0, 40)).length,
      lessThan(1e-6),
    );
    c.select([c.entities[2]]);
    expect(c.movesWith(up).single.$1, c.selection);
  });
}
