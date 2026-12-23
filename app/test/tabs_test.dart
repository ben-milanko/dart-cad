import 'dart:io';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_pdf_editor/dart_pdf_editor.dart' show PdfReader;
import 'package:dart_pdf_tabs/dart_pdf_tabs.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/assembly_model.dart';
import 'package:dartcad/src/assembly_panel.dart';
import 'package:dartcad/src/document_tab.dart';
import 'package:dartcad/src/file_access.dart';
import 'package:dartcad/src/open_session.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/ribbon.dart';
import 'package:dartcad/src/sketch_view.dart';
import 'package:dartcad/src/tab_widgets.dart';
import 'package:dartcad/src/start_view.dart';
import 'package:dartcad/src/viewer_page.dart';
import 'package:dartcad/src/windows.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'support.dart';

const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');
const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  late Directory dir;
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('dartcad_tabs');
    messenger.setMockMethodCallHandler(_pathProvider, (_) async => dir.path);
  });
  tearDown(() {
    for (final ch in [_fileSelector, _pathProvider]) {
      messenger.setMockMethodCallHandler(ch, null);
    }
    debugDefaultTargetPlatformOverride = null;
    dir.deleteSync(recursive: true);
  });

  /// A drawing with [lines] lines on disk.
  String dxf(String name, int lines) {
    final f = File('${dir.path}/$name')
      ..writeAsBytesSync(
        encodeDxf(
          CadDrawing(
            layers: {'0': const CadLayer('0')},
            modelSpace: [
              for (var i = 0; i < lines; i++) line(0, 0, 10, i + 1.0),
            ],
          ),
        ),
      );
    return f.path;
  }

  String pdf(String name) {
    final f = File('${dir.path}/$name')
      ..writeAsBytesSync(
        exportCadPdf(
          CadDrawing(
            layers: {'0': const CadLayer('0')},
            modelSpace: [line(0, 0, 10, 10)],
          ),
        ).bytes,
      );
    return f.path;
  }

  List<DocumentTab> tabs(WidgetTester t) => t
      .widget<DocumentTabStrip<DocumentTab>>(
        find.byType(DocumentTabStrip<DocumentTab>),
      )
      .tabs;
  List<String> titles(WidgetTester t) => [for (final x in tabs(t)) x.title];

  Future<void> keys(
    WidgetTester t,
    LogicalKeyboardKey key, {
    bool shift = false,
  }) async {
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await t.sendKeyEvent(key);
    if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(t);
  }

  Future<void> menu(WidgetTester t, String name, String item) async {
    await click(t, t.getCenter(tab(name)), buttons: kSecondaryButton);
    await settle(t);
    await t.tap(find.text(item));
    await settle(t);
  }

  testWidgets('each drawing keeps its own edits, view and command', (t) async {
    final a = await newDrawing(t);
    a.addEntities([line(0, 0, 10, 0)]);
    a.zoomBy(3);
    final (scale, center) = (a.scale, a.center);
    a.runCommand('LINE');
    a.toggleOrtho();
    await settle(t);

    await keys(t, LogicalKeyboardKey.keyN);
    final b = controllerOf(t);
    expect(b, isNot(same(a)));
    expect(titles(t), ['Untitled', 'Untitled 2']);
    // Settings carry over to a new one.
    expect(b.orthoOn, isTrue);
    b.addEntities([line(0, 0, 1, 1), line(1, 1, 2, 2)]);
    await settle(t);
    await keys(t, LogicalKeyboardKey.keyZ);
    expect(b.entities, isEmpty);
    expect(a.entities, hasLength(1));

    await t.tap(tab('Untitled'));
    await settle(t);
    expect(controllerOf(t), same(a));
    expect((a.scale, a.center), (scale, center));
    expect(a.command?.name, 'LINE');
    // The keyboard goes to the drawing shown.
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(a.command, isNull);
    await keys(t, LogicalKeyboardKey.keyZ);
    expect(a.entities, isEmpty);
  });

  testWidgets('copies from one drawing to another', (t) async {
    final a = await newDrawing(t);
    a.addEntities([line(0, 0, 10, 0)]);
    a.selectAll();
    await settle(t);
    await keys(t, LogicalKeyboardKey.keyC);
    await keys(t, LogicalKeyboardKey.keyN);
    await keys(t, LogicalKeyboardKey.keyV);
    expect(controllerOf(t), isNot(same(a)));
    controllerOf(t).commandInput('0,0');
    expect(controllerOf(t).entities, hasLength(1));
  });

  testWidgets('a tab moves to another window as it is', (t) async {
    setWindow(t, const Size(2800, 900));
    final shared = SharedTools();
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            for (final name in ['left', 'right'])
              Expanded(
                child: DartCadApp(
                  key: ValueKey(name),
                  recents: RecentFiles.memory(),
                  shared: shared,
                ),
              ),
          ],
        ),
      ),
    );
    Finder of(String window, Finder finder) =>
        find.descendant(of: find.byKey(ValueKey(window)), matching: finder);
    TabWindow page(String window) =>
        t.state(of(window, find.byType(ViewerPage))) as TabWindow;
    CadViewController controller(String window) =>
        t.widget<CadView>(of(window, find.byType(CadView))).controller;

    for (final window in ['left', 'right']) {
      await t.tap(of(window, find.text('New drawing')));
      await settle(t);
    }
    final c = controller('left');
    c.addEntities([line(0, 0, 10, 0)]);
    c.zoomBy(3);
    c.runCommand('LINE');
    await settle(t);
    final (scale, center) = (c.scale, c.center);
    final strip = of('left', find.byType(DocumentTabStrip<DocumentTab>));
    final moved = t.widget<DocumentTabStrip<DocumentTab>>(strip).tabs.single;

    expect(page('left').isOnly(moved), isTrue);
    expect(page('left').release(moved), isTrue);
    // It has nothing to lose any more.
    expect(page('left').isEmpty, isTrue);
    expect(await page('left').mayClose(), isTrue);
    await settle(t);
    expect(page('left').release(moved), isFalse);
    // Before the tab that is there.
    page('right').receive(moved, 0);
    await settle(t);

    expect(controller('right'), same(c));
    expect((c.scale, c.center), (scale, center));
    expect(c.command?.name, 'LINE');
    expect(of('right', find.byType(HoverTab)), findsNWidgets(2));
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(c.command, isNull);
    await keys(t, LogicalKeyboardKey.keyZ);
    expect(c.entities, isEmpty);
    // The page's commands are the new window's.
    c.runCommand('SHEETMETAL');
    await settle(t);
    expect(of('left', find.byType(SketchView)), findsNothing);
    expect(of('right', find.byType(SketchView)), findsOne);
  });

  testWidgets('the model and a sheet of one drawing', (t) async {
    final a = await newDrawing(t);
    a.newLayout();
    a.space = const CadModelSpace();
    await settle(t);
    await menu(t, 'Untitled', 'New view of this drawing');
    expect(titles(t), ['Untitled : 1', 'Untitled : 2']);
    final b = controllerOf(t);
    expect(b.space, isA<CadLayoutSpace>());
    expect(a.space, isA<CadModelSpace>());

    // An edit in one shows in the other, and so does its undo.
    a.addEntities([line(0, 0, 10, 0)]);
    b.space = const CadModelSpace();
    await settle(t);
    expect(b.entities, hasLength(1));
    await keys(t, LogicalKeyboardKey.keyZ);
    expect(a.entities, isEmpty);
    a.addEntities([line(0, 0, 10, 0)]);
    await settle(t);

    // Nothing is lost while the other view stays.
    await keys(t, LogicalKeyboardKey.keyW);
    expect(find.text('Save changes?'), findsNothing);
    expect(titles(t), ['Untitled']);
    expect(controllerOf(t), same(a));
    await keys(t, LogicalKeyboardKey.keyW);
    expect(find.text('Save changes?'), findsOneWidget);
  });

  testWidgets('keys go round the tabs and close them', (t) async {
    final a = await newDrawing(t);
    await keys(t, LogicalKeyboardKey.keyN);
    final b = controllerOf(t);
    await keys(t, LogicalKeyboardKey.keyN);
    final c = controllerOf(t);
    await keys(t, LogicalKeyboardKey.tab);
    expect(controllerOf(t), same(a));
    await keys(t, LogicalKeyboardKey.tab, shift: true);
    expect(controllerOf(t), same(c));
    await keys(t, LogicalKeyboardKey.pageUp);
    expect(controllerOf(t), same(b));
    await keys(t, LogicalKeyboardKey.keyW);
    expect(titles(t), ['Untitled', 'Untitled 3']);
    await keys(t, LogicalKeyboardKey.keyW);
    await keys(t, LogicalKeyboardKey.keyW);
    expect(find.text('Open drawing'), findsOneWidget);
    // Still heard with nothing open.
    await keys(t, LogicalKeyboardKey.keyN);
    expect(find.byType(CadView), findsOneWidget);
  });

  testWidgets('closing several asks once', (t) async {
    await newDrawing(t);
    for (var i = 0; i < 3; i++) {
      controllerOf(t).addEntities([line(0, 0, 10, 0)]);
      await settle(t);
      await keys(t, LogicalKeyboardKey.keyN);
    }
    final last = controllerOf(t);
    expect(titles(t), hasLength(4));

    await menu(t, 'Untitled 4', 'Close other tabs');
    expect(find.text('3 documents have unsaved changes.'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(titles(t), hasLength(4));

    await menu(t, 'Untitled 2', 'Close tabs to the right');
    await t.tap(find.text("Don't save"));
    await settle(t);
    expect(titles(t), ['Untitled', 'Untitled 2']);
    expect(controllerOf(t), isNot(same(last)));

    // The middle button closes one that isn't shown, and asks for it.
    await click(t, t.getCenter(tab('Untitled')), buttons: kMiddleMouseButton);
    await settle(t);
    expect(find.textContaining('Untitled has'), findsOneWidget);
    await t.tap(find.text("Don't save"));
    await settle(t);
    expect(titles(t), ['Untitled 2']);

    await menu(t, 'Untitled 2', 'Close all tabs');
    await t.tap(find.text("Don't save"));
    await settle(t);
    expect(find.text('Open drawing'), findsOneWidget);
  });

  testWidgets('sorts and drags tabs', (t) async {
    setWindow(t, const Size(1400, 900));
    final session = SessionWindow.memory([
      dxf('sheet 10.dxf', 1),
      dxf('sheet 2.dxf', 2),
      dxf('Plan.dxf', 3),
    ]);
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), session: session),
    );
    await waitFor(t, find.byType(CadView));
    final c = controllerOf(t);
    await menu(t, 'sheet 10.dxf', 'Sort tabs by name');
    expect(titles(t), ['Plan.dxf', 'sheet 2.dxf', 'sheet 10.dxf']);
    expect(controllerOf(t), same(c));

    final from = t.getCenter(tab('Plan.dxf'));
    final g = await t.startGesture(from, kind: PointerDeviceKind.mouse);
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(from + Offset(60.0 * i, 0));
      await t.pump(const Duration(milliseconds: 50));
    }
    await g.up();
    await settle(t);
    expect(titles(t), ['sheet 2.dxf', 'sheet 10.dxf', 'Plan.dxf']);
    expect(controllerOf(t), same(c));
    expect([for (final p in session.paths) baseName(p)], titles(t));
  });

  testWidgets('a window has its own panels again', (t) async {
    setWindow(t, const Size(1400, 900));
    final session = SessionWindow.memory([dxf('one.dxf', 1)])
      ..layout = {
        'closed': ['properties', 'layers'],
      };
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), session: session),
    );
    await waitFor(t, find.byType(CadView));
    expect(find.text('No selection'), findsNothing);
    t.widget<Ribbon>(find.byType(Ribbon)).actions()['_panel']!.run();
    await settle(t);
    expect(find.text('No selection'), findsOneWidget);
    expect(
      session.layout!['closed'],
      isNot(anyOf(contains('properties'), contains('layers'))),
    );
  });

  testWidgets('opens the last files again, each when it is shown', (t) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    setWindow(t, const Size(1400, 900));
    final one = dxf('one.dxf', 1), two = dxf('two.dxf', 2);
    final gone = dxf('gone.dxf', 1);
    await t.runAsync(() async {
      (await OpenSession.load()).add().save([one, gone, two], one);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      File(gone).deleteSync();
    });
    final session = (await t.runAsync(OpenSession.load))!.windows.single;
    expect(session.paths, [one, two]);
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), session: session),
    );
    await waitFor(t, find.byType(CadView));
    expect(controllerOf(t).entities, hasLength(1));
    expect(tabs(t)[1].controller, isNull);
    await t.tap(tab('two.dxf'));
    await waitFor(t, find.byType(CadView));
    expect(controllerOf(t).entities, hasLength(2));
    expect(session.active, two);

    // Opening one that is open shows its tab. A new drawing is no file.
    await keys(t, LogicalKeyboardKey.keyN);
    expect(session.paths, [one, two]);
    messenger.setMockMethodCallHandler(_fileSelector, (_) async => [one]);
    await keys(t, LogicalKeyboardKey.keyO);
    await drain(t);
    expect(titles(t), ['one.dxf', 'two.dxf', 'Untitled']);
    expect(controllerOf(t).entities, hasLength(1));
    await keys(t, LogicalKeyboardKey.keyW);
    expect(session.paths, [two]);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    expect((await t.runAsync(OpenSession.load))!.paths, [two]);
  });

  testWidgets('a last file that can\'t be read keeps its tab', (t) async {
    setWindow(t, const Size(1400, 900));
    final one = dxf('one.dxf', 1), two = dxf('two.dxf', 2);
    final session = SessionWindow.memory([one, two], two);
    // Not gone, but not to be read either.
    File(two).deleteSync();
    Directory(two).createSync();
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), session: session),
    );
    await waitFor(t, find.textContaining('Could not read two.dxf'));
    expect(titles(t), ['one.dxf', 'two.dxf']);
    expect(session.paths, [one, two]);
    // Not "Opening" any more, and there is a button to pick it again.
    expect(find.textContaining('Opening'), findsNothing);
    expect(find.byType(StartView), findsOne);

    // Shown again once it is back, it opens.
    await t.tap(tab('one.dxf'));
    await waitFor(t, find.byType(CadView));
    Directory(two).deleteSync();
    dxf('two.dxf', 2);
    await t.tap(tab('two.dxf'));
    await waitFor(t, find.byType(CadView));
    expect(controllerOf(t).entities, hasLength(2));
    expect(find.textContaining('Could not read'), findsNothing);
  });

  testWidgets('files opened together are all kept within reach', (t) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    const access = MethodChannel('dartcad/file_access');
    final kept = <Object?>[];
    messenger.setMockMethodCallHandler(access, (call) async {
      kept.add(call.arguments);
      return 'bookmark';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(access, null));
    setWindow(t, const Size(1400, 900));
    final recents = (await t.runAsync(
      () async => RecentFiles.load(await FileAccess.load()),
    ))!;
    await t.pumpWidget(DartCadApp(recents: recents));
    await settle(t);
    final one = dxf('one.dxf', 1), two = dxf('two.dxf', 2);
    messenger.setMockMethodCallHandler(_fileSelector, (_) async => [one, two]);
    await keys(t, LogicalKeyboardKey.keyO);
    await waitFor(t, find.byType(CadView));
    expect(titles(t), ['one.dxf', 'two.dxf']);
    // The first hasn't been looked at.
    expect(kept, [one, two]);
    expect(recents.paths, [two]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  test('windows come back with their files, place and panels', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final one = dxf('one.dxf', 1), two = dxf('two.dxf', 1);
    Future<List<SessionWindow>> reload() async {
      await pumpEventQueue();
      return (await OpenSession.load()).windows;
    }

    final session = await OpenSession.load();
    final first = session.add()
      ..save([], null)
      ..place = 'here';
    expect((await reload()).single.place, 'here');
    first.save([one], one);
    session.add();
    session.add()
      ..save([two], null)
      ..place = 'there'
      ..layout = {'left': 200};
    final [a, b] = await reload();
    expect(a.paths, [one]);
    expect((a.active, a.place, a.layout), (one, 'here', null));
    expect(b.paths, [two]);
    expect((b.active, b.place), (null, 'there'));
    expect(b.layout, {'left': 200});
    first.forget();
    expect((await reload()).single.paths, [two]);
  });

  testWidgets('a file named at the start comes after the last ones', (t) async {
    setWindow(t, const Size(1400, 900));
    final one = dxf('one.dxf', 1), two = dxf('two.dxf', 2);
    await t.pumpWidget(
      DartCadApp(
        recents: RecentFiles.memory(),
        session: SessionWindow.memory([one], one),
        startupFile: two,
      ),
    );
    await waitFor(t, find.byType(CadView));
    expect(titles(t), ['one.dxf', 'two.dxf']);
    expect(controllerOf(t).entities, hasLength(2));
  });

  testWidgets('files that the system hands over open in tabs', (t) async {
    setWindow(t, const Size(1400, 900));
    final one = dxf('one.dxf', 1), two = dxf('two.dxf', 2);
    final three = dxf('three.dxf', 3);
    const channel = MethodChannel('dartcad/open');
    var ready = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'ready') ready++;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), openFiles: [one, two]),
    );
    await waitFor(t, find.byType(CadView));
    expect(titles(t), ['one.dxf', 'two.dxf']);
    expect(controllerOf(t).entities, hasLength(2));
    expect(ready, 1);

    Future<void> open(List<String> paths) => messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall('open', paths)),
      null,
    );
    await open([three]);
    await waitFor(t, find.byType(CadView));
    expect(titles(t), ['one.dxf', 'two.dxf', 'three.dxf']);
    expect(controllerOf(t).entities, hasLength(3));
    // One that is open already is shown.
    await open([two]);
    await t.pump();
    expect(titles(t), hasLength(3));
    expect(controllerOf(t).entities, hasLength(2));
  });

  testWidgets('a file that fails goes back to where it was opened', (t) async {
    final a = await newDrawing(t);
    await keys(t, LogicalKeyboardKey.keyN);
    await t.tap(tab('Untitled'));
    await settle(t);
    final bad = File('${dir.path}/bad.dwg')..writeAsStringSync('nothing');
    messenger.setMockMethodCallHandler(_fileSelector, (_) async => [bad.path]);
    await keys(t, LogicalKeyboardKey.keyO);
    await waitFor(t, find.textContaining('bad.dwg:'));
    expect(titles(t), ['Untitled', 'Untitled 2']);
    expect(controllerOf(t), same(a));
    // It belongs to that tab.
    await t.tap(tab('Untitled 2'));
    await settle(t);
    expect(find.textContaining('bad.dwg:'), findsNothing);
  });

  testWidgets('the panel for assembling stays with its drawing', (t) async {
    final c = await newDrawing(t);
    c.runCommand('ASSEMBLY');
    await settle(t);
    AssemblyModel? open() => t
        .widgetList<AssemblyPanel>(find.byType(AssemblyPanel))
        .firstOrNull
        ?.model;
    final first = open();
    expect(first, isNotNull);
    await keys(t, LogicalKeyboardKey.keyN);
    expect(open(), isNull);
    await t.tap(tab('Untitled'));
    await settle(t);
    expect(open(), same(first));
    await keys(t, LogicalKeyboardKey.keyW);
    expect(titles(t), ['Untitled 2']);
    expect(open(), isNull);
  });

  testWidgets('a PDF beside a drawing', (t) async {
    final c = await newDrawing(t);
    final path = pdf('plan.pdf');
    messenger.setMockMethodCallHandler(_fileSelector, (_) async => [path]);
    await keys(t, LogicalKeyboardKey.keyO);
    await waitFor(t, find.byType(PdfReader));
    await settle(t);
    expect(titles(t), ['Untitled', 'plan.pdf']);
    // The ribbon is for drawings.
    expect(find.byType(Ribbon), findsNothing);
    expect(find.byTooltip('Print…'), findsWidgets);
    final reader = t.state(find.byType(PdfReader));
    await t.tap(tab('Untitled'));
    await settle(t);
    expect(controllerOf(t), same(c));
    expect(find.byType(PdfReader), findsNothing);
    expect(
      t.getTopLeft(find.byType(Ribbon)).dy,
      greaterThanOrEqualTo(
        t.getRect(find.byType(DocumentTabStrip<DocumentTab>)).bottom,
      ),
    );
    await t.tap(tab('plan.pdf'));
    await settle(t);
    // Where it was left: it was only hidden.
    expect(t.state(find.byType(PdfReader)), same(reader));
    // Into the drawing it was beside, if asked to.
    await t.tap(find.text('Import as drawing…'));
    await settle(t);
    expect(find.text('Import into'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);
    await keys(t, LogicalKeyboardKey.keyW);
    expect(titles(t), ['Untitled']);
  });

  testWidgets('all tabs at once, with what each showed', (t) async {
    await newDrawing(t);
    controllerOf(t).addEntities([line(0, 0, 10, 0)]);
    await settle(t);
    await keys(t, LogicalKeyboardKey.keyN);
    expect(tabs(t).first.preview, isNotNull);

    // Resting on a tab shows it.
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(700, 500));
    await mouse.moveTo(t.getCenter(tab('Untitled')));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    expect(find.byKey(const ValueKey('tab-card')), findsOneWidget);
    expect(find.byType(TabPreview), findsOneWidget);
    await mouse.moveTo(const Offset(700, 500));
    await t.pump();
    expect(find.byKey(const ValueKey('tab-card')), findsNothing);

    await t.tap(find.byTooltip('View all tabs'));
    await settle(t);
    expect(find.byType(DocumentTabTile), findsNWidgets(2));
    expect(find.text('2 open'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'led 2');
    await settle(t);
    expect(find.byType(DocumentTabTile), findsOneWidget);
    await t.tap(find.byTooltip('Clear search'));
    await settle(t);
    await t.tap(find.byType(DocumentTabTile).first);
    await settle(t);
    expect(controllerOf(t).entities, hasLength(1));

    // Close both from there: it goes with the last.
    await t.tap(find.byTooltip('View all tabs'));
    await settle(t);
    await t.tap(find.byTooltip('Select tabs'));
    await settle(t);
    await t.tap(find.byTooltip('Select all').last);
    await settle(t);
    await t.tap(find.byTooltip('Close selected'));
    await settle(t);
    await t.tap(find.text("Don't save"));
    await settle(t);
    expect(find.text('Open drawing'), findsOneWidget);
    expect(find.byType(DocumentTabTile), findsNothing);
  });

  testWidgets('saves copies of the selected ones in a folder', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    setWindow(t, const Size(1400, 900));
    final one = dxf('one.dxf', 1);
    final sheet = pdf('sheet.pdf');
    await t.pumpWidget(
      DartCadApp(
        recents: RecentFiles.memory(),
        session: SessionWindow.memory([sheet, one], one),
      ),
    );
    await waitFor(t, find.byType(CadView));
    controllerOf(t).addEntities([line(0, 0, 5, 5)]);
    await settle(t);
    // The folder has both originals.
    messenger.setMockMethodCallHandler(_fileSelector, (_) async => dir.path);
    await t.tap(find.byTooltip('View all tabs'));
    await settle(t);
    await t.tap(find.byTooltip('Select tabs'));
    await settle(t);
    await t.tap(find.byTooltip('Select all').last);
    await settle(t);
    await t.tap(find.byTooltip('Save copies'));
    final copy = File('${dir.path}/one-2.dxf');
    await waitUntil(t, copy.existsSync);
    await drain(t);
    expect(readDxf(copy.readAsBytesSync()).modelSpace, hasLength(2));
    expect(readDxf(File(one).readAsBytesSync()).modelSpace, hasLength(1));
    expect(
      File('${dir.path}/sheet-2.pdf').readAsBytesSync(),
      File(sheet).readAsBytesSync(),
    );
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a save goes to the tab it was started in', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final a = await newDrawing(t);
    a.addEntities([line(0, 0, 10, 0)]);
    await settle(t);
    final out = '${dir.path}/saved.dxf';
    messenger.setMockMethodCallHandler(_fileSelector, (_) async => out);
    await keys(t, LogicalKeyboardKey.keyS);
    await keys(t, LogicalKeyboardKey.keyN);
    await waitUntil(t, () => !a.session.dirty);
    await settle(t);
    expect(titles(t), ['saved.dxf', 'Untitled 2']);
    expect(tabs(t).first.path, out);
    expect(tabs(t).last.path, isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('on a phone, the tabs are in a sheet', (t) async {
    final a = await newDrawing(t, size: const Size(360, 640));
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('New drawing').last);
    await settle(t);
    expect(find.byType(DocumentTabStrip<DocumentTab>), findsNothing);
    await t.tap(find.byTooltip('Open tabs'));
    await settle(t);
    await t.tap(find.byType(DocumentTabTile).first);
    await settle(t);
    expect(controllerOf(t), same(a));
  });
}
