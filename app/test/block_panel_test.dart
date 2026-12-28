import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/block_panel.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

CadInsert _of(String block, double x) =>
    CadInsert(const CadEntityProps(), block: block, position: CadVec3(x, 0));

/// A new drawing with two doors, a house with one more in it, and a window
/// that isn't used, with the Blocks panel open.
Future<CadViewController> _open(WidgetTester t) async {
  final c = await newDrawing(t, size: const Size(1600, 1000));
  final lines = [line(0, 0, 10, 0), line(10, 0, 10, 20)];
  c.session.change(
    c.entities,
    add: [_of('Door', 0), _of('Door', 100), _of('House', 300)],
    blocks: [
      CadBlock('Door', entities: [...lines]),
      CadBlock('House', entities: [...lines, _of('Door', 5)]),
      CadBlock('Window', entities: [...lines]),
      CadBlock('FITS', source: 'how parts fit'),
    ],
  );
  await settle(t);
  expect(find.byType(BlockPanel), findsNothing);
  c.runCommand('BLOCKS');
  await settle(t);
  return c;
}

void main() {
  final panel = find.byType(BlockPanel);
  Finder here(Finder f) => find.descendant(of: panel, matching: f);

  Future<void> menu(WidgetTester t, String block, String item) async {
    await t.tap(here(find.text(block)), buttons: kSecondaryButton);
    await settle(t);
    await t.tap(find.text(item).last);
    await settle(t);
  }

  testWidgets('lists the blocks with their copies, and finds one', (t) async {
    await _open(t);
    expect(here(find.text('Door')), findsOneWidget);
    expect(here(find.byTooltip('Placed 3 times in the drawing')), findsOne);
    expect(here(find.byTooltip('Placed once in the drawing')), findsOne);
    expect(here(find.byTooltip('Not used in the drawing')), findsOne);
    expect(here(find.text('FITS')), findsNothing);

    await t.enterText(here(find.byType(TextField)), 'wIn');
    await settle(t);
    expect(here(find.text('Door')), findsNothing);
    expect(here(find.text('Window')), findsOneWidget);
    await t.enterText(here(find.byType(TextField)), 'xyz');
    await settle(t);
    expect(here(find.text('No block matches.')), findsOneWidget);
    await t.tap(here(find.byTooltip('Clear')));
    await settle(t);
    expect(here(find.text('Door')), findsOneWidget);
  });

  testWidgets('says so when there are none', (t) async {
    final c = await newDrawing(t, size: const Size(1600, 1000));
    c.runCommand('BLOCKS');
    await settle(t);
    expect(here(find.textContaining('no blocks')), findsOneWidget);
  });

  testWidgets('pointing lights up, a click selects, two zoom', (t) async {
    final c = await _open(t);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: t.getCenter(here(find.text('Door'))));
    addTearDown(mouse.removePointer);
    await t.pump(CadHighlightRegion.delay * 2);
    expect(c.highlight.value!.matching, isNotNull);
    await mouse.moveTo(t.getCenter(here(find.text('Window'))));
    await t.pump(CadHighlightRegion.delay * 2);
    expect(c.highlight.value, isNull);

    final scale = c.scale;
    await t.tap(here(find.text('Door')));
    await t.pump();
    expect(c.selection, c.entities.take(2));
    expect(c.scale, scale);
    await t.tap(here(find.text('Door')));
    await settle(t);
    expect(c.scale, isNot(scale));
    expect(c.selection, c.entities.take(2));
  });

  testWidgets('its menu renames a block', (t) async {
    final c = await _open(t);
    await menu(t, 'Door', 'Rename block');
    final field = find.descendant(
      of: find.byType(CadAlertDialog),
      matching: find.byType(TextField),
    );
    await t.enterText(field, 'House');
    await t.tap(find.text('OK'));
    await settle(t);
    expect(
      find.text('There is already a block with that name.'),
      findsOneWidget,
    );
    await t.enterText(field, 'Gate');
    await t.tap(find.text('OK'));
    await settle(t);
    expect(find.byType(CadAlertDialog), findsNothing);
    expect(here(find.text('Gate')), findsOneWidget);
    expect((c.entities.first as CadInsert).block, 'Gate');
    c.undo();
    await settle(t);
    expect(here(find.text('Door')), findsOneWidget);
  });

  testWidgets('its button deletes, inserts and edits one', (t) async {
    final c = await _open(t);
    await t.tap(here(find.byTooltip('Block options')).last);
    await settle(t);
    await t.tap(find.text('Delete block'));
    await settle(t);
    expect(c.drawing.block('Window'), isNull);
    // One that is used can't be.
    await menu(t, 'Door', 'Delete block');
    expect(c.drawing.block('Door'), isNotNull);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);

    await menu(t, 'House', 'Insert block');
    expect(c.command?.name, 'INSERT');
    c.commandInput('700,0');
    c.cancel();
    await settle(t);
    expect((c.entities.last as CadInsert).block, 'House');
    await menu(t, 'House', 'Edit block');
    expect(c.editedBlock!.name, 'House');
  });
}
