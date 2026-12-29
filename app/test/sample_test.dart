import 'dart:io';
import 'dart:typed_data';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/history_tree.dart';
import 'package:dartcad/src/opened_files.dart';
import 'package:dartcad/src/preferences.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/start_view.dart';
import 'package:dartcad/src/viewer_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  Future<void> start(
    WidgetTester t,
    Preferences preferences, {
    bool firstRun = true,
    String? file,
  }) async {
    setWindow(t, const Size(1400, 900));
    await t.pumpWidget(
      DartCadApp(
        key: UniqueKey(),
        recents: RecentFiles.memory(),
        preferences: preferences,
        startupFile: file,
        firstRun: firstRun,
      ),
    );
    await t.pump();
  }

  /// A drawing on disk, called `plan.dxf`.
  String plan() {
    final dir = Directory.systemTemp.createTempSync('sample');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/plan.dxf')
      ..writeAsBytesSync(
        encodeDxf(CadDrawing(modelSpace: [line(0, 0, 10, 10)])),
      );
    return file.path;
  }

  testWidgets('the sample opens in space on the first run, once', (t) async {
    final preferences = Preferences.memory();
    await start(t, preferences);
    await waitFor(t, find.byType(CadSceneView));
    await settle(t);
    expect(tab('DartCAD'), findsOneWidget);
    expect(find.byType(HistoryTree), findsOneWidget);
    expect(isUnsaved(t, 'DartCAD'), isFalse);

    await start(t, preferences);
    expect(tab('DartCAD'), findsNothing);
    expect(find.byType(StartView), findsOneWidget);
  });

  testWidgets('it opens again from the start screen', (t) async {
    await start(t, Preferences.memory(), firstRun: false);
    expect(tab('DartCAD'), findsNothing);
    await t.tap(find.text('Sample model'));
    await waitFor(t, find.byType(CadSceneView));
    expect(tab('DartCAD'), findsOneWidget);
    await settle(t);
  });

  testWidgets('a file that the app is started with goes first', (t) async {
    await start(t, Preferences.memory(), file: plan());
    await waitFor(t, find.byType(CadView));
    expect(tab('plan.dxf'), findsOneWidget);
    expect(tab('DartCAD'), findsNothing);
  });

  testWidgets('so does one the system tells of later', (t) async {
    await start(t, Preferences.memory());
    expect(tab('DartCAD'), findsOneWidget);
    (t.state(find.byType(ViewerPage)) as OpensFiles).openPaths([plan()]);
    await waitFor(t, find.byType(CadView));
    expect(tab('plan.dxf'), findsOneWidget);
    expect(tab('DartCAD'), findsNothing);
    // The sample was being read.
    await drain(t);
    expect(tab('DartCAD'), findsNothing);
  });

  test('all of its parts can be changed', () {
    final d = readDxf(
      Uint8List.fromList(
        gzip.decode(File('assets/sample.dxf.gz').readAsBytesSync()),
      ),
    );
    expect(d.diagnostics, isEmpty);
    expect(d.modelView!.style, CadViewStyle.shadedWithEdges);
    expect(d.layouts.map((l) => l.name), contains('Stand'));
    final parts = {
      for (final (b, s) in partsOf(d))
        if (s.sheetHistory != null || s.solids != null) b: s,
    };
    expect(parts, hasLength(10));
    for (final MapEntry(key: block, value: source) in parts.entries) {
      if (source.sheetHistory case final history?) {
        expect(history.build().errors, isEmpty, reason: block.name);
      }
      // What the file shows is what the design makes.
      // The triangulation can differ across platforms. Compare the solid
      // itself, allowing for coordinates rounded in the sample DXF.
      final original = meshOfBlock(block, (name) => d.blocks[name]);
      final rebuilt = meshOfBlock(
        source.block(block.name)!,
        (name) => d.blocks[name],
      );
      expect(original.isClosed && rebuilt.isClosed, isTrue, reason: block.name);
      expect(
        rebuilt.volume,
        closeTo(original.volume, original.volume * 2e-5),
        reason: block.name,
      );
      final (lo, hi) = original.bounds;
      final (a, b) = rebuilt.bounds;
      expect((lo - a).length, lessThan(0.01), reason: block.name);
      expect((hi - b).length, lessThan(0.01), reason: block.name);
    }
  });
}
