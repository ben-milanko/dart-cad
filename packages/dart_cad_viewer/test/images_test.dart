// Pictures: finding their files, decoding them and drawing them in place.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/cad_images.dart';
import 'package:dart_cad_viewer/src/cad_painter.dart';
import 'package:flutter_test/flutter_test.dart';

const _red = 0xFFFF0000, _green = 0xFF00FF00;
const _blue = 0xFF0000FF, _white = 0xFFFFFFFF;

/// A PNG with a colour in each quarter: red and green above blue and white.
Future<Uint8List> _png(int w, int h) async {
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  for (final (i, c) in [_red, _green, _blue, _white].indexed) {
    canvas.drawRect(
      ui.Rect.fromLTWH(i % 2 * w / 2, i ~/ 2 * h / 2, w / 2, h / 2),
      ui.Paint()..color = ui.Color(c),
    );
  }
  final image = await rec.endRecording().toImage(w, h);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

CadImage _image({
  String path = r'C:\plans\Site.PNG',
  CadVec3 position = const CadVec3(10, 10),
  CadVec3 u = const CadVec3(1, 0),
  CadVec3 v = const CadVec3(0, 1),
  List<CadVec3> clip = const [],
  int brightness = 50,
  int contrast = 50,
  int fade = 0,
}) => CadImage(
  const CadEntityProps(),
  path: path,
  position: position,
  u: u,
  v: v,
  pixelWidth: 40,
  pixelHeight: 40,
  clip: clip,
  clipped: clip.isNotEmpty,
  brightness: brightness,
  contrast: contrast,
  fade: fade,
);

Future<CadViewController> _show(CadImage image, Uint8List png) async {
  final c = CadViewController(
    CadDrawing(modelSpace: [image], images: {'site.png': png}),
  );
  addTearDown(c.dispose);
  expect(c.images, {'site.png': null});
  while (c.images['site.png'] == null) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
  return c;
}

/// The colour drawn at (x, y), with the drawing's 0 to 64 on both axes.
Future<int> Function(int x, int y) _pixels(
  CadViewController c, {
  Map<String, ui.Image?>? images,
  ui.Color? override,
}) {
  final picture = CadPictureRecorder(
    displayList: c.displayList,
    origin: const ui.Offset(0, 64),
    isLayerVisible: (_) => true,
    foreground: const ui.Color(0xFF808080),
    images: images ?? c.images,
    colorOverride: override,
  ).record();
  return (x, y) async {
    final image = await picture.toImage(64, 64);
    final data = (await image.toByteData())!;
    final rgba = data.getUint32(((63 - y) * 64 + x) * 4);
    return rgba >> 8 | (rgba & 0xFF) << 24;
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Uint8List png;
  setUpAll(() async => png = await _png(20, 20));

  test('can be added to an open drawing', () async {
    final other = await _png(4, 4);
    final c = CadViewController(CadDrawing(images: {'site.png': png}));
    addTearDown(c.dispose);
    c.addImages({'site.png': other, 'logo.png': other});
    expect(c.drawing.images, {'site.png': png, 'logo.png': other});
    while (c.images.values.contains(null)) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(c.images['logo.png']!.width, 4);
    c.addImages({'logo.png': png});
    expect(c.images['logo.png'], isNotNull);
  });

  test('are drawn upright, turned and mirrored', () async {
    final upright = _pixels(await _show(_image(), png));
    expect(await upright(20, 40), _red);
    expect(await upright(40, 40), _green);
    expect(await upright(20, 20), _blue);
    expect(await upright(40, 20), _white);
    expect(await upright(5, 5), 0);

    // A quarter turn to the left: its right side is on top.
    final turned = _pixels(
      await _show(
        _image(
          position: const CadVec3(50, 10),
          u: const CadVec3(0, 1),
          v: const CadVec3(-1, 0),
        ),
        png,
      ),
    );
    expect(await turned(20, 40), _green);
    expect(await turned(40, 40), _white);
    expect(await turned(20, 20), _red);

    final mirrored = _pixels(
      await _show(
        _image(position: const CadVec3(50, 10), u: const CadVec3(-1, 0)),
        png,
      ),
    );
    expect(await mirrored(20, 40), _green);
    expect(await mirrored(40, 40), _red);
  });

  test('are cut to their clip boundary', () async {
    const clip = [CadVec3(-0.5, -0.5), CadVec3(19.5, 39.5)];
    final at = _pixels(await _show(_image(clip: clip), png));
    expect(await at(20, 40), _red);
    expect(await at(40, 40), 0);
  });

  test('take their brightness, contrast and fade', () async {
    Future<int> red(CadImage i) async => _pixels(await _show(i, png))(20, 40);
    expect(await red(_image(brightness: 100)), _white);
    expect(await red(_image(brightness: 0)), 0xFF000000);
    expect(await red(_image(contrast: 0)), 0xFF808080);
    expect(await red(_image(fade: 100)), 0);
    expect(await red(_image(fade: 50)) >> 24, closeTo(0x80, 1));
  });

  test('are left out while decoding and of highlights', () async {
    final c = await _show(_image(), png);
    expect(await _pixels(c, images: {'site.png': null})(20, 40), 0);
    const orange = ui.Color(0xFFFF9800);
    expect(await _pixels(c, override: orange)(20, 40), 0);
    // Without the file its name goes across the middle.
    final name = _pixels(c, images: const {});
    final row = [for (var x = 12; x < 48; x++) await name(x, 30)];
    expect(row, contains(isNot(0)));
  });

  test('that no decoder takes show their name, and say so', () async {
    final d = CadDrawing(
      modelSpace: [_image()],
      images: {'site.png': Uint8List.fromList('not a picture'.codeUnits)},
    );
    final c = CadViewController(d);
    addTearDown(c.dispose);
    final version = c.contentVersion;
    while (c.images.isNotEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(c.contentVersion, greaterThan(version));
    expect(d.diagnostics.single.message, contains('site.png not drawn'));
    expect(d.diagnostics.single.level, CadDiagnosticLevel.info);
  });

  test('stop decoding when the drawing is closed', () async {
    final c = CadViewController(
      CadDrawing(images: {'a.png': png, 'b.png': png}),
    );
    c.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(c.images, {'a.png': null, 'b.png': null});
  });

  test('are decoded no bigger than the limits', () async {
    final big = await _png(400, 200);
    Future<List<(int, int)>> sizes(int side, int pixels) async {
      final out = <(int, int)>[];
      await decodeCadImages(
        {'a': big, 'b': big},
        (_, image) {
          out.add((image!.width, image.height));
          image.dispose();
          return true;
        },
        maxSide: side,
        maxPixels: pixels,
      );
      return out;
    }

    expect(await sizes(1000, 1 << 20), [(400, 200), (400, 200)]);
    expect(await sizes(100, 1 << 20), [(100, 50), (100, 50)]);
    // Half of the pixels each.
    expect(await sizes(1000, 2 * 100 * 50), [(100, 50), (100, 50)]);
  });

  test('are found by file name, in xrefs too', () {
    Uint8List dxf(CadImage i, [CadBlock? block]) => encodeDxf(
      CadDrawing(
        modelSpace: [i],
        blocks: block == null ? null : {block.name: block},
      ),
    );
    final host = dxf(_image(), CadBlock('X', isXref: true, xrefPath: 'x.dxf'));
    final asked = <String>[];
    final d = parseCadDrawing(
      host,
      references: {
        'X.dxf': dxf(_image(path: '../scans/plan.jpg')),
        'SITE.png': png,
      },
      loadReference: (name) {
        asked.add(name);
        return null;
      },
    );
    expect(d.images, {'site.png': png});
    // Fonts are asked for as well.
    expect(asked.where((f) => !f.endsWith('.shx')), ['plan.jpg']);
    expect(
      d.diagnostics.map((x) => x.message),
      contains('image files not supplied: plan.jpg'),
    );
  });
}
