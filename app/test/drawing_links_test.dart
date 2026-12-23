import 'dart:io';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/drawing_links.dart';
import 'package:dartcad/src/history_tree.dart';
import 'package:dartcad/src/link_panel.dart';
import 'package:dartcad/src/parts.dart';
import 'package:dartcad/src/preferences.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _props = CadEntityProps();

PartSource _plate(double wide) => PartSource.sheetMetal(
  SheetMetalPart(outline: rectangleLoop(0, 0, wide, 40), thickness: 2),
).copyWith(name: 'Plate');

const _place = CadInsert(_props, block: 'PLATE', position: CadVec3.zero);

void main() {
  late Directory folder;
  late PartSource plate;

  File file(String path) => File('${folder.path}/$path');

  void write(File f, CadDrawing d) => f
    ..createSync(recursive: true)
    ..writeAsBytesSync(encodeDxf(d));

  /// A drawing with the part [p] in it.
  void writePart(String path, PartSource p) => write(
    file(path),
    CadDrawing(
      units: CadUnits.millimeters,
      layers: {'0': const CadLayer('0')},
      blocks: {'PLATE': p.block('PLATE')!},
      modelSpace: [_place],
    ),
  );

  /// One that shows the files at [paths], by name.
  void writeHost(Map<String, String> paths) => write(
    file('job/main.dxf'),
    CadDrawing(
      units: CadUnits.millimeters,
      layers: {'0': const CadLayer('0')},
      blocks: {
        for (final MapEntry(key: name, value: path) in paths.entries)
          name: CadBlock(name, isXref: true, xrefPath: path),
      },
      modelSpace: [
        line(0, 0, 300, 0),
        for (final name in paths.keys)
          CadInsert(_props, block: name, position: CadVec3.zero),
      ],
    ),
  );

  const support = MethodChannel('plugins.flutter.io/path_provider');
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    folder = Directory.systemTemp.createTempSync('links');
    plate = _plate(100);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      support,
      (_) async => (Directory('${folder.path}/support')..createSync()).path,
    );
  });
  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(support, null);
    folder.deleteSync(recursive: true);
  });

  final preferences = Preferences.memory({});

  Future<CadViewController> open(WidgetTester t) async {
    setWindow(t, const Size(1500, 900));
    final recents = RecentFiles.memory()..add(file('job/main.dxf').path);
    await t.pumpWidget(DartCadApp(recents: recents, preferences: preferences));
    await settle(t);
    await t.tap(find.text('main.dxf'));
    await t.pump();
    await waitFor(t, find.byType(CadView));
    await drain(t);
    return controllerOf(t);
  }

  /// What the next file dialog gives.
  void choose(WidgetTester t, List<String> paths) {
    const picker = MethodChannel('plugins.flutter.io/file_selector');
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        picker,
        (call) async => call.method == 'openFile'
            ? [for (final p in paths) file(p).path]
            : null,
      );
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
  }

  double wide(CadViewController c, String block) {
    final part = partsOf(c.drawing).firstWhere((p) => p.$1.name == block).$2;
    return part.sheetMetal!.outline
        .map((v) => v.x)
        .reduce((a, b) => a > b ? a : b);
  }

  DrawingLinks links(WidgetTester t) =>
      t.widget<LinkPanel>(find.byType(LinkPanel)).links;

  Finder here(Finder f) =>
      find.descendant(of: find.byType(LinkPanel), matching: f);

  Future<void> menu(WidgetTester t, String name, String item) async {
    await t.tap(
      here(find.textContaining(RegExp('^$name  '))),
      buttons: kSecondaryButton,
    );
    await settle(t);
    await t.tap(find.text(item).last);
    await settle(t);
  }

  final desktop = TargetPlatformVariant.only(TargetPlatform.linux);

  testWidgets('a changed file is noticed and loaded', (t) async {
    writePart('job/parts/plate.dxf', plate);
    writeHost({'PLATE': r'parts\plate.dxf'});
    final c = await open(t);
    expect(wide(c, 'PLATE|PLATE'), 100);
    // Nothing to say while all is well.
    expect(find.textContaining('not loaded'), findsNothing);

    c.runCommand('XREF');
    await settle(t);
    expect(here(find.textContaining('PLATE')), findsOneWidget);
    final link = links(t).all.single;
    expect(links(t).stateOf(link), LinkState.loaded);

    writePart('job/parts/plate.dxf', plate.copyWith(data: _plate(150).data));
    await t.pump(DrawingLinks.every);
    await waitFor(t, find.text('Files have changed: PLATE'));
    expect(here(find.textContaining('File has changed')), findsOneWidget);
    expect(wide(c, 'PLATE|PLATE'), 100);
    await t.tap(find.text('Reload'));
    await waitUntil(t, () => wide(c, 'PLATE|PLATE') == 150);
    await settle(t);
    expect(here(find.textContaining('File has changed')), findsNothing);
    expect(c.session.dirty, isFalse);
    // Told once.
    await t.pump(DrawingLinks.every);
    await drain(t);
    expect(links(t).stateOf(links(t).all.single), LinkState.loaded);
    await t.pumpWidget(const SizedBox());
  }, variant: desktop);

  testWidgets('a missing file is found by picking it', (t) async {
    writePart('shared/plate.dxf', plate);
    writeHost({'PLATE': r'..\shared\plate.dxf', 'GONE': 'gone.dxf'});
    file('job/bad.dxf').writeAsStringSync('no drawing');
    final c = await open(t);
    await waitFor(t, find.textContaining('not loaded: GONE, PLATE'));
    await t.tap(find.text('Show'));
    await settle(t);
    LinkState state(String name) =>
        links(t).stateOf(links(t).all.firstWhere((b) => b.name == name));
    expect(state('GONE'), LinkState.missing);
    // In a folder that nobody has allowed.
    expect(state('PLATE'), LinkState.outside);

    choose(t, ['shared/plate.dxf']);
    await menu(t, 'PLATE', 'Find file…');
    await waitUntil(t, () => state('PLATE') == LinkState.loaded);
    expect(wide(c, 'PLATE|PLATE'), 100);
    expect(c.drawing.block('PLATE')!.xrefPath, r'..\shared\plate.dxf');
    expect(DrawingLinks.allowed(preferences), [file('shared/plate.dxf').path]);

    choose(t, ['job/bad.dxf']);
    await menu(t, 'GONE', 'Find file…');
    await waitFor(t, find.textContaining('Could not read bad.dxf'));

    await menu(t, 'GONE', 'Detach');
    expect(here(find.textContaining('GONE')), findsNothing);
    await menu(t, 'PLATE', 'Make part of this drawing');
    expect(here(find.textContaining('shows no other files')), findsOneWidget);
    expect(partWithId(c.drawing, plate.id), isNotNull);
    await t.pumpWidget(const SizedBox());
  }, variant: desktop);

  testWidgets('files are attached, and found again after saving', (t) async {
    writePart('shared/plate.dxf', plate);
    writePart('job/plate.dxf', _plate(70));
    writeHost({});
    var c = await open(t);
    choose(t, ['shared/plate.dxf', 'job/plate.dxf', 'job/main.dxf']);
    c.runCommand('XATTACH');
    await waitUntil(t, () => c.command != null);
    await waitFor(t, find.textContaining('show itself'));
    c
      ..commandInput('0,100')
      ..commandInput('200,100');
    await settle(t);
    expect(c.command, isNull);
    expect(c.drawing.block('plate')!.xrefPath, r'..\shared\plate.dxf');
    expect(c.drawing.block('plate_2')!.xrefPath, r'.\plate.dxf');
    expect(wide(c, 'plate|PLATE'), 100);
    expect(wide(c, 'plate_2|PLATE'), 70);

    // Its parts are listed, but are changed in their own file.
    expect(partWithId(c.drawing, plate.id), isNull);
    final tree = find.byType(HistoryTree);
    await waitFor(t, tree);
    await t.tap(
      find.descendant(of: tree, matching: find.text('plate')),
      buttons: kSecondaryButton,
    );
    await settle(t);
    expect(find.text('Open file'), findsOneWidget);
    expect(find.text('Rename'), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);

    c.runCommand('QSAVE');
    await waitUntil(t, () => !c.session.dirty);
    final again = readDxf(file('job/main.dxf').readAsBytesSync());
    expect(again.block('plate')!.isXref, isTrue);
    expect(again.block('plate|PLATE'), isNull);

    await t.pumpWidget(const SizedBox());
    c = await open(t);
    expect(wide(c, 'plate|PLATE'), 100);
    await t.pumpWidget(const SizedBox());
  }, variant: desktop);

  testWidgets('opening the file, changing it and coming back', (t) async {
    writePart('job/plate.dxf', plate);
    writeHost({'PLATE': 'plate.dxf'});
    final host = await open(t);
    host.runCommand('XREF');
    await settle(t);
    await menu(t, 'PLATE', 'Open file');
    await waitUntil(
      t,
      () =>
          find.byType(CadView).evaluate().isNotEmpty && controllerOf(t) != host,
    );
    await drain(t);
    final c = controllerOf(t);
    keepPart(c, plate.copyWith(data: _plate(130).data), label: 'Wider');
    await settle(t);
    c.runCommand('QSAVE');
    await waitUntil(t, () => !c.session.dirty);
    await t.tap(tab('main.dxf'));
    await settle(t);
    // Nothing to press: it was saved here.
    await t.pump(DrawingLinks.every);
    await waitUntil(t, () => wide(host, 'PLATE|PLATE') == 130);
    await t.pumpWidget(const SizedBox());
  }, variant: desktop);

  testWidgets('paths go along when the drawing is saved elsewhere', (t) async {
    writePart('job/parts/plate.dxf', plate);
    writeHost({'PLATE': r'parts\plate.dxf', 'GONE': 'gone.dxf'});
    final c = await open(t);
    c.runCommand('XREF');
    await settle(t);
    final all = links(t);
    all.moveTo(file('job/copy.dxf').path);
    expect(c.session.dirty, isFalse);
    all.moveTo(file('other/main.dxf').path);
    expect(c.drawing.block('PLATE')!.xrefPath, r'..\job\parts\plate.dxf');
    expect(c.drawing.block('GONE')!.xrefPath, 'gone.dxf');
    expect(wide(c, 'PLATE|PLATE'), 100);
    c.undo();
    expect(c.drawing.block('PLATE')!.xrefPath, r'parts\plate.dxf');
    await t.pumpWidget(const SizedBox());
  }, variant: desktop);

  testWidgets('where files have no path they are known by name', (t) async {
    writePart('plate.dxf', plate);
    writePart('wide.dxf', _plate(160));
    writeHost({'PLATE': r'C:\std\plate.dxf'});
    final c = await open(t);
    c.runCommand('XREF');
    await settle(t);
    for (final (name, path, size) in [
      ('plate.dxf', r'C:\std\plate.dxf', 100),
      ('wide.dxf', 'wide.dxf', 160),
    ]) {
      choose(t, [name]);
      await menu(t, 'PLATE', 'Find file…');
      await waitUntil(
        t,
        () => partsOf(c.drawing).isNotEmpty && wide(c, 'PLATE|PLATE') == size,
      );
      expect(c.drawing.block('PLATE')!.xrefPath, path);
    }
    await t.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('what was made from a linked part follows it', (t) async {
    final c = CadViewController(
      CadDrawing(
        units: CadUnits.millimeters,
        blocks: {'P': CadBlock('P', isXref: true, xrefPath: 'p.dxf')},
      ),
    );
    addTearDown(c.dispose);
    CadXrefReader reader(PartSource p) => PickedFiles({
      'p.dxf': encodeDxf(
        CadDrawing(
          units: CadUnits.millimeters,
          layers: {'0': const CadLayer('0')},
          blocks: {'PLATE': p.block('PLATE')!},
          modelSpace: [_place],
        ),
      ),
    });
    Future<void> load(PartSource p) async {
      final r = await t.runAsync(
        () => openXrefs(c.drawing, [c.drawing.block('P')!], reader(p)),
      );
      expect(r!.problems, isEmpty);
      showLinks(c, r.read, label: 'Reload');
    }

    await load(plate);
    expect(
      linkedIn(c.drawing, const [
        CadInsert(_props, block: 'P', position: CadVec3.zero),
      ]),
      isNotNull,
    );
    const top = DrawingView(ViewDirection.top);
    final view = PartSource(
      id: 'view',
      kind: PlacedView.viewKind,
      uses: [plate.id],
      data: top.toJson(),
    );
    c.session.change(
      c.entities,
      add: [const CadInsert(_props, block: 'VIEW', position: CadVec3.zero)],
      blocks: [
        CadBlock(
          'VIEW',
          source: view.encode(),
          entities: top.draw(plate.copyWith(frame: Frame3.world).mesh()!),
        ),
      ],
    );
    double size() {
      final b = CadBounds();
      for (final e in c.drawing.block('VIEW')!.entities) {
        if (e is CadLine) {
          b
            ..add(e.start.x, e.start.y)
            ..add(e.end.x, e.end.y);
        }
      }
      return b.width;
    }

    final before = size();
    await load(plate.copyWith(data: _plate(200).data));
    expect(size(), closeTo(before * 2, 1e-6));
  });
}
