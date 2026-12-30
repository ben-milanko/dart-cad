import 'dart:io';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/block_panel.dart';
import 'package:dartcad/src/command_line.dart';
import 'package:dartcad/src/properties_panel.dart';
import 'package:dartcad/src/tools.dart';
import 'package:dartcad/src/viewport_panel.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/ribbon.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _phone = Size(420, 860);

Finder get _field => find.descendant(
  of: find.byType(CommandLine),
  matching: find.byType(TextField),
);

Future<void> _submit(WidgetTester t, String input) async {
  await t.enterText(_field, input);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await settle(t);
}

void main() {
  testWidgets('phone layout keeps the command line above the bottom bar', (
    t,
  ) async {
    final c = await newDrawing(t, size: _phone);
    expect(find.byType(Ribbon), findsNothing);
    expect(find.byType(CommandLine), findsOneWidget);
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

  testWidgets('tool sheet, command options, Enter and Cancel', (t) async {
    final c = await newDrawing(t, size: _phone);
    await t.tap(find.byTooltip('Draw and modify'));
    await settle(t);
    expect(find.text('Modify'), findsOneWidget);
    final ortho = c.orthoOn;
    await t.tap(find.text('ORTHO'));
    await settle(t);
    expect(c.orthoOn, !ortho);
    await t.tap(find.text('Line'));
    await settle(t);
    expect(c.command?.name, 'LINE');
    expect(find.textContaining('Specify first point'), findsOneWidget);
    expect(t.testTextInput.isVisible, isFalse);

    await t.enterText(_field, '0,0');
    await t.tap(find.byTooltip('Enter'));
    await settle(t);
    for (final point in ['10,0', '10,10']) {
      await _submit(t, point);
    }
    expect(c.entities, hasLength(2));
    await t.tap(find.text('Close'));
    await settle(t);
    expect(c.entities, hasLength(3));
    expect(c.command, isNull);
    await t.tap(find.byTooltip('Enter'));
    await settle(t);
    expect(c.command?.name, 'LINE');
    await t.tap(find.byTooltip('Cancel'));
    await settle(t);
    expect(c.command, isNull);

    await t.tap(find.byTooltip('Draw and modify'));
    await settle(t);
    await t.ensureVisible(find.text('Erase'));
    await settle(t);
    await t.tap(find.text('Erase'));
    await settle(t);
    expect(c.command?.name, 'ERASE');
  });

  testWidgets('software keyboard stays up for points, correction and options', (
    t,
  ) async {
    final c = await newDrawing(t, size: const Size(360, 640));
    await t.tap(_field);
    t.view.viewInsets = const FakeViewPadding(bottom: 290);
    await settle(t);
    expect(find.byType(BottomAppBar), findsNothing);
    expect(t.getBottomLeft(_field).dy, lessThanOrEqualTo(350));
    await t.enterText(_field, 'rec');
    await settle(t);
    await t.tap(find.text('RECTANG (REC)'));
    await settle(t);
    expect(c.commandName, 'RECTANG');
    expect(t.testTextInput.isVisible, isTrue);
    await _submit(t, 'wrong');
    expect(find.textContaining('Invalid input'), findsOneWidget);
    expect(c.commandName, 'RECTANG');
    await _submit(t, '1,2');
    expect(t.testTextInput.isVisible, isTrue);
    await t.ensureVisible(find.text('@'));
    await t.tap(find.text('@'));
    await settle(t);
    expect(t.widget<TextField>(_field).controller!.text, '@');
    await _submit(t, '@25,40');
    expect(c.command, isNull);
    expect(t.testTextInput.isVisible, isFalse);
    expect(c.entities.single, isA<CadPolyline>());
    t.view.resetViewInsets();
    await settle(t);
    await _submit(t, 'undo');
    expect(c.entities, isEmpty);
    await _submit(t, 'redo');
    expect(c.entities, hasLength(1));
  });

  testWidgets('type on the drawing, rotate with a keyboard, recall history', (
    t,
  ) async {
    final c = await newDrawing(t, size: const Size(375, 812));
    await t.sendKeyEvent(LogicalKeyboardKey.keyL);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(t);
    expect(c.commandName, 'LINE');
    await _submit(t, '0,0');
    await t.enterText(_field, '25,0');
    t.view.physicalSize = const Size(812, 375);
    t.view.viewInsets = const FakeViewPadding(bottom: 240);
    await settle(t);
    expect(t.widget<TextField>(_field).controller!.text, '25,0');
    expect(t.getBottomLeft(_field).dy, lessThanOrEqualTo(135));
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect((c.entities.single as CadLine).end.x, 25);
    await t.tap(find.byTooltip('Cancel'));
    t.view.resetViewInsets();
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await settle(t);
    expect(t.widget<TextField>(_field).controller!.text, '25,0');
    await t.tap(find.byTooltip('History'));
    await settle(t);
    expect(find.text('Command: LINE'), findsOneWidget);
    await t.tap(find.byTooltip('History'));
    await settle(t);
    expect(find.text('Command: LINE'), findsNothing);
  });

  testWidgets(
    'touch and keyboard points can alternate during a command',
    (t) async {
      final c = await newDrawing(t, size: _phone);
      await _submit(t, 'LINE');
      await t.tapAt(t.getCenter(find.byType(CadView)));
      await settle(t);
      expect(t.testTextInput.isVisible, isFalse);
      await _submit(t, '@30,-12');
      final segment = c.entities.single as CadLine;
      expect(segment.end.x - segment.start.x, closeTo(30, 1e-6));
      expect(segment.end.y - segment.start.y, closeTo(-12, 1e-6));
      await t.tap(find.byTooltip('History'));
      await settle(t);
      expect(find.text('Command: LINE'), findsOneWidget);
      expect(find.textContaining('Specify next point'), findsOneWidget);
      await t.tap(find.byTooltip('Enter'));
      await settle(t);
      expect(c.commandName, isNull);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('a tablet keeps the ribbon and touch controls while typing', (
    t,
  ) async {
    final c = await newDrawing(t, size: const Size(820, 1100));
    expect(find.byType(Ribbon), findsOneWidget);
    await _submit(t, 'CIRCLE');
    t.view.viewInsets = const FakeViewPadding(bottom: 380);
    await settle(t);
    expect(t.getBottomLeft(_field).dy, lessThanOrEqualTo(720));
    expect(t.testTextInput.isVisible, isTrue);
    await _submit(t, '10,20');
    await t.enterText(_field, '5');
    await t.tap(find.byTooltip('Enter'));
    await settle(t);
    expect((c.entities.single as CadCircle).radius, 5);
    expect(t.testTextInput.isVisible, isFalse);
  });

  testWidgets('zoom options fit a narrow screen and appear once', (t) async {
    final c = await newDrawing(t, size: const Size(320, 568));
    await _submit(t, 'ZOOM');
    expect(c.tool, CadTool.zoomWindow);
    await t.tap(find.text('Extents'));
    await settle(t);
    expect(c.tool, CadTool.select);
  });

  testWidgets('select on canvas and change geometry in Properties', (t) async {
    final c = await newDrawing(t, size: _phone);
    c.addEntities([line(0, 0, 100, 0)]);
    c.zoomExtents();
    c.clearSelection();
    await settle(t);
    await t.tapAt(onCanvas(t, c, const Offset(50, 0)));
    await settle(t);
    expect(c.selection, hasLength(1));
    await t.tap(find.byTooltip('Properties'));
    await settle(t);
    expect(find.byType(PropertiesPanel), findsOneWidget);
    final end = inRow<TextField>('End X');
    await t.ensureVisible(end);
    await t.enterText(end, '140');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect((c.entities.single as CadLine).end.x, 140);
    await t.tap(find.byType(CloseButton));
    await settle(t);
    await _submit(t, 'PR');
    expect(find.byType(PropertiesPanel), findsOneWidget);
    await t.tap(find.text('Properties'));
    await settle(t);
    await t.tap(find.text('Layers'));
    await settle(t);
    expect(find.byType(CadLayerList), findsOneWidget);
  });

  testWidgets('commands open the right drawer and explain missing layouts', (
    t,
  ) async {
    final c = await newDrawing(t, size: _phone);
    await _submit(t, 'BLOCKS');
    expect(find.byType(BlockPanel), findsOneWidget);
    await t.tap(find.byType(CloseButton));
    await settle(t);
    await _submit(t, 'VIEWPORTS');
    expect(find.text('Open a layout to see its viewports.'), findsOneWidget);
    c.newLayout();
    await settle(t);
    await _submit(t, 'VIEWPORTS');
    expect(find.byType(ViewportPanel), findsOneWidget);
  });

  testWidgets('tool search reaches split buttons and commands on other tabs', (
    t,
  ) async {
    final c = await newDrawing(t, size: const Size(320, 568));
    for (final name in ['XLINE', 'DIMRADIUS']) {
      await t.tap(find.byTooltip('Draw and modify'));
      await settle(t);
      final search = find.widgetWithText(TextField, 'Find a tool');
      await t.enterText(search, name.toLowerCase());
      t.view.viewInsets = const FakeViewPadding(bottom: 280);
      await settle(t);
      await t.tap(find.text(tools[name]!.labelIn(t.element(_field))));
      t.view.resetViewInsets();
      await settle(t);
      expect(c.commandName, name);
      await t.tap(find.byTooltip('Cancel'));
      await settle(t);
    }
  });

  testWidgets('draw a plate, choose a flange from the sheet and tap an edge', (
    t,
  ) async {
    final c = await newDrawing(t, size: const Size(390, 844));
    for (final text in ['REC', '0,0', '160,100']) {
      await _submit(t, text);
    }
    await t.tap(find.byTooltip('Zoom extents'));
    await settle(t);
    await t.tapAt(onCanvas(t, c, const Offset(80, 0)));
    await settle(t);
    expect(c.selection.single, isA<CadPolyline>());
    await t.tap(find.byTooltip('Draw and modify'));
    await settle(t);
    final sheet = find.widgetWithText(Tab, 'Sheet metal');
    await t.ensureVisible(sheet);
    await settle(t);
    await t.tap(sheet);
    await settle(t);
    await t.tap(find.text(tools['SMFLANGE']!.labelIn(t.element(_field))));
    await settle(t);
    await settle(t);
    final part = find.byType(CadPartView);
    final view = t.widget<CadPartView>(part).controller;
    final edge = view.edges[1];
    final mid = (view.toScreen(edge.start) + view.toScreen(edge.end)) / 2;
    await t.tapAt(t.getTopLeft(part) + mid);
    await settle(t);
    await t.tap(find.text('Finish'));
    await settle(t);
    await settle(t);
    expect(partsOf(c.drawing).single.$2.sheetMetal!.flanges, hasLength(1));
    expect(c.entities.whereType<CadInsert>(), hasLength(1));
    expect(_field, findsOneWidget);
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
