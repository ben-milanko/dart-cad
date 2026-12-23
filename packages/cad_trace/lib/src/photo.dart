import 'dart:math' as math;
import 'dart:typed_data';

/// How bright a picture is at each pixel, in proportion to the light that
/// reached the camera. A blurred edge is then halfway between its two sides
/// exactly where the edge is, which it isn't in the picture's own numbers.
class Photo {
  Photo(this.width, this.height, this.light)
    : assert(light.length == width * height);

  /// From pixels of four bytes, red first, as image decoders give them.
  factory Photo.fromRgba(int width, int height, Uint8List rgba) {
    final out = Uint16List(width * height);
    for (var i = 0, at = 0; i < out.length; i++, at += 4) {
      out[i] =
          (_linear[rgba[at]] * 0.2126 +
                  _linear[rgba[at + 1]] * 0.7152 +
                  _linear[rgba[at + 2]] * 0.0722)
              .round();
    }
    return Photo(width, height, out);
  }

  final int width, height;

  /// 0 to 65535, row by row from the top left.
  final Uint16List light;

  /// The sRGB curve undone.
  static final _linear = Float64List.fromList([
    for (var i = 0; i < 256; i++)
      65535 *
          (i <= 10
              ? i / 255 / 12.92
              : math.pow((i / 255 + 0.055) / 1.055, 2.4).toDouble()),
  ]);

  /// The light at a point between pixels. Whole numbers are pixel centres.
  double at(double x, double y) {
    final cx = x.clamp(0.0, width - 1.0), cy = y.clamp(0.0, height - 1.0);
    final ix = math.min(cx.toInt(), width - 2);
    final iy = math.min(cy.toInt(), height - 2);
    final fx = cx - ix, fy = cy - iy;
    final i = iy * width + ix;
    return (light[i] * (1 - fx) + light[i + 1] * fx) * (1 - fy) +
        (light[i + width] * (1 - fx) + light[i + width + 1] * fx) * fy;
  }

  /// This made [by] times smaller, each pixel the mean of a square.
  Photo shrunk(int by) {
    if (by <= 1) return this;
    final w = width ~/ by, h = height ~/ by;
    final out = Uint16List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var sum = 0;
        for (var j = 0; j < by; j++) {
          final row = (y * by + j) * width + x * by;
          for (var i = 0; i < by; i++) {
            sum += light[row + i];
          }
        }
        out[y * w + x] = sum ~/ (by * by);
      }
    }
    return Photo(w, h, out);
  }
}

/// The lens's focal length as it would be on 35 mm film, from the notes that
/// cameras leave in JPEG and HEIC [file]s, or null.
double? focalLength35(Uint8List file) {
  // The notes are a small TIFF file after the word "Exif", wherever the
  // picture's own format puts it.
  final limit = file.length - 16;
  for (var i = 0; i < limit; i++) {
    if (file[i] != 0x45 ||
        file[i + 1] != 0x78 ||
        file[i + 2] != 0x69 ||
        file[i + 3] != 0x66 ||
        file[i + 4] != 0 ||
        file[i + 5] != 0) {
      continue;
    }
    final found = _focalIn(ByteData.sublistView(file, i + 6));
    if (found != null) return found;
  }
  return null;
}

double? _focalIn(ByteData d) {
  final Endian e;
  switch (d.getUint16(0)) {
    case 0x4949:
      e = Endian.little;
    case 0x4d4d:
      e = Endian.big;
    default:
      return null;
  }
  int? value(int directory, int tag) {
    if (directory < 8 || directory + 2 > d.lengthInBytes) return null;
    final n = d.getUint16(directory, e);
    for (var i = 0; i < n; i++) {
      final at = directory + 2 + i * 12;
      if (at + 12 > d.lengthInBytes) return null;
      if (d.getUint16(at, e) != tag) continue;
      // Type 3 is a short, which sits at the front of its four bytes.
      return d.getUint16(at + 2, e) == 3
          ? d.getUint16(at + 8, e)
          : d.getUint32(at + 8, e);
    }
    return null;
  }

  final camera = value(d.getUint32(4, e), 0x8769);
  if (camera == null) return null;
  final f = value(camera, 0xa405);
  return f == null || f == 0 ? null : f.toDouble();
}
