import 'dart:io';

import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/command_line.dart';
import 'package:dartcad/src/notices.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  BuildContext page(WidgetTester t) => t.element(find.byType(CadView));

  testWidgets('a notice is small, over the drawing, and goes by itself', (
    t,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await newDrawing(t);
    notify(page(t), 'Saved plan.dxf', kind: NoticeKind.done);
    await settle(t);
    final card = find
        .ancestor(of: find.text('Saved plan.dxf'), matching: find.byType(Row))
        .first;
    final drawing = t.getRect(find.byType(CadView));
    final at = t.getRect(card);
    expect(at.width, lessThan(220));
    expect(at.height, lessThan(32));
    expect(drawing.contains(at.topLeft), isTrue);
    expect(drawing.contains(at.bottomRight), isTrue);
    expect(drawing.right - at.right, lessThan(20));
    expect(drawing.bottom - at.bottom, lessThan(20));

    // Not while the pointer is on it.
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: at.center);
    await t.pump(const Duration(seconds: 20));
    expect(find.text('Saved plan.dxf'), findsOneWidget);
    await mouse.moveTo(drawing.topCenter);
    await t.pump(const Duration(seconds: 5));
    await t.pump();
    expect(find.text('Saved plan.dxf'), findsNothing);
    await mouse.removePointer();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a problem stays, and the same one shows once', (t) async {
    await newDrawing(t);
    for (var i = 0; i < 2; i++) {
      notify(page(t), 'No', kind: NoticeKind.problem);
    }
    for (var i = 0; i < 6; i++) {
      notify(page(t), 'note $i');
    }
    await settle(t);
    expect(find.text('No'), findsOneWidget);
    expect(find.text('note 0'), findsNothing);
    expect(find.text('note 5'), findsOneWidget);
    await t.pump(const Duration(minutes: 1));
    await t.pump();
    expect(find.text('note 5'), findsNothing);
    await t.tap(find.byTooltip('Dismiss'));
    await t.pump();
    expect(find.text('No'), findsNothing);
  });

  testWidgets('the button of a notice does its work and dismisses it', (
    t,
  ) async {
    await newDrawing(t);
    var done = 0;
    notify(page(t), 'Gone', action: ('Bring back', () => done++));
    await settle(t);
    await t.tap(find.text('Bring back'));
    await t.pump();
    expect(done, 1);
    expect(find.text('Gone'), findsNothing);
  });

  testWidgets('what a command needs is said on the command line', (t) async {
    final c = await newDrawing(t);
    const text = 'Select a text first.';
    c.runCommand('DDEDIT');
    await settle(t);
    expect(c.history.last, text);
    expect(
      find.descendant(of: find.byType(CommandLine), matching: find.text(text)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(NoticeLayer), matching: find.text(text)),
      findsNothing,
    );
  });

  testWidgets('a phone keeps the explanation on the command line', (t) async {
    final c = await newDrawing(t, size: const Size(390, 800));
    c.runCommand('DDEDIT');
    await settle(t);
    await t.pump(const Duration(seconds: 10));
    expect(c.history.last, 'Select a text first.');
    expect(
      find.descendant(
        of: find.byType(CommandLine),
        matching: find.text(c.history.last),
      ),
      findsOneWidget,
    );
  });

  test('nothing uses the snack bars of Flutter', () {
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      expect(
        f.readAsStringSync(),
        isNot(contains('showSnackBar')),
        reason: '${f.path}: use notify from notices.dart',
      );
    }
  });
}
