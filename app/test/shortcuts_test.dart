import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/part_widgets.dart';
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
}) async {
  await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
  if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  final taken = await t.sendKeyDownEvent(
    key,
    character: key.keyLabel.toLowerCase(),
  );
  await t.sendKeyUpEvent(key);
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
