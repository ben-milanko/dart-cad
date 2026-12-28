import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/history_tree.dart';
import 'package:dartcad/src/parts.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// A bracket with one flange, and a ball.
List<int> _file() => utf8.encode(
  encodeStep([
    (
      name: 'Bracket',
      solid: solidOfSheetMetal(
        SheetMetalPart(
          outline: rectangleLoop(0, 0, 60, 40),
          thickness: 2,
          radius: 2,
          flanges: const [SheetFlange(edge: 1, length: 25, angle: math.pi / 2)],
        ),
      ),
    ),
    (
      name: 'Ball',
      solid: sphereSolid(
        8,
        frame: frameAt(const CadVec3(100, 0, 0), CadVec3.unitZ),
      ),
    ),
  ]),
);

/// A triangle as a sheet, by the modeller that many CAD programs have.
String _sat() => [
  '700 0 1 0',
  '@4 Test @4 ACIS @3 now',
  '1 1e-006 1e-010',
  r'body $-1 -1 $-1 $1 $-1 $-1 #',
  r'lump $-1 -1 $-1 $-1 $2 $0 #',
  r'shell $-1 -1 $-1 $-1 $-1 $3 $-1 $1 #',
  r'face $-1 -1 $-1 $-1 $4 $2 $-1 $5 forward double out #',
  r'loop $-1 -1 $-1 $-1 $6 $3 #',
  r'plane-surface $-1 -1 $-1 0 0 0 0 0 1 1 0 0 forward_v I I I I #',
  for (var i = 0; i < 3; i++)
    'coedge \$-1 -1 \$-1 \$${6 + (i + 1) % 3} \$${6 + (i + 2) % 3} \$-1 '
        '\$${9 + i} forward \$4 \$-1 #',
  for (var i = 0; i < 3; i++)
    'edge \$-1 -1 \$-1 \$${12 + i} 0 \$${12 + (i + 1) % 3} 1 \$${6 + i} \$-1 '
        'forward @7 unknown #',
  for (var i = 0; i < 3; i++) 'vertex \$-1 -1 \$-1 \$${9 + i} \$${15 + i} #',
  for (final p in ['0 0 0', '30 0 0', '0 40 0']) 'point \$-1 -1 \$-1 $p #',
  'End-of-ACIS-data',
].join('\n');

/// A line moved along another: one surface, with nothing round it.
String _iges() {
  String line(String s, String section, int n) =>
      '${s.padRight(72)}$section${'$n'.padLeft(7)}';
  String entry(List<Object> f) => f.map((v) => '$v'.padLeft(8)).join();
  return [
    line('Test', 'S', 1),
    line(',,1HA,1HA,1HB,1HC,32,38,6,308,15,1HA,1.,2,2HMM;', 'G', 1),
    line(entry([110, 1, 0, 0, 0, 0, 0, 0, '00010000']), 'D', 1),
    line(entry([110, 0, 0, 1, 0]), 'D', 2),
    line(entry([122, 2, 0, 0, 0, 0, 0, 0, '00000000']), 'D', 3),
    line(entry([122, 0, 0, 1, 0]), 'D', 4),
    line('110,0.,0.,0.,30.,0.,0.;', 'P', 1),
    line('122,1,0.,40.,0.;', 'P', 2),
    line('S      1G      1D      4P      2', 'T', 1),
  ].join('\n');
}

