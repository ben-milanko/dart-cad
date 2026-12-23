import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/background_dialog.dart';
import 'package:dartcad/src/preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  test('colours are typed as hex or as three numbers', () {
    expect(parseRgb(' #f5F0e1 '), 0xF5F0E1);
    expect(parseRgb('000000'), 0);
    expect(parseRgb('245, 240,225'), 0xF5F0E1);
    expect(parseRgb('1 2 3'), 0x010203);
    for (final bad in ['', 'white', '#FFF', '256,0,0', '1,2', '1,2,3,4']) {
      expect(parseRgb(bad), isNull, reason: bad);
    }
  });

  testWidgets('both backgrounds are chosen, and kept', (t) async {
    final p = Preferences.memory();
    var c = await newDrawing(t, preferences: p);
    c.runCommand('BACKGROUND');
    await settle(t);
    final dialog = find.byType(CadAlertDialog);
    Finder shown(String text) =>
        find.descendant(of: dialog, matching: find.text(text));
    expect(shown('Dark'), findsOneWidget);
    expect(shown('White'), findsOneWidget);

    await t.tap(shown('White'));
    await settle(t);
    await t.tap(find.text('Cream').last);
    await settle(t);
    expect(c.sheetColor, 0xFBF6E6);

    await t.tap(shown('Dark'));
    await settle(t);
    await t.enterText(find.byType(TextField).last, 'nonsense');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(c.modelColor, CadAids.modelColorAtFirst);
    await t.enterText(find.byType(TextField).last, '#102030');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(c.modelColor, 0x102030);
    expect(shown('#102030'), findsOneWidget);
    await t.tap(shown('Close'));
    await settle(t);
    expect(dialog, findsNothing);
    await t.pumpWidget(const SizedBox());

    c = await newDrawing(t, preferences: p);
    expect((c.modelColor, c.sheetColor), (0x102030, 0xFBF6E6));
  });
}
