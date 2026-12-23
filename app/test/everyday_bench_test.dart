// Times what people do all day, in the whole app, on made-up drawings:
//
//   EVERYDAY=1 fvm flutter test test/everyday_bench_test.dart
//   EVERYDAY=40000 ONLY=2d fvm flutter test test/everyday_bench_test.dart
//
// EVERYDAY is how many lines the flat drawing has (1 for the usual 40,000)
// and ONLY runs one of `2d` and `3d`. For each action it prints the time of
// a frame, and how many widgets the frame built; KINDS=1 says which.
// Nothing is described for screen readers, as on a computer without one. The
// GPU's part isn't in it.
//
// Those are debug builds. A release build runs it too, on Linux, without the
// counts and the typing, and stays open when done:
//
//   fvm flutter build linux --release -t test/everyday_bench_test.dart
//   FLUTTER_TEST=true EVERYDAY=1 build/linux/x64/release/bundle/dartcad
import 'dart:io';
import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _size = Size(1600, 1000);
final _env = Platform.environment;

/// A site plan of [n] short lines, with circles, polylines, text and blocks,
/// on 60 layers, and two sheets that show it.
CadDrawing _plan(int n) {
  final r = math.Random(1);
  CadEntityProps on(int i) => CadEntityProps(layer: 'L${i % 60}');
  final w = math.sqrt(n).ceil();
  return CadDrawing(
    format: CadFormat.dxf,
    units: CadUnits.millimeters,
    layers: {
      '0': const CadLayer('0'),
      for (var i = 0; i < 60; i++)
        'L$i': CadLayer('L$i', color: CadIndexColor(1 + i % 250)),
    },
    blocks: {
      'SYMBOL': CadBlock(
        'SYMBOL',
        entities: [
          for (var i = 0; i < 8; i++) line(0, i * 1.0, 6, i * 1.0),
          const CadCircle(CadEntityProps(), center: CadVec3(3, 3), radius: 3),
        ],
      ),
      for (var i = 1; i < 3; i++)
        '*PAPER_SPACE$i': CadBlock(
          '*Paper_Space$i',
          entities: [
            CadViewport(
              const CadEntityProps(),
              center: const CadVec3(200, 140),
              width: 380,
              height: 260,
              viewCenter: CadVec3(w * 5.0, w * 5.0),
              viewHeight: w * 10.0,
            ),
          ],
        ),
    },
    layouts: [
      for (var i = 1; i < 3; i++)
        CadLayout('Sheet $i', block: '*Paper_Space$i', tabOrder: i),
    ],

    modelSpace: [
      for (var i = 0; i < n; i++)
        CadLine(
          on(i ~/ 50),
          start: CadVec3((i % w) * 10.0, (i ~/ w) * 10.0),
          end: CadVec3((i % w) * 10.0 + 8, (i ~/ w) * 10.0 + 5),
        ),
      for (var i = 0; i < n ~/ 10; i++) ...[
        CadCircle(
          on(i),
          center: CadVec3(r.nextDouble() * w * 10, r.nextDouble() * w * 10),
          radius: 2 + r.nextDouble() * 5,
        ),
        CadText(
          on(i),
          text: 'Cable ${i % 700}',
          position: CadVec3(r.nextDouble() * w * 10, r.nextDouble() * w * 10),
          height: 2.5,
        ),
        CadInsert(
          on(i),
          block: 'SYMBOL',
          position: CadVec3(r.nextDouble() * w * 10, r.nextDouble() * w * 10),
        ),
      ],
    ],
  );
}

CadBlock _part(String name, double wide) {
  final part = SheetHistory.of(
    SheetMetalPart(
      outline: rectangleLoop(0, 0, wide, 60),
      thickness: 2,
      radius: 2,
      holes: [
        for (var x = 10.0; x < wide - 5; x += 12) circleLoop(x, 20, 4),
        for (var x = 10.0; x < wide - 5; x += 12) circleLoop(x, 40, 4),
      ],
      flanges: const [
        SheetFlange(edge: 0, length: 25),
        SheetFlange(edge: 1, length: 25),
        SheetFlange(edge: 2, length: 25),
      ],
    ),
  );
  return PartSource.sheetHistory(part).block(name)!;
}

final _times = <String>[];

