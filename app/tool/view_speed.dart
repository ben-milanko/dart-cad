// Turns, pans and zooms a made-up drawing in 3D and prints how fast that goes:
//
//   flutter run --release -d macos -t tool/view_speed.dart
//
// Without the graphics card: the same with FLTEnableFlutterGPU false in
// Info.plist. It writes what it ended with to a picture and quits.
//
// ignore_for_file: avoid_print, implementation_imports
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/gpu/scene_gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// A rail [long] with round [pegs] on it.
CadBlock part(String name, double long, int pegs) {
  final points = <CadVec3>[], surfaces = <CadSurface>[], edges = <CadEntity>[];
  const p = CadEntityProps(color: CadColor.byBlock);
  void quad(CadVec3 a, CadVec3 b, CadVec3 c, CadVec3 d) {
    surfaces.add(
      CadSurface(
        p,
        points: [a, b, c, d],
        faces: const [
          [0, 1, 2, 3],
        ],
      ),
    );
    for (final (s, e) in [(a, b), (b, c), (c, d), (d, a)]) {
      edges.add(CadLine(p, start: s, end: e));
    }
  }

  CadVec3 v(double x, double y, double z) => CadVec3(x, y, z);
  const w = 40.0, h = 3.0;
  quad(v(0, 0, 0), v(long, 0, 0), v(long, w, 0), v(0, w, 0));
  quad(v(0, 0, h), v(long, 0, h), v(long, w, h), v(0, w, h));
  quad(v(0, 0, 0), v(long, 0, 0), v(long, 0, h), v(0, 0, h));
  quad(v(0, w, 0), v(long, w, 0), v(long, w, h), v(0, w, h));
  for (var i = 0; i < pegs; i++) {
    final x = (i + 0.5) * long / pegs;
    const n = 24;
    points.clear();
    for (var k = 0; k < n; k++) {
      final a = k * 2 * math.pi / n;
      points
        ..add(v(x + 8 * math.cos(a), 20 + 8 * math.sin(a), h))
        ..add(v(x + 8 * math.cos(a), 20 + 8 * math.sin(a), h + 6));
    }
    surfaces.add(
      CadSurface(
        p,
        points: [...points],
        faces: [
          for (var k = 0; k < n; k++)
            [k * 2, (k * 2 + 2) % (2 * n), (k * 2 + 3) % (2 * n), k * 2 + 1],
        ],
      ),
    );
    for (final z in [0, 1]) {
      edges.add(
        CadPolyline(
          p,
          is3d: true,
          closed: true,
          vertices: [
            for (var k = 0; k < n; k++)
              CadPolylineVertex(
                points[k * 2 + z].x,
                points[k * 2 + z].y,
                z: points[k * 2 + z].z,
              ),
          ],
        ),
      );
    }
  }
  return CadBlock(name, entities: edges, readSurfaces: () => surfaces);
}

CadDrawing drawing() => CadDrawing(
  blocks: {'R': part('R', 1800, 36)},
  modelSpace: [
    for (var i = 0; i < 24; i++)
      CadInsert(
        CadEntityProps(color: CadIndexColor(1 + i % 7)),
        block: 'R',
        position: CadVec3((i % 6) * 60.0, (i ~/ 6) * 300.0, (i % 3) * 40.0),
        rotation: i.isEven ? math.pi / 2 : 0,
      ),
  ],
);

final key = GlobalKey();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final d = drawing();
  final s = CadSceneController(CadViewController(d));
  final c = s.drawing;
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: key,
        child: Stack(
          children: [
            CadSceneView(controller: s, autofocus: false),
            CadView(controller: c, turnable: true),
          ],
        ),
      ),
    ),
  );
  await Future<void>.delayed(const Duration(seconds: 3));
  c.lens = s;
  void start() {
    s.fit(CadSceneController.southWest);
    c.zoomBy(1.6);
  }

  start();
  await Future<void>.delayed(const Duration(seconds: 1));
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  print(
    'SPEED size ${view.physicalSize} refresh ${view.display.refreshRate} faces ${s.scene.faceCount} mode ${const bool.fromEnvironment('dart.vm.product') ? 'release' : 'debug'}',
  );
  var middle =
      Offset(view.physicalSize.width, view.physicalSize.height) /
      view.devicePixelRatio /
      2;
  // Where a part is.
  final from = middle;
  for (var i = 0; i < 400 && s.pick(middle) == null; i++) {
    middle = from + Offset.fromDirection(i * 0.5, i.toDouble());
  }
  print(
    'SPEED card: ${await openSceneGpu() != null}, on a part: '
    '${s.pick(middle) != null}',
  );
  Future<void> run(String what, void Function(int i) step) async {
    start();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final times = <ui.FrameTiming>[];
    void on(List<ui.FrameTiming> t) => times.addAll(t);
    SchedulerBinding.instance.addTimingsCallback(on);
    final event = Stopwatch(), all = Stopwatch()..start();
    final done = Completer<void>();
    var n = 0;
    late final Ticker ticker;
    ticker = Ticker((_) {
      if (all.elapsedMilliseconds > 3000) {
        ticker.stop();
        done.complete();
        return;
      }
      event.start();
      step(n++);
      event.stop();
    });
    ticker.start();
    await done.future;
    final fps = n * 1000 / all.elapsedMilliseconds;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    SchedulerBinding.instance.removeTimingsCallback(on);
    String mid(Duration Function(ui.FrameTiming) of) {
      final l = [for (final t in times) of(t).inMicroseconds / 1000]..sort();
      return l.isEmpty
          ? '-'
          : '${l[l.length ~/ 2].toStringAsFixed(1)}/${l[l.length * 95 ~/ 100].toStringAsFixed(1)}';
    }

    print(
      'SPEED $what: ${fps.toStringAsFixed(0)} fps, step ${(event.elapsedMicroseconds / 1000 / n).toStringAsFixed(1)} ms, build ${mid((t) => t.buildDuration)}, raster ${mid((t) => t.rasterDuration)} (middle/95th ms)',
    );
  }

  double way(int i) => (i ~/ 40).isEven ? 4 : -4;
  await run('turn', (i) => s.turn(way(i), 0));
  await run('pan', (i) => c.panBy(Offset(way(i), way(i) / 2), at: middle));
  await run('pan with hover', (i) {
    c.panBy(Offset(way(i), way(i) / 2), at: middle);
    c.hover(middle);
  });
  await run('zoom', (i) => c.zoomAt(middle, way(i) > 0 ? 1.01 : 1 / 1.01));
  await run('hover', (i) => c.hover(middle + Offset(i % 80 - 40.0, 0)));
  for (final style in [CadViewStyle.xRay, CadViewStyle.wireframe]) {
    s.style = style;
    await run('pan with hover, ${style.name}', (i) {
      c.panBy(Offset(way(i), way(i) / 2), at: middle);
      c.hover(middle);
    });
  }
  s.style = CadViewStyle.shadedWithEdges;
  start();
  c.hover(middle);
  await Future<void>.delayed(const Duration(seconds: 1));
  final image =
      await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
          .toImage(pixelRatio: 1);
  final f = File('${Directory.systemTemp.path}/view_speed.png')
    ..writeAsBytesSync(
      (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List(),
    );
  print('SPEED picture ${f.path}');
  exit(0);
}
