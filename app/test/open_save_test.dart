import 'dart:convert';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/safe_save.dart';
import 'package:dartcad/src/sheet_metal_model.dart';
import 'package:dartcad/src/sheet_metal_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../packages/cad_dgn/test/dgn_builders.dart';
import 'support.dart';

const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');
const _share = MethodChannel('dev.fluttercommunity.plus/share');
const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

CadDrawing _sample() => CadDrawing(
  units: CadUnits.millimeters,
  layers: {
    '0': const CadLayer('0'),
    'Walls': const CadLayer('Walls', color: CadIndexColor(1)),
  },
  modelSpace: [line(0, 0, 100, 0, 'Walls'), line(0, 0, 0, 50)],
  blocks: {
    '*Paper_Space': CadBlock('*Paper_Space', entities: [line(0, 0, 297, 210)]),
  },
  layouts: [const CadLayout('Sheet 1', block: '*Paper_Space', tabOrder: 1)],
);

/// A V8 file with a line in it.
Uint8List _plan() => v8File(
  models: [
    V8Model(
      header: v8ModelHeader(name: 'Plan'),
      graphics: [
        v8Element(
          type: 3,
          id: 7,
          size: 0x88,
          body: (w) => w.f64s(0x68, [0, 0, 5000, 5000]),
        ),
      ],
    ),
  ],
);

