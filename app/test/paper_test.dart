import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:cad_trace/cad_trace.dart' show Photo;
import 'package:dartcad/src/paper_page.dart';
import 'package:dartcad/src/paper_trace.dart';
import 'package:dartcad/src/photo_page.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Ink;

import '../../packages/cad_trace/test/support/ink.dart';
import 'support.dart';

const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');

/// What is on the paper: 4 pixels to a millimetre of A4 on its side.
Photo _drawing() {
  final ink = Ink(1188, 840)
    ..line(200, 200, 680, 200)
    ..line(680, 200, 680, 520)
    ..line(680, 520, 200, 520)
    ..line(200, 520, 200, 200)
    ..arc(440, 360, 80)
    ..arc(900, 300, 100, to: math.pi / 2)
    // A letter.
    ..line(900, 600, 905, 615, pen: 2);
  for (var x = 240.0; x < 640; x += 40) {
    ink.line(x, 240, x + 25, 240, pen: 3);
  }
  return ink.take(grain: 0.01);
}

/// [p] as a PNG file, on a dark table when there is room [about] it.
Future<Uint8List> _png(Photo p, {int about = 0}) async {
  final w = p.width + about * 2, h = p.height + about * 2;
  final rgba = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final u = x - about, v = y - about;
      final on = u >= 0 && v >= 0 && u < p.width && v < p.height;
      final light = on ? p.light[v * p.width + u] / 65535 : 0.05;
      final i = (y * w + x) * 4;
      rgba.fillRange(
        i,
        i + 3,
        (255 * (1.055 * math.pow(light, 1 / 2.4) - 0.055)).round().clamp(
          0,
          255,
        ),
      );
      rgba[i + 3] = 255;
    }
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
  final codec = await ui.ImageDescriptor.raw(
    buffer,
    width: w,
    height: h,
    pixelFormat: ui.PixelFormat.rgba8888,
  ).instantiateCodec();
  final image = (await codec.getNextFrame()).image;
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return png!.buffer.asUint8List();
}

