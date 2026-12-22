import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:pdf_cos/pdf_cos.dart';
import 'package:pdf_graphics/pdf_graphics.dart';

typedef ImportedImage = ({String file, int width, int height});

/// The pictures taken from a PDF, as the image files a drawing refers to:
/// JPEG as it is, all else as PNG.
class ImportedImages {
  ImportedImages(this._cos, this._files, this._prefix);

  final CosDocument _cos;

  /// See `CadDrawing.images`.
  final Map<String, Uint8List> _files;
  final String _prefix;
  final _done = <(CosStream, PdfColor?), ImportedImage?>{};

  /// The file showing [r], made once however often it shows. Null when it
  /// can't be read.
  ImportedImage? add(PdfImageRequest r, int page) =>
      _done.putIfAbsent((r.stream, r.isStencil ? r.stencilColor : null), () {
        try {
          var jpeg = r.isStencil ? null : _jpeg(r.stream);
          // A JPEG can't be see-through by itself.
          final masked = [
            'SMask',
            'Mask',
          ].any((k) => _cos.resolve(r.stream.dictionary[k]) is! CosNull);
          final png = jpeg == null || masked ? _png(r) : null;
          if (png != null) jpeg = null;
          final (bytes, w, h) = png ?? jpeg ?? (Uint8List(0), 0, 0);
          if (w == 0 || h == 0) return null;
          final file =
              '$_prefix-${page + 1}-${_files.length + 1}'
              '.${jpeg == null ? 'png' : 'jpg'}';
          _files[file.toLowerCase()] = bytes;
          return (file: file, width: w, height: h);
        } catch (_) {
          return null; // Damaged.
        }
      });

  /// The stream's own JPEG file. One in inks isn't taken as it
  /// is.
  (Uint8List, int, int)? _jpeg(CosStream s) {
    final d = s.dictionary;
    final filter = _cos.resolve(d['Filter']);
    final name = filter is CosArray && filter.items.isNotEmpty
        ? _cos.resolve(filter.items.last)
        : filter;
    if (name is! CosName ||
        (name.value != 'DCTDecode' && name.value != 'DCT')) {
      return null;
    }
    final bytes = _cos.decodeStreamData(s, stopBeforeFilter: name.value);
    final size = _jpegSize(bytes);
    if (size == null || size.$3 == 4) return null;
    return (bytes, size.$1, size.$2);
  }

  /// Width, height and channels.
  static (int, int, int)? _jpegSize(Uint8List b) {
    var i = 2;
    while (i + 9 < b.length && b[i] == 0xFF) {
      final marker = b[i + 1];
      if (marker == 0xFF) {
        i++;
        continue;
      }
      final frame =
          marker >= 0xC0 &&
          marker <= 0xCF &&
          !const {0xC4, 0xC8, 0xCC}.contains(marker);
      if (frame) {
        return (b[i + 7] << 8 | b[i + 8], b[i + 5] << 8 | b[i + 6], b[i + 9]);
      }
      i += 2 + (b[i + 2] << 8 | b[i + 3]);
    }
    return null;
  }

  (Uint8List, int, int)? _png(PdfImageRequest r) {
    final p = decodePdfImagePixels(_cos, r.stream);
    if (p == null) return null;
    final px = Uint8List.fromList(p.rgba);
    final ink = r.isStencil ? r.stencilColor : null;
    int part(double v) => (v.clamp(0.0, 1.0) * 255).round();
    var opaque = true;
    for (var i = 0; i < px.length; i += 4) {
      final a = px[i + 3];
      if (a != 255) opaque = false;
      if (ink != null) {
        px[i] = part(ink.red);
        px[i + 1] = part(ink.green);
        px[i + 2] = part(ink.blue);
      } else if (a != 255 && a != 0) {
        for (var k = i; k < i + 3; k++) {
          px[k] = math.min(255, px[k] * 255 ~/ a);
        }
      }
    }
    return (
      encodePng(px, p.width, p.height, alpha: !opaque),
      p.width,
      p.height,
    );
  }
}

/// [rgba] as a PNG file, without its transparency unless [alpha].
Uint8List encodePng(
  Uint8List rgba,
  int width,
  int height, {
  required bool alpha,
}) {
  final n = alpha ? 4 : 3;
  final rows = Uint8List(height * (width * n + 1));
  var at = 0;
  for (var y = 0; y < height; y++) {
    rows[at++] = 1; // Each sample as its difference from the one before.
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * 4;
      for (var k = 0; k < n; k++) {
        rows[at++] = rgba[i + k] - (x == 0 ? 0 : rgba[i - 4 + k]);
      }
    }
  }
  final out = BytesBuilder()
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final body = [...type.codeUnits, ...data];
    out
      ..add(_word(data.length))
      ..add(body)
      ..add(_word(getCrc32(body)));
  }

  chunk('IHDR', [..._word(width), ..._word(height), 8, alpha ? 6 : 2, 0, 0, 0]);
  chunk('IDAT', const ZLibEncoder().encodeBytes(rows));
  chunk('IEND', const []);
  return out.takeBytes();
}

List<int> _word(int v) => [v >> 24 & 255, v >> 16 & 255, v >> 8 & 255, v & 255];