void main() {
  late Directory dir;
  late Map<String, Object?> lastCall;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('dartcad_test');
    lastCall = {};
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(_pathProvider, (call) async => dir.path);
  });
  tearDown(() {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final ch in [_fileSelector, _share, _pathProvider]) {
      m.setMockMethodCallHandler(ch, null);
    }
    debugDefaultTargetPlatformOverride = null;
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  void mock(MethodChannel ch, Object? Function(MethodCall) reply) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, (call) async {
          lastCall = {'method': call.method};
          return reply(call);
        });
  }

  String write(String name, List<int> bytes) {
    final f = File('${dir.path}/$name')..writeAsBytesSync(bytes);
    return f.path;
  }

  Future<CadViewController> open(
    WidgetTester t,
    String path, {
    RecentFiles? recents,
    Size size = const Size(1400, 900),
  }) async {
    setWindow(t, size);
    await t.pumpWidget(
      DartCadApp(recents: recents ?? RecentFiles.memory(), startupFile: path),
    );
    await waitFor(t, find.byType(CadView));
    await settle(t);
    return controllerOf(t);
  }

  testWidgets('opens a DXF on launch with its layouts', (t) async {
    final path = write('plan.dxf', encodeDxf(_sample()));
    final recents = RecentFiles.memory();
    final c = await open(t, path, recents: recents);
    expect(tab('plan.dxf'), findsOneWidget);
    expect(find.textContaining('DXF'), findsWidgets);
    expect(recents.paths, [path]);
    expect(c.spaces, hasLength(2));

    // Layout tabs in the status bar.
    await t.tap(find.text('Sheet 1'));
    await t.pump();
    expect(c.space, isA<CadLayoutSpace>());
    await t.tap(find.text('Model'));
    await t.pump();
    expect(c.space, const CadModelSpace());

    // Info lists the layouts.
    await t.tap(find.byTooltip('Drawing info'));
    await settle(t);
    expect(find.text('Sheet 1'), findsWidgets);
    await t.tap(find.text('Close'));
    await settle(t);
  });

  testWidgets('Save writes over the DXF that was opened', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final path = write('plan.dxf', encodeDxf(_sample()));
    final c = await open(t, path);
    c.addEntities([line(5, 5, 6, 6)]);
    await t.pump();
    expect(isUnsaved(t, 'plan.dxf'), isTrue);
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Save'));
    await waitFor(t, find.text('Saved plan.dxf'));
    expect(isUnsaved(t, 'plan.dxf'), isFalse);
    expect(readDxf(File(path).readAsBytesSync()).modelSpace, hasLength(3));
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  group('model space opens the way it was left:', () {
    const face = CadFace(
      CadEntityProps(),
      corners: [
        CadVec3(0, 0, 10),
        CadVec3(100, 0, 10),
        CadVec3(100, 50, 10),
        CadVec3(0, 50, 10),
      ],
    );
    const fromFront = CadModelView(
      direction: CadVec3(0, -1, 0),
      twist: 0.5,
      height: 100,
      style: CadViewStyle.xRay,
    );
    final turned = find.byType(CadSceneView);

    testWidgets('turned, and saved turned', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = write(
        'part.dxf',
        encodeDxf(CadDrawing(modelSpace: [face], modelView: fromFront)),
      );
      final c = await open(t, path);
      final scene = t.widget<CadSceneView>(turned).controller;
      expect(scene.style, CadViewStyle.xRay);
      expect(scene.camera.pitch, closeTo(0, 1e-9));
      expect(scene.camera.roll, closeTo(0.5, 1e-9));

      scene
        ..fit(CadSceneController.right)
        ..style = CadViewStyle.shaded;
      c.addEntities([line(5, 5, 6, 6)]);
      await settle(t);
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.text('Save'));
      await waitFor(t, find.text('Saved part.dxf'));
      final kept = readDxf(File(path).readAsBytesSync()).modelView!;
      expect(kept.style, CadViewStyle.shaded);
      expect((kept.direction - const CadVec3(1, 0)).length, lessThan(1e-9));
      expect(kept.twist, closeTo(0, 1e-9));
      await t.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('as a plan where nothing stands up', (t) async {
      final flat = CadDrawing(
        modelSpace: [line(0, 0, 10, 10)],
        modelView: fromFront,
      );
      await open(t, write('flat.dxf', encodeDxf(flat)));
      expect(turned, findsNothing);
    });

    testWidgets('as a plan when it was one', (t) async {
      final plan = CadDrawing(modelSpace: [face]);
      await open(t, write('plan.dxf', encodeDxf(plan)));
      expect(turned, findsNothing);
    });
  });

  testWidgets('opening a DXF finishes a save that was cut short', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final whole = encodeDxf(_sample());
    final path = write('plan.dxf', whole.sublist(0, whole.length ~/ 2));
    await t.runAsync(
      () =>
          SafeSaver(supportDirectory: () async => dir)
              .keep(File(path).resolveSymbolicLinksSync(), whole),
    );
    final c = await open(t, path);
    expect(c.entities, hasLength(2));
    expect(File(path).readAsBytesSync(), whole);
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  group('Save over a DXF holding more than can be written', () {
    // A solid and a multileader next to one line.
    String lossy() {
      final text = String.fromCharCodes(encodeDxf(_sample()));
      return text.replaceFirst(
        '  2\nENTITIES\n',
        '  2\nENTITIES\n  0\nMULTILEADER\n  0\n3DSOLID\n',
      );
    }

    Future<void> save(WidgetTester t) async {
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.text('Save'));
      await waitFor(t, find.text('Overwrite plan.dxf?'));
      await settle(t);
    }

    testWidgets('lists the losses; Cancel leaves the file alone', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = write('plan.dxf', utf8.encode(lossy()));
      final c = await open(t, path);
      c.addEntities([line(5, 5, 6, 6)]);
      await t.pump();
      await save(t);
      expect(find.textContaining('MULTILEADER ×1'), findsOneWidget);
      expect(find.textContaining('3DSOLID ×1'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect(File(path).readAsStringSync(), lossy());
      expect(c.session.dirty, isTrue);

      // Once overwritten, the file holds what the drawing does.
      await save(t);
      await t.tap(find.text('Overwrite'));
      await waitFor(t, find.text('Saved plan.dxf'));
      expect(File(path).readAsStringSync(), isNot(contains('MULTILEADER')));
      c.addEntities([line(7, 7, 8, 8)]);
      await t.pump();
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.text('Save'));
      await waitUntil(t, () => !c.session.dirty);
      expect(find.text('Overwrite plan.dxf?'), findsNothing);
      await t.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Save a copy keeps the original', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = write('plan.dxf', utf8.encode(lossy()));
      final c = await open(t, path);
      c.addEntities([line(5, 5, 6, 6)]);
      await t.pump();
      String? suggested;
      final target = '${dir.path}/plan-2.dxf';
      mock(_fileSelector, (call) {
        suggested = (call.arguments as Map)['suggestedName'] as String?;
        return target;
      });
      await save(t);
      await t.tap(find.text('Save a copy…'));
      await waitFor(t, find.text('Saved plan-2.dxf'));
      expect(suggested, 'plan-2.dxf');
      expect(File(path).readAsStringSync(), lossy());
      expect(File(target).existsSync(), isTrue);

      // Choosing the original in Save as asks too.
      mock(_fileSelector, (_) => path);
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.text('Save as DXF…'));
      await waitFor(t, find.text('Overwrite plan.dxf?'));
      await settle(t);
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect(File(path).readAsStringSync(), lossy());
      await t.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });
  });

  Future<void> press(WidgetTester t, LogicalKeyboardKey key) async {
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(key);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await t.pump();
  }

  group('closing with unsaved changes', () {
    final asks = find.text('Save changes?');

    Future<void> done(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    }

    testWidgets('Save writes over the file, then closes', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = write('plan.dxf', encodeDxf(_sample()));
      final c = await open(t, path);
      c.addEntities([line(5, 5, 6, 6)]);
      await t.pump();
      await press(t, LogicalKeyboardKey.keyW);
      await settle(t);
      expect(asks, findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(t);
      expect(asks, findsNothing);
      expect(c.session.dirty, isTrue);
      expect(find.byType(CadView), findsOneWidget);

      // Enter is for Save.
      await press(t, LogicalKeyboardKey.keyW);
      await settle(t);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await waitUntil(t, () => find.byType(CadView).evaluate().isEmpty);
      expect(readDxf(File(path).readAsBytesSync()).modelSpace, hasLength(3));
      await done(t);
    });

    testWidgets("Don't save leaves the file alone", (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final before = encodeDxf(_sample());
      final path = write('plan.dxf', before);
      final c = await open(t, path);
      c.addEntities([line(5, 5, 6, 6)]);
      await press(t, LogicalKeyboardKey.keyW);
      await settle(t);
      await t.tap(find.text("Don't save"));
      await settle(t);
      expect(find.byType(CadView), findsNothing);
      expect(File(path).readAsBytesSync(), before);
      await done(t);
    });

    testWidgets('a drawing that was not saved stays open', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final c = await newDrawing(t);
      c.addEntities([line(0, 0, 1, 1)]);
      await settle(t);
      Future<AppExitResponse> quit() async {
        final answer = t.binding.handleRequestAppExit();
        await settle(t);
        await t.tap(find.text('Save'));
        AppExitResponse? got;
        answer.then((a) => got = a).ignore();
        await waitUntil(t, () => got != null);
        return got!;
      }

      mock(_fileSelector, (_) => null);
      expect(await quit(), AppExitResponse.cancel);
      expect(c.session.dirty, isTrue);

      mock(_fileSelector, (_) => '${dir.path}/missing/dir/x.dxf');
      expect(await quit(), AppExitResponse.cancel);
      await settle(t);
      expect(find.textContaining('Could not save x.dxf'), findsOneWidget);
      expect(c.session.dirty, isTrue);

      final target = '${dir.path}/new.dxf';
      mock(_fileSelector, (_) => target);
      expect(await quit(), AppExitResponse.exit);
      expect(readDxf(File(target).readAsBytesSync()).modelSpace, hasLength(1));
      await done(t);
    });

    testWidgets('Save all stops at the first that is not saved', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final a = await newDrawing(t);
      a.addEntities([line(0, 0, 1, 1)]);
      await press(t, LogicalKeyboardKey.keyN);
      await settle(t);
      final b = controllerOf(t);
      b.addEntities([line(0, 0, 1, 1)]);
      await press(t, LogicalKeyboardKey.keyN);
      await settle(t);

      final offered = <String?>[];
      mock(_fileSelector, (call) {
        offered.add((call.arguments as Map)['suggestedName'] as String?);
        return offered.length == 1 ? '${dir.path}/a.dxf' : null;
      });
      var answer = t.binding.handleRequestAppExit();
      await settle(t);
      expect(find.text('2 documents have unsaved changes.'), findsOneWidget);
      await t.tap(find.text('Save all'));
      await waitUntil(t, () => offered.length == 2);
      await settle(t);
      expect(await answer, AppExitResponse.cancel);
      expect(offered, ['Untitled.dxf', 'Untitled 2.dxf']);
      expect(a.session.dirty, isFalse);
      expect(b.session.dirty, isTrue);
      expect(controllerOf(t), same(b), reason: 'the one still to save');

      // Only that one is asked about now.
      answer = t.binding.handleRequestAppExit();
      await settle(t);
      expect(find.textContaining('Untitled 2 has'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect(await answer, AppExitResponse.cancel);
      await done(t);
    });

    testWidgets('a DGN that cannot hold the changes stays open', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = write('plan.dgn', _plan());
      final c = await open(t, path);
      c.drawing.layouts.add(const CadLayout('New', block: '*Paper_Space'));
      c.addEntities([line(5, 5, 6, 6, 'Level 1')]);
      await press(t, LogicalKeyboardKey.keyW);
      await settle(t);
      await t.tap(find.text('Save'));
      await waitFor(t, find.text('Overwrite plan.dgn?'));
      await settle(t);
      await t.tap(find.text('Overwrite'));
      await waitFor(t, find.textContaining("can't be saved as DGN"));
      await settle(t);
      expect(controllerOf(t), same(c));
      await done(t);
    });

    testWidgets('a part a DGN has no place for gets its own file', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = write('plan.dgn', _plan());
      final c = await open(t, path);
      final outline = CadPolyline(
        const CadEntityProps(layer: 'Level 1'),
        vertices: const [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(100, 0),
          CadPolylineVertex(100, 60),
          CadPolylineVertex(0, 60),
        ],
        closed: true,
      );
      c.addEntities([outline]);
      c.select([outline]);
      c.runCommand('SM');
      await settle(t);
      t
          .widget<SheetMetalPage>(find.byType(SheetMetalPage))
          .model
          .addFlange(const [], 1);
      await settle(t);
      Navigator.of(t.element(find.byType(SheetMetalPage))).pop();
      await settle(t);
      c.undo();
      await settle(t);
      expect(c.session.dirty, isFalse);

      Future<void> save() async {
        await press(t, LogicalKeyboardKey.keyW);
        await settle(t);
        expect(asks, findsOneWidget);
        await t.tap(find.text('Save'));
      }

      final offered = <String?>[];
      String? target;
      mock(_fileSelector, (call) {
        offered.add((call.arguments as Map)['suggestedName'] as String?);
        return target;
      });
      await save();
      await waitUntil(t, () => offered.length == 1);
      await settle(t);
      expect(find.byType(CadView), findsOneWidget);

      target = '${dir.path}/plan.dcpart';
      await save();
      await waitUntil(t, () => find.byType(CadView).evaluate().isEmpty);
      expect(offered, ['plan.dcpart', 'plan.dcpart']);
      final kept = SheetMetalModel.decode(File(target).readAsBytesSync());
      expect(kept.part.flanges, hasLength(1));
      await done(t);
    });
  });

  testWidgets('saving on a part\'s page saves the drawing with it', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final part = PartSource.sheetMetal(
      SheetMetalPart(outline: rectangleLoop(0, 0, 100, 60), thickness: 2),
    );
    final path = write(
      'plan.dxf',
      encodeDxf(
        CadDrawing(
          blocks: {'PART1': part.block('PART1')!},
          modelSpace: const [
            CadInsert(CadEntityProps(), block: 'PART1', position: CadVec3.zero),
          ],
        ),
      ),
    );
    SheetMetalPart saved() =>
        partsOf(readDxf(File(path).readAsBytesSync())).single.$2.sheetMetal!;
    final c = await open(t, path);
    // Too narrow to change parts in the main view.
    t.view.physicalSize = const Size(700, 1000);
    await settle(t);
    Future<SheetMetalModel> edit() async {
      c.select(c.entities);
      c.runCommand('SM');
      await settle(t);
      return t.widget<SheetMetalPage>(find.byType(SheetMetalPage)).model;
    }

    final m = await edit();
    m.addFlange(const [], 1);
    await settle(t);

    // Not in the drawing yet, so leaving asks.
    final leaving = t.binding.handleRequestAppExit();
    await settle(t);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(await leaving, AppExitResponse.cancel);

    await press(t, LogicalKeyboardKey.keyS);
    await waitFor(t, find.text('Saved plan.dxf'));
    expect(find.byType(SheetMetalPage), findsOneWidget);
    expect(saved().flanges, hasLength(1));
    expect(c.session.dirty, isFalse);
    expect(m.dirty, isFalse);

    m.addFlange(const [], 2);
    await settle(t);
    await t.tap(find.text('Finish'));
    await settle(t);
    await settle(t);
    expect(find.byType(SheetMetalPage), findsNothing);
    expect(partsOf(c.drawing).single.$2.sheetMetal!.flanges, hasLength(2));
    expect(c.session.dirty, isTrue);
    expect(saved().flanges, hasLength(1));

    // One that can't be written says so on the page.
    File(path).deleteSync();
    Directory(path).createSync();
    (await edit()).addFlange(const [], 3);
    await press(t, LogicalKeyboardKey.keyS);
    await waitFor(t, find.textContaining('Could not save plan.dxf'));
    expect(find.byType(SheetMetalPage), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  group('while a save is still writing', () {
    testWidgets('an edit stays unsaved', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = write('plan.dxf', encodeDxf(_sample()));
      final c = await open(t, path);
      c.addEntities([line(5, 5, 6, 6)]);
      await press(t, LogicalKeyboardKey.keyS);
      // File IO only finishes in real async, so the write is pending here.
      c.addEntities([line(7, 7, 8, 8)]);
      await waitFor(t, find.text('Saved plan.dxf'));
      expect(readDxf(File(path).readAsBytesSync()).modelSpace, hasLength(3));
      expect(c.session.dirty, isTrue);
      expect(isUnsaved(t, 'plan.dxf'), isTrue);

      // Undoing it leaves what was written.
      c.undo();
      expect(c.session.dirty, isFalse);
      await t.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('a drawing opened meanwhile keeps its own name', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = write('plan.dxf', encodeDxf(_sample()));
      final old = await open(t, path);
      await press(t, LogicalKeyboardKey.keyS);
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.text('New drawing'));
      await settle(t);
      final c = controllerOf(t);
      expect(c, isNot(same(old)));
      c.addEntities([line(5, 5, 6, 6)]);
      await waitFor(t, find.text('Saved plan.dxf'));
      expect(c.session.dirty, isTrue);
      expect(isUnsaved(t, 'Untitled'), isTrue);
      await t.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });
  });

  testWidgets('a block pasted into another drawing keeps its content', (
    t,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final source = CadDrawing(
      layers: {
        '0': const CadLayer('0'),
        'Doors': const CadLayer('Doors', color: CadIndexColor(1)),
      },
      modelSpace: [
        const CadInsert(
          CadEntityProps(),
          block: 'Door',
          position: CadVec3(10, 10),
        ),
      ],
      blocks: {
        'Door': CadBlock('Door', entities: [line(0, 0, 9, 0, 'Doors')]),
      },
    );
    final from = await open(t, write('from.dxf', encodeDxf(source)));
    from.selectAll();
    await press(t, LogicalKeyboardKey.keyC);
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('New drawing'));
    await settle(t);
    final c = controllerOf(t);
    expect(c, isNot(same(from)));
    await press(t, LogicalKeyboardKey.keyV);
    c.commandInput('10,10');
    expect(c.entities, hasLength(1));
    expect(c.drawing.block('Door')?.entities, hasLength(1));
    expect(c.selection, hasLength(1));
    expect(c.displayList.primitives, isNotEmpty);

    final target = '${dir.path}/to.dxf';
    mock(_fileSelector, (_) => target);
    await press(t, LogicalKeyboardKey.keyS);
    await waitFor(t, find.text('Saved to.dxf'));
    final saved = readDxf(File(target).readAsBytesSync());
    expect(saved.block('Door')?.entities, hasLength(1));
    expect(saved.layer('Doors')?.color, const CadIndexColor(1));
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('after Save as, Save writes to the same file', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final c = await newDrawing(t);
    final target = '${dir.path}/again.dxf';
    mock(_fileSelector, (_) => target);
    c.addEntities([line(0, 0, 1, 1)]);
    await t.pump();
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyS);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await waitFor(t, find.text('Saved again.dxf'));
    expect(lastCall['method'], 'getSavePath');

    lastCall = {};
    c.addEntities([line(0, 0, 2, 2)]);
    await t.pump();
    expect(c.session.dirty, isTrue);
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyS);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await waitUntil(t, () => !c.session.dirty);
    expect(lastCall, isEmpty, reason: 'saved without asking');
    expect(readDxf(File(target).readAsBytesSync()).modelSpace, hasLength(2));
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('save as on desktop: cancelled, then to a new path', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 1, 1)]);
    await t.pump();

    mock(_fileSelector, (_) => null);
    await t.sendKeyDownEvent(LogicalKeyboardKey.meta);
    await t.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await t.sendKeyEvent(LogicalKeyboardKey.keyS);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await t.sendKeyUpEvent(LogicalKeyboardKey.meta);
    await drain(t);
    expect(lastCall['method'], 'getSavePath');
    expect(find.textContaining('Saved'), findsNothing);

    final target = '${dir.path}/copy';
    mock(_fileSelector, (_) => target);
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Save'));
    await waitFor(t, find.text('Saved copy.dxf'));
    expect(File('$target.dxf').existsSync(), isTrue);

    // A path that can't be written reports it.
    mock(_fileSelector, (_) => '${dir.path}/missing/dir/x.dxf');
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Save as DXF…'));
    await waitFor(t, find.textContaining('Could not save x.dxf'));
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('save on a phone goes through the share sheet', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 1, 1)]);
    await t.pump();
    mock(_share, (_) => 'com.example.saved');
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Save'));
    await waitFor(t, find.text('Saved Untitled.dxf'));
    expect(lastCall['method'], 'share');
    expect(c.session.dirty, isFalse);
  });

  for (final (platform, extensions) in [
    (TargetPlatform.windows, ['dwg', 'dxf', 'dgn', 'pdf']),
    (
      TargetPlatform.linux,
      ['dwg', 'dxf', 'dgn', 'pdf', 'DWG', 'DXF', 'DGN', 'PDF'],
    ),
  ]) {
    testWidgets('the picker offers every format on ${platform.name}', (
      t,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      Object? groups;
      mock(_fileSelector, (call) {
        groups = (call.arguments as Map)['acceptedTypeGroups'];
        return null;
      });
      setWindow(t, const Size(1400, 900));
      await t.pumpWidget(DartCadApp(recents: RecentFiles.memory()));
      await t.tap(find.text('Open drawing'));
      await settle(t);
      final offered = ((groups! as List).single as Map)['extensions'] as List;
      expect(offered, containsAll(extensions));
      // And 3D scans.
      expect(offered, containsAll(['stl', 'obj', 'ply', 'las', 'xyz']));
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('open from the picker', (t) async {
    final path = write('picked.dxf', encodeDxf(_sample()));
    mock(_fileSelector, (_) => [path]);
    setWindow(t, const Size(1400, 900));
    final recents = RecentFiles.memory();
    await t.pumpWidget(DartCadApp(recents: recents));
    await t.tap(find.text('Open drawing'));
    await waitFor(t, find.byType(CadView));
    await settle(t);
    expect(tab('picked.dxf'), findsOneWidget);
    // The status bar tells the format.
    expect(find.textContaining(RegExp('^DXF .* layers')), findsOneWidget);
    expect(recents.paths, [path]);

    // Picker cancelled: nothing changes.
    mock(_fileSelector, (_) => null);
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Open…'));
    await waitFor(t, tab('picked.dxf'));
  });

  testWidgets('opens a recent file from the start view', (t) async {
    final path = write('recent.dxf', encodeDxf(_sample()));
    setWindow(t, const Size(1400, 900));
    await t.pumpWidget(DartCadApp(recents: RecentFiles.memory([path])));
    await t.tap(find.text('recent.dxf'));
    await waitFor(t, find.byType(CadView));
    await settle(t);
    expect(tab('recent.dxf'), findsOneWidget);
  });

  testWidgets('a missing file is dropped from the recent list', (t) async {
    final path = '${dir.path}/gone.dwg';
    final recents = RecentFiles.memory([path]);
    setWindow(t, const Size(1400, 900));
    await t.pumpWidget(DartCadApp(recents: recents, startupFile: path));
    await waitFor(t, find.textContaining('Could not read gone.dwg'));
    expect(recents.paths, isEmpty);
  });

  testWidgets('unknown bytes report the format error', (t) async {
    final path = write('notes.txt', utf8.encode('hello, not a drawing'));
    setWindow(t, const Size(1400, 900));
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), startupFile: path),
    );
    await waitFor(
      t,
      find.textContaining('Not a DWG, DXF, DGN, STEP, IGES, SAT or PDF file'),
    );
    expect(find.textContaining('notes.txt:'), findsOneWidget);
  });

  testWidgets('reader errors show a banner linking to info', (t) async {
    final path = write('empty.dxf', utf8.encode('999\n'));
    final c = await open(t, path);
    expect(problemCountOf(c), 2);
    expect(find.textContaining('could not be read (1 error)'), findsOneWidget);
    expect(find.byTooltip('Drawing info (2 reader messages)'), findsOneWidget);
    await t.tap(find.text('Info'));
    await settle(t);
    expect(find.text('Reader messages (2)'), findsOneWidget);
    await t.tap(find.text('Close'));
    await settle(t);
  });

  testWidgets('a DGN opens with the files it references', (t) async {
    final ref = v8Element(
      type: 100,
      size: 0x170,
      body: (w) => w.f64s(0xD8, [1, 0, 0, 0, 1, 0, 0, 0, 1]),
      linkages: [v8StringLinkage(3, 'Other.dgn')],
    );
    final host = v8File(
      models: [
        V8Model(
          header: v8ModelHeader(name: 'Default'),
          control: [ref],
        ),
      ],
    );
    final other = v8File(
      models: [V8Model(header: v8ModelHeader(name: 'Main'))],
    );
    final path = write('host.dgn', host);
    write('OTHER.DGN', other);
    await open(t, path);
    expect(tab('host.dgn'), findsOneWidget);
  });

  group('a DGN', () {
    int lines(String path) =>
        readDgn(File(path).readAsBytesSync()).modelSpace.length;

    Future<void> menu(WidgetTester t, String item) async {
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.text(item));
    }

    testWidgets('is saved over, after a warning', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = write('plan.dgn', _plan());
      final c = await open(t, path);
      final before = lines(path);
      c.addEntities([line(5, 5, 6, 6, 'Level 1')]);
      await t.pump();
      await menu(t, 'Save');
      await waitFor(t, find.text('Overwrite plan.dgn?'));
      await settle(t);
      expect(find.textContaining('MicroStation'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect(File(path).readAsBytesSync(), _plan());
      expect(c.session.dirty, isTrue);

      await menu(t, 'Save');
      await waitFor(t, find.text('Overwrite'));
      await settle(t);
      await t.tap(find.text('Overwrite'));
      await waitFor(t, find.text('Saved plan.dgn'));
      expect(lines(path), before + 1);
      expect(c.session.dirty, isFalse);

      // Once is enough, until there is something new to say.
      c.addEntities([line(7, 7, 8, 8, 'Level 1')]);
      await press(t, LogicalKeyboardKey.keyS);
      await waitUntil(t, () => !c.session.dirty);
      expect(find.text('Overwrite plan.dgn?'), findsNothing);
      expect(lines(path), before + 2);

      c.drawing.layouts.add(const CadLayout('New', block: '*Paper_Space'));
      c.addEntities([line(8, 8, 9, 9, 'Level 1')]);
      await press(t, LogicalKeyboardKey.keyS);
      await waitFor(t, find.text('Overwrite plan.dgn?'));
      await settle(t);
      expect(find.textContaining('LAYOUT ×1'), findsOneWidget);
      expect(find.textContaining('MicroStation'), findsNothing);
      await t.tap(find.text('Overwrite'));
      await waitUntil(t, () => lines(path) == before + 3);
      await waitFor(t, find.textContaining("can't be saved as DGN"));
      expect(c.session.dirty, isTrue, reason: 'the sheet is not in the file');
      await t.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('is saved as a copy, and as DXF', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final path = write('plan.dgn', _plan());
      final c = await open(t, path);
      final before = lines(path);
      c.addEntities([line(5, 5, 6, 6, 'Level 1')]);
      await t.pump();
      String? suggested;
      var target = '${dir.path}/plan-2';
      mock(_fileSelector, (call) {
        suggested = (call.arguments as Map)['suggestedName'] as String?;
        return target;
      });
      await menu(t, 'Save');
      await waitFor(t, find.text('Save a copy…'));
      await settle(t);
      await t.tap(find.text('Save a copy…'));
      await waitFor(t, find.text('Saved plan-2.dgn'));
      expect(suggested, 'plan-2.dgn');
      expect(File(path).readAsBytesSync(), _plan());
      expect(lines('$target.dgn'), before + 1);

      target = '${dir.path}/other.dgn';
      await menu(t, 'Save as DGN…');
      await waitFor(t, find.text('Saved other.dgn'));
      expect(lines(target), before + 1);

      target = '${dir.path}/other.dxf';
      await menu(t, 'Save as DXF…');
      await waitFor(t, find.text('Saved other.dxf'));
      expect(suggested, 'other.dxf');
      expect(sniffCadFormat(File(target).readAsBytesSync()), CadFormat.dxf);
      await t.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('is shared as DGN from a phone', (t) async {
      final path = write('plan.dgn', _plan());
      final c = await open(t, path, size: const Size(400, 800));
      c.addEntities([line(5, 5, 6, 6, 'Level 1')]);
      await t.pump();
      CadFormat? shared;
      mock(_share, (call) {
        final paths = (call.arguments as Map)['paths'] as List;
        final file = File(paths.single as String);
        shared = sniffCadFormat(file.readAsBytesSync());
        return 'com.example.saved';
      });
      await menu(t, 'Save');
      await waitFor(t, find.text('Saved plan.dgn'));
      expect(shared, CadFormat.dgnV8);
      expect(c.session.dirty, isFalse);
    });
  });

  testWidgets('a DXF opens with its xrefs, and saves without them', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final path = write(
      'host.dxf',
      encodeDxf(
        CadDrawing(
          modelSpace: [
            const CadInsert(
              CadEntityProps(),
              block: 'SITE',
              position: CadVec3.zero,
            ),
          ],
          blocks: {
            'SITE': CadBlock(
              'SITE',
              isXref: true,
              xrefPath: r'C:\elsewhere\site.dxf',
            ),
          },
        ),
      ),
    );
    write('Site.DXF', encodeDxf(_sample()));
    final c = await open(t, path);
    expect(c.drawing.block('SITE')!.entities, hasLength(2));
    expect(c.layers, contains('SITE|Walls'));

    c.addEntities([line(0, 0, 5, 5)]);
    await t.pump();
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Save'));
    await waitFor(t, find.text('Saved host.dxf'));
    final saved = readDxf(File(path).readAsBytesSync());
    expect(saved.modelSpace, hasLength(2));
    expect(saved.block('SITE')!.entities, isEmpty);
    expect(saved.layers.keys, isNot(contains('SITE|Walls')));
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a DXF opens with the pictures beside it', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    CadImage image(String file) => CadImage(
      const CadEntityProps(),
      path: 'C:\\scans\\$file',
      position: CadVec3.zero,
      u: const CadVec3(1, 0),
      v: const CadVec3(0, 1),
      pixelWidth: 1,
      pixelHeight: 1,
    );
    final path = write(
      'photo.dxf',
      encodeDxf(CadDrawing(modelSpace: [image('site.png'), image('no.png')])),
    );
    // One transparent pixel.
    write(
      'Site.PNG',
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
        'YPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
      ),
    );
    final c = await open(t, path);
    expect(c.drawing.images.keys, ['site.png']);
    for (var i = 0; i < 200 && c.images['site.png'] == null; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
    }
    expect(c.images['site.png']!.width, 1);
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a reader exception is reported', (t) async {
    // DGN V7 magic with no elements: the reader throws its own exception.
    final path = write('bad.dgn', [0x08, 0x09, 0xFF, 0xFF]);
    setWindow(t, const Size(1400, 900));
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), startupFile: path),
    );
    await waitFor(t, find.textContaining('Could not read bad.dgn'));
  });

  testWidgets('lineweights toggle when the drawing has a paper scale', (
    t,
  ) async {
    final path = write('plan.dxf', encodeDxf(_sample()));
    final c = await open(t, path);
    await t.tap(find.text('Sheet 1'));
    await t.pump();
    expect(c.displayList.unitsPerMm, isNotNull);
    final on = c.showLineweights;
    await ribbonTab(t, 'View');
    await t.tap(find.byTooltip('Show lineweights'));
    await settle(t);
    expect(c.showLineweights, !on);
  });

  group('drag and drop', () {
    Future<void> send(WidgetTester t, String method, Object? args) async {
      final m =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      await m.handlePlatformMessage(
        'desktop_drop',
        const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
        (_) {},
      );
      await t.pump();
    }

    testWidgets('drop a file to open it', (t) async {
      final path = write('dropped.dxf', encodeDxf(_sample()));
      setWindow(t, const Size(1400, 900));
      await t.pumpWidget(DartCadApp(recents: RecentFiles.memory()));
      await send(t, 'entered', [300.0, 300.0]);
      expect(
        find.text(
          'Drop a DWG, DXF, DGN, STEP, IGES, SAT or PDF file to open it',
        ),
        findsOne,
      );
      await send(t, 'updated', [310.0, 310.0]);
      await send(t, 'exited', null);
      expect(
        find.text(
          'Drop a DWG, DXF, DGN, STEP, IGES, SAT or PDF file to open it',
        ),
        findsNothing,
      );

      // A drop with no files does nothing.
      await send(t, 'entered', [300.0, 300.0]);
      await send(t, 'performOperation', <String>[]);
      expect(find.byType(CadView), findsNothing);

      await send(t, 'entered', [300.0, 300.0]);
      await send(t, 'performOperation', [path]);
      await waitFor(t, find.byType(CadView));
      await settle(t);
      expect(tab('dropped.dxf'), findsOneWidget);
    });
  });
}

int problemCountOf(CadViewController c) => c.drawing.diagnostics
    .where((d) => d.level != CadDiagnosticLevel.info)
    .length;
