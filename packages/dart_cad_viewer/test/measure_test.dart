// Measuring on parts while the drawing is turned in space.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

late CadSceneController scene;
CadViewController get c => scene.drawing;

/// A box of 100 by 60 by 40 from zero.
List<CadEntity> _box() {
  CadVec3 v(int i) =>
      CadVec3(i & 1 == 0 ? 0 : 100, i & 2 == 0 ? 0 : 60, i & 4 == 0 ? 0 : 40);
  return [
    for (final [a, b, d, e] in [
      [0, 1, 3, 2],
      [4, 5, 7, 6],
      [0, 1, 5, 4],
      [2, 3, 7, 6],
      [0, 2, 6, 4],
      [1, 3, 7, 5],
    ])
      CadFace(_p, corners: [v(a), v(b), v(d), v(e)]),
  ];
}

/// A pipe of radius 15 round (200, 30), 40 high, with a rim but no lines
/// along it.
List<CadEntity> _pipe() {
  CadVec3 v(int k, double z) => CadVec3(
    200 + 15 * math.cos(math.pi * k / 16),
    30 + 15 * math.sin(math.pi * k / 16),
    z,
  );
  return [
    for (var k = 0; k < 32; k++)
      CadFace(
        _p,
        corners: [v(k, 0), v(k + 1, 0), v(k + 1, 40), v(k, 40)],
        hiddenEdges: 2 | 8,
      ),
  ];
}

Future<void> _show(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() async {
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: Stack(
              children: [
                CadSceneView(controller: scene, autofocus: false),
                CadView(controller: c, turnable: true),
              ],
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });
    await t.pump(const Duration(milliseconds: 200));
  }
  c.lens = scene;
}

Offset _at(double x, double y, double z) => scene.project(CadVec3(x, y, z));

void main() {
  Future<void> start(WidgetTester t) async {
    CadBlock block(String name, List<CadEntity> es) =>
        CadBlock(name, basePoint: CadVec3.zero, entities: es);
    scene = CadSceneController(
      CadViewController(
        CadDrawing(
          units: CadUnits.millimeters,
          blocks: {'B': block('B', _box()), 'P': block('P', _pipe())},
          modelSpace: const [
            CadInsert(_p, block: 'B', position: CadVec3.zero),
            CadInsert(_p, block: 'P', position: CadVec3.zero),
          ],
        ),
      ),
    );
    await _show(t);
    scene.fit(CadSceneController.southWest);
    c.zoomBy(0.8);
    await _show(t);
    c.runCommand('DIST');
  }

  testWidgets('an edge has a length', (t) async {
    await start(t);
    c.hover(_at(25, 0, 40));
    await t.pump();
    final spot = c.pointer.value!.spot!;
    expect(spot.edge, isNotNull);
    expect(c.spotText(spot), 'Length 100.0 mm');
    // Its ends and middle are points instead.
    c.hover(_at(50, 0, 40));
    expect(c.pointer.value!.spot!.edge, isNull);
    expect(c.pointer.value!.snapMode, CadOsnapMode.midpoint);

    // To the edge at the bottom.
    c.measureTap(_at(25, 0, 40));
    expect(c.measuredFrom!.edge, isNotNull);
    expect(c.history.last, 'Length 100.0 mm');
    c.hover(_at(70, 0, 0));
    await t.pump();
    c.measureTap(_at(70, 0, 0));
    expect(c.measuredFrom, isNull);
    final m = c.measurement!;
    expect(m.distance, closeTo(40, 1e-6));
    expect(m.angle, isNull);
    // And across to one that runs the other way.
    c.measureTap(_at(25, 0, 40));
    c.measureTap(_at(0, 20, 0));
    expect(c.measurement!.distance, closeTo(40, 1e-6));
    expect(c.measurementText(c.measurement!), startsWith('∠ 90'));
    await t.pump();
  });

  testWidgets('faces have a distance or an angle', (t) async {
    await start(t);
    c.hover(_at(40, 30, 40));
    await t.pump();
    var spot = c.pointer.value!.spot!;
    expect(spot.face, isA<CadSceneFlat>());
    expect(c.spotText(spot), isNull);
    c.measureTap(_at(40, 30, 40));
    c.hover(_at(40, 0, 15));
    await t.pump();
    c.measureTap(_at(40, 0, 15));
    var m = c.measurement!;
    expect(m.isApart, isFalse);
    expect(m.angle, closeTo(math.pi / 2, 1e-9));
    expect(c.measurementText(m), '∠ 90.0°');
    await t.pump();
    // From a corner straight to the face.
    c.measureTap(_at(0, 60, 40));
    c.measureTap(_at(40, 0, 15));
    m = c.measurement!;
    expect(m.distance, closeTo(60, 1e-6));
    expect(m.dy.abs(), closeTo(60, 1e-6));
    // Faces of one side and the other.
    c.measureTap(_at(40, 30, 40));
    scene.camera = scene.camera.copyWith(pitch: -scene.camera.pitch);
    await _show(t);
    c.measureTap(_at(60, 20, 0));
    m = c.measurement!;
    expect(m.isApart, isTrue);
    expect(m.distance, closeTo(40, 1e-6));
    expect(m.angle, isNull);
  });

  testWidgets('round edges and faces have a diameter', (t) async {
    await start(t);
    // The rim at the front, off the ends of its pieces.
    CadVec3 rim(double k) => CadVec3(
      200 + 15 * math.cos(math.pi * k / 16),
      30 + 15 * math.sin(math.pi * k / 16),
      40,
    );
    c.hover(scene.project(rim(24)));
    await t.pump();
    var spot = c.pointer.value!.spot!;
    expect(spot.mode, CadOsnapMode.center);
    expect((spot.at - const CadVec3(200, 30, 40)).length, lessThan(1e-6));
    expect(c.spotText(spot), 'Ø 30.00 mm');
    c.measureTap(scene.project(rim(24)));
    // The centre stays in reach.
    c.measureTap(_at(200, 30, 40));
    expect(c.measurement!.distance, closeTo(0, 1e-6));

    // The side of it, facing the eye.
    final front = scene.project(rim(21) - const CadVec3(0, 0, 20));
    c.hover(front);
    await t.pump();
    spot = c.pointer.value!.spot!;
    expect(spot.face, isA<CadSceneCylinder>());
    expect(c.spotText(spot), 'Ø 30.00 mm');
    // From its axis to a face of the box.
    c.measureTap(front);
    c.measureTap(_at(0, 20, 20));
    expect(c.measurement!.distance, closeTo(200, 1e-6));
  });
}
