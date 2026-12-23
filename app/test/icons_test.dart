// Every icon paints at the ribbon's sizes, light and dark. To look at them:
//
//   cd app && ICONS=out fvm flutter test test/icons_test.dart
//
// writes a sheet of all of them, light and dark, and each one as a PNG at
// 16, 24, 32, 48 and 64 pixels to the folder out.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dartcad/src/cad_icon_art.dart';
import 'package:dartcad/src/cad_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _out = Platform.environment['ICONS'];

Future<ui.Image> _image(CadGlyph g, int size, Brightness b) {
  final r = ui.PictureRecorder();
  final canvas = Canvas(r)..scale(size / 32);
  paintGlyph(g, IconPen(canvas, b, small: size < 24));
  return r.endRecording().toImage(size, size);
}

void main() {
  testWidgets('every icon draws something of its own at each size', (t) async {
    await t.runAsync(() async {
      for (final b in Brightness.values) {
        for (final size in [16, 32]) {
          final seen = <int, CadGlyph>{};
          for (final g in CadGlyph.values) {
            final image = await _image(g, size, b);
            final data = (await image.toByteData())!.buffer.asUint8List();
            image.dispose();
            expect(data.any((v) => v != 0), isTrue, reason: g.name);
            final same = seen[Object.hashAll(data)];
            expect(same, isNull, reason: '${g.name} looks like ${same?.name}');
            seen[Object.hashAll(data)] = g;
          }
        }
      }
    });
  });

  testWidgets('writes the icons', (t) async {
    final out = Directory(_out!);
    await t.runAsync(() async {
      Future<void> save(ui.Image image, String name) async {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${out.path}/$name.png')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
        image.dispose();
      }

      final font = FontLoader('Roboto')
        ..addFont(
          File(
            '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
            'material_fonts/Roboto-Regular.ttf',
          ).readAsBytes().then(ByteData.sublistView),
        );
      await font.load();
      for (final b in Brightness.values) {
        for (final g in CadGlyph.values) {
          for (final size in [16, 24, 32, 48, 64]) {
            await save(await _image(g, size, b), '${b.name}/$size/${g.name}');
          }
        }
        const columns = 12, w = 100.0, h = 74.0;
        final rows = (CadGlyph.values.length / columns).ceil();
        final dark = b == Brightness.dark;
        final r = ui.PictureRecorder();
        final canvas = Canvas(r)
          ..scale(2)
          ..drawColor(
            dark ? const Color(0xFF1D2026) : const Color(0xFFF6F7FA),
            BlendMode.src,
          );
        for (final (i, g) in CadGlyph.values.indexed) {
          final x = i % columns * w, y = i ~/ columns * h;
          for (final (at, size) in [(18.0, 32.0), (62.0, 16.0)]) {
            canvas
              ..save()
              ..translate(x + at, y + 12 + (32 - size) / 2)
              ..scale(size / 32);
            paintGlyph(g, IconPen(canvas, b, small: size < 24));
            canvas.restore();
          }
          final text = TextPainter(
            text: TextSpan(
              text: g.name,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 9.5,
                color: dark ? Colors.white70 : Colors.black87,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          text.paint(canvas, Offset(x + (w - text.width) / 2, y + 52));
        }
        await save(
          await r.endRecording().toImage(
            (columns * w * 2).toInt(),
            (rows * h * 2).toInt(),
          ),
          'all-${b.name}',
        );
      }
    });
  }, skip: _out == null);
}