void main() {
  final want = int.tryParse(_env['EVERYDAY'] ?? '');
  final n = want == 1 ? 40000 : want ?? 0;
  bool skip(String which) => want == null || (_env['ONLY'] ?? which) != which;

  late Directory dir;
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  setUp(() {
    dir = Directory.systemTemp.createTempSync('dartcad_bench');
    messenger.setMockMethodCallHandler(paths, (_) async => dir.path);
    _times.clear();
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(paths, null);
    dir.deleteSync(recursive: true);
    // ignore: avoid_print
    print(_times.join('\n'));
  });

  /// Does [act] and draws a frame, [runs] times, after once unmeasured.
  Future<void> time(
    WidgetTester t,
    String name,
    Future<void> Function(int i) act, {
    int runs = 9,
    bool warm = true,
  }) async {
    final ms = <double>[];
    var built = 0;
    final kinds = <String, int>{};
    debugOnRebuildDirtyWidget = (e, _) {
      built++;
      if (_env['KINDS'] != null) {
        final k = '${e.widget.runtimeType}';
        kinds[k] = (kinds[k] ?? 0) + 1;
      }
    };
    for (var i = warm ? -1 : 0; i < runs; i++) {
      if (i == 0) built = 0;
      final watch = Stopwatch()..start();
      await act(i);
      await t.pump();
      if (i >= 0) ms.add(watch.elapsedMicroseconds / 1000);
    }
    debugOnRebuildDirtyWidget = null;
    ms.sort();
    _times.add(
      '${name.padRight(44)}${ms[ms.length ~/ 2].toStringAsFixed(1).padLeft(8)}'
      ' ms${ms.last.toStringAsFixed(1).padLeft(8)} worst'
      '${(built ~/ runs).toString().padLeft(7)} built',
    );
    if (kinds.isNotEmpty) {
      final top = kinds.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      _times.add(
        '    ${[for (final k in top.take(12)) '${k.key} ${k.value ~/ runs}'].join(', ')}',
      );
    }
  }

  Future<CadViewController> open(WidgetTester t, CadDrawing d) async {
    final f = File('${dir.path}/plan.dxf')..writeAsBytesSync(encodeDxf(d));
    setWindow(t, _size);
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), startupFile: f.path),
    );
    await waitFor(t, find.byType(CadView));
    await settle(t);
    return controllerOf(t);
  }

  /// What is the same for a flat drawing and one in 3D.
  Future<void> everywhere(WidgetTester t, CadViewController c) async {
    final view = t.getRect(find.byType(CadView));
    final mid = view.center;
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: mid);
    await time(
      t,
      'move the mouse',
      (i) => mouse.moveTo(mid + Offset(i * 9, i * 5)),
    );
    await time(t, 'pan', (i) async => c.panBy(const Offset(3, 2)));
    await time(
      t,
      'zoom with the wheel',
      (i) => t.sendEventToBinding(
        PointerScrollEvent(
          position: mid,
          scrollDelta: Offset(0, i.isEven ? 20 : -20),
        ),
      ),
    );
    await mouse.removePointer();
    final es = c.entities;
    await time(t, 'select an object', (i) async => c.select([es[(i + 2) * 3]]));
    await time(
      t,
      'select none',
      (i) async => c.select(i.isEven ? const [] : [es[9]]),
    );
    c.select([es[5]]);
    await settle(t);
    await time(t, 'pan with an object selected', (i) async {
      c.panBy(const Offset(3, 2));
    });
    await time(t, 'move an object', (i) async {
      c.transformSelection(CadTransforms.move(1, 0));
    });
    await time(t, 'undo', (i) async => c.undo());
    c.select(const []);
    await settle(t);
    // A release build doesn't know the keys by their letters.
    if (!kReleaseMode) {
      await time(t, 'type a letter in the command line', (i) async {
        await t.sendKeyEvent(
          const [
            LogicalKeyboardKey.keyL,
            LogicalKeyboardKey.keyI,
            LogicalKeyboardKey.keyN,
          ][i.abs() % 3],
          character: 'LIN'[i.abs() % 3],
        );
      });
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(t);
    }
    c.runCommand('LINE');
    c.commandInput('0,0');
    await settle(t);
    final drawing = await t.createGesture(kind: PointerDeviceKind.mouse);
    await drawing.addPointer(location: mid);
    await time(
      t,
      'move the mouse while drawing a line',
      (i) => drawing.moveTo(mid + Offset(i * 9, i * 5)),
    );
    await drawing.removePointer();
    c.cancel();
    await settle(t);
    for (final label in ['Annotate', 'Insert', 'View']) {
      if (find.text(label).evaluate().isEmpty) continue;
      await time(t, 'ribbon tab $label', warm: false, runs: 1, (_) async {
        await t.tap(find.text(label).first);
      });
      await settle(t);
    }
  }

  testWidgets(
    'a large flat drawing',
    skip: skip('2d'),
    semanticsEnabled: false,
    (t) async {
      final c = await open(t, _plan(n));
      _times.add('-- ${c.entities.length} objects, flat');
      await everywhere(t, c);

      final view = t.getRect(find.byType(CadView));
      // A crossing over a tenth of the drawing.
      await time(t, 'drag a selection box', runs: 9, (i) async {
        final g = await t.startGesture(
          view.center,
          kind: PointerDeviceKind.mouse,
        );
        await g.moveBy(const Offset(-60, -40));
        await g.moveBy(const Offset(-60, -40));
        await g.up();
      });
      _times.add('   (${c.selection.length} selected)');
      await time(t, 'pan with those selected', (i) async {
        c.panBy(const Offset(3, 2));
      });
      await time(t, 'move those', (i) async {
        c.transformSelection(CadTransforms.move(1, 0));
      });
      await time(t, 'undo that', (i) async => c.undo());
      await time(t, 'select all', runs: 3, (i) async => c.selectAll());
      c.select(const []);
      await settle(t);

      // A grip of a line that is alone enough to be hit.
      c.lookAt(const Offset(1004, 1002), 20);
      await settle(t);
      final e = c.entities.whereType<CadLine>().firstWhere(
        (l) => l.start.x == 1000 && l.start.y == 1000,
      );
      c.select([e]);
      await settle(t);
      final g = await t.startGesture(
        onCanvas(t, c, Offset(e.end.x, e.end.y)),
        kind: PointerDeviceKind.mouse,
      );
      await time(t, 'drag a grip', (i) => g.moveBy(const Offset(4, 3)));
      await time(t, 'let the grip go', runs: 1, warm: false, (_) => g.up());
      await settle(t);
      await time(t, 'turn a layer off or on', (i) async {
        c.setLayerVisible('L3', i.isEven);
      });
      await time(t, 'switch to a sheet and back', (i) async {
        c.space = i.isEven ? const CadModelSpace() : c.spaces[1];
      });
      c.space = const CadModelSpace();
      await settle(t);
      await time(t, 'open the file menu', runs: 1, warm: false, (_) async {
        await t.tap(find.byTooltip('File'));
      });
      await t.tapAt(view.center);
      await settle(t);
      await time(t, 'drawing info', runs: 1, warm: false, (_) async {
        await t.tap(find.byTooltip('Drawing info'));
      });
      await t.tap(find.text('Close'));
      await settle(t);
      await time(t, 'encode as DXF (save)', runs: 2, (_) async {
        encodeDxf(c.drawing);
      });
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'a large drawing in 3D',
    skip: skip('3d'),
    semanticsEnabled: false,
    (t) async {
      final c = await newDrawing(t, size: _size);
      c.session.change(
        c.entities,
        blocks: [for (var i = 0; i < 20; i++) _part('P$i', 100 + i * 12)],
        add: [
          for (var i = 0; i < 40; i++)
            CadInsert(
              const CadEntityProps(),
              block: 'P${i % 20}',
              position: CadVec3((i % 8) * 480, (i ~/ 8) * 120, (i % 5) * 50),
            ),
        ],
        label: 'x',
      );
      await settle(t);
      c.zoomExtents();
      await settle(t);
      _times.add('-- ${c.entities.length} parts, from above');
      await everywhere(t, c);
      c.runCommand('3DORBIT');
      await drain(t);
      final sc = t
          .widget<CadSceneView>(find.byType(CadSceneView))
          .controller
          .scene;
      _times.add(
        '-- the same, turned ${sc.items.length} items ${sc.faceCount} faces ${sc.lineCount} lines',
      );
      await everywhere(t, c);
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
