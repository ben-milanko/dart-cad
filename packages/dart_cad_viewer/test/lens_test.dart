// Drawing, snapping, selecting and grips while the drawing is turned in
// space.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show OrbitCamera;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

CadFace _plate(double z) => CadFace(
  _p,
  corners: [
    CadVec3(0, 0, z),
    CadVec3(100, 0, z),
    CadVec3(100, 100, z),
    CadVec3(0, 100, z),
  ],
);

final low = _plate(0), high = _plate(30);
const flat = CadLine(_p, start: CadVec3(150, 0, 20), end: CadVec3(250, 0, 20));
const note = CadText(_p, text: 'NOTE', position: CadVec3(150, 60), height: 20);

Offset? menuAt;
late CadSceneController scene;
CadViewController get c => scene.drawing;

/// The turned drawing with the clear plan over it, as the app shows them.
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
                CadView(
                  controller: c,
                  turnable: true,
                  onContextMenu: (at) => menuAt = at,
                ),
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

Future<void> _start(
  WidgetTester t,
  List<CadEntity> es, {
  OrbitCamera? from,
}) async {
  scene = CadSceneController(CadViewController(CadDrawing(modelSpace: es)));
  c.polarOn = false;
  await _show(t);
  scene.fit(from ?? CadSceneController.southWest);
  c.zoomBy(0.6);
  await _show(t);
}

Offset _at(double x, double y, double z) => scene.project(CadVec3(x, y, z));

/// Clicks near [at], having moved there.
Future<void> _click(
  WidgetTester t,
  Offset at, [
  Offset off = const Offset(2, 1),
]) async {
  c.hover(at + off);
  await t.pump();
  await t.tapAt(at + off, kind: PointerDeviceKind.mouse);
  // Not half of a double-click.
  await t.pump(const Duration(milliseconds: 400));
}

CadVec3 _corner(CadPolyline p, int i) =>
    CadVec3(p.vertices[i].x, p.vertices[i].y, p.elevation);

void _near(CadVec3 a, CadVec3 b, [double by = 1e-6]) =>
    expect((a - b).length, lessThan(by), reason: '$a, not $b');

