import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Slanted plates all over, some with a text behind them or before them.
CadDrawing drawing() => CadDrawing(
  modelSpace: [
    for (var x = -5; x < 6; x++)
      for (var y = -5; y < 6; y++) ...[
        CadFace(
          CadEntityProps(color: CadIndexColor(1 + (x * 3 + y) % 6)),
          corners: [
            CadVec3(x * 50.0, y * 50.0, 10),
            CadVec3(x * 50.0 + 31, y * 50.0 + 4, 10),
            CadVec3(x * 50.0 + 28, y * 50.0 + 33, 24),
            CadVec3(x * 50.0 - 3, y * 50.0 + 29, 24),
          ],
        ),
        CadText(
          const CadEntityProps(),
          text: 'ON$x$y',
          position: CadVec3(x * 50.0 + 5, y * 50.0 + 10, x.isEven ? 0 : 40),
          height: 8,
        ),
      ],
  ],
);

void main() {
  late CadSceneController c;
  final key = GlobalKey();

  Future<void> pump(WidgetTester t, {bool rest = false, Size? size}) async {
    await t.runAsync(() async {
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: Center(
              child: RepaintBoundary(
                key: key,
                child: SizedBox.fromSize(
                  size: size ?? const Size(300, 200),
                  child: CadSceneView(controller: c),
                ),
              ),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await t.pump(rest ? const Duration(milliseconds: 200) : Duration.zero);
  }

  Future<void> settle(WidgetTester t, {Size? size}) async {
    for (var i = 0; i < 4; i++) {
      await pump(t, rest: true, size: size);
    }
  }

  Future<Uint8List> pixels(WidgetTester t) async => (await t.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List();
  }))!;

  /// Pixels that differ visibly.
  int apart(Uint8List a, Uint8List b) {
    expect(a.length, b.length);
    var n = 0;
    for (var i = 0; i < a.length; i += 4) {
      for (var k = 0; k < 3; k++) {
        if ((a[i + k] - b[i + k]).abs() > 24) {
          n++;
          break;
        }
      }
    }
    return n;
  }

  setUp(() {
    c = CadSceneController(CadViewController(drawing()));
  });

  /// The same view, drawn from nothing.
  Future<Uint8List> fresh(WidgetTester t, {Size? size}) async {
    final camera = c.camera, before = c;
    c = CadSceneController(CadViewController(drawing()))
      ..style = before.style
      ..perspective = before.perspective;
    await t.pumpWidget(const SizedBox());
    await settle(t, size: size);
    c.camera = camera;
    await settle(t, size: size);
    return pixels(t);
  }

  Future<void> start(WidgetTester t) async {
    await settle(t);
    c.camera = const OrbitCamera(yaw: 0.6, pitch: 0.7, scale: 1.6);
    await settle(t);
  }

  for (final (name, steps) in [
    ('right', [for (var i = 0; i < 12; i++) const Offset(17, 0)]),
    ('up and left', [for (var i = 0; i < 12; i++) const Offset(-13, -9)]),
    (
      'to and fro',
      [
        for (final d in [1.0, -1.0, 1.0])
          for (var i = 0; i < 18; i++) Offset(17 * d, 2),
      ],
    ),
    ('in one leap', [const Offset(900, 20), const Offset(-880, 0)]),
  ]) {
    testWidgets('moving across $name shows what drawing it anew does', (
      t,
    ) async {
      await start(t);
      for (final by in steps) {
        c.camera = c.camera.pan(by.dx, by.dy);
        await pump(t);
      }
      await settle(t);
      final hits = [
        for (var x = 5.0; x < 300; x += 29) c.pick(Offset(x, 100))?.point,
      ];
      final moved = await pixels(t);
      final anew = await fresh(t);
      // Edges can fall a pixel to the other side.
      expect(apart(moved, anew), lessThan(200));
      var some = 0;
      for (var i = 0; i < hits.length; i++) {
        final was = hits[i], now = c.pick(Offset(5.0 + i * 29, 100))?.point;
        expect(was == null, now == null);
        if (was == null) continue;
        some++;
        expect((was - now!).length, lessThan(0.5));
      }
      expect(some, greaterThan(2));
    });
  }

  testWidgets('in perspective everything is drawn again', (t) async {
    c.perspective = true;
    await start(t);
    c.camera = c.camera.pan(60, 20);
    await settle(t);
    final moved = await pixels(t);
    expect(apart(moved, await fresh(t)), 0);
  });

  testWidgets('a change after moving across is drawn', (t) async {
    await start(t);
    c.camera = c.camera.pan(60, 20);
    await settle(t);
    c.style = CadViewStyle.wireframe;
    await settle(t);
    final moved = await pixels(t);
    expect(apart(moved, await fresh(t)), 0);
  });

  testWidgets('another size of window is drawn again', (t) async {
    await start(t);
    const wide = Size(420, 160);
    await settle(t, size: wide);
    final moved = await pixels(t);
    expect(apart(moved, await fresh(t, size: wide)), 0);
  });
}
