import 'package:cad_model/cad_model.dart';
import 'package:dartcad/src/command_line.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _keys = {
  ',': LogicalKeyboardKey.comma,
  '.': LogicalKeyboardKey.period,
  '-': LogicalKeyboardKey.minus,
  ' ': LogicalKeyboardKey.space,
};

/// Types [s] with the drawing focused (letters, digits, `,.-` and space).
Future<void> type(WidgetTester t, String s) async {
  for (final ch in s.split('')) {
    final k =
        _keys[ch] ??
        (RegExp(r'\d').hasMatch(ch)
            ? LogicalKeyboardKey(
                LogicalKeyboardKey.digit0.keyId + int.parse(ch),
              )
            : LogicalKeyboardKey(
                LogicalKeyboardKey.keyA.keyId +
                    ch.toLowerCase().codeUnitAt(0) -
                    0x61,
              ));
    await t.sendKeyEvent(k);
  }
  await t.pump();
}

String fieldText(WidgetTester t) => t
    .widget<TextField>(
      find.descendant(
        of: find.byType(CommandLine),
        matching: find.byType(TextField),
      ),
    )
    .controller!
    .text;

void main() {
  testWidgets('a sum typed on the drawing, alone and within a command', (
    t,
  ) async {
    final c = await newDrawing(t);
    Future<void> keys(String s) async {
      for (final ch in s.split('')) {
        await t.sendKeyEvent(
          // Which key it is doesn't matter for what isn't a letter.
          RegExp('[a-z]').hasMatch(ch)
              ? LogicalKeyboardKey(ch.codeUnitAt(0))
              : _keys[ch] ?? LogicalKeyboardKey.digit1,
          character: ch,
        );
      }
      await t.pump();
    }

    await keys('cal (1 + 2)*4');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(find.text('(1 + 2)*4 = 12'), findsOneWidget);

    await keys('c 0,0 ');
    expect(find.text('Diameter'), findsOneWidget);
    // The calculator takes spaces, and has none of the circle's options.
    await keys("'cal 10 / 4");
    expect(fieldText(t), '10 / 4');
    expect(find.text('Diameter'), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect((c.entities.last as CadCircle).radius, 2.5);
  });

  testWidgets('what was typed is not selected when the keyboard comes back', (
    t,
  ) async {
    await newDrawing(t);
    final field = find.descendant(
      of: find.byType(CommandLine),
      matching: find.byType(TextField),
    );
    await t.tap(field);
    await t.enterText(field, 'wxyz');
    final text = t.widget<TextField>(field).controller!
      ..selection = const TextSelection.collapsed(offset: 2);
    final focus = t.widget<TextField>(field).focusNode!..unfocus();
    await t.pump();
    focus.requestFocus();
    await t.pump();
    expect(focus.hasFocus, isTrue);
    expect(text.selection, const TextSelection.collapsed(offset: 2));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('typing on the drawing lands in the command line', (t) async {
    final c = await newDrawing(t);
    expect(find.text('Type a command'), findsOneWidget);

    await type(t, 'li');
    expect(fieldText(t), 'li');
    expect(find.text('LINE (L)'), findsOneWidget);

    // Backspace edits, Escape clears, then reaches the drawing.
    await t.sendKeyEvent(LogicalKeyboardKey.backspace);
    await t.pump();
    expect(fieldText(t), 'l');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(fieldText(t), '');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.sendKeyEvent(LogicalKeyboardKey.backspace);
    await t.pump();
    expect(fieldText(t), '');

    // A suggestion chip runs the command.
    await type(t, 'c');
    expect(find.text('CIRCLE (C)'), findsOneWidget);
    expect(find.text('COPY (CO)'), findsOneWidget);
    await t.tap(find.text('CIRCLE (C)'));
    await t.pump();
    expect(c.command?.name, 'CIRCLE');
    expect(find.textContaining('CIRCLE  '), findsOneWidget);

    // Points typed and submitted with Enter and Space.
    await type(t, '10,10');
    expect(find.textContaining(': '), findsWidgets);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    await type(t, '5 ');
    expect(c.command, isNull);
    expect(c.entities.single, isA<CadCircle>());
    expect(c.history, isNotEmpty);
  });

  group('Backspace takes away', () {
    Future<void> erase(WidgetTester t, LogicalKeyboardKey hold) async {
      await t.sendKeyDownEvent(hold);
      await t.sendKeyEvent(LogicalKeyboardKey.backspace);
      await t.sendKeyUpEvent(hold);
      await t.pump();
    }

    const alt = LogicalKeyboardKey.altLeft;
    for (final (platform, word, line) in [
      (TargetPlatform.macOS, alt, LogicalKeyboardKey.metaLeft),
      (TargetPlatform.windows, LogicalKeyboardKey.controlLeft, alt),
    ]) {
      testWidgets(
        'a word or the line from the drawing',
        variant: TargetPlatformVariant.only(platform),
        (t) async {
          final c = await newDrawing(t);
          await type(t, 'line');
          await erase(t, word);
          expect(fieldText(t), '');
          await type(t, 'line');
          await erase(t, line);
          expect(fieldText(t), '');

          // One word of several, and then all of them.
          await type(t, 'text 0,0 5 0 ');
          expect(c.takesText, isTrue);
          await type(t, 'pump room two');
          await erase(t, word);
          expect(fieldText(t), 'pump room ');
          await type(t, 'x');
          expect(fieldText(t), 'pump room x');
          await erase(t, line);
          expect(fieldText(t), '');
          await t.sendKeyEvent(LogicalKeyboardKey.escape);
          await t.pump();

          // With nothing typed, what is selected stays.
          await type(t, 'line 0,0 10,0 ');
          await t.sendKeyEvent(LogicalKeyboardKey.escape);
          c.selectAll();
          await t.pump();
          expect(c.selection, hasLength(1));
          await erase(t, word);
          await erase(t, line);
          expect(c.entities, hasLength(1));
          expect(c.selection, hasLength(1));

          // The turned view leaves the keys alone too.
          c.runCommand('3DO');
          await t.pump();
          await type(t, 'line');
          await erase(t, word);
          expect(fieldText(t), '');
        },
      );
    }

    testWidgets(
      'a word or the line in the focused field',
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
      (t) async {
        await newDrawing(t);
        final field = find.descendant(
          of: find.byType(CommandLine),
          matching: find.byType(TextField),
        );
        await t.tap(field);
        await t.enterText(field, 'pump room');
        await t.pump();
        await erase(t, alt);
        expect(fieldText(t), 'pump ');
        await t.enterText(field, 'pump room');
        await t.pump();
        await erase(t, LogicalKeyboardKey.metaLeft);
        expect(fieldText(t), '');
      },
    );
  });

  testWidgets('Up and Down bring back what was typed', (t) async {
    final c = await newDrawing(t);
    const up = LogicalKeyboardKey.arrowUp, down = LogicalKeyboardKey.arrowDown;
    Future<void> press(LogicalKeyboardKey k) async {
      await t.sendKeyEvent(k);
      await t.pump();
    }

    // Nothing yet, and the drawing stays put.
    final centre = c.toWorld(Offset.zero);
    await press(up);
    expect(fieldText(t), '');

    await type(t, 'line 0,0 10,0 ');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await type(t, 'ci');
    await press(up);
    expect(fieldText(t), '10,0');
    await press(up);
    await press(up);
    expect(fieldText(t), 'line');
    await press(up);
    expect(fieldText(t), 'line');
    await press(down);
    expect(fieldText(t), '0,0');
    await press(down);
    await press(down);
    expect(fieldText(t), 'ci', reason: 'what was being typed');
    await press(down);
    expect(fieldText(t), 'ci');
    expect(c.toWorld(Offset.zero), centre);

    // Changed, it is something new, and the list starts at its end again.
    await press(up);
    await type(t, '5');
    expect(fieldText(t), '10,05');
    await press(up);
    expect(fieldText(t), '10,0');
    await press(up);
    await press(up);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(c.command?.name, 'LINE');

    // Shift moves the drawing, as the keys did alone.
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press(up);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(fieldText(t), '');
    expect(c.toWorld(Offset.zero), isNot(centre));

    // The same in the field itself.
    await t.tap(
      find.descendant(
        of: find.byType(CommandLine),
        matching: find.byType(TextField),
      ),
    );
    await press(up);
    expect(fieldText(t), 'line');
  });

  testWidgets('Tab completes a command, then offers the next', (t) async {
    final c = await newDrawing(t);
    Future<void> tab({bool back = false}) async {
      if (back) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      if (back) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pump();
    }

    await type(t, 'mi');
    await tab();
    expect(fieldText(t), 'MIRROR');
    expect(find.text('MIRROR3D (3DMIRROR)'), findsOneWidget);
    await tab();
    expect(fieldText(t), 'MIRROR3D');
    await tab();
    expect(fieldText(t), 'MIRROR');
    await tab(back: true);
    expect(fieldText(t), 'MIRROR3D');
    await tab(back: true);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(c.command?.name, 'MIRROR');
    // Nothing to complete within a command, and the keys stay here.
    await type(t, 'x');
    await tab();
    expect(fieldText(t), 'x');
  });

  testWidgets("the app's own commands are suggested, a full name first", (
    t,
  ) async {
    final c = await newDrawing(t);
    await type(t, 'bo');
    expect(find.text('BOX'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await type(t, 'la');
    final first = t.widgetList<CommandOption>(find.byType(CommandOption)).first;
    expect(first.label, 'LAYER (LA)');
    await type(t, ' ');
    expect(c.history.last, 'Command: LA');
  });

  testWidgets('names typed in AutoCAD and nanoCAD are known', (t) async {
    final c = await newDrawing(t);
    for (final name in ['LA', 'PR', 'MO', 'CH', 'RE', 'NEW', 'CLOSE']) {
      expect(c.hostCommands, contains(name));
    }
    await type(t, 're ');
    expect(c.history.last, 'Command: RE');
    await type(t, 'new ');
    await settle(t);
    expect(tab('Untitled 2'), findsOneWidget);
    await type(t, 'close ');
    await settle(t);
    expect(tab('Untitled 2'), findsNothing);
  });

  testWidgets('keyword chips and Enter/Space with nothing typed', (t) async {
    final c = await newDrawing(t);
    await type(t, 'line ');
    expect(c.command?.name, 'LINE');
    await type(t, '0,0 ');
    await type(t, '10,0 ');
    await type(t, '10,10 ');
    expect(find.widgetWithText(CommandOption, 'Close'), findsOneWidget);
    await type(t, '0,10 ');
    await t.tap(find.widgetWithText(CommandOption, 'Close'));
    await t.pump();
    expect(c.entities, hasLength(4));
    expect(c.command, isNull);

    // Enter on an empty line repeats the last command (handled by the
    // drawing, not the command line).
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await t.pump();
    expect(c.command?.name, 'LINE');
    await t.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    await t.pump();
    expect(c.command, isNull);
  });

  testWidgets('LINE Undo keyword steps back one segment and keeps drawing', (
    t,
  ) async {
    final c = await newDrawing(t);
    await type(t, 'line ');
    await type(t, '0,0 ');
    await type(t, '10,0 ');
    await type(t, '10,10 ');
    await t.tap(find.widgetWithText(CommandOption, 'Undo'));
    await t.pump();
    expect(c.entities, hasLength(1));
    expect(c.command?.name, 'LINE');
  });

  testWidgets('text commands take spaces and empty Enter', (t) async {
    final c = await newDrawing(t);
    await type(t, 'text ');
    expect(c.command?.name, 'TEXT');
    // Point, height, rotation.
    await type(t, '0,0 ');
    await type(t, '5 ');
    await type(t, '0 ');
    expect(c.command?.acceptsText, isTrue);
    await type(t, 'a b');
    expect(fieldText(t), 'a b');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(c.entities.whereType<CadText>().single.text, 'a b');
    // An empty line ends the command.
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(c.command, isNull);
  });

  testWidgets('typing in the field itself', (t) async {
    final c = await newDrawing(t);
    final field = find.descendant(
      of: find.byType(CommandLine),
      matching: find.byType(TextField),
    );
    await t.tap(field);
    await t.pump();
    await t.enterText(field, 'rec');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(c.command?.name, 'RECTANG');

    // Space submits (outside text entry); Escape cancels.
    await t.tap(field);
    await t.pump();
    await t.enterText(field, '0,0');
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await t.pump();
    expect(c.command?.name, 'RECTANG');
    await t.tap(field);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(c.command, isNull);
    // Key ups are ignored.
    await t.tap(field);
    await t.pump();
    await t.sendKeyDownEvent(LogicalKeyboardKey.keyQ);
    await t.sendKeyUpEvent(LogicalKeyboardKey.keyQ);
    await t.pump();
  });

  testWidgets('F2 shows more of the history', (t) async {
    final c = await newDrawing(t);
    for (var i = 1; i <= 4; i++) {
      c.note('note $i');
    }
    await t.pump();
    expect(find.text('note 1'), findsNothing);

    await t.sendKeyEvent(LogicalKeyboardKey.f2);
    await t.pump();
    expect(find.text('note 1'), findsOneWidget);
    expect(find.text('note 4'), findsOneWidget);

    // The same key while typing in the command line.
    await t.tap(
      find.descendant(
        of: find.byType(CommandLine),
        matching: find.byType(TextField),
      ),
    );
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.f2);
    await t.pump();
    expect(find.text('note 1'), findsNothing);
  });

  testWidgets('the history fills a panel that has a height', (t) async {
    final c = await newDrawing(t);
    for (var i = 0; i < 3; i++) {
      c.runCommand('LINE');
      c.cancel();
    }
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(height: 300, child: CommandLine(controller: c)),
        ),
      ),
    );
    expect(t.getSize(find.byType(CommandLine)).height, 300);
    expect(find.text('Command: LINE'), findsNWidgets(3));
    expect(
      t.getBottomLeft(find.text(c.history.last).last).dy,
      lessThanOrEqualTo(t.getTopLeft(find.byType(TextField)).dy),
    );
    await t.pumpWidget(const SizedBox());
  });
}
