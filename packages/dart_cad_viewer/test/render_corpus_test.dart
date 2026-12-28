@Tags(['render'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart' show CadBounds;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/cad_images.dart';
import 'package:dart_cad_viewer/src/cad_painter.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders drawings to PNG for eyeballing. Opt-in:
///
///     RENDER=path/to/a.dwg[,more.dwg] fvm flutter test test/render_corpus_test.dart
///
/// PNGs land in corpus/_renders/ (git-ignored). `LIGHT=1` draws on white,
/// for comparing with PDF plots; `CROP=x0,y0,x1,y1` renders only that
/// window (drawing units) of each space.
void main() {
  final spec = Platform.environment['RENDER'];
  testWidgets('render drawings', skip: spec == null, (tester) async {
    await tester.runAsync(() async {
      // Real glyphs instead of the test font's boxes, where available.
      // As the default font only: SHX files beside a drawing are used too.
      for (final font in const [
        '/System/Library/Fonts/Supplemental/Arial.ttf',
        '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf',
      ]) {
        if (!File(font).existsSync()) continue;
        final loader = FontLoader('CadRender')
          ..addFont(
            Future.value(ByteData.sublistView(File(font).readAsBytesSync())),
          );
        await loader.load();
        CadView.defaultFontFamily = 'CadRender';
        break;
      }
      final outDir = Directory('../../corpus/_renders')
        ..createSync(recursive: true);
      for (final path in spec!.split(',')) {
        final drawing = parseCadDrawing(
          File(path).readAsBytesSync(),
          loadReference: (name) {
            final file = File('${File(path).parent.path}/$name');
            return file.existsSync() ? file.readAsBytesSync() : null;
          },
        );
        final images = <String, ui.Image?>{};
        await decodeCadImages(drawing.images, (file, image) {
          if (image != null) images[file] = image;
          return true;
        });
        final b = CadDisplayListBuilder(drawing);
        final spaces = <String, CadDisplayList>{'model': b.buildModel()};
        for (final l in drawing.layouts) {
          final dl = b.buildLayout(l);
          if (dl.primitives.isNotEmpty) spaces[l.name] = dl;
        }
        for (final e in spaces.entries) {
          final png = await _render(
            e.value,
            1600,
            1200,
            (layer) => drawing.layer(layer)?.visible ?? true,
            images,
          );
          final name = path.split('/').last.replaceAll('.', '_');
          File('${outDir.path}/${name}_${e.key}.png').writeAsBytesSync(png);
        }
      }
    });
  });
}

final _light = Platform.environment['LIGHT'] != null;
final _paper = _light ? const Color(0xFFFFFFFF) : const Color(0xFF1E2127);

Future<Uint8List> _render(
  CadDisplayList dl,
  int w,
  int h,
  bool Function(String layer) isLayerVisible,
  Map<String, ui.Image?> images,
) async {
  final crop = Platform.environment['CROP']
      ?.split(',')
      .map(double.parse)
      .toList();
  final bounds = crop == null
      ? dl.robustBounds()
      : (CadBounds()
          ..add(crop[0], crop[1])
          ..add(crop[2], crop[3]));
  final origin = bounds.isEmpty
      ? Offset.zero
      : Offset(
          (bounds.minX + bounds.maxX) / 2,
          (bounds.minY + bounds.maxY) / 2,
        );
  final scale = bounds.isEmpty
      ? 1.0
      : 0.92 *
            [
              w / bounds.width.clamp(1e-9, double.infinity),
              h / bounds.height.clamp(1e-9, double.infinity),
            ].reduce((a, b) => a < b ? a : b);
  final picture = CadPictureRecorder(
    displayList: dl,
    origin: origin,
    isLayerVisible: isLayerVisible,
    foreground: _light ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
    background: _paper,
    pixelsPerUnit: scale,
    images: images,
  ).record();
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    Paint()..color = _paper,
  );
  canvas.translate(w / 2, h / 2);
  canvas.scale(scale);
  canvas.drawPicture(picture);
  final image = await rec.endRecording().toImage(w, h);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
