import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_trace/cad_trace.dart';

/// Draws lines and arcs as a round pen would, and photographs them.
class Ink {
  Ink(this.width, this.height)
    : _far = Float32List(width * height)
        ..fillRange(0, width * height, double.infinity);

  final int width, height;

  /// How far each pixel is outside the ink; Y is up.
  final Float32List _far;

  void _draw(Iterable<Pt> points, double pen) {
    Pt? last;
    for (final p in points) {
      if (last case final a?) _segment(a, p, pen);
      last = p;
    }
  }

  void _segment(Pt a, Pt b, double pen) {
    final r = pen / 2 + 3;
    final y0 = height - 1 - math.max(a.y, b.y) - r;
    final y1 = height - 1 - math.min(a.y, b.y) + r;
    final long = math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2);
    for (
      var y = math.max(0, y0.floor());
      y <= math.min(height - 1, y1.ceil());
      y++
    ) {
      final py = height - 1.0 - y;
      for (
        var x = math.max(0, (math.min(a.x, b.x) - r).floor());
        x <= math.min(width - 1, (math.max(a.x, b.x) + r).ceil());
        x++
      ) {
        final t = long == 0
            ? 0.0
            : (((x - a.x) * (b.x - a.x) + (py - a.y) * (b.y - a.y)) / long)
                  .clamp(0.0, 1.0);
        final dx = x - a.x - t * (b.x - a.x), dy = py - a.y - t * (b.y - a.y);
        final d = math.sqrt(dx * dx + dy * dy) - pen / 2;
        final i = y * width + x;
        if (d < _far[i]) _far[i] = d;
      }
    }
  }

  void line(double x0, double y0, double x1, double y1, {double pen = 5}) =>
      _draw([(x: x0, y: y0), (x: x1, y: y1)], pen);

  void arc(
    double x,
    double y,
    double r, {
    double from = 0,
    double to = 2 * math.pi,
    double pen = 5,
  }) => _draw([
    for (var i = 0; i <= 200; i++)
      (
        x: x + r * math.cos(from + (to - from) * i / 200),
        y: y + r * math.sin(from + (to - from) * i / 200),
      ),
  ], pen);

  /// As a camera sees it: brighter at one side, a little blurred, with grain.
  Photo take({double dark = 0.15, double blur = 1, double grain = 0.02}) {
    final random = math.Random(1);
    final out = Uint16List(width * height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = y * width + x;
        final ink = (0.5 - _far[i] / (1 + blur)).clamp(0.0, 1.0);
        final light = 0.85 - 0.35 * x / width - 0.1 * y / height;
        final v =
            light * (1 - ink * (1 - dark)) +
            grain * (random.nextDouble() + random.nextDouble() - 1);
        out[i] = (v.clamp(0.0, 1.0) * 65535).round();
      }
    }
    return Photo(width, height, out);
  }
}