void main() {
  const picker = MethodChannel('plugins.flutter.io/file_selector');
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('step'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<void> open(WidgetTester t, List<int> bytes) async {
    final file = File('${folder.path}/frame.stp')..writeAsBytesSync(bytes);
    setWindow(t, const Size(1400, 900));
    final recents = RecentFiles.memory()..add(file.path);
    await t.pumpWidget(DartCadApp(recents: recents));
    await settle(t);
    await t.tap(find.text('frame.stp'));
    await t.pump();
  }

  testWidgets('a STEP file opens in 3D with its parts listed', (t) async {
    await open(t, _file());
    await waitFor(t, find.byType(CadSceneView));
    await settle(t);
    final c = controllerOf(t);
    expect(c.drawing.units, CadUnits.millimeters);
    final [bracket, ball] = c.entities.cast<CadInsert>();
    expect((bracket.block, ball.block), ('Bracket', 'Ball'));
    Finder row(String text) => find.descendant(
      of: find.byType(HistoryTree),
      matching: find.text(text),
    );
    expect(row('Bracket'), findsOneWidget);
    expect(row('Ball'), findsOneWidget);

    // The bracket is sheet metal to change, and stays that when saved.
    final found = recognizePart(c.drawing, [bracket])!;
    expect(partIn(c.drawing, [bracket]), isNull);
    expect(found.part.sheetMetal!.flanges.single.length, closeTo(25, 1e-3));
    final again = readDxf(encodeDxf(c.drawing));
    final kept = recognizePart(again, again.modelSpace.take(1))!;
    expect(kept.part.sheetMetal!.thickness, closeTo(2, 1e-6));
    expect(
      putPart(
        c,
        found.part.copyWith(name: 'Own'),
        label: 'x',
        recognized: found,
      ),
      isTrue,
    );
    expect(partIn(c.drawing, [bracket])!.kind, PartSource.sheetMetalKind);
    // A ball isn't.
    expect(
      () => recognizePart(c.drawing, [ball]),
      throwsA(isA<SheetMetalException>()),
    );
  });

  for (final (kind, text, name, command) in [
    ('a SAT', _sat(), 'sheet.sat', 'ACISIN'),
    ('an IGES', _iges(), 'sheet.igs', 'IGESIMPORT'),
  ]) {
    testWidgets('$kind file is added and opens too', (t) async {
      final file = File('${folder.path}/$name')..writeAsStringSync(text);
      await open(t, file.readAsBytesSync());
      await waitFor(t, find.byType(CadSceneView));
      await settle(t);
      final c = controllerOf(t);
      expect((c.entities.single as CadInsert).block, 'frame');
      final messenger = t.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(picker, (call) async => [file.path]);
      addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
      c.runCommand(command);
      await waitUntil(t, () => c.entities.length == 2);
      expect(c.drawing.blocks.keys, contains('sheet'));
      await drain(t);
    });
  }

  testWidgets('says when there is nothing in one', (t) async {
    await open(t, utf8.encode('ISO-10303-21;\nDATA;\nENDSEC;\n'));
    await waitFor(t, find.textContaining('could not be read (1 error)'));
  });

  testWidgets('parts are added to the open drawing', (t) async {
    final file = File('${folder.path}/frame.step')..writeAsBytesSync(_file());
    final empty = File('${folder.path}/empty.step')
      ..writeAsStringSync('ISO-10303-21;\nDATA;\n');
    final other = File('${folder.path}/other.step')..writeAsStringSync('no');
    var chosen = [file];
    final messenger = t.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        picker,
        (call) async => [for (final f in chosen) f.path],
      );
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
    setWindow(t, const Size(1400, 900));
    final c = await newDrawing(t);
    c.session.change(c.entities, add: [line(-900, 0, -800, 50)], label: 'Line');
    for (var i = 1; i <= 2; i++) {
      c.runCommand('STEPIMPORT');
      await waitUntil(
        t,
        () => c.entities.whereType<CadInsert>().length == i * 2,
      );
      await settle(t);
    }
    expect(find.byType(CadSceneView), findsOneWidget);
    final added = c.entities.whereType<CadInsert>().toList();
    // Clear of the line, so beside it. Only the new ones are selected.
    expect(added.first.position.x, closeTo(-790, 0.1));
    expect(c.selection, {...added.skip(2)});
    c.undo();
    c.undo();
    expect(c.entities, hasLength(1));

    chosen = [empty];
    c.runCommand('STEPIMPORT');
    await waitFor(t, find.textContaining('Nothing to import'));
    chosen = [other];
    c.runCommand('STEPIMPORT');
    await waitFor(t, find.textContaining('other.step'));
    chosen = [];
    c.runCommand('STEPIMPORT');
    await settle(t);
    expect(c.entities, hasLength(1));
    await drain(t);
  });
}