void main() {
  testWidgets('lines go from corner to corner, on top of a part', (t) async {
    await _start(t, [low, high]);
    c.runCommand('LINE');
    await _click(t, _at(0, 0, 30));
    expect(c.pointer.value!.snapMode, CadOsnapMode.endpoint);
    expect(c.height, 30);
    // The middle of an edge, and a spot with nothing to snap to.
    await _click(t, _at(50, 0, 30));
    c.osnapOn = false;
    await _click(t, _at(60, 40, 30), Offset.zero);
    c.enter();
    final lines = c.entities.whereType<CadLine>().toList();
    expect(lines, hasLength(2));
    _near(lines.first.start, const CadVec3(0, 0, 30));
    _near(lines.first.end, const CadVec3(50, 0, 30));
    _near(lines.last.end, const CadVec3(60, 40, 30));
    expect(c.height, 0);

    // The first point on a level face is as high as that.
    await _show(t);
    c.runCommand('CIRCLE');
    await _click(t, _at(50, 60, 30), Offset.zero);
    c.commandInput('10');
    final circle = c.entities.whereType<CadCircle>().single;
    _near(circle.center, const CadVec3(50, 60, 30));
    c.undo();
    expect(c.entities.whereType<CadCircle>(), isEmpty);
  });

  testWidgets('beside the parts, drawing is on the ground', (t) async {
    await _start(t, [low, high]);
    for (final perspective in [false, true]) {
      scene.perspective = perspective;
      await _show(t);
      c.runCommand('RECTANG');
      await _click(t, _at(-30, -30, 0), Offset.zero);
      await _click(t, _at(-10, -20, 0), Offset.zero);
      final made = c.entities.whereType<CadPolyline>().last;
      _near(_corner(made, 0), const CadVec3(-30, -30));
      _near(_corner(made, 2), const CadVec3(-10, -20));
    }
  });

  testWidgets('flat drawing snaps at its own height', (t) async {
    await _start(t, [flat, note]);
    c.runCommand('LINE');
    await _click(t, _at(250, 0, 20));
    expect(c.height, 20);
    c.hover(_at(200, 0, 20) + const Offset(1, 2));
    expect(c.pointer.value!.snapMode, CadOsnapMode.midpoint);
    expect((c.pointer.value!.mark! - _at(200, 0, 20)).distance, lessThan(1e-6));
    // Asked for one that isn't there.
    c.commandInput('CEN');
    final before = c.command!.base;
    await _click(t, _at(200, 0, 20));
    expect(c.command!.base, before);
    c.cancel();
  });

  testWidgets('windows, fences and clicks select what is seen', (t) async {
    await _start(t, [low, high, flat, note]);
    Future<void> drag(Offset a, Offset b) async {
      c.clearSelection();
      final g = await t.startGesture(a, kind: PointerDeviceKind.mouse);
      for (var i = 1; i <= 5; i++) {
        await g.moveTo(Offset.lerp(a, b, i / 5)!);
        await t.pump();
      }
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
    }

    const screen = Rect.fromLTRB(1, 1, 799, 599);
    await drag(screen.topLeft, screen.bottomRight);
    expect(c.selection, hasLength(4));
    // Round one end of the line: not all of it, but some.
    final end = _at(250, 0, 20);
    await drag(end - const Offset(20, 20), end + const Offset(20, 20));
    expect(c.selection, isEmpty);
    await drag(end + const Offset(20, 20), end - const Offset(20, 20));
    expect(c.selection, [flat]);

    // By clicks: the upper plate hides the lower one.
    c.clearSelection();
    await _click(t, _at(50, 50, 30), Offset.zero);
    expect(c.selection, [high]);
    c.clearSelection();
    await _click(t, screen.topLeft, Offset.zero);
    expect(c.placingWindow, isTrue);
    await _click(t, screen.bottomRight, Offset.zero);
    expect(c.selection, hasLength(4));

    // A fence across the line, and a polygon round the text.
    c.clearSelection();
    c.runCommand('ERASE');
    c.commandInput('F');
    await _click(t, _at(200, -10, 20), Offset.zero);
    await _click(t, _at(200, 10, 20), Offset.zero);
    c.enter();
    expect(c.selection, [flat]);
    c.commandInput('WP');
    for (final p in [
      _at(110, 10, 0),
      _at(300, 10, 0),
      _at(300, 140, 0),
      _at(110, 140, 0),
    ]) {
      await _click(t, p, Offset.zero);
    }
    c.enter();
    expect(c.selection, [flat, note]);
    c.enter();
    expect(c.entities, [low, high]);
  });

  testWidgets('grips are at the height of the object and keep it', (t) async {
    await _start(t, [flat]);
    c.select([flat]);
    await t.pump();
    c.osnapOn = false;
    final from = _at(250, 0, 20);
    expect(c.gripAt(from), isNotNull);
    final g = await t.startGesture(from, kind: PointerDeviceKind.mouse);
    final to = _at(230, 40, 20);
    for (var i = 1; i <= 5; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 5)!);
      await t.pump();
    }
    await g.up();
    await t.pump(const Duration(milliseconds: 400));
    final moved = c.entities.single as CadLine;
    _near(moved.end, const CadVec3(230, 40, 20));
    _near(moved.start, flat.start);
  });

  testWidgets('MOVE keeps heights and shows where things go', (t) async {
    await _start(t, [low, high]);
    c.select([high]);
    c.runCommand('MOVE');
    await _click(t, _at(0, 0, 30));
    c.osnapOn = false;
    c.hover(_at(-20, -20, 30));
    await t.pump();
    await _click(t, _at(-40, 0, 30), Offset.zero);
    final moved = c.entities.last as CadFace;
    _near(moved.corners.first, const CadVec3(-40, 0, 30));
  });

  testWidgets('from the side there is no telling where a point is', (t) async {
    await _start(t, [low, high], from: CadSceneController.front);
    c.runCommand('LINE');
    await _click(t, _at(-10, 0, 20), Offset.zero);
    expect(c.command!.base, isNull);
    expect(c.history.last, c.strings.noteSeenFromEdge);
    // Corners still are.
    await _click(t, _at(0, 0, 30));
    expect(c.command!.base, isNotNull);
    c.cancel();
  });

  testWidgets('panning, zooming and turning go through it', (t) async {
    await _start(t, [low, high]);
    final at = _at(100, 0, 30);
    c.zoomAt(at, 2);
    expect((_at(100, 0, 30) - at).distance, lessThan(1e-6));
    c.panBy(const Offset(10, 20));
    expect(
      (_at(100, 0, 30) - at - const Offset(10, 20)).distance,
      closeTo(0, 1e-6),
    );
    c.zoomToRect(Rect.fromCenter(center: _at(0, 0, 0), width: 80, height: 60));
    expect((_at(0, 0, 0) - const Offset(400, 300)).distance, closeTo(0, 1e-6));
    c.zoomExtents();
    await _show(t);
    final pitch = scene.camera.pitch;
    // One finger turns.
    final finger = await t.startGesture(const Offset(400, 300));
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(0, 30));
    expect(scene.orbitCentre, isNotNull);
    await finger.up();
    expect(scene.orbitCentre, isNull);
    await t.pump(const Duration(milliseconds: 400));
    expect(scene.camera.pitch, isNot(pitch));
    // The middle button pans, with Shift it turns.
    final yaw = scene.camera.yaw;
    final g = await t.startGesture(
      const Offset(400, 300),
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    final target = scene.camera.target;
    await g.moveBy(const Offset(30, 0));
    await g.up();
    expect(scene.camera.yaw, yaw);
    expect(scene.camera.target, isNot(target));
    c.lens = null;
    expect(c.toScreen(c.center), const Offset(400, 300));
  });

  testWidgets('keys go to the command', (t) async {
    await _start(t, [flat]);
    c.runCommand('LINE');
    await _click(t, _at(150, 0, 20));
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(c.command, isNull);
    c.select([flat]);
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    expect(c.entities, isEmpty);
  });

  testWidgets('Shift and a drag select in a window', (t) async {
    await _start(t, [low, high, flat]);
    final pitch = scene.camera.pitch;
    Future<void> drag(Offset a, Offset b) async {
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      final g = await t.startGesture(a, kind: PointerDeviceKind.mouse);
      for (var i = 1; i <= 5; i++) {
        await g.moveTo(Offset.lerp(a, b, i / 5)!);
        await t.pump();
      }
      await g.up();
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pump(const Duration(milliseconds: 400));
    }

    final end = _at(250, 0, 20);
    const by = Offset(20, 20);
    await drag(end + by, end - by);
    expect(c.selection, [flat]);
    // From an object, and from the grip on its corner: it adds.
    await drag(_at(50, 50, 30), _at(-40, 60, 0));
    expect(c.selection, unorderedEquals([flat, low, high]));
    // All in it are selected already, so they are taken out.
    await drag(end + by, end - by);
    expect(c.selection, unorderedEquals([low, high]));
    // A grip of the upper plate stays put.
    final corner = _at(100, 0, 30);
    await drag(corner + const Offset(1, 0), end - by);
    expect(c.entities, [low, high, flat]);
    expect(c.command, isNull);
    // Neither turned the view.
    expect(scene.camera.pitch, pitch);
  });

  testWidgets('a right-click selects what is seen there', (t) async {
    await _start(t, [low, high, flat]);
    menuAt = null;
    final at = _at(200, 0, 20);
    await t.tapAt(at, buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await t.pump(const Duration(milliseconds: 400));
    expect(c.selection, [flat]);
    expect(menuAt, at);
  });

  testWidgets('a round edge of a part snaps to its middle', (t) async {
    CadVec3 rim(int k) => CadVec3(
      50 + 20 * math.cos(math.pi * k / 16),
      50 + 20 * math.sin(math.pi * k / 16),
      30,
    );
    final disc = CadBlock(
      'D',
      basePoint: CadVec3.zero,
      entities: [
        for (var k = 0; k < 32; k++)
          CadFace(
            _p,
            corners: [
              const CadVec3(50, 50, 30),
              rim(k),
              rim(k + 1),
              rim(k + 1),
            ],
            hiddenEdges: 13,
          ),
      ],
    );
    scene = CadSceneController(
      CadViewController(
        CadDrawing(
          blocks: {'D': disc},
          modelSpace: const [CadInsert(_p, block: 'D', position: CadVec3.zero)],
        ),
      ),
    );
    await _show(t);
    scene.fit(CadSceneController.southWest);
    c.zoomBy(0.6);
    await _show(t);
    c.runCommand('LINE');
    final middle = _at(50, 50, 30);
    // On the edge, at the end of one of its pieces.
    c.hover(scene.project(rim(3)));
    var p = c.pointer.value!;
    expect(p.snapMode, CadOsnapMode.center);
    expect((p.snap! - const Offset(50, 50)).distance, lessThan(1e-6));
    expect(p.height, closeTo(30, 1e-6));
    expect((p.mark! - middle).distance, lessThan(1e-6));
    // From there to near its middle.
    c.hover(middle + const Offset(4, 3));
    p = c.pointer.value!;
    expect(p.snapMode, CadOsnapMode.center);
    c.hover(middle + const Offset(30, 0));
    expect(c.pointer.value!.snap, isNull);
    // A mark stays on its middle when the wheel zooms.
    final edge = scene.project(rim(3));
    c.hover(edge);
    final origin = t.getTopLeft(find.byType(CadView));
    await t.sendEventToBinding(
      PointerScrollEvent(
        position: origin + edge,
        scrollDelta: const Offset(0, -100),
      ),
    );
    await t.pump();
    p = c.pointer.value!;
    expect(p.snapMode, CadOsnapMode.center);
    expect((p.mark! - _at(50, 50, 30)).distance, lessThan(1e-6));
    expect((p.mark! - middle).distance, greaterThan(5));
    // Not when that is switched off.
    c.osnapModes = {...c.osnapModes}..remove(CadOsnapMode.center);
    c.hover(scene.project(rim(3)));
    expect(c.pointer.value!.snap, isNull);
    c.hover(middle + const Offset(4, 3));
    expect(c.pointer.value!.snap, isNull);
  });
}
