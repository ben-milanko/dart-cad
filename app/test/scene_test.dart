import 'dart:io';
import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _face = CadFace(
  CadEntityProps(),
  corners: [
    CadVec3(0, 0, 10),
    CadVec3(100, 0, 10),
    CadVec3(100, 50, 10),
    CadVec3(0, 50, 10),
  ],
);

final _turned = find.byType(CadSceneView), _plan = find.byType(CadView);

/// Lets the engine finish the pictures of the turned view.
Future<void> _draw(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 200));
  }
}

/// Drags by [by] with the middle button and Shift.
Future<void> _orbit(WidgetTester t, Offset by) async {
  await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  final mouse = await t.startGesture(
    t.getCenter(_turned.evaluate().isEmpty ? _plan : _turned),
    kind: PointerDeviceKind.mouse,
    buttons: kMiddleMouseButton,
  );
  for (var i = 0; i < 10; i++) {
    await mouse.moveBy(by / 10);
    await t.pump();
  }
  expect(_scene(t).orbitCentre, isNotNull);
  await mouse.up();
  if (_turned.evaluate().isNotEmpty) expect(_scene(t).orbitCentre, isNull);
  await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await _draw(t);
}

CadSceneController _scene(WidgetTester t) =>
    t.widget<CadSceneView>(_turned).controller;

Future<void> _choose(WidgetTester t, String menu, String item) async {
  await t.tap(find.text(menu));
  await settle(t);
  await t.tap(find.text(item).last);
  await settle(t);
  await _draw(t);
}

