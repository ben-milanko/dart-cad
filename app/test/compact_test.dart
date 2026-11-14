import 'dart:io';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/command_line.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/tool_palette.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _phone = Size(420, 860);

void main() {
  testWidgets('phone layout: bottom bar, no palette or command line', (
    t,
  ) async {
    final c = await newDrawing(t, size: _phone);
    expect(find.byType(ToolPalette), findsNothing);
    expect(find.byType(CommandLine), findsNothing);
    expect(find.byType(BottomAppBar), findsOneWidget);
    // The compact tool selector has no zoom-window segment.
    expect(find.byTooltip('Zoom to box (Z)'), findsNothing);
    await t.tap(find.byTooltip('Pan'));
    await t.pump();
    expect(c.tool, CadTool.pan);
    await t.tap(find.byTooltip('Zoom extents'));
    await t.pump();

    // Layers in the end drawer, by button and by shortcut.
    await t.tap(find.byTooltip('Layers'));
    await settle(t);
    expect(find.byType(CadLayerList), findsOneWidget);
    Navigator.of(t.element(find.byType(CadLayerList))).pop();
    await settle(t);
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyL);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(t);
    expect(find.byType(CadLayerList), findsOneWidget);
  });

  testWidgets('command sheet and the command pill', (t) async {
    final c = await newDrawing(t, size: _phone);
    await t.tap(find.byTooltip('Draw and modify'));
    await settle(t);
    expect(find.text('Modify'), findsOneWidget);
    await t.tap(find.text('Line'));
    await settle(t);
    expect(c.command?.name, 'LINE');
    expect(find.text('LINE: Specify first point'), findsOneWidget);

    // Type a point in the prompt; submit with OK and with the keyboard.
    await t.tap(find.byTooltip('Type a value'));
    await settle(t);
    expect(find.text('Specify first point'), findsOneWidget);
    await t.enterText(find.byType(TextField), '0,0');
    await t.tap(find.text('OK'));
    await settle(t);
    for (final p in ['10,0', '10,10']) {
      await t.tap(find.byTooltip('Type a value'));
      await settle(t);
      await t.enterText(find.byType(TextField), p);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
    }
    expect(c.entities, hasLength(2));
    // Cancelling the prompt types nothing.
    await t.tap(find.byTooltip('Type a value'));
    await settle(t);
    await t.tap(find.text('Cancel'));
    await settle(t);

    // Keyword buttons in the pill.
    await t.tap(find.widgetWithText(TextButton, 'Close'));
    await settle(t);
    expect(c.entities, hasLength(3));
    expect(c.command, isNull);

    // Enter repeats; Cancel ends.
    c.runCommand('CIRCLE');
    await t.pump();
    await t.tap(find.byTooltip('Cancel'));
    await t.pump();
    expect(c.command, isNull);
    c.runCommand('LINE');
    await t.pump();
    await t.tap(find.byTooltip('Enter'));
    await t.pump();
    expect(c.command, isNull);

    // A modify command from the sheet.
    await t.tap(find.byTooltip('Draw and modify'));
    await settle(t);
    await t.tap(find.text('Erase'));
    await settle(t);
    expect(c.command?.name, 'ERASE');
  });

  testWidgets('phone info and display buttons', (t) async {
    await newDrawing(t, size: _phone);
    await t.tap(find.byTooltip('Display'));
    await settle(t);
    expect(find.text('Dark background'), findsOneWidget);
    await t.tapAt(const Offset(10, 400));
    await settle(t);
    await t.tap(find.byTooltip('Drawing info'));
    await settle(t);
    expect(find.text('Read without problems.'), findsOneWidget);
  });

  testWidgets('phone space menu switches to a layout', (t) async {
    final dir = Directory.systemTemp.createTempSync('dartcad_compact');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/sheets.dxf';
    File(path).writeAsBytesSync(
      encodeDxf(
        CadDrawing(
          units: CadUnits.millimeters,
          layers: {'0': const CadLayer('0')},
          modelSpace: [line(0, 0, 10, 10)],
          blocks: {
            '*Paper_Space': CadBlock(
              '*Paper_Space',
              entities: [line(0, 0, 297, 210)],
            ),
          },
          layouts: [const CadLayout('Sheet A', block: '*Paper_Space')],
        ),
      ),
    );
    setWindow(t, _phone);
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), startupFile: path),
    );
    await waitFor(t, find.byType(CadView));
    await settle(t);
    final c = controllerOf(t);
    expect(find.text('Model'), findsOneWidget);
    await t.tap(find.text('Model'));
    await settle(t);
    await t.tap(find.text('Sheet A').last);
    await settle(t);
    expect(c.space, isA<CadLayoutSpace>());
    // Open and close the menu from the button.
    final button = find.ancestor(
      of: find.text('Sheet A').first,
      matching: find.byWidgetPredicate((w) => w is TextButton),
    );
    await t.tap(button);
    await settle(t);
    await t.tap(button);
    await settle(t);
  });

  testWidgets('phone measure hint says Tap', (t) async {
    final c = await newDrawing(t, size: _phone);
    await t.tap(find.byTooltip('Measure (DI)'));
    await t.pump();
    expect(c.tool, CadTool.measure);
    expect(find.textContaining('Tap the first point'), findsOneWidget);
  });
}
