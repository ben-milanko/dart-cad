import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/filter_dropdown.dart';
import 'package:dartcad/src/properties_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  String shown(CadEntity e) =>
      (e as CadDimension).picture.whereType<CadMText>().single.text;

  void draw(CadViewController c, double y) =>
      ['DLI', '0,$y', '10.26,$y', '5,${y + 5}'].forEach(c.commandInput);

  Future<void> open(WidgetTester t, CadViewController c) async {
    c.commandInput('D');
    await settle(t);
    expect(find.text('Dimension styles'), findsOneWidget);
  }

  Finder field(String label) => inRow<TextField>(label);

  Future<void> choose(WidgetTester t, String from, String to) async {
    await t.ensureVisible(find.text(from).last);
    await t.tap(find.text(from).last);
    await settle(t);
    await t.tap(find.text(to).last);
    await settle(t);
  }

  Future<void> close(WidgetTester t, String button) async {
    await t.tap(find.text(button));
    await settle(t);
    expect(find.text('Dimension styles'), findsNothing);
  }

  testWidgets('DIMSTYLE edits the style of what is drawn', (t) async {
    final c = await newDrawing(t);
    c.textHeight = 2;
    await open(t, c);
    // Nothing changed: sizes go on following the text height.
    await close(t, 'OK');
    expect(c.dimStyle, isNull);
    expect(c.session.dirty, isFalse);

    draw(c, 0);
    expect(shown(c.entities.last), '10.26');
    await open(t, c);
    await choose(t, '2', '0');
    await t.enterText(field('Suffix'), ' mm');
    await t.enterText(field('Prefix'), 'L');
    await t.enterText(field('Text height'), '3.5');
    // Not a size: the last good one stays.
    await t.enterText(field('Arrow size'), '.');
    await choose(t, 'Arrow', 'Tick');
    await choose(t, 'Above the line', 'In the line');
    await choose(t, 'Along the line', 'Level');
    await t.pump();
    await close(t, 'OK');
    expect(shown(c.entities.last), 'L10 mm');
    final s = c.dimStyle!;
    expect(s.textHeight, 3.5);
    expect(s.arrowSize, 2);
    expect(s.number(CadDimVar.tickSize), 2);
    expect(s.integer(CadDimVar.textAbove), 0);
    expect(s.flag(CadDimVar.levelInside), isTrue);
    c.undo();
    expect(shown(c.entities.last), '10.26');
  });

  testWidgets('a new style, and Cancel', (t) async {
    final c = await newDrawing(t);
    c.textHeight = 3;
    draw(c, 0);
    Future<void> add(String name) async {
      await t.tap(find.byTooltip('New style'));
      await settle(t);
      await t.enterText(find.byType(TextField).last, name);
      await t.tap(find.text('OK').last);
      await settle(t);
    }

    await open(t, c);
    await add('Site');
    await close(t, 'Cancel');
    expect(c.drawing.dimStyle('Site'), isNull);

    await open(t, c);
    await add('standard');
    expect(find.textContaining('already a style'), findsOneWidget);
    await add('Site');
    await t.tap(find.text('Show trailing zeros'));
    await settle(t);
    await choose(t, '2', '3');
    await close(t, 'OK');
    expect(c.dimStyle!.name, 'Site');
    expect(shown(c.entities.last), '10.26');
    draw(c, 20);
    expect(shown(c.entities.last), '10.260');
  });

  testWidgets('the Properties palette sets the style', (t) async {
    final c = await newDrawing(t);
    draw(c, 0);
    draw(c, 20);
    c.setDimStyles([
      c.dimStyle!.withValues({}),
      CadDimStyle('Whole', {...c.dimStyle!.values, CadDimVar.decimals: 0}),
    ]);
    await settle(t);
    Finder row(String text) => find.descendant(
      of: find.byType(PropertiesPanel),
      matching: find.text(text),
    );
    // The text style is called Standard too.
    Future<void> chooseStyle(String to) async {
      await t.tap(inRow<FilterDropdown<String>>('Dimension style'));
      await settle(t);
      await t.tap(find.text(to).last);
      await settle(t);
    }

    c.select([...c.entities]);
    await settle(t);
    await chooseStyle('Whole');
    expect(c.entities.map(shown), ['10', '10']);
    expect(c.selection, hasLength(2));
    c.undo();
    expect(c.entities.map(shown), ['10.26', '10.26']);

    // With nothing selected, it is the one new dimensions get.
    c.clearSelection();
    await settle(t);
    expect(row('Dimension style'), findsOneWidget);
    await chooseStyle('Whole');
    draw(c, 40);
    expect(shown(c.entities.last), '10');
    c.select([c.entities.first, c.entities.last]);
    await settle(t);
    expect(row('Whole'), findsNothing);
    await t.tap(find.byTooltip('Edit dimension styles'));
    await settle(t);
    expect(find.text('Dimension styles'), findsOneWidget);
  });
}