void main() {
  testWidgets('the plan turns in space and back with no switch', (t) async {
    final c = await newDrawing(t);
    c.session.change(c.entities, add: [line(0, 0, 100, 50)], label: 'x');
    await settle(t);
    c.lookAt(const Offset(40, 30), 3);
    await settle(t);
    await _orbit(t, const Offset(30, -60));
    expect(_turned, findsOne);
    // The plan is out of sight once the turned view has a picture.
    expect(c.lens, isNotNull);
    final scene = _scene(t);
    expect(scene.camera.pitch, lessThan(1.2));
    expect(scene.camera.scale, 3);
    // In the middle, where the drag began, nothing moved.
    expect(scene.camera.target.x, closeTo(40, 1e-6));

    // The same drag back ends in the plan, which looks there.
    await _orbit(t, const Offset(-30, 63));
    expect(_turned, findsNothing);
    expect(_plan, findsOne);
    expect(c.scale, 3);
    expect(c.center.dx, closeTo(40, 1e-6));
    expect(c.center.dy, closeTo(30, 1e-6));

    // Without Shift it pans, as ever.
    final mouse = await t.startGesture(
      t.getCenter(_plan),
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    await mouse.moveBy(const Offset(30, 0));
    await mouse.up();
    await settle(t);
    expect(_turned, findsNothing);
    expect(c.center.dx, closeTo(30, 1e-6));
  });

  testWidgets('a trackpad turns with Shift', (t) async {
    final c = await newDrawing(t);
    c.session.change(c.entities, add: [line(0, 0, 100, 50)], label: 'x');
    await settle(t);
    final at = c.center;
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    final pad = await t.createGesture(kind: PointerDeviceKind.trackpad);
    await pad.panZoomStart(t.getCenter(_plan));
    await pad.panZoomUpdate(t.getCenter(_plan), pan: const Offset(0, -40));
    await t.pump();
    await pad.panZoomUpdate(t.getCenter(_plan), pan: const Offset(0, -80));
    await pad.panZoomEnd();
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await _draw(t);
    expect(_turned, findsOne);
    expect(_scene(t).camera.pitch, closeTo(1.5708 - 0.8, 1e-3));
    expect(c.center, at);
  });

  testWidgets('parts are shaded when turned, and stay so from above', (
    t,
  ) async {
    final c = await newDrawing(t);
    c.session.change(c.entities, add: [_face], label: 'x');
    await settle(t);
    expect(find.text('Wireframe'), findsOne);
    await _orbit(t, const Offset(0, -60));
    expect(find.text('Shaded with edges'), findsOne);
    await _choose(t, 'View from', 'Top');
    expect(_turned, findsOne);
    await _choose(t, 'Shaded with edges', 'Wireframe');
    expect(_turned, findsNothing);
    // A style can be chosen without turning.
    await _choose(t, 'Wireframe', 'Hidden');
    expect(_scene(t).isPlan, isTrue);
    expect(_scene(t).style, CadViewStyle.hidden);
    await _choose(t, 'Hidden', 'Perspective');
    expect(_scene(t).perspective, isTrue);
  });

  testWidgets('views, zooming, commands and the way back', (t) async {
    t.view
      ..physicalSize = const Size(1600, 1000)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = await newDrawing(t);
    c.session.change(c.entities, add: [line(0, 0, 100, 50)], label: 'x');
    await settle(t);
    await _choose(t, 'Top', 'Front');
    final scene = _scene(t);
    expect(scene.camera.pitch, 0);
    expect(find.text('Front'), findsOne);
    final fitted = scene.camera.scale;
    await ribbonTab(t, 'View');
    await t.tap(find.byTooltip('Zoom in (+)'));
    await _draw(t);
    expect(scene.camera.scale, greaterThan(fitted));
    await t.tap(find.byTooltip('Zoom extents (Home)'));
    await _draw(t);
    expect(scene.camera.scale, closeTo(fitted, 1e-9));
    await t.tap(find.text('Back to plan').last);
    await settle(t);
    expect(_plan, findsOne);

    // Commands that pick points work while turned, and so does turning
    // while they run.
    expect(c.runCommand('3DO'), isTrue);
    await _draw(t);
    expect(_turned, findsOne);
    c.runCommand('LINE');
    await settle(t);
    expect(_turned, findsOne);
    // Clear of the buttons over the view.
    _scene(t).camera = _scene(t).camera.zoom(0.7);
    await _draw(t);
    final corner = t.getTopLeft(_turned);
    await t.tapAt(corner + _scene(t).project(const CadVec3(100, 50)));
    await settle(t);
    expect(c.command!.base, const Offset(100, 50));
    await _orbit(t, const Offset(40, 10));
    expect(c.command!.base, const Offset(100, 50));
    await t.tapAt(corner + _scene(t).project(CadVec3.zero));
    await settle(t);
    c.cancel();
    final made = c.entities.last as CadLine;
    expect(made.start, const CadVec3(100, 50));
    expect(made.end, CadVec3.zero);
    // Measuring is done in space too.
    c.runCommand('DIST');
    await settle(t);
    expect(_turned, findsOne);
    await t.tapAt(corner + _scene(t).project(const CadVec3(50, 25)));
    await settle(t);
    await t.tapAt(corner + _scene(t).project(CadVec3.zero));
    await settle(t);
    expect(c.measurement!.distance, closeTo(math.sqrt(3125), 1e-9));
    // By the drawing and on the command line.
    expect(find.textContaining('ΔZ'), findsNWidgets(2));
    c.cancel();
    c.tool = c.defaultTool;

    c.runCommand('ORBIT');
    await _draw(t);
    expect(_turned, findsOne);
    c.runCommand('PLAN');
    await settle(t);
    expect(_plan, findsOne);
  });

  testWidgets('styles and views by command', (t) async {
    final c = await newDrawing(t);
    c.session.change(c.entities, add: [_face], label: 'x');
    await settle(t);
    expect(c.runCommand('VSXRAY'), isTrue);
    await _draw(t);
    expect(_scene(t).style, CadViewStyle.xRay);
    expect(find.text('X-ray'), findsOne);
    c.runCommand('FRONT');
    await _draw(t);
    expect(_scene(t).looksFrom(CadSceneController.front), isTrue);
    expect(_scene(t).style, CadViewStyle.xRay);
    c.runCommand('PERSPECTIVE');
    await _draw(t);
    expect(_scene(t).perspective, isTrue);
    c.runCommand('VSCURRENT');
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(find.text('Realistic'), findsNothing);
    // What is typed next is a command again.
    expect(
      primaryFocus!.context!.findAncestorWidgetOfExactType<MenuAnchor>(),
      isNull,
    );
    c.runCommand('VSCURRENT');
    await settle(t);
    await t.tap(find.text('Realistic'));
    await _draw(t);
    expect(_scene(t).style, CadViewStyle.realistic);
  });

  testWidgets('a viewport on a sheet takes a style', (t) async {
    final c = await newDrawing(t);
    c.session.change(c.entities, add: [_face], label: 'x');
    c.addLayout(
      makeLayout(
        c.drawing,
        CadBounds()
          ..add(0, 0)
          ..add(200, 200),
      ),
      label: 'x',
    );
    await settle(t);
    CadViewport view(double x) => CadViewport(
      const CadEntityProps(),
      center: CadVec3(x, 100),
      width: 80,
      height: 80,
      viewCenter: const CadVec3(50, 25),
      viewHeight: 100,
    );
    List<CadViewport> views() =>
        c.entities.whereType<CadViewport>().skip(1).toList();
    const sheet = CadViewport(
      CadEntityProps(),
      center: CadVec3(100, 100),
      width: 200,
      height: 200,
      viewCenter: CadVec3(100, 100),
      viewHeight: 200,
    );
    c
      ..select(views())
      ..eraseSelection();
    // Without one there is nothing to style.
    c.runCommand('VSSHADED');
    expect(c.viewportsToStyle, isEmpty);
    c.addEntities([
      if (c.entities.whereType<CadViewport>().isEmpty) sheet,
      view(60),
    ]);
    await settle(t);
    c.select([]);
    c.runCommand('VS');
    await settle(t);
    await t.tap(find.text('Conceptual'));
    await settle(t);
    expect(views().single.style, CadViewStyle.conceptual);
    // Of two, the one that is selected.
    c.addEntities([view(160)]);
    c.select([]);
    c.runCommand('VSHIDDEN');
    expect(views().last.style, CadViewStyle.wireframe);
    c.select([views().last]);
    c.runCommand('VSHIDDEN');
    expect(views().map((v) => v.style), {
      CadViewStyle.conceptual,
      CadViewStyle.hidden,
    });
    // Or the one being worked in.
    c.enterViewport(views().first);
    c.runCommand('VSGRAY');
    expect(c.activeViewport!.style, CadViewStyle.shadesOfGray);
    c.leaveViewport();
    expect(views().first.style, CadViewStyle.shadesOfGray);
  });

  group('another drawing opens', () {
    const picker = MethodChannel('plugins.flutter.io/file_selector');
    late Directory dir;
    late String first, second;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('dartcad_test');
      String write(String name, CadEntity e) {
        final d = CadDrawing(
          layers: {'0': const CadLayer('0')},
          modelSpace: [_face, e],
        );
        final f = File('${dir.path}/$name')..writeAsBytesSync(encodeDxf(d));
        return f.path;
      }

      first = write('first.dxf', line(0, 0, 100, 50));
      second = write('second.dxf', line(0, 0, 200, 90));
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(picker, (_) async => [second]);
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(picker, null);
      dir.deleteSync(recursive: true);
    });

    for (final closed in [false, true]) {
      for (final (how, commands) in [
        ('in the plan', <String>[]),
        ('while turned', ['3DORBIT']),
        ('back from being turned', ['3DORBIT', 'PLAN']),
        ('while putting parts together', ['ASSEMBLY']),
      ]) {
        final when = closed ? 'after one is closed' : 'over one';
        testWidgets('$when $how', (t) async {
          setWindow(t, const Size(1400, 900));
          await t.pumpWidget(
            DartCadApp(recents: RecentFiles.memory(), startupFile: first),
          );
          await waitFor(t, _plan);
          await settle(t);
          final old = controllerOf(t);
          for (final command in commands) {
            old.runCommand(command);
            await _draw(t);
          }
          if (closed) {
            await t.tap(find.byTooltip('Close tab'));
            await settle(t);
            expect(_plan, findsNothing);
            expect(t.takeException(), isNull);
            await t.tap(find.text('Open drawing'));
          } else {
            await t.tap(find.byTooltip('File'));
            await settle(t);
            await t.tap(find.text('Open…'));
          }
          await waitUntil(
            t,
            () =>
                find.textContaining('Could not').evaluate().isNotEmpty ||
                _plan.evaluate().isNotEmpty && controllerOf(t) != old,
          );
          await _draw(t);
          expect(find.textContaining('Could not'), findsNothing);
          expect(_turned, findsNothing);

          // And the new one turns.
          final c = controllerOf(t)..runCommand('3DORBIT');
          await _draw(t);
          expect(_scene(t).drawing, c);
          expect(c.lens, _scene(t));
        });
      }
    }
  });

  testWidgets('the compass turns the view smoothly, and back', (t) async {
    final c = await newDrawing(t);
    c.session.change(c.entities, add: [_face], label: 'x');
    await settle(t);
    Offset at(double x, double y) =>
        t.getCenter(find.byType(ViewCompass)) + Offset(x, y) * 1.5;
    // The quarter at the bottom left, from the plan.
    await t.tapAt(at(-29, 29));
    await t.pump();
    final scene = _scene(t);
    // It has the name of where it is going at once.
    expect(find.text('Southwest isometric'), findsOne);
    expect(scene.isPlan, isFalse);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    final pitch = scene.camera.pitch;
    expect(pitch, inExclusiveRange(0.62, 1.57));
    await _draw(t);
    expect(scene.camera.pitch, closeTo(0.6155, 1e-3));
    expect(scene.turning, isNull);
    expect(scene.style, CadViewStyle.shadedWithEdges);

    // Dragging takes over from it.
    scene.turnTo(CadSceneController.front);
    final done = scene.turning!;
    scene.turn(10, 0);
    expect(await done, isFalse);
    expect(scene.camera.pitch, closeTo(0.6155, 1e-3));

    // The button beside it leads back to the plan, though parts are shaded.
    await t.tapAt(at(-38.5, -38.5));
    await _draw(t);
    await settle(t);
    expect(_turned, findsNothing);
    // There it shows everything.
    c.lookAt(const Offset(1000, 1000), 30);
    await t.tapAt(at(-38.5, -38.5));
    await settle(t);
    expect(c.center.dx, closeTo(50, 1));
  });
}
