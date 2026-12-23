// LIGHT: where the light in the 3D view comes from, pointed at and typed.
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _part = PartSource.solids(const [
  SolidFeature(
    kind: SolidKind.box,
    sizes: {SolidSize.length: 40, SolidSize.width: 30, SolidSize.height: 20},
  ),
]);

CadDrawing _drawing() => CadDrawing(
  layers: const {'0': CadLayer('0')},
  units: CadUnits.millimeters,
  blocks: {'A': _part.block('A')!},
  modelSpace: const [
    CadInsert(CadEntityProps(), block: 'A', position: CadVec3.zero),
  ],
);

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

void main() {
  late CadSceneController scene;
  CadViewController c() => scene.drawing;

  Future<void> show(WidgetTester t) async {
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
                  CadView(controller: c(), turnable: true),
                ],
              ),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      await t.pump(const Duration(milliseconds: 200));
    }
    c().lens = scene;
  }

  Future<void> start(WidgetTester t) async {
    scene = CadSceneController(CadViewController(_drawing()));
    await show(t);
    scene.fit(CadSceneController.southWest);
    await show(t);
  }

  void near(CadVec3 a, CadVec3 b, [double off = 1e-6]) =>
      expect((a - b).length, lessThan(off), reason: '$a, $b');

  testWidgets('follows the pointer, and a click keeps it', (t) async {
    await start(t);
    _type(c(), ['LIGHT']);
    expect(c().command!.prompt, 'Click where the light comes from');
    // In the middle of the view it comes from the viewer.
    c().hover(const Offset(400, 300));
    near(scene.light.from, const CadVec3(0, 0, 1));
    c().hover(const Offset(700, 300));
    near(scene.light.from, const CadVec3(1, 0));
    c().hover(const Offset(400, 150));
    expect(scene.light.from.y, closeTo(0.5, 1e-6));
    // Past the edge of the ball as from its edge.
    c().hover(const Offset(10, 300));
    near(scene.light.from, const CadVec3(-1, 0));
    c().cancel();
    expect(scene.light, CadLight.usual);

    _type(c(), ['LIGHT']);
    c().hover(const Offset(550, 300));
    await t.pump();
    await t.tapAt(const Offset(550, 300), kind: PointerDeviceKind.mouse);
    await t.pump(const Duration(milliseconds: 400));
    expect(c().command, isNull);
    expect(scene.light.from.x, closeTo(0.5, 1e-3));
    expect(c().undoLabel, isNull, reason: 'the drawing is as it was');
    c().hover(const Offset(100, 100));
    expect(scene.light.from.x, closeTo(0.5, 1e-3));
  });

  testWidgets('is typed, before the viewer or in the model', (t) async {
    await start(t);
    _type(c(), ['LIGHTS', 'Angle']);
    expect(c().command!.prompt, contains('below zero for the left <-19>'));
    // Then the pointer doesn't count.
    c().hover(const Offset(400, 300));
    expect(scene.light, CadLight.usual);
    _type(c(), ['30']);
    expect(c().command!.prompt, contains('from above, in degrees <22>'));
    _type(c(), ['40']);
    expect(scene.light.angles.$1, closeTo(30, 1e-6));
    expect(scene.light.angles.$2, closeTo(40, 1e-6));
    // Enter leaves them.
    _type(c(), ['LIGHT', 'A', '', '']);
    expect(scene.light.angles.$1, closeTo(30, 1e-6));

    // It stays where it was in the view as that is now.
    final e = scene.camera, v = scene.light.from;
    _type(c(), ['LIGHT', 'Model']);
    expect(c().command, isNull);
    expect(scene.light.withModel, isTrue);
    near(
      scene.light.from,
      e.rightAxis * v.x + e.upAxis * v.y + e.backAxis * v.z,
    );
    _type(c(), ['LIGHT', 'Angle']);
    expect(c().command!.prompt, startsWith('Type its direction in the plan'));
    _type(c(), ['0', '90']);
    near(scene.light.from, CadVec3.unitZ);
    _type(c(), ['LIGHT']);
    expect(c().command!.keywords, contains('Viewer'));
    c().hover(const Offset(400, 300));
    near(scene.light.from, scene.towardsViewer);
    c().cancel();
    _type(c(), ['LIGHT', 'Viewer']);
    expect(scene.light.withModel, isFalse);
    near(
      scene.light.from,
      CadVec3(0, scene.camera.upAxis.z, scene.camera.backAxis.z),
    );

    _type(c(), ['LIGHT', 'Brightness']);
    expect(c().command!.prompt, endsWith('<100>'));
    _type(c(), ['5']);
    expect(c().history.last, startsWith('The brightness has to be'));
    _type(c(), ['150']);
    expect(scene.light.brightness, 1.5);
    _type(c(), ['LIGHT', 'B', '']);
    expect(scene.light.brightness, 1.5);
    _type(c(), ['LIGHT', '']);
    expect(c().command, isNull);
    _type(c(), ['LIGHT', 'Reset']);
    expect(scene.light, CadLight.usual);
  });

  test('needs a 3D view', () {
    final c = CadViewController(_drawing());
    _type(c, ['LIGHT']);
    expect(c.command, isNull);
    expect(c.history.last, 'Turn the drawing in 3D first.');
  });
}
