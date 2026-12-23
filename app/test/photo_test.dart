import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:cad_trace/cad_trace.dart';
import 'package:dartcad/src/photo_page.dart';
import 'package:dartcad/src/photo_trace.dart';
import 'package:dartcad/src/sheet_metal_page.dart';
import 'package:dartcad/src/sketch_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_document/pdf_document.dart';

import '../../packages/cad_trace/test/support/scene.dart';
import 'support.dart';

const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');

/// [rgba] as a PNG file.
Future<Uint8List> _png(Uint8List rgba, int width, int height) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
  final codec = await ui.ImageDescriptor.raw(
    buffer,
    width: width,
    height: height,
    pixelFormat: ui.PixelFormat.rgba8888,
  ).instantiateCodec();
  final image = (await codec.getNextFrame()).image;
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return png!.buffer.asUint8List();
}

/// What a camera would save of a 2 mm thick bracket on an A4 sheet.
Future<Uint8List> _photo() async {
  final p = Scene(
    plate: Plate(bracket(105, 150, 0.2), 2),
    width: 1600,
    height: 1200,
    turn: math.pi / 2,
    at: (120, 130, 420),
  ).take();
  final rgba = Uint8List(p.light.length * 4);
  for (var i = 0; i < p.light.length; i++) {
    final v = p.light[i] / 65535;
    final s = v <= 0.0031308 ? v * 12.92 : 1.055 * math.pow(v, 1 / 2.4) - 0.055;
    rgba.fillRange(i * 4, i * 4 + 3, (s * 255).round());
    rgba[i * 4 + 3] = 255;
  }
  return _png(rgba, p.width, p.height);
}

