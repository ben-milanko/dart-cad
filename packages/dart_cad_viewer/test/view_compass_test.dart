import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show OrbitCamera;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const views = {
  'right': CadSceneController.right,
  'left': CadSceneController.left,
  'back': CadSceneController.back,
  'front': CadSceneController.front,
  'top': CadSceneController.top,
  'bottom': CadSceneController.bottom,
};
final corners = {
  'NE': CadSceneController.northEast,
  'NW': CadSceneController.northWest,
  'SW': CadSceneController.southWest,
  'SE': CadSceneController.southEast,
};

String nameOf(OrbitCamera v) =>
    {...views, ...corners}.entries.firstWhere((e) => e.value == v).key;

void main() {
  late List<String> pressed;

  Future<void> show(WidgetTester t, CadSceneController? scene) async {
    pressed = [];
    await t.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [CadDensity.desktop]),
        home: Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => pressed.add('drawing'),
            ),
            Positioned(
              left: 100,
              top: 100,
              child: ViewCompass(
                scene: scene,
                onLook: (v) => pressed.add(nameOf(v)),
                onReset: () => pressed.add('plan'),
                nameOf: nameOf,
                resetName: 'plan',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Offset middle(WidgetTester t) => t.getCenter(find.byType(ViewCompass));

  Future<String> press(WidgetTester t, Offset by) async {
    pressed.clear();
    await t.tapAt(middle(t) + by);
    return pressed.single;
  }

  /// On the ring, which is [open] times as high as it is wide.
  Future<String> ring(
    WidgetTester t,
    double right,
    double up, [
    double open = 1,
  ]) {
    final l = math.sqrt(right * right + up * up) / 41;
    return press(t, Offset(right / l, -up / l * open));
  }

  const home = Offset(-38.5, -38.5);

  CadSceneController look(OrbitCamera from) =>
      CadSceneController(CadViewController(CadDrawing(modelSpace: [])))
        ..camera = from;

  testWidgets('over the plan', (t) async {
    await show(t, null);
    expect(await press(t, home), 'plan');
    expect(await press(t, Offset.zero), 'top');
    expect(await press(t, const Offset(27, 0)), 'right');
    expect(await press(t, const Offset(-27, 0)), 'left');
    expect(await press(t, const Offset(0, -27)), 'back');
    expect(await press(t, const Offset(0, 27)), 'front');
    expect(await ring(t, 1, 1), 'NE');
    expect(await ring(t, -1, 1), 'NW');
    expect(await ring(t, -1, -1), 'SW');
    expect(await ring(t, 1, -1), 'SE');
    // Between them, and in the corners of its square, is the drawing.
    pressed.clear();
    await t.tapAt(middle(t) + const Offset(13, 13));
    await t.tapAt(middle(t) + const Offset(44, 44));
    expect(pressed, ['drawing']);
  });

  testWidgets('turned', (t) async {
    // The far corner is at the top of the ring, the near one at the bottom.
    await show(t, look(CadSceneController.southWest));
    // It is tilted as the ground is.
    final open = 1 / math.sqrt(3);
    expect(await ring(t, 0.5, 1, open), 'NE');
    expect(await ring(t, 0.3, -1, open), 'SW');
    expect(await ring(t, 1, 0, open), 'SE');
    expect(await ring(t, -1, 0, open), 'NW');
    expect(await press(t, const Offset(0, -24)), 'top');
    expect(await press(t, const Offset(0, 20)), 'bottom');
    expect(await press(t, home), 'plan');

    await show(t, look(CadSceneController.front));
    expect(await press(t, const Offset(27, 0)), 'right');
    expect(await press(t, const Offset(0, -27)), 'top');
    expect(await press(t, Offset.zero), 'front');
    // From the side it stays open enough to be pressed.
    expect(await ring(t, 1, 1, 0.3), 'NE');
    expect(await ring(t, 1, -1, 0.3), 'SE');

    // From below, north is down.
    await show(t, look(CadSceneController.bottom));
    expect(await ring(t, 1, 1), 'SE');

    // On its side.
    await show(t, look(CadSceneController.top.copyWith(roll: math.pi / 2)));
    expect(await press(t, const Offset(0, -27)), 'right');
    expect(await ring(t, -1, 1), 'NE');
  });

  testWidgets('says what the pointer is over', (t) async {
    await show(t, null);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(middle(t) + const Offset(27, 0));
    await t.pump();
    final tip = find.byType(Tooltip);
    expect(t.widget<Tooltip>(tip).message, 'right');
    await mouse.moveTo(middle(t) + const Offset(29, -29));
    await t.pump();
    expect(t.widget<Tooltip>(tip).message, 'NE');
    await mouse.moveTo(Offset.zero);
    await t.pump();
    expect(t.widget<Tooltip>(tip).message, '');
    await mouse.removePointer();
  });

  testWidgets('can be used with a screen reader', (t) async {
    final handle = t.ensureSemantics();
    await show(t, null);
    for (final name in [...views.keys, ...corners.keys, 'plan']) {
      t.semantics.tap(find.semantics.byLabel(name));
    }
    expect(pressed, [...views.keys, ...corners.keys, 'plan']);
    handle.dispose();
  });
}
