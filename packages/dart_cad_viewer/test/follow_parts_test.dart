import 'dart:math' as math;
import 'dart:ui';

import 'package:cad_graphics/cad_graphics.dart' show CadMatrix;
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

SheetMetalPart _plate(
  double long, {
  double hole = 6,
  int holes = 1,
  double first = 30,
}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, long, 60),
  thickness: 2,
  radius: 3,
  holes: [for (var i = 0; i < holes; i++) circleLoop(first + 25 * i, 20, hole)],
);

CadBlock _block(SheetMetalPart part) =>
    PartSource.sheetMetal(part, id: 'plate').block('PLATE')!;

/// A sheet with a plate from above at 1 to 2 at the left, and from the
/// corner at the right.
({CadViewController c, CadViewport top, CadViewport corner}) _sheet() {
  CadViewport view(double x, CadVec3 direction) => CadViewport(
    _p,
    center: CadVec3(x, 100),
    width: 100,
    height: 100,
    viewCenter: const CadVec3(50, 30),
    viewHeight: 200,
    viewDirection: direction,
  );
  final paper = view(200, CadVec3.unitZ);
  final top = view(60, CadVec3.unitZ);
  final corner = view(200, const CadVec3(1, -1, 1));
  final c = CadViewController(
    CadDrawing(
      units: CadUnits.millimeters,
      modelSpace: [const CadInsert(_p, block: 'PLATE', position: CadVec3.zero)],
      blocks: {
        'PLATE': _block(_plate(100)),
        '*Paper_Space': CadBlock(
          '*Paper_Space',
          entities: [paper, top, corner],
        ),
      },
      layouts: const [CadLayout('Sheet', block: '*Paper_Space', unitsPerMm: 1)],
      initialLayout: 'Sheet',
    ),
  )..attachViewport(const Size(400, 300));
  addTearDown(c.dispose);
  return (c: c, top: top, corner: corner);
}

String _in(CadVec3 p) => '${p.x},${p.y}';

String _size(CadViewController c) => c.entities
    .whereType<CadDimension>()
    .last
    .picture
    .whereType<CadMText>()
    .single
    .text;

void _draw(CadViewController c, String command, List<CadVec3> at) {
  c.osnapOn = c.polarOn = false;
  c.runCommand(command);
  for (final p in at) {
    c.commandInput(_in(p));
  }
}

void main() {
  test('a dimension over a part from above follows it', () {
    final (:c, :top, corner: _) = _sheet();
    final z = _block(_plate(100)).entities.whereType<CadFace>().first.corners;
    expect(z, isNotEmpty);
    CadVec3 at(double x, double y) => top.toSheet(CadVec3(x, y));
    _draw(c, 'DIMLINEAR', [at(0, 0), at(100, 0), at(50, -40)]);
    expect(_size(c), '100');

    c.session.redefine([_block(_plate(140))]);
    var d = c.entities.last as CadDimension;
    expect((d.points[1] - at(140, 0)).length, lessThan(1e-6));
    expect(_size(c), '140');
    expect(isLost(d), isFalse);
    c.undo();
    expect(_size(c), '100');

    // Moved in the model. Turned a quarter, it has no width to show.
    void move(CadMatrix m) =>
        c.session.transform(c.drawing.modelSpace, [...c.drawing.modelSpace], m);
    move(CadMatrix.translation(20, 10));
    d = c.entities.last as CadDimension;
    expect((d.points[1] - at(120, 10)).length, lessThan(1e-6));
    expect(_size(c), '100');
    move(CadMatrix.rotationZ(math.pi / 2));
    expect(isLost(c.entities.last as CadDimension), isTrue);
    c
      ..undo()
      ..undo();

    // Another scale: the points move on the sheet, the size stays.
    final v = c.viewports.first;
    c.changeViewport(v, copyViewport(v, viewHeight: 100), label: 'Scale');
    d = c.entities.last as CadDimension;
    expect(d.measurement, closeTo(100, 1e-6));
    expect(_size(c), '100');
  });

  test('from a hole, whose radius follows too', () {
    final (:c, :top, corner: _) = _sheet();
    CadVec3 at(double x, double y) => top.toSheet(CadVec3(x, y));
    _draw(c, 'DIMLINEAR', [at(30, 20), at(100, 0), at(50, -40)]);
    expect(_size(c), '70');
    final radius = CadDimension(
      _p,
      kind: CadDimensionKind.radius,
      points: [at(30, 20), at(36, 20)],
      style: const CadDimStyle('Standard', {CadDimVar.lengthFactor: 2.0}),
    ).redrawn()!;
    c.addEntities([radius]);
    final before = _size(c);
    c.session.redefine([_block(_plate(140, hole: 9))]);
    final [far, r] = c.entities.whereType<CadDimension>().toList();
    expect(far.measurement! * 2, closeTo(110, 1e-6));
    expect(r.measurement! * 2, closeTo(9, 1e-6));
    expect(_size(c), isNot(before));

    // The hole goes, and with it what both were measured from.
    c.session.redefine([_block(_plate(140, holes: 0))]);
    expect(c.entities.whereType<CadDimension>().map(isLost), [true, true]);
    expect(_size(c), contains('?'));
    expect(c.history.last, contains('2 dimensions'));
    c.undo();
    expect(c.entities.whereType<CadDimension>().any(isLost), isFalse);
  });

  test('from a corner it keeps the true size', () {
    final (:c, top: _, :corner) = _sheet();
    final high = _block(_plate(100)).entities
        .whereType<CadFace>()
        .expand((f) => f.corners)
        .map((p) => p.z)
        .reduce((a, b) => a > b ? a : b);
    final a = CadVec3(0, 0, high), b = CadVec3(100, 0, high);
    _draw(c, 'DIMALIGNED', [
      corner.toSheet(a),
      corner.toSheet(b),
      corner.toSheet(a) + const CadVec3(0, -20),
    ]);
    expect(_size(c), '100');
    c.session.redefine([_block(_plate(160))]);
    expect(_size(c), '160');
  });

  test('what can no longer be told is marked, until it is put right', () {
    final (:c, :top, corner: _) = _sheet();
    CadVec3 at(double x, double y) => top.toSheet(CadVec3(x, y));
    _draw(c, 'DIMLINEAR', [at(0, 0), at(30, 20), at(50, -40)]);
    c.session.redefine([_block(_plate(150, holes: 3, first: 40))]);
    var d = c.entities.last as CadDimension;
    expect(isLost(d), isTrue);
    expect(_size(c), '?');
    expect(c.history.last, contains('1 dimension'));

    c.select([d]);
    final from = Offset(d.points[1].x, d.points[1].y);
    expect(c.beginGripDrag(c.toScreen(from)), isTrue);
    final to = at(65, 20);
    c.endGripDrag(c.toScreen(Offset(to.x, to.y)));
    d = c.entities.last as CadDimension;
    expect(isLost(d), isFalse);
    expect(double.parse(_size(c)), closeTo(65, 0.01));
  });
}
