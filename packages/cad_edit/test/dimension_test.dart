import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps();

void main() {
  test('horizontal dimension geometry', () {
    final g = linearDimensionGeometry(
      p0,
      p1: CadVec3.zero,
      p2: const CadVec3(100, 20),
      at: const CadVec3(50, 50),
      direction: 0,
      textHeight: 2.5,
    );
    final lines = g.whereType<CadLine>().toList();
    expect(lines, hasLength(3));
    final dimLine = lines.last;
    expect(dimLine.start, const CadVec3(0, 50));
    expect(dimLine.end, const CadVec3(100, 50));
    // Extension lines start a gap off the origins and pass the line.
    expect(lines[0].start.y, closeTo(0.5, 1e-9));
    expect(lines[0].end.y, closeTo(51.25, 1e-9));
    expect(g.whereType<CadSolid>(), hasLength(2));
    final t = g.whereType<CadText>().single;
    expect(t.text, '100');
    expect(t.position.y, greaterThan(50));
    expect(t.hAlign, CadTextHAlign.center);
  });

  test('aligned and downward dimensions read left to right', () {
    final g = linearDimensionGeometry(
      p0,
      p1: const CadVec3(10, 0),
      p2: const CadVec3(0, 0),
      at: const CadVec3(5, -5),
      direction: math.pi,
      textHeight: 1,
      format: (v) => v.toStringAsFixed(3),
    );
    final t = g.whereType<CadText>().single;
    expect(t.text, '10.000');
    expect(math.cos(t.rotation), closeTo(1, 1e-9));
    final short = linearDimensionGeometry(
      p0,
      p1: CadVec3.zero,
      p2: const CadVec3(12.345, 0),
      at: const CadVec3(0, 0.1),
      direction: 0,
      textHeight: 1,
    );
    expect(short.whereType<CadText>().single.text, '12.35');
    // The line sits on the origins: no room for extension lines.
    expect(short.whereType<CadLine>(), hasLength(1));
  });

  test('dimension blocks come and go with undo', () {
    final d = CadDrawing();
    final s = CadEditSession(d);
    final name = nextDimensionBlockName(d);
    expect(name, '*D0');
    final block = CadBlock(
      name,
      entities: [CadLine(p0, start: CadVec3.zero, end: const CadVec3(1, 0))],
    );
    s.change(
      d.modelSpace,
      add: [CadInsert(p0, block: name, position: CadVec3.zero)],
      blocks: [block],
    );
    expect(d.block('*d0'), same(block));
    expect(nextDimensionBlockName(d), '*D1');
    expect(gripsOf(d.modelSpace.single), isEmpty);
    s.undo();
    expect(d.block(name), isNull);
    expect(d.modelSpace, isEmpty);
    s.redo();
    expect(d.block(name), same(block));
  });
}
