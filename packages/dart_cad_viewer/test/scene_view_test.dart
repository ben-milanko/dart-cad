import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

CadFace _plate(double z, {CadEntityProps props = _p}) => CadFace(
  props,
  corners: [
    CadVec3(0, 0, z),
    CadVec3(100, 0, z),
    CadVec3(100, 100, z),
    CadVec3(0, 100, z),
  ],
);

final low = _plate(0),
    high = _plate(50, props: const CadEntityProps(layer: 'H'));
const note = CadText(_p, text: 'NOTE', position: CadVec3(150, 0), height: 20);

CadSceneController scene() => CadSceneController(
  CadViewController(
    CadDrawing(
      layers: {'H': const CadLayer('H')},
      modelSpace: [low, high, note],
    ),
  ),
);

Widget host(CadSceneController c) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: const MediaQueryData(),
    child: Center(
      child: SizedBox(
        width: 400,
        height: 300,
        child: CadSceneView(controller: c),
      ),
    ),
  ),
);

/// Pumps the view, letting the engine decode the pictures, until it rests.
Future<void> show(WidgetTester t, CadSceneController c) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() async {
      await t.pumpWidget(host(c));
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });
    await t.pump(const Duration(milliseconds: 200));
  }
}

Offset center(WidgetTester t) => t.getCenter(find.byType(CadSceneView));

