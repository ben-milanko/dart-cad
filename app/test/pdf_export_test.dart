import 'dart:convert';
import 'dart:io';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/device_fonts.dart';
import 'package:dartcad/src/pdf_export.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_document/pdf_document.dart';

import 'support.dart';

const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');
const _share = MethodChannel('dev.fluttercommunity.plus/share');
const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _printer = MethodChannel('dev.milanko.dart_pdf_printing');

CadDrawing _sample({String note = 'Plan'}) => CadDrawing(
  units: CadUnits.millimeters,
  layers: {'0': const CadLayer('0'), 'Notes': const CadLayer('Notes')},
  modelSpace: [line(0, 0, 100, 0), line(0, 0, 0, 50)],
  blocks: {
    '*Paper_Space': CadBlock(
      '*Paper_Space',
      entities: [
        line(0, 0, 297, 210),
        CadText(
          const CadEntityProps(layer: 'Notes'),
          text: note,
          position: const CadVec3(10, 10),
          height: 5,
        ),
      ],
    ),
    '*Paper_Space0': CadBlock('*Paper_Space0', entities: [line(0, 0, 9, 9)]),
  },
  layouts: [
    const CadLayout('Sheet 1', block: '*Paper_Space', tabOrder: 1),
    const CadLayout('Sheet 2', block: '*Paper_Space0', tabOrder: 2),
  ],
);