void main() {
  late Uint8List scan, photo;
  late File file;

  setUpAll(() async {
    final drawing = _drawing();
    scan = await _png(drawing);
    photo = await _png(drawing, about: 100);
    file = File('${Directory.systemTemp.createTempSync().path}/sheet.png')
      ..writeAsBytesSync(photo);
  });
  tearDownAll(() => file.parent.deleteSync(recursive: true));

  void pick(String path) => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(_fileSelector, (_) async => [path]);

  Finder button(String label) => find.ancestor(
    of: find.text(label),
    matching: find.bySubtype<ButtonStyleButton>(),
  );

  Future<void> press(WidgetTester t, String label) async {
    await t.ensureVisible(button(label));
    await settle(t);
    await t.tap(button(label));
    await settle(t);
    await settle(t);
  }

  testWidgets('a photo of a drawing becomes lines in the drawing', (t) async {
    pick(file.path);
    final c = await newDrawing(t);
    c.runCommand('PAPERTRACE');
    await settle(t);
    expect(find.textContaining('four corners'), findsOne);
    await t.tap(find.text('Open…'));
    await waitFor(t, find.textContaining(' × '));
    await settle(t);
    await press(t, 'Add to drawing');
    expect(find.byType(PaperPage), findsNothing);

    final all = c.drawing.modelSpace;
    final lines = all.whereType<CadLine>().toList();
    expect(lines, hasLength(5));
    final dashed = lines.singleWhere((l) => l.props.linetype.name == 'DASHED');
    expect((dashed.end - dashed.start).length, closeTo(96, 1));
    expect(c.drawing.linetypes, contains('DASHED'));
    expect(
      lines.map((l) => (l.end - l.start).length.round()),
      containsAll([120, 80]),
    );
    expect(all.whereType<CadCircle>().single.radius, closeTo(20, 0.1));
    final arc = all.whereType<CadArc>().single;
    expect(arc.radius, closeTo(25, 0.1));
    expect(
      (arc.endAngle - arc.startAngle) % (2 * math.pi),
      closeTo(math.pi / 2, 0.03),
    );
    expect(c.selection, hasLength(all.length));
    c.undo();
    expect(c.drawing.modelSpace, isEmpty);
  });

  testWidgets('a line of known length sets the scale', (t) async {
    setWindow(t, const Size(1200, 800));
    final m = PaperTraceModel();
    addTearDown(m.dispose);
    await t.pumpWidget(MaterialApp(home: PaperPage(m, pick: () async => scan)));
    await t.tap(find.text('Open…'));
    await waitFor(t, find.textContaining(' × '));
    expect(m.paper, TracedPaper.a4);

    final sheet = t.getRect(find.byType(RawImage));
    Offset at(double x, double y) =>
        sheet.topLeft +
        Offset(x / 1188, 1 - y / 840).scale(sheet.width, sheet.height);
    Future<void> enter(String text, String label) async {
      expect(find.text(label), findsOne);
      await t.enterText(find.byType(EditableText).last, text);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
    }

    await t.tapAt(at(300, 200));
    await settle(t);
    expect(m.selectedSize, closeTo(120, 0.3));
    await enter('1200', 'Length');
    expect(m.bounds(1).width, closeTo(2000, 6));
    await t.tapAt(at(440, 440));
    await settle(t);
    expect(find.text('Diameter'), findsOne);
    expect(m.selectedSize, closeTo(400, 2));
    await t.tapAt(at(970, 371));
    await settle(t);
    expect(find.text('Radius'), findsOne);
    // Nothing there.
    await t.tapAt(at(100, 700));
    await settle(t);
    expect(m.selected, isNull);

    // Letters come along only when asked for.
    const p = CadEntityProps();
    final without = m.entities(1, p, p).length;
    await t.tap(find.text('Keep letters'));
    await settle(t);
    expect(m.entities(1, p, p).length, greaterThan(without));

    // Of no known size until a line says so.
    await t.runAsync(() => m.setPaper(TracedPaper.other));
    await settle(t);
    expect(m.scale, isNull);
    expect(
      t.widget<ButtonStyleButton>(button('Add to drawing')).enabled,
      false,
    );
    expect(m.entities(1, p, p), isEmpty);
    await t.tapAt(at(300, 200));
    await settle(t);
    await enter('60', 'Length');
    expect(t.widget<ButtonStyleButton>(button('Add to drawing')).enabled, true);
    expect(m.selectedSize, closeTo(60, 1e-6));
  });

  testWidgets('the corners can be put right by hand', (t) async {
    setWindow(t, const Size(1200, 800));
    final m = PaperTraceModel();
    addTearDown(m.dispose);
    await t.pumpWidget(
      MaterialApp(home: PaperPage(m, pick: () async => photo)),
    );
    await t.tap(find.text('Open…'));
    await waitFor(t, find.textContaining(' × '));
    final found = m.corners;
    expect(found.first.x, closeTo(100 / 1388, 0.002));
    await press(t, 'Move corners');
    final box = t.getRect(find.byType(RawImage));
    final start =
        box.topLeft + Offset(found[0].x * box.width, found[0].y * box.height);
    final drag = await t.startGesture(start);
    await drag.moveBy(const Offset(30, 30));
    await drag.moveBy(const Offset(-26, -27));
    await drag.up();
    await settle(t);
    expect(m.corners.first, isNot(found.first));
    await t.tap(button('Use these corners'));
    await waitUntil(t, () => !m.busy);
    await settle(t);
    // Back on the paper's edge.
    expect(m.corners.first.x, closeTo(found.first.x, 0.001));
    expect(m.corners.first.y, closeTo(found.first.y, 0.001));
    expect(m.bounds(1).width, closeTo(200, 0.6));
  });

  testWidgets('settings trace again, and bad files say so', (t) async {
    await t.runAsync(() async {
      final m = PaperTraceModel();
      await m.open(scan);
      final before = m.trace!.strokes.length;
      await m.setWobble(0.5);
      expect(m.trace!.strokes.length, before);
      await m.setThreshold(0.05);
      expect(m.threshold, 0.05);
      expect(m.trace!.strokes, isEmpty);
      await m.open(Uint8List.fromList([1, 2, 3]));
      expect(m.problem, isNotNull);
      // A piece of a sheet isn't of any paper's shape.
      await m.open(await _png(Ink(600, 580).take()));
      expect(m.paper, TracedPaper.other);
      m.dispose();
    });
    setWindow(t, const Size(500, 900));
    final m = PaperTraceModel();
    addTearDown(m.dispose);
    await t.pumpWidget(
      MaterialApp(home: PaperPage(m, pick: () async => Uint8List(3))),
    );
    expect(find.byType(PhotoScaffold), findsOne);
    await t.tap(find.text('Open…'));
    await waitFor(t, find.textContaining('can\'t be opened here'));
  });

  // SHOTS=folder [PHOTO=file] writes pictures of the page.
  testWidgets(
    'pictures',
    (t) async {
      final env = Platform.environment;
      final fonts = '${env['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
      await t.runAsync(() async {
        for (final (family, name) in [
          ('Roboto', 'Roboto-Regular.ttf'),
          ('Ubuntu', 'Roboto-Regular.ttf'),
          ('MaterialIcons', 'MaterialIcons-Regular.otf'),
        ]) {
          final bytes = File('$fonts/$name').readAsBytesSync();
          await (FontLoader(
            family,
          )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
        }
      });
      Future<void> shoot(String name) => t.runAsync(() async {
        final view = t.binding.renderViews.single;
        final layer = view.debugLayer! as OffsetLayer;
        final image = await layer.toImage(view.paintBounds, pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${env['SHOTS']}/$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
      pick(env['PHOTO'] ?? file.path);
      final c = await newDrawing(t, size: const Size(1200, 800));
      c.runCommand('PTD');
      await settle(t);
      await settle(t);
      await t.tap(find.text('Open…'));
      await waitUntil(
        t,
        () => find.textContaining(' × ').evaluate().isNotEmpty,
      );
      await settle(t);
      await shoot('paper-traced');
      await press(t, 'Move corners');
      await shoot('paper-corners');
      await t.tap(button('Use these corners'));
      await waitUntil(
        t,
        () => t.widget<ButtonStyleButton>(button('Add to drawing')).enabled,
      );
      await press(t, 'Add to drawing');
      await shoot('paper-placed');
    },
    skip: Platform.environment['SHOTS'] == null,
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
}