void main() {
  late File file;
  late Uint8List blank;

  setUpAll(() async {
    file = File('${Directory.systemTemp.createTempSync().path}/part.png');
    file.writeAsBytesSync(await _photo());
    blank = await _png(
      Uint8List(300 * 200 * 4)..fillRange(0, 240000, 255),
      300,
      200,
    );
  });
  tearDownAll(() => file.parent.deleteSync(recursive: true));

  /// Has the open dialog answer with [path].
  void pick(String path) => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(_fileSelector, (_) async => [path]);

  /// Opens the page from a new drawing and traces the photo.
  Future<void> trace(WidgetTester t) async {
    pick(file.path);
    final c = await newDrawing(t);
    c.runCommand('PHOTOTRACE');
    await settle(t);
    expect(find.textContaining('marker sheet at full size'), findsOne);
    await t.tap(find.text('Open…'));
    await waitFor(t, find.textContaining('Ø'));
    await waitFor(
      t,
      find.widgetWithText(FilledButton, 'Make sheet metal part'),
    );
    await settle(t);
  }

  // The photo is a coarse one, so a hole may be read a tenth off.
  String sizes() =>
      (find.textContaining('×').evaluate().single.widget as Text).data!;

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

  testWidgets('a photo becomes lines in the drawing', (t) async {
    await trace(t);
    expect(sizes(), matches(r'^120 × 80 mm\n1 × Ø11\n1 × Ø6\.[456]$'));
    await press(t, 'Add to drawing');
    final c = controllerOf(t);
    final all = c.drawing.modelSpace.cast<CadPolyline>();
    expect(all, hasLength(5));
    expect(all.every((e) => e.closed), isTrue);
    final b = c.displayList.bounds;
    expect(b.width, closeTo(120, 0.2));
    expect(b.height, closeTo(80, 0.2));
    expect(c.selection, hasLength(5));
    c.undo();
    expect(c.drawing.modelSpace, isEmpty);
  });

  testWidgets('a photo becomes a sketch for a sheet metal part', (t) async {
    await trace(t);
    // Leaves out the larger hole by clicking it.
    final photo = find.byType(RawImage);
    final box = t.getRect(photo);
    final painted = t.widget<RawImage>(photo).image!;
    final room = MarkerSheet.a4.room;
    final by = box.width / (room.right - room.left);
    expect(
      painted.width / painted.height,
      closeTo(box.width / box.height, .01),
    );
    // At 100, 20 on the bracket, which is turned by 0.2 about its middle.
    final x = 105 + 40 * math.cos(0.2) + 20 * math.sin(0.2);
    final y = 150 + 40 * math.sin(0.2) - 20 * math.cos(0.2);
    await t.tapAt(
      box.topLeft + Offset((x - room.left) * by, (room.top - y) * by),
    );
    await settle(t);
    expect(sizes(), matches(r'^120 × 80 mm\n1 × Ø6\.[456]$'));

    await press(t, 'Make sheet metal part');
    final sketch = t.widget<SketchPage>(find.byType(SketchPage)).model.sketch;
    // The one round hole, and the bracket's own sides and slot.
    expect(sketch.curves, hasLength(1 + 7 + 4 + 4));
    await t.tap(find.text('Finish'));
    await settle(t);
    await settle(t);
    final part = t.widget<SheetMetalPage>(find.byType(SheetMetalPage)).model;
    expect(part.part.thickness, 2);
    expect(part.part.cutouts, hasLength(3));
  });

  testWidgets('the ruler, thickness and rounding change the sizes', (t) async {
    late PhotoTraceModel m;
    await t.runAsync(() async {
      m = PhotoTraceModel();
      await m.open(file.readAsBytesSync());
      await m.setRoundTo(0);
      double wide() => m.loops.first.map((v) => v.x).reduce(math.max);
      expect(wide(), closeTo(120, 0.2));
      await m.setThickness(0);
      final thin = wide();
      expect(thin, greaterThan(120.3));
      // Printed 2 percent small both ways.
      await m.setRuler(width: 190 * 0.98);
      await m.setRuler(height: 277 * 0.98);
      expect(wide(), closeTo(thin * 0.98, 0.1));
      // Not believed.
      await m.setRuler(width: 19);
      expect(m.checkWidth, 190 * 0.98);
      await m.setThreshold(0.02);
      expect(m.part, isNull);
      expect(m.loops, isEmpty);
    });
    m.dispose();
  });

  testWidgets('what can\'t be traced says why', (t) async {
    setWindow(t, const Size(1200, 800));
    Uint8List? next = Uint8List.fromList([1, 2, 3]);
    await t.pumpWidget(MaterialApp(home: PhotoPage(pick: () async => next)));
    await t.tap(find.text('Open…'));
    await waitFor(t, find.textContaining('can\'t be opened here'));
    next = blank;
    await t.tap(find.text('Open…'));
    await waitFor(t, find.textContaining('marker sheet wasn\'t found'));
    next = null;
    await t.tap(find.text('Open…'));
    await settle(t);
    expect(find.textContaining('marker sheet wasn\'t found'), findsOne);
  });

  test('the sheet prints at full size', () {
    for (final s in MarkerSheet.values) {
      final page = PdfDocument.open(markerSheetPdf(s)).pages.single;
      expect(page.mediaBox.width, closeTo(s.width * 72 / 25.4, 0.1));
      expect(page.mediaBox.height, closeTo(s.height * 72 / 25.4, 0.1));
      expect(pdfPapersHave(s), isTrue);
    }
  });

  // SHOTS=folder [PHOTO=file THICK=mm] writes pictures of the page.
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
      c.runCommand('PT');
      await settle(t);
      await settle(t);
      await shoot('photo-start');
      await t.tap(find.text('Open…'));
      await waitFor(t, find.textContaining('×'));
      if (env['THICK'] case final thick?) {
        await t.enterText(find.widgetWithText(TextField, '2'), thick);
        await t.testTextInput.receiveAction(TextInputAction.done);
        await waitFor(t, find.textContaining('Ø'));
      }
      await settle(t);
      await shoot('photo-traced');
      debugPrint(sizes());
    },
    skip: Platform.environment['SHOTS'] == null,
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
}

bool pdfPapersHave(MarkerSheet s) => [
  CadPaper.a4,
  CadPaper.a3,
  CadPaper.a2,
  CadPaper.a1,
].any((p) => p.width == s.width && p.height == s.height);