void main() {
  late Directory dir;
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('dartcad_pdf');
    messenger.setMockMethodCallHandler(_pathProvider, (_) async => dir.path);
  });
  tearDown(() {
    for (final ch in [_fileSelector, _share, _pathProvider, _printer]) {
      messenger.setMockMethodCallHandler(ch, null);
    }
    debugDefaultTargetPlatformOverride = null;
    dir.deleteSync(recursive: true);
  });

  Future<CadViewController> open(WidgetTester t, CadDrawing d) async {
    final f = File('${dir.path}/plan.dxf')..writeAsBytesSync(encodeDxf(d));
    setWindow(t, const Size(1400, 900));
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), startupFile: f.path),
    );
    await waitFor(t, find.byType(CadView));
    await settle(t);
    return controllerOf(t);
  }

  Future<void> menu(WidgetTester t, String item) async {
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text(item));
    await settle(t);
  }

  testWidgets('exports the chosen sheets to a file', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final c = await open(t, _sample());
    c.space = c.spaces[1];
    await t.pump();
    messenger.setMockMethodCallHandler(
      _fileSelector,
      (_) async => '${dir.path}/out',
    );
    await menu(t, 'Export as PDF…');
    // Looking at a layout, every layout is chosen and the model isn't.
    bool? checked(String name) => t
        .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, name))
        .value;
    expect(checked('Model'), isFalse);
    expect(checked('Sheet 1'), isTrue);
    expect(checked('Sheet 2'), isTrue);
    await t.tap(find.text('Sheet 2').last);
    await t.pump();
    await t.tap(find.text('From the drawing'));
    await settle(t);
    await t.tap(find.text('A2').last);
    await settle(t);
    expect(find.text('The drawing is scaled to fit the paper.'), findsOne);
    await t.tap(find.widgetWithText(FilledButton, 'Export'));
    await waitFor(t, find.text('Saved out.pdf'));
    final pdf = PdfDocument.open(File('${dir.path}/out.pdf').readAsBytesSync());
    expect(pdf.pageCount, 1);
    expect(pdf.page(0).mediaBox.width, closeTo(594 / 25.4 * 72, 1));
    expect(c.session.dirty, isFalse);
    // A system-font notification can queue a relayout on the saved frame.
    await t.pump();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the model at a scale, all of it or what shows', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final c = await open(t, _sample());
    messenger.setMockMethodCallHandler(
      _fileSelector,
      (_) async => '${dir.path}/out.pdf',
    );
    String content() => latin1.decode(
      PdfDocument.open(File('${dir.path}/out.pdf').readAsBytesSync())
          .page(0)
          .contentBytes(),
    );
    c.runCommand('EXPORTPDF');
    await settle(t);
    final button = find.widgetWithText(FilledButton, 'Export');
    final scale = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await t.enterText(scale, '0');
    await t.pump();
    expect(t.widget<FilledButton>(button).onPressed, isNull);
    // 100 mm at 1:0.2 is half a metre.
    await t.enterText(scale, '0.2');
    await t.tap(find.text('From the drawing'));
    await settle(t);
    await t.tap(find.text('A4').last);
    await settle(t);
    await t.tap(button);
    await waitFor(t, find.textContaining('its edges are cut off'));
    expect(content(), isNot(contains('re W n')));

    await t.tap(find.byTooltip('Dismiss'));
    await settle(t);
    expect(find.textContaining('out.pdf'), findsNothing);
    c.runCommand('EXPORTPDF');
    await settle(t);
    await t.enterText(scale, '2');
    await t.ensureVisible(find.text('Everything'));
    await t.tap(find.text('Everything'));
    await settle(t);
    await t.tap(find.text('What the window shows').last);
    await settle(t);
    await t.tap(button);
    await waitFor(t, find.text('Saved out.pdf'));
    expect(content(), contains('re W n'));
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('with nothing chosen there is nothing to export', (t) async {
    await open(t, _sample());
    await menu(t, 'Export as PDF…');
    // Looking at the model, only that is chosen.
    await t.tap(find.widgetWithText(CheckboxListTile, 'Model'));
    await t.pump();
    final button = find.widgetWithText(FilledButton, 'Export');
    expect(t.widget<FilledButton>(button).onPressed, isNull);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(find.text('Export as PDF'), findsNothing);
  });

  testWidgets('while editing a block, the model is chosen', (t) async {
    final c = await open(t, _sample());
    c.drawing.blocks['DOOR'] = CadBlock('DOOR');
    c.editBlock('DOOR');
    await settle(t);
    await menu(t, 'Export as PDF…');
    bool? checked(String name) => t
        .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, name))
        .value;
    expect(checked('Model'), isTrue);
    expect(checked('Sheet 1'), isFalse);
    await t.tap(find.text('Cancel'));
    await settle(t);
  });

  testWidgets('a phone shares the PDF, and says what is missing', (t) async {
    await open(t, _sample(note: 'שלם'));
    controllerOf(t).space = controllerOf(t).spaces[1];
    await t.pump();
    var shared = 0;
    messenger.setMockMethodCallHandler(_share, (_) async {
      shared++;
      return 'com.example.saved';
    });
    await menu(t, 'Export as PDF…');
    await t.tap(find.widgetWithText(FilledButton, 'Export'));
    await waitFor(t, find.textContaining('show as ?: ש ל ם'));
    expect(shared, 1);
  });

  testWidgets('a failed export shows an error', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await open(t, _sample());
    messenger.setMockMethodCallHandler(
      _fileSelector,
      (_) async => '${dir.path}/no/such/folder/out.pdf',
    );
    await menu(t, 'Export as PDF…');
    await t.tap(find.widgetWithText(FilledButton, 'Export'));
    await waitFor(t, find.textContaining('Could not save out.pdf'));
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Ctrl+P prints from a preview', (t) async {
    await open(t, _sample());
    Object? printed;
    messenger.setMockMethodCallHandler(_printer, (call) async {
      if (call.method != 'printPdf') return null;
      printed = (call.arguments as Map)['pdf'];
      return true;
    });
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyP);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'Preview'));
    final print = find.widgetWithText(FilledButton, 'Print');
    await waitFor(t, print);
    await waitUntil(t, () => t.widget<FilledButton>(print).onPressed != null);
    await t.tap(print);
    await waitUntil(t, () => printed != null);
    expect(PdfDocument.open(printed! as Uint8List).pageCount, 1);
    await settle(t);
  });

  testWidgets('without a printing system there is an error', (t) async {
    await open(t, _sample());
    messenger.setMockMethodCallHandler(
      _printer,
      (_) async => throw PlatformException(code: 'none', message: 'no printer'),
    );
    await menu(t, 'Print…');
    await t.tap(find.widgetWithText(FilledButton, 'Preview'));
    final print = find.widgetWithText(FilledButton, 'Print');
    await waitFor(t, print);
    await waitUntil(t, () => t.widget<FilledButton>(print).onPressed != null);
    await t.tap(print);
    await waitFor(t, find.textContaining('no printer'));
  });

  test('hidden layers and objects stay out', () async {
    final c = CadViewController(_sample());
    addTearDown(c.dispose);
    Future<String> text() async {
      final r = await makePdf(
        c,
        PdfChoices([c.spaces[1]], colors: CadPdfColors.monochrome),
        title: 'x',
        fontFolders: const [],
      );
      return PdfDocument.open(r.bytes).page(0).contentText();
    }

    expect(await text(), contains('(Plan) Tj'));
    c.setLayerVisible('Notes', false);
    expect(await text(), isNot(contains('(Plan) Tj')));
    c.setLayerVisible('Notes', true);
    c.space = c.spaces[1];
    c.hideObjects(c.entities.whereType<CadText>());
    expect(c.hiddenCount, 1);
    expect(await text(), isNot(contains('(Plan) Tj')));
    c.showHiddenObjects();
    expect(await text(), contains('(Plan) Tj'));
  });

  test('device fonts skip what cannot be read', () {
    File('${dir.path}/broken.ttf').writeAsBytesSync([1, 2, 3]);
    File('${dir.path}/readme.txt').writeAsStringSync('no font');
    final fonts = deviceFonts([dir.path, '${dir.path}/missing']);
    expect(fonts.find('Arial', bold: false, italic: false), isNull);
    expect(fontFolders(), isNotEmpty);
  });
}

extension on PdfPage {
  String contentText() => String.fromCharCodes(contentBytes());
}
