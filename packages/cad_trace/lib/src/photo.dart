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
    final len = width * height;
    final out = Uint16List(len);
    final linR = _linearR, linG = _linearG, linB = _linearB;
    for (var i = 0, at = 0; i < len; i++, at += 4) {
      out[i] = (linR[rgba[at]] + linG[rgba[at + 1]] + linB[rgba[at + 2]])
          .round();
    }
    return Photo(width, height, out);
  }

  final int width, height;

  /// 0 to 65535, row by row from the top left.
  final Uint16List light;

  /// The sRGB curve undone, weighted for luminance.
  static final _linear = Float64List.fromList([
    for (var i = 0; i < 256; i++)
      65535 *
          (i <= 10
              ? i / 255 / 12.92
              : math.pow((i / 255 + 0.055) / 1.055, 2.4).toDouble()),
  ]);
  static final _linearR = Float64List.fromList([
    for (var i = 0; i < 256; i++) _linear[i] * 0.2126,
  ]);
  static final _linearG = Float64List.fromList([
    for (var i = 0; i < 256; i++) _linear[i] * 0.7152,
  ]);
  static final _linearB = Float64List.fromList([
    for (var i = 0; i < 256; i++) _linear[i] * 0.0722,
  ]);

  /// The light at a point between pixels. Whole numbers are pixel centres.
  double at(double x, double y) {
    final w = width, h = height;
    final maxX = w - 1.0, maxY = h - 1.0;
    final cx = x < 0.0 ? 0.0 : (x > maxX ? maxX : x);
    final cy = y < 0.0 ? 0.0 : (y > maxY ? maxY : y);
    var ix = cx.toInt();
    if (ix > w - 2) ix = w - 2;
    var iy = cy.toInt();
    if (iy > h - 2) iy = h - 2;
    final fx = cx - ix, fy = cy - iy;
    final fx1 = 1.0 - fx;
    final i = iy * w + ix;
    final l = light;
    return (l[i] * fx1 + l[i + 1] * fx) * (1.0 - fy) +
        (l[i + w] * fx1 + l[i + w + 1] * fx) * fy;
  }

  /// This made [by] times smaller, each pixel the mean of a square.
  Photo shrunk(int by) {
    if (by <= 1) return this;
    final sw = width;
    final w = sw ~/ by, h = height ~/ by;
    final out = Uint16List(w * h);
    final src = light;
    if (by == 2) {
      for (var y = 0; y < h; y++) {
        final r0 = (y * 2) * sw;
        final r1 = r0 + sw;
        final dst = y * w;
        for (var x = 0, sx = 0; x < w; x++, sx += 2) {
          out[dst + x] =
              (src[r0 + sx] +
                  src[r0 + sx + 1] +
                  src[r1 + sx] +
                  src[r1 + sx + 1]) >>
              2;
        }
      }
      return Photo(w, h, out);
    }
    final by2 = by * by;
    for (var y = 0; y < h; y++) {
      final baseRow = y * by * sw;
      final dst = y * w;
      for (var x = 0, sx = 0; x < w; x++, sx += by) {
        var sum = 0;
        var row = baseRow + sx;
        for (var j = 0; j < by; j++, row += sw) {
          for (var i = 0; i < by; i++) {
            sum += src[row + i];
          }
        }
        out[dst + x] = sum ~/ by2;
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
