// Fonts of the computer for text: finding them, the Text styles window and
// the Properties palette.
import 'dart:io';

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/filter_dropdown.dart';
import 'package:dartcad/src/properties_panel.dart';
import 'package:dartcad/src/property_grid.dart';
import 'package:dartcad/src/shx_fonts.dart';
import 'package:dartcad/src/system_fonts.dart';
import 'package:dartcad/src/text_style_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../packages/cad_graphics/test/shx_builder.dart';
import 'support.dart';

/// The fonts the web version brings along.
final _folder = Directory('web/fonts').absolute.path;

CadText _text(String s, String style) => CadText(
  const CadEntityProps(),
  text: s,
  position: CadVec3.zero,
  height: 1,
  style: style,
);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('dartcad_styles'));
  tearDown(() => dir.deleteSync(recursive: true));

  SystemFonts fontsIn(List<String> folders) => SystemFonts(
    ShxFonts(supportDirectory: () async => dir),
    folders: folders,
  );

  group('fonts', () {
    test('families of a folder, with the file of each face', () async {
      final fonts = fontsIn([_folder, '/nowhere']);
      expect(fonts.families, isEmpty);
      await fonts.load();
      expect(fonts.families, [
        'Liberation Mono',
        'Liberation Sans',
        'Liberation Serif',
      ]);
      final f = fonts.choice('Liberation Sans', bold: true);
      expect(
        (f.file, f.typeface, f.bold, f.italic),
        ('LiberationSans-Bold.ttf', 'Liberation Sans', true, false),
      );
      expect(fonts.choice('Unknown').file, 'Unknown.ttf');
      final shx = fonts.choice('romans.shx');
      expect((shx.file, shx.typeface), ('romans.shx', ''));
    });

    test('CAD fonts, those added too', () async {
      final fonts = fontsIn(const []);
      expect(fonts.cadFonts, containsAll(['txt.shx', 'simplex.shx']));
      expect(await fonts.added.add({'Mine.shx': boxFont}), 1);
      await fonts.reload();
      expect(fonts.cadFonts, contains('mine.shx'));
    });

    test('an added TrueType font is offered, now and next time', () async {
      final bytes = File('$_folder/LiberationMono-Regular.ttf')
          .readAsBytesSync();
      final fonts = fontsIn(const []);
      expect(await fonts.added.add({'Mono.TTF': bytes}), 1);
      await fonts.load();
      expect(fonts.families, ['Liberation Mono']);
      final later = fontsIn(const []);
      await later.load();
      expect(later.families, ['Liberation Mono']);
      expect(later.cadFonts, isNot(contains('mono.ttf')));
    });

    test('the name of what a style is in', () async {
      final fonts = fontsIn([_folder]);
      await fonts.load();
      String name(String font, [String typeface = '']) =>
          fonts.nameOf(CadTextStyle('S', font: font, typeface: typeface));
      expect(name(''), '');
      expect(name('ROMANS.SHX'), 'romans.shx');
      expect(name('txt'), 'txt.shx');
      expect(name('gone.shx'), 'gone.shx');
      expect(name('x.ttf', 'liberation sans'), 'Liberation Sans');
      expect(name(r'C:\Fonts\LiberationSerif-Bold.ttf'), 'Liberation Serif');
      expect(name('arial.ttf'), 'Arial');
    });
  });

  testWidgets('fonts are made ready to draw in', (t) async {
    final fonts = fontsIn([_folder]);
    expect(CadTextLayout.hasFontFamily('Liberation Mono'), isFalse);
    var told = 0;
    void tell() => told++;
    PaintingBinding.instance.systemFonts.addListener(tell);
    addTearDown(
      () => PaintingBinding.instance.systemFonts.removeListener(tell),
    );
    await t.runAsync(
      () => fonts.prepare(['Courier New|b1|i0', 'LiberationSerif-Bold', 'No']),
    );
    await t.pump();
    // In place of Courier New, which isn't here.
    expect(CadTextLayout.hasFontFamily('Liberation Mono'), isTrue);
    // By the name of its file.
    expect(CadTextLayout.hasFontFamily('LiberationSerif-Bold'), isTrue);
    expect(CadTextLayout.hasFontFamily('No'), isFalse);
    expect(told, greaterThan(0));
  });

  Future<void> choose(WidgetTester t, Finder field, String to) async {
    await t.ensureVisible(field);
    await t.tap(field);
    await settle(t);
    // Longer than what the list shows at once.
    await t.enterText(
      find.descendant(of: field, matching: find.byType(TextField)),
      to,
    );
    await settle(t);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await drain(t);
    await settle(t);
  }

  Finder dropdown(String label) => inRow<FilterDropdown<String>>(label);

  testWidgets('the Text styles window edits and adds styles', (t) async {
    setWindow(t, const Size(1000, 900));
    final fonts = fontsIn([_folder]);
    await t.runAsync(fonts.load);
    final c = CadViewController(
      CadDrawing(
        textStyles: {'Notes': const CadTextStyle('Notes', font: 'txt.shx')},
        modelSpace: [_text('a', 'Notes')],
      ),
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => editTextStylesDialog(context, c, fonts),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    Future<void> open() async {
      await t.tap(find.text('Open'));
      await settle(t);
      expect(find.text('Text styles'), findsOneWidget);
    }

    c.select([c.entities.single]);
    await open();
    expect(find.text('txt.shx'), findsOneWidget);
    // Only outline fonts have faces.
    expect(find.text('Bold'), findsNothing);
    await choose(t, dropdown('Font'), 'Liberation Serif');
    await waitFor(t, find.text('Bold'));
    await t.tap(find.text('Bold'));
    await t.pump();
    await t.tap(find.text('Italic'));
    await t.pump();
    await t.enterText(inRow<TextField>('Fixed height (0: ask)'), '5');
    await t.enterText(inRow<TextField>('Width factor'), '0.8');
    await t.enterText(inRow<TextField>('Width factor'), '0'); // Not a width.
    await t.enterText(inRow<TextField>('Slant (°)'), '15');
    await t.pump();
    await t.tap(find.text('OK'));
    await settle(t);
    final s = c.drawing.textStyles['Notes']!;
    expect(
      (s.font, s.typeface, s.bold, s.italic),
      ('LiberationSerif-BoldItalic.ttf', 'Liberation Serif', true, true),
    );
    expect((s.height, s.widthFactor), (5, 0.8));
    expect(s.oblique, closeTo(0.2618, 1e-4));
    expect(c.textStyle.name, 'Notes');
    c.undo();
    expect(c.drawing.textStyles['Notes']!.font, 'txt.shx');

    // A new one starts as a copy, under a name of its own.
    await open();
    for (final (name, taken) in [('notes', true), ('Title', false)]) {
      await t.tap(find.byTooltip('New style'));
      await settle(t);
      await t.enterText(find.byType(TextField).last, name);
      await t.tap(find.text('OK').last);
      await settle(t);
      expect(
        find.textContaining('already'),
        taken ? findsOneWidget : findsNothing,
      );
    }
    await t.tap(find.text('OK'));
    await settle(t);
    expect(c.drawing.textStyles['Title']!.font, 'txt.shx');
    expect(c.textStyle.name, 'Title');

    await open();
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(c.drawing.textStyles, hasLength(2));
  });

  testWidgets('the Properties palette sets style and font', (t) async {
    setWindow(t, const Size(500, 900));
    final fonts = fontsIn([_folder]);
    await t.runAsync(fonts.load);
    final c = CadViewController(
      CadDrawing(
        textStyles: {
          'Notes': const CadTextStyle('Notes', font: 'txt.shx'),
          'Thin': const CadTextStyle('Thin', widthFactor: 0.5),
        },
        modelSpace: [
          _text('a', 'Notes'),
          _text('b', 'Thin'),
          const CadMText(
            CadEntityProps(),
            text: r'{\fArial;c}',
            position: CadVec3.zero,
            height: 1,
            style: 'Notes',
          ),
        ],
      ),
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: c,
            builder: (_, _) => PropertiesPanel(controller: c, fonts: fonts),
          ),
        ),
      ),
    );
    c.select([c.entities[0], c.entities[1]]);
    await settle(t);
    await choose(t, dropdown('Text style'), 'Thin');
    expect(c.entities.take(2).map((e) => (e as CadText).widthFactor), [
      0.5,
      0.5,
    ]);
    c.undo();
    c.select([c.entities[0], c.entities[2]]);
    await settle(t);
    await choose(t, dropdown('Font'), 'Liberation Mono');
    await waitUntil(
      t,
      () => (c.entities[0] as CadText).style == 'Liberation Mono',
    );
    expect((c.entities[0] as CadText).style, 'Liberation Mono');
    final m = c.entities[2] as CadMText;
    expect((m.style, m.text), ('Liberation Mono', '{c}'));
    expect(c.selection, hasLength(2));

    c.select([m]);
    await settle(t);
    expect(find.byType(PropertyRow), findsWidgets);
    final height = inRow<TextField>('Height');
    await t.enterText(height, '4');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect((c.entities[2] as CadMText).height, 4);

    // With nothing selected, they are for new text.
    c.clearSelection();
    await settle(t);
    await choose(t, dropdown('Font'), 'romans.shx');
    expect(c.textStyle.font, 'romans.shx');
    await choose(t, dropdown('Text style'), 'Thin');
    expect(c.textStyle.name, 'Thin');
  });

  testWidgets('STYLE opens the window', (t) async {
    final c = await newDrawing(t);
    c.commandInput('ST');
    await settle(t);
    expect(find.text('Text styles'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);
  });
}
