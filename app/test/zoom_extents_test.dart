import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/command_line.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Lets the engine finish the pictures of the turned view.
Future<void> _draw(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  for (final turned in [false, true]) {
    final where = turned ? 'the turned view' : 'the plan';
    testWidgets('every way to zoom to extents in $where', (t) async {
      final c = await newDrawing(t);
      c.session.change(
        c.entities,
        add: const [
          CadFace(
            CadEntityProps(),
            corners: [
              CadVec3(0, 0, 10),
              CadVec3(100, 0, 10),
              CadVec3(100, 50, 10),
              CadVec3(0, 50, 10),
            ],
          ),
        ],
        label: 'x',
      );
      await settle(t);
      if (turned) c.runCommand('SWISO');
      await _draw(t);
      final view = find.byType(turned ? CadSceneView : CadView);
      double scale() => turned
          ? t.widget<CadSceneView>(view).controller.camera.scale
          : c.scale;
      c.zoomExtents();
      await _draw(t);
      final whole = scale();

      // Straight onto the drawing, with no click on the command line first.
      Future<void> type(String letters) async {
        for (final l in letters.split('')) {
          await t.sendKeyEvent(
            LogicalKeyboardKey(l.codeUnitAt(0)),
            character: l,
          );
        }
        await t.pump();
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await _draw(t);
      }

      final ways = <String, Future<void> Function()>{
        'the ribbon': () async {
          await ribbonTab(t, 'View');
          await t.tap(find.textContaining(RegExp(r'^Zoom\s+extents')));
        },
        'Home': () => t.sendKeyEvent(LogicalKeyboardKey.home),
        'ZE': () => type('ze'),
        'Z then E': () async {
          await type('z');
          await type('e');
        },
        'a double click of the wheel': () async {
          for (var i = 0; i < 2; i++) {
            final m = await t.startGesture(
              t.getCenter(view),
              kind: PointerDeviceKind.mouse,
              buttons: kMiddleMouseButton,
            );
            await m.up(timeStamp: Duration(milliseconds: 50));
            await t.pump(const Duration(milliseconds: 60));
          }
        },
        'the right-click menu': () async {
          c.clearSelection();
          await t.tapAt(
            t.getTopLeft(view) + const Offset(150, 300),
            buttons: kSecondaryButton,
          );
          await _draw(t);
          await t.tap(find.text('Zoom extents').last);
        },
        'the right-click menu of an object': () async {
          c.selectAll();
          await t.tapAt(t.getCenter(view), buttons: kSecondaryButton);
          await _draw(t);
          expect(c.selection, isNotEmpty);
          await t.ensureVisible(find.text('Zoom extents').last);
          await _draw(t);
          await t.tap(find.text('Zoom extents').last);
        },
      };
      for (final MapEntry(key: name, value: way) in ways.entries) {
        if (turned) {
          final s = t.widget<CadSceneView>(view).controller;
          s.camera = s.camera.zoom(0.5);
        } else {
          c.zoomBy(0.5);
        }
        await _draw(t);
        expect(scale(), closeTo(whole / 2, whole / 100));
        await way();
        await _draw(t);
        expect(scale(), closeTo(whole, whole / 100), reason: name);
        c.cancel();
        await _draw(t);
        c.zoomExtents();
        await _draw(t);
      }
    });

    testWidgets('ZOOM shows its options in $where', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      final c = await newDrawing(t);
      c.runCommand('LINE');
      for (final p in ['0,0', '100,0', '']) {
        c.commandInput(p);
      }
      c.runCommand('LINE');
      for (final p in ['0,50', '10,55', '']) {
        c.commandInput(p);
      }
      final small = c.entities.last;
      c.clearSelection();
      await settle(t);
      if (turned) c.runCommand('SWISO');
      await _draw(t);
      double scale() => turned
          ? t
                .widget<CadSceneView>(find.byType(CadSceneView))
                .controller
                .camera
                .scale
          : c.scale;
      Finder option(String label) => find.widgetWithText(CommandOption, label);
      Future<void> key(LogicalKeyboardKey k, [String? character]) async {
        await t.sendKeyEvent(k, character: character);
        await _draw(t);
      }

      c.zoomExtents();
      await _draw(t);
      final whole = scale();

      // Before Enter, what can be typed in one go.
      await key(LogicalKeyboardKey.keyZ, 'z');
      expect(option('ZOOM (Z)'), findsOneWidget);
      expect(option('Extents (ZE)'), findsOneWidget);
      await key(LogicalKeyboardKey.keyE, 'e');
      expect(option('Extents (ZE)'), findsOneWidget);
      expect(option('Previous (ZP)'), findsNothing);
      await key(LogicalKeyboardKey.escape);

      // After it, the options.
      await key(LogicalKeyboardKey.keyZ, 'z');
      await key(LogicalKeyboardKey.enter);
      expect(find.textContaining('ZOOM  Drag a box'), findsOneWidget);
      expect(option('Extents'), findsOneWidget);
      expect(option('Object'), findsOneWidget);
      // E is no longer the start of ERASE.
      await key(LogicalKeyboardKey.keyE, 'e');
      expect(option('ERASE (E)'), findsNothing);
      expect(option('Extents'), findsOneWidget);
      await key(LogicalKeyboardKey.enter);
      expect(option('Extents'), findsNothing);
      expect(scale(), closeTo(whole, whole / 100));

      // To the selection, and back.
      c.select([small]);
      await _draw(t);
      await key(LogicalKeyboardKey.keyZ, 'z');
      await key(LogicalKeyboardKey.enter);
      await t.tap(option('Object'));
      await _draw(t);
      expect(scale(), greaterThan(whole * 3));
      await key(LogicalKeyboardKey.keyZ, 'z');
      await key(LogicalKeyboardKey.enter);
      await t.tap(option('Previous'));
      await _draw(t);
      expect(scale(), closeTo(whole, whole / 100));

      await ribbonTab(t, 'View');
      await t.tap(find.textContaining(RegExp(r'^Zoom to\s+selection')).first);
      await _draw(t);
      expect(scale(), greaterThan(whole * 3));
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
