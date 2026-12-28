import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/filter_dropdown.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/scan_open.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// A box without a lid, 3 by 1 by 2, in metres with Y up.
const obj = '''
v 0 0 0
v 3 0 0
v 3 0 1
v 0 0 1
v 0 2 0
v 3 2 0
f 1 2 3 4
f 1 2 6 5
''';

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('scan'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<void> open(WidgetTester t, String name, List<int> bytes) async {
    final file = File('${folder.path}/$name')..writeAsBytesSync(bytes);
    setWindow(t, const Size(1400, 900));
    final recents = RecentFiles.memory()..add(file.path);
    await t.pumpWidget(DartCadApp(recents: recents));
    await settle(t);
    await t.tap(find.text(name));
    await t.pump();
  }

  testWidgets('a scan opens in 3D once its units are known', (t) async {
    await open(t, 'room.obj', utf8.encode(obj));
    await waitUntil(
      t,
      () => find.byType(ScanSetupDialog).evaluate().isNotEmpty,
    );
    await settle(t);
    expect(find.text('Size: 3 × 1 × 2 m'), findsOneWidget);
    expect(find.text('4 triangles'), findsOneWidget);

    // As if the file were in centimetres with Z up.
    await t.tap(find.byType(FilterDropdown<CadUnits>));
    await settle(t);
    await t.tap(find.text('Centimeters').last);
    await settle(t);
    expect(find.text('Size: 30 × 10 × 20 mm'), findsOneWidget);
    await t.tap(find.byType(FilterDropdown<bool>));
    await settle(t);
    await t.tap(find.text('Z').last);
    await settle(t);
    expect(find.text('Size: 30 × 20 × 10 mm'), findsOneWidget);

    await t.tap(find.text('Open'));
    await waitUntil(t, () => find.byType(CadSceneView).evaluate().isNotEmpty);
    final scene = t.widget<CadSceneView>(find.byType(CadSceneView)).controller;
    final (low, high) = scene.scene.items.single.box;
    expect(high - low, const CadVec3(30, 20, 10));
    // All of it is on screen, and large.
    await settle(t);
    final view = t.getSize(find.byType(CadSceneView));
    final corners = [
      for (final x in [low.x, high.x])
        for (final y in [low.y, high.y])
          for (final z in [low.z, high.z])
            scene.project(CadVec3(x, y, z) + scene.scene.origin),
    ];
    expect(corners, everyElement(predicate<Offset>(view.contains)));
    final across = corners.map((o) => o.dy);
    expect(
      across.reduce((a, b) => a > b ? a : b) -
          across.reduce((a, b) => a < b ? a : b),
      greaterThan(view.height / 2),
    );

    // Looking straight down doesn't go back to the plan, which can't show
    // it.
    scene
      ..camera = CadSceneController.top
      ..fit();
    scene.drawing.runCommand('TOP');
    await settle(t);
    expect(find.byType(CadSceneView), findsOneWidget);
  });

  testWidgets('cancelling opens nothing', (t) async {
    await open(t, 'room.obj', utf8.encode(obj));
    await waitUntil(
      t,
      () => find.byType(ScanSetupDialog).evaluate().isNotEmpty,
    );
    await settle(t);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(find.byType(CadView), findsNothing);
    expect(find.text('New drawing'), findsOneWidget);
  });

  testWidgets('a scan is added to the open drawing', (t) async {
    const picker = MethodChannel('plugins.flutter.io/file_selector');
    final file = File('${folder.path}/room.obj')..writeAsStringSync(obj);
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(picker, (call) async => [file.path]);
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
    setWindow(t, const Size(1400, 900));
    await t.pumpWidget(DartCadApp(recents: RecentFiles.memory()));
    await settle(t);
    await t.tap(find.text('New drawing'));
    await settle(t);
    final c = t.widget<CadView>(find.byType(CadView)).controller;
    c.session.change(
      c.entities,
      add: const [
        CadLine(
          CadEntityProps(),
          start: CadVec3(-9000, 0),
          end: CadVec3(-8000, 500),
        ),
      ],
      label: 'Line',
    );
    for (var i = 0; i < 2; i++) {
      c.runCommand('SCANATTACH');
      await waitUntil(
        t,
        () => find.byType(ScanSetupDialog).evaluate().isNotEmpty,
      );
      await settle(t);
      await t.tap(find.text('Open'));
      await waitUntil(
        t,
        () => c.entities.whereType<CadInsert>().length == i + 1,
      );
      await settle(t);
    }
    expect(find.byType(CadSceneView), findsOneWidget);
    final added = c.entities.whereType<CadInsert>().toList();
    expect(added.map((e) => e.block), ['room', 'room 2']);
    expect(c.selection, {added.last});
    // Clear of the line, so beside it.
    expect(added.first.position.x, closeTo(-7700, 1));
    c.undo();
    c.undo();
    expect(c.entities, hasLength(1));
    expect(c.drawing.blocks, isNot(contains('room')));
  });

  testWidgets('says why a scan can not be read', (t) async {
    await open(t, 'room.ply', utf8.encode('hello'));
    await waitUntil(
      t,
      () => find.textContaining('not a kind of scan').evaluate().isNotEmpty,
    );
  });

  test('which scans are not beside the drawing', () {
    final d = scanDrawing(
      'a.ply',
      CadScan(points: Float32List(3)),
      const CadScanSetup(units: CadUnits.meters, yUp: false),
    );
    expect(scansNotBeside(d, null), ['a.ply']);
    expect(scansNotBeside(d, '${folder.path}/d.dxf'), ['a.ply']);
    File('${folder.path}/a.ply').writeAsStringSync('');
    expect(scansNotBeside(d, '${folder.path}/d.dxf'), isEmpty);
  });
}