void main() {
  testWidgets('selects what is nearest, and sees layers', (t) async {
    final c = scene();
    c.fit(CadSceneController.top);
    await show(t, c);
    c.fit(CadSceneController.top);
    await show(t, c);
    final plate = center(t) - const Offset(80, 0);
    await t.tapAt(plate);
    expect(c.drawing.selection, [high]);
    c.drawing.setLayerVisible('H', false);
    await show(t, c);
    await t.tapAt(plate);
    expect(c.drawing.selection, [low]);

    // The note, though it isn't in the picture, and with Shift both.
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    for (var x = 20.0; x < 180; x += 10) {
      await t.tapAt(center(t) + Offset(x, 60));
      if (c.drawing.selection.length > 1) break;
    }
    expect(c.drawing.selection, [low, note]);
    await t.tapAt(plate);
    expect(c.drawing.selection, [note]);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await show(t, c);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(c.drawing.selection, isEmpty);
  });

  testWidgets('turns about what is under the pointer', (t) async {
    final c = scene()..style = CadViewStyle.shaded;
    await show(t, c);
    final before = c.camera;
    CadVec3 on(CadVec3 p) => c.camera.project(p, 400, 300);
    // The middle of the upper plate.
    const middle = CadVec3(50, 50, 50);
    final at = on(middle);
    final start = t.getTopLeft(find.byType(CadSceneView));
    final g = await t.startGesture(start + Offset(at.x, at.y));
    await g.moveBy(const Offset(40, 0));
    await g.moveBy(const Offset(40, 20));
    // It is marked meanwhile.
    expect((c.orbitCentre! - middle).length, lessThan(1.5));
    await t.pump();
    await g.up();
    expect(c.orbitCentre, isNull);
    expect(c.camera.yaw, isNot(before.yaw));
    expect((on(middle) - at).length, lessThan(1.5));

    final turned = c.camera;
    final m = await t.startGesture(center(t), buttons: kMiddleMouseButton);
    await m.moveBy(const Offset(40, 0));
    await m.moveBy(const Offset(40, 0));
    expect(c.orbitCentre, isNull);
    await m.up();
    expect(c.camera.yaw, turned.yaw);
    expect(c.camera.target, isNot(turned.target));
    await show(t, c);
  });

  testWidgets('keys and the wheel', (t) async {
    final c = scene();
    await show(t, c);
    c.fit();
    final fitted = c.camera.scale;
    for (final (key, check) in [
      (LogicalKeyboardKey.arrowLeft, () => c.camera.yaw),
      (LogicalKeyboardKey.arrowRight, () => c.camera.yaw),
      (LogicalKeyboardKey.arrowUp, () => c.camera.pitch),
      (LogicalKeyboardKey.arrowDown, () => c.camera.pitch),
      (LogicalKeyboardKey.equal, () => c.camera.scale),
      (LogicalKeyboardKey.minus, () => c.camera.scale),
      (LogicalKeyboardKey.equal, () => c.camera.scale),
    ]) {
      final was = check();
      await t.sendKeyEvent(key);
      expect(check(), isNot(was), reason: '$key');
    }
    await t.sendKeyEvent(LogicalKeyboardKey.home);
    expect(c.camera.scale, closeTo(fitted, 1e-9));
    await t.sendEventToBinding(
      PointerScrollEvent(
        position: center(t),
        scrollDelta: const Offset(0, -100),
      ),
    );
    expect(c.camera.scale, greaterThan(fitted));
    await t.sendKeyEvent(LogicalKeyboardKey.keyQ);

    c.drawing.select([low]);
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    expect(c.drawing.drawing.modelSpace, [high, note]);
    await show(t, c);
    expect(c.scene.items.map((i) => i.source).toSet(), {high, note});
  });

  testWidgets('shortcuts are left to the page around it', (t) async {
    final c = scene();
    final typed = <String?>[];
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: CadSceneView(
            controller: c,
            keyInterceptor: (e) {
              if (e is KeyDownEvent) typed.add(e.character);
              return true;
            },
          ),
        ),
      ),
    );
    await t.pump();
    for (final hold in [
      LogicalKeyboardKey.metaLeft,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.altLeft,
    ]) {
      await t.sendKeyDownEvent(hold);
      typed.clear();
      expect(
        await t.sendKeyDownEvent(LogicalKeyboardKey.keyZ, character: 'z'),
        isFalse,
      );
      await t.sendKeyUpEvent(LogicalKeyboardKey.keyZ);
      await t.sendKeyUpEvent(hold);
      expect(typed, isEmpty);
    }
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ, character: 'z');
    expect(typed, ['z']);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('every style draws, on either background', (t) async {
    final c = scene();
    for (final s in CadViewStyle.values) {
      c.style = s;
      c.drawing.darkBackground = !c.drawing.darkBackground;
      await show(t, c);
      expect(t.takeException(), isNull);
    }
    // And with nothing in it at all.
    final empty = CadSceneController(CadViewController(CadDrawing()));
    await show(t, empty);
    expect(empty.scene.items, isEmpty);
    empty.dispose();
  });

  testWidgets('a tool picks, drags, marks and moves', (t) async {
    const at = CadInsert(CadEntityProps(), block: 'B', position: CadVec3.zero);
    final c = CadSceneController(
      CadViewController(
        CadDrawing(
          blocks: {
            'B': CadBlock('B', entities: [low]),
          },
          modelSpace: const [at, note],
        ),
      ),
    );
    await show(t, c);
    c.fit(CadSceneController.top);
    await show(t, c);
    final box = t.getTopLeft(find.byType(CadSceneView));
    final plate = center(t) - const Offset(80, 0);
    final hit = c.pick(plate - box)!;
    expect(hit.place!.insert, at);
    expect(hit.normal, CadVec3.unitZ);
    expect(hit.point.z, closeTo(0, 1e-9));

    final tool = _Tool();
    c.tool = tool;
    c
      ..marks = [
        CadSceneMark(
          color: 0xFF0000,
          triangles: [hit.triangle!.$1, hit.triangle!.$2, hit.triangle!.$3],
        ),
      ]
      ..tints = {hit.place!: 0x00FF00};
    await show(t, c);
    await t.tapAt(plate);
    expect(tool.said, ['tap']);
    expect(c.drawing.selection, isEmpty);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: plate);
    await mouse.moveTo(plate + const Offset(5, 0));
    expect(tool.said.last, 'hover');
    await mouse.moveTo(Offset.zero);
    expect(tool.said.last, 'left');

    final before = c.camera;
    tool.said.clear();
    await t.dragFrom(plate, const Offset(60, 0));
    expect(tool.said.toSet(), {'start', 'drag', 'end'});
    expect(c.camera, before);
    tool.takes = false;
    await t.dragFrom(plate, const Offset(60, 0));
    expect(c.camera, isNot(before));

    c.camera = before;
    c.movePlace(hit.place!, CadMatrix.translation(0, 0, 7));
    await show(t, c);
    expect(c.pick(plate - box)!.point.z, closeTo(7, 1e-9));
    // The next change of the drawing starts afresh.
    c.drawing.hideObjects({at});
    expect(c.tints, isEmpty);
    await show(t, c);
    expect(c.pick(plate - box), isNull);
    c.tool = null;
    await t.pumpWidget(const SizedBox());
    expect(c.pick(Offset.zero), isNull);
  });

  testWidgets('perspective keeps texts, picks and the pivot in place', (
    t,
  ) async {
    final c = scene()..perspective = true;
    await show(t, c);
    c.fit(CadSceneController.top);
    await show(t, c);
    expect(c.perspective, isTrue);
    final box = t.getTopLeft(find.byType(CadSceneView));
    // The text is right of the plates.
    Offset? on;
    for (var x = 399.0; x > 0 && on == null; x -= 2) {
      for (var y = 1.0; y < 300 && on == null; y += 4) {
        c.drawing.clearSelection();
        await t.tapAt(box + Offset(x, y));
        if (c.drawing.selection.contains(note)) on = Offset(x, y);
      }
    }
    expect(on, isNotNull);
    expect(on!.dx, greaterThan(200));
    // The nearer plate is on top, where the pick says.
    final hit = c.pick(center(t) - box - const Offset(80, 0))!;
    expect(hit.item.source, high);
    expect(hit.point.z, closeTo(50, 1e-9));
  });

  testWidgets('starts with the parts, not the drawing around them', (t) async {
    final c = CadSceneController(
      CadViewController(
        CadDrawing(
          modelSpace: [
            low,
            const CadLine(
              CadEntityProps(),
              start: CadVec3(-5000, 0),
              end: CadVec3(5000, 0),
            ),
          ],
        ),
      ),
    );
    await show(t, c);
    final near = c.camera.scale;
    c.fit();
    expect(c.camera.scale, lessThan(near / 10));
  });
}

class _Tool extends CadSceneTool {
  final said = <String>[];
  bool takes = true;

  @override
  void tap(Offset at) => said.add('tap');
  @override
  void hover(Offset? at) => said.add(at == null ? 'left' : 'hover');
  @override
  bool dragStart(Offset at) {
    said.add('start');
    return takes;
  }

  @override
  void dragUpdate(Offset at) => said.add('drag');
  @override
  void dragEnd() => said.add('end');
}
