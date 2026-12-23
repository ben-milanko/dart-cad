import 'dart:io';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_pdf_editor/dart_pdf_editor.dart' show PdfReader;
import 'package:dartcad/main.dart';
import 'package:dartcad/src/app_language.dart';
import 'package:dartcad/src/pdf_page.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');
const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

/// An A4 page for each of [pages], with a point of the drawing a
/// millimetre of the paper.
Uint8List _pdf(List<List<CadEntity>> pages, {Map<String, Uint8List>? images}) {
  final names = [for (var i = 0; i < pages.length; i++) '*Paper_Space$i'];
  return exportCadPdf(
    CadDrawing(
      layers: {'0': const CadLayer('0')},
      images: images,
      blocks: {
        for (final (i, es) in pages.indexed)
          names[i]: CadBlock(names[i], entities: es),
      },
      layouts: [
        for (final (i, n) in names.indexed)
          CadLayout(
            'Sheet $i',
            block: n,
            tabOrder: i + 1,
            unitsPerMm: 1,
            page: const CadPageSetup(width: 297, height: 210),
          ),
      ],
    ),
    sheets: null,
  ).bytes;
}

void main() {
  late Directory dir;
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('dartcad_import');
    messenger.setMockMethodCallHandler(_pathProvider, (_) async => dir.path);
  });
  tearDown(() {
    for (final ch in [_fileSelector, _pathProvider]) {
      messenger.setMockMethodCallHandler(ch, null);
    }
    debugDefaultTargetPlatformOverride = null;
    dir.deleteSync(recursive: true);
  });

  Future<RecentFiles> openPdf(WidgetTester t, Uint8List bytes) async {
    final f = File('${dir.path}/plan.pdf')..writeAsBytesSync(bytes);
    setWindow(t, const Size(1400, 900));
    final recents = RecentFiles.memory();
    await t.pumpWidget(DartCadApp(recents: recents, startupFile: f.path));
    await waitFor(t, find.byType(PdfReader));
    await settle(t);
    return recents;
  }

  Future<void> startImport(WidgetTester t) async {
    await t.tap(find.text('Import as drawing…'));
    await settle(t);
  }

  testWidgets('a PDF is shown, and imported at a scale', (t) async {
    final recents = await openPdf(
      t,
      _pdf([
        [line(10, 10, 110, 10)],
        [line(0, 0, 50, 0), line(0, 0, 0, 50)],
      ]),
    );
    expect(recents.paths.single, endsWith('plan.pdf'));
    expect(find.byType(CadView), findsNothing);
    await startImport(t);
    expect(find.text('This page (1)'), findsOne);
    // There is no drawing to add to.
    expect(find.text('Import into'), findsNothing);
    final button = find.widgetWithText(FilledButton, 'Import');
    final scale = find.byType(TextField).last;
    await t.enterText(scale, 'x');
    await t.pump();
    expect(t.widget<FilledButton>(button).onPressed, isNull);
    await t.enterText(scale, '100');
    await t.pump();
    await t.tap(button);
    await waitFor(t, find.text('1 object imported from plan.pdf'));
    final c = controllerOf(t);
    final e = c.entities.single as CadLine;
    expect(e.end.x - e.start.x, closeTo(10000, 1));
    expect(c.session.dirty, isTrue);
    expect(c.selection, isEmpty);
    c.undo();
    expect(c.entities, isEmpty);
  });

  testWidgets('all pages, without text', (t) async {
    await openPdf(
      t,
      _pdf([
        [
          line(10, 10, 110, 10),
          const CadText(
            CadEntityProps(),
            text: 'Note',
            position: CadVec3(20, 20),
            height: 5,
          ),
        ],
        [line(0, 0, 50, 0)],
      ]),
    );
    await startImport(t);
    await t.tap(find.text('This page (1)'));
    await settle(t);
    await t.tap(find.text('All 2 pages').last);
    await settle(t);
    await t.tap(find.widgetWithText(CheckboxListTile, 'Text'));
    await t.pump();
    // A usual scale from the list.
    await t.tap(find.byTooltip('Scale'));
    await settle(t);
    await t.tap(find.text('1 : 20'));
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'Import'));
    await waitFor(t, find.text('2 objects imported from plan.pdf'));
    final [a as CadLine, b as CadLine] = controllerOf(t).entities;
    expect(a.end.x - a.start.x, closeTo(2000, 1));
    expect(b.start.x, greaterThan(297 * 20));
  });

  testWidgets('into the open drawing, with its pictures', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final c = await newDrawing(t);
    c.session.change(c.entities, add: [line(0, 0, 100, 0)], label: 'Add');
    await t.pump();
    final f = File('${dir.path}/site plan.pdf')
      ..writeAsBytesSync(
        _pdf(
          [
            [
              const CadImage(
                CadEntityProps(),
                path: 'a.png',
                position: CadVec3(10, 10),
                u: CadVec3(50, 0),
                v: CadVec3(0, 50),
                pixelWidth: 1,
                pixelHeight: 1,
                frame: false,
              ),
            ],
          ],
          images: {'a.png': _pixel},
        ),
      );
    messenger.setMockMethodCallHandler(
      _fileSelector,
      (call) async =>
          call.method == 'openFile' ? [f.path] : '${dir.path}/out.dxf',
    );
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.text('Import PDF…'));
      await waitFor(t, find.byType(PdfReader));
      await settle(t);
      await startImport(t);
      // The open drawing is offered first.
      expect(find.text('Untitled'), findsWidgets);
      await t.tap(find.widgetWithText(FilledButton, 'Import'));
      await waitUntil(t, () => c.entities.length == 2 + i);
      await settle(t);
    }
    expect(controllerOf(t), c);
    final [_, one as CadImage, two as CadImage] = c.entities;
    expect(one.path, 'site_plan-1-1.png');
    expect(two.path, 'site_plan(2)-1-1.png');
    expect(one.position.x, greaterThan(100));
    expect(c.selection.single, two);
    expect(c.images.keys, hasLength(2));

    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Save as DXF…'));
    await waitUntil(t, () => !c.session.dirty);
    expect(File('${dir.path}/site_plan-1-1.png').existsSync(), isTrue);
    expect(File('${dir.path}/site_plan(2)-1-1.png').existsSync(), isTrue);
    final saved = readDxf(File('${dir.path}/out.dxf').readAsBytesSync());
    expect((saved.modelSpace.last as CadImage).path, two.path);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('closing the PDF leaves the drawing alone', (t) async {
    final c = await newDrawing(t);
    final f = File('${dir.path}/plan.pdf')..writeAsBytesSync(_pdf([const []]));
    messenger.setMockMethodCallHandler(_fileSelector, (_) async => [f.path]);
    c.runCommand('PDFIMPORT');
    await waitFor(t, find.byType(PdfReader));
    await settle(t);
    // The drawing's tab is the first.
    await t.tap(find.byKey(const ValueKey('tab-close-1')));
    await settle(t);
    expect(find.byType(PdfReader), findsNothing);
    expect(controllerOf(t), c);
    // An empty page.
    c.runCommand('PDFIMPORT');
    await waitFor(t, find.byType(PdfReader));
    await settle(t);
    await startImport(t);
    await t.tap(find.widgetWithText(FilledButton, 'Import'));
    await waitFor(t, find.text('Nothing to import was found in plan.pdf'));
    expect(c.entities, isEmpty);
  });

  testWidgets('fits a phone, in long words and right to left', (t) async {
    final f = File('${dir.path}/plan.pdf')
      ..writeAsBytesSync(
        _pdf([
          [line(0, 0, 50, 0)],
          [line(0, 0, 50, 0)],
        ]),
      );
    setWindow(t, const Size(360, 640));
    for (final code in ['de', 'ar']) {
      final language = AppLanguage.memory()..locale = Locale(code);
      await t.pumpWidget(
        DartCadApp(
          key: ValueKey(code),
          recents: RecentFiles.memory(),
          language: language,
          startupFile: f.path,
        ),
      );
      await waitFor(t, find.byType(PdfReader));
      await settle(t);
      await t.tap(find.byIcon(Icons.architecture).last);
      await settle(t);
      expect(find.byType(AlertDialog), findsOne);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  });

  test('PDFs are told by their first bytes', () {
    Uint8List b(String s) => Uint8List.fromList(s.codeUnits);
    expect(isPdf(b('%PDF-1.7')), isTrue);
    expect(isPdf(b('\n\n%PDF-1.4 more')), isTrue);
    expect(isPdf(b('AC1032')), isFalse);
    expect(isPdf(b('%PDF')), isFalse);
    expect(isPdf(Uint8List(0)), isFalse);
  });
}

/// A PNG of one grey pixel.
final _pixel = Uint8List.fromList(const [
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  0,
  0,
  0,
  0,
  58,
  126,
  155,
  85,
  0,
  0,
  0,
  10,
  73,
  68,
  65,
  84,
  120,
  156,
  99,
  72,
  6,
  0,
  0,
  101,
  0,
  100,
  18,
  228,
  120,
  229,
  0,
  0,
  0,
  0,
  73,
  69,
  78,
  68,
  174,
  66,
  96,
  130,
]);
