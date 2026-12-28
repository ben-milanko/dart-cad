import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/command_line.dart';
import 'package:dartcad/src/part_widgets.dart';
import 'package:dartcad/src/properties_panel.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/sketch_page.dart';
import 'package:dartcad/src/sketch_view.dart';
import 'package:dartcad/src/sketch_widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

final _mac = TargetPlatformVariant.only(TargetPlatform.macOS);

/// Presses [key] with Cmd, which on a Mac still brings its letter along.
/// Whether anything took it.
Future<bool> _cmd(
  WidgetTester t,
  LogicalKeyboardKey key, {
  bool shift = false,
  PhysicalKeyboardKey? physical,
}) async {
  await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
  if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  final taken = await t.sendKeyDownEvent(
    key,
    character: key.keyLabel.toLowerCase(),
    physicalKey: physical,
  );
  await t.sendKeyUpEvent(key, physicalKey: physical);
  if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
  await settle(t);
  return taken;
}

void main() {
  testWidgets('Cmd works before a drawing is open and after it closes', (
    t,
  ) async {
    setWindow(t, const Size(1400, 900));
    await t.pumpWidget(DartCadApp(recents: RecentFiles.memory()));
    await settle(t);
    expect(find.textContaining('⌘O'), findsOne);
    await _cmd(t, LogicalKeyboardKey.keyN);
    expect(find.byType(CadView), findsOne);
    await t.tap(find.byTooltip('Close tab'));
    await settle(t);
    expect(find.byType(CadView), findsNothing);
    await _cmd(t, LogicalKeyboardKey.keyN);
    expect(find.byType(CadView), findsOne);
  }, variant: _mac);

  testWidgets('Cmd zooms, opens Properties and changes tab', (t) async {
    final c = await newDrawing(t);
    final scale = c.scale;
    await _cmd(t, LogicalKeyboardKey.equal);
    expect(c.scale, closeTo(scale * 1.25, 1e-6));
    await _cmd(
      t,
      LogicalKeyboardKey.add,
      shift: true,
      physical: PhysicalKeyboardKey.equal,
    );
    expect(c.scale, closeTo(scale * 1.25 * 1.25, 1e-6));
    await _cmd(t, LogicalKeyboardKey.minus);
    expect(c.scale, closeTo(scale * 1.25, 1e-6));
    c.addEntities([
      CadLine(c.newProps, start: const CadVec3(0, 0), end: const CadVec3(9, 9)),
    ], label: 'x');
    c.zoomExtents();
    final fitted = c.scale;
    await _cmd(t, LogicalKeyboardKey.minus);
    await _cmd(t, LogicalKeyboardKey.digit0);
    expect(c.scale, closeTo(fitted, 1e-6));

    final open = find.byType(PropertiesPanel).evaluate().length;
    await _cmd(t, LogicalKeyboardKey.digit1);
    expect(find.byType(PropertiesPanel).evaluate().length, isNot(open));

    await _cmd(t, LogicalKeyboardKey.keyN);
    CadViewController shown() =>
        t.widget<CadView>(find.byType(CadView)).controller;
    expect(shown(), isNot(c));
    await _cmd(
      t,
      LogicalKeyboardKey.braceLeft,
      shift: true,
      physical: PhysicalKeyboardKey.bracketLeft,
    );
    expect(shown(), c);
    await _cmd(t, LogicalKeyboardKey.bracketRight, shift: true);
    expect(shown(), isNot(c));
  }, variant: _mac);

  testWidgets('function keys and Escape work with the focus elsewhere', (
    t,
  ) async {
    final c = await newDrawing(t);
    final field = find.descendant(
      of: find.byType(CommandLine),
      matching: find.byType(TextField),
    );
    await t.tap(field);
    await t.pump();
    final ortho = c.orthoOn, snap = c.osnapOn;
    await t.sendKeyEvent(LogicalKeyboardKey.f8);
    await t.sendKeyEvent(LogicalKeyboardKey.f3);
    expect(c.orthoOn, !ortho);
    expect(c.osnapOn, !snap);

    // Nothing is typed into and the drawing hasn't the focus.
    c.runCommand('LINE');
    FocusScope.of(t.element(field))
        .requestFocus(Focus.of(t.element(find.byTooltip('Undo (Ctrl+Z)'))));
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.f8);
    expect(c.orthoOn, ortho);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(c.command, isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('tips and menus of a drawing show the keys of a Mac', (t) async {
    await newDrawing(t);
    for (final tip in [
      'Undo (⌘Z)',
      'Redo (⇧⌘Z)',
      'Paste (⌘V)',
      'Drawing info (⌘I)',
    ]) {
      expect(find.byTooltip(tip), findsOne, reason: tip);
    }
    await ribbonTab(t, 'Annotate');
    expect(find.byTooltip('Find (⌘F)'), findsOne);
    await ribbonTab(t, 'View');
    expect(find.byTooltip('Properties and layers (⌘L)'), findsOne);
  }, variant: _mac);

  testWidgets('tips show Ctrl elsewhere', (t) async {
    await newDrawing(t);
    expect(find.byTooltip('Undo (Ctrl+Z)'), findsOne);
    expect(find.byTooltip('Redo (Ctrl+Shift+Z)'), findsOne);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('Cmd works on the page of a part', (t) async {
    setWindow(t, const Size(1280, 900));
    final view = CadPartController(
      SheetMetalPart(
        outline: rectangleLoop(0, 0, 100, 60),
        thickness: 2,
      ).mesh(),
    );
    final done = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: PartScaffold(
          title: 'Part',
          view: view,
          message: null,
          onUndo: () => done.add('undo'),
          onRedo: () => done.add('redo'),
          onSave: () => done.add('save'),
          onOpen: () => done.add('open'),
          menu: const [
            PartMenuItem(
              Icons.save,
              'Save part',
              null,
              shortcut: LogicalKeyboardKey.keyS,
            ),
          ],
          panel: const SizedBox(),
        ),
      ),
    );
    await settle(t);
    await _cmd(t, LogicalKeyboardKey.keyZ);
    await _cmd(t, LogicalKeyboardKey.keyZ, shift: true);
    await _cmd(t, LogicalKeyboardKey.keyY);
    await _cmd(t, LogicalKeyboardKey.keyS);
    await _cmd(t, LogicalKeyboardKey.keyO);
    expect(done, ['undo', 'redo', 'redo', 'save', 'open']);
    expect(find.byTooltip('Undo (⌘Z)'), findsOne);
    await t.tap(find.byIcon(Icons.folder_open));
    await settle(t);
    expect(find.textContaining('⌘'), findsOne);
    await t.pumpWidget(const SizedBox());
    view.dispose();
  }, variant: _mac);

  testWidgets('Cmd works in a sketch', (t) async {
    final c = await newDrawing(t);
    c.runCommand('SM');
    await settle(t);
    // Over the drawing, whose buttons are for the sketch meanwhile.
    expect(find.byType(SketchPage), findsNothing);
    Finder tip(String text) => find.byTooltip(text);
    final bar = find.byType(SketchToolBar);
    VoidCallback? button(String text) => t
        .widget<IconButton>(
          find.byWidgetPredicate((w) => w is IconButton && w.tooltip == text),
        )
        .onPressed;
    const undo = 'Undo (⌘Z)', redo = 'Redo (⇧⌘Z)';
    expect(tip(undo), findsOne);
    await t.tap(find.descendant(of: bar, matching: tip('Line')));
    await settle(t);
    final middle = t.getCenter(find.byType(SketchView));
    await t.tapAt(middle);
    await settle(t);
    await t.tapAt(middle + const Offset(120, 0));
    await settle(t);
    expect(button(undo), isNotNull);
    expect(button(redo), isNull);
    await _cmd(t, LogicalKeyboardKey.keyZ);
    expect(button(redo), isNotNull);
    await _cmd(t, LogicalKeyboardKey.keyY);
    expect(button(redo), isNull);
  }, variant: _mac);
}
