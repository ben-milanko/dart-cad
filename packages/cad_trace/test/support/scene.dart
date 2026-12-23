import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_trace/cad_trace.dart';
import 'package:cad_trace/src/marker_sheet.dart'
    show markerCells, markerIsBlack;

/// A plate lying on a sheet, in the sheet's millimetres.
class Plate {
  const Plate(
    this.covers,
    this.thickness, {
    this.top = 0.3,
    this.side = 0.15,
    this.gloss = 0,
    this.shadow = 0,
  });

  /// Whether it has material at a place.
  final bool Function(double x, double y) covers;
  final double thickness;

  /// How light its top and its sides are, where paper is 0.85.
  final double top, side;

  /// How much lighter its top gets towards one side, as shiny metal does.
  final double gloss;

  /// How much of the light its shadow takes, on the side away from a window
  /// at the left. It reaches twice the thickness and is soft.
  final double shadow;
}

/// Makes the photo a camera would take of a sheet, by following the light
/// back from each pixel. Shares nothing with the code it tests.
class Scene {
  const Scene({
    this.sheet = MarkerSheet.a4,
    this.plate,
    this.width = 2000,
    this.height = 1500,
    this.focal35 = 26,
    this.at = const (105, 148, 420),
    this.lookAt = const (105, 148),
    this.turn = 0,
    this.bend = 0,
    this.stretch = const (1, 1),
    this.noise = 0.004,
    this.shade = 0.25,
    this.hidden = const {},
  });

  final MarkerSheet sheet;
  final Plate? plate;
  final int width, height;
  final double focal35;

  /// The lens, and the point it is aimed at.
  final (double, double, double) at;
  final (double, double) lookAt;

  /// Of the picture, radians.
  final double turn;

  /// The lens's, as the first term of the usual series.
  final double bend;

  /// How much too large it was printed.
  final (double, double) stretch;
  final double noise;

  /// How much darker one side of the picture is than the other.
  final double shade;

  /// Markers left out.
  final Set<int> hidden;

  double _sheetLight(double x, double y) {
    x /= stretch.$1;
    y /= stretch.$2;
    if (x < 0 || y < 0 || x > sheet.width || y > sheet.height) return 0.3;
    for (final m in sheet.markers) {
      final u = x - m.left, v = m.bottom + m.size - y;
      if (u < 0 || v < 0 || u >= m.size || v >= m.size) continue;
      if (hidden.contains(m.id)) return 0.85;
      final cell = m.size / markerCells;
      return markerIsBlack(m.id, v ~/ cell, u ~/ cell) ? 0.05 : 0.85;
    }
    return 0.85;
  }

  Photo take() {
    final (cx, cy, cz) = at;
    // Forward, right and down of the camera.
    List<double> unit(List<double> v) {
      final l = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
      return [for (final n in v) n / l];
    }

    List<double> cross(List<double> a, List<double> b) => [
      a[1] * b[2] - a[2] * b[1],
      a[2] * b[0] - a[0] * b[2],
      a[0] * b[1] - a[1] * b[0],
    ];
    final f = unit([lookAt.$1 - cx, lookAt.$2 - cy, -cz]);
    final r0 = unit(cross(f, [math.sin(turn), math.cos(turn), 0]));
    final d0 = cross(f, r0);
    final diagonal = math.sqrt(width * width + height * height);
    final focal = focal35 / 43.27 * diagonal;
    final random = math.Random(1);
    final light = Uint16List(width * height);
    final p = plate;
    const n = 3;
    for (var j = 0; j < height; j++) {
      for (var i = 0; i < width; i++) {
        var sum = 0.0;
        for (var s = 0; s < n * n; s++) {
          // Wider than a pixel, as a real lens blurs a little.
          final px = i + ((s % n + 0.5) / n - 0.5) * 1.6 - (width - 1) / 2;
          final py = j + ((s ~/ n + 0.5) / n - 0.5) * 1.6 - (height - 1) / 2;
          var u = px / focal, v = py / focal;
          final (du, dv) = (u, v);
          for (var k = 0; bend != 0 && k < 8; k++) {
            final by = 1 + bend * (u * u + v * v);
            u = du / by;
            v = dv / by;
          }
          final dx = f[0] + u * r0[0] + v * d0[0];
          final dy = f[1] + u * r0[1] + v * d0[1];
          final dz = f[2] + u * r0[2] + v * d0[2];
          (double, double) level(double z) {
            final t = (z - cz) / dz;
            return (cx + dx * t, cy + dy * t);
          }

          final (x, y) = level(0);
          var seen = -1.0;
          if (p != null) {
            final (tx, ty) = level(p.thickness);
            if (p.covers(tx, ty)) {
              seen = p.top + p.gloss * (tx / sheet.width);
            } else if (p.thickness > 0) {
              for (var k = 1; k <= 6 && seen < 0; k++) {
                final (sx, sy) = level(p.thickness * (1 - k / 6));
                if (p.covers(sx, sy)) seen = p.side;
              }
            }
          }
          if (seen < 0) {
            seen = _sheetLight(x, y);
            if (p != null && p.shadow > 0) {
              var dark = 0;
              for (var k = 1; k <= 8; k++) {
                if (p.covers(
                  x - p.thickness * k / 4,
                  y + p.thickness * k / 8,
                )) {
                  dark++;
                }
              }
              seen *= 1 - p.shadow * dark / 8;
            }
          }
          sum += seen;
        }
        final lit = 1 - shade * i / width;
        final v = sum / (n * n) * lit + (random.nextDouble() - 0.5) * 2 * noise;
        light[j * width + i] = (v.clamp(0.0, 1.0) * 65535).round();
      }
    }
    return Photo(width, height, light);
  }
}

/// A plate with corners rounded by 8, one cut off, two round holes, a square
/// one and a slot: 120 by 80, turned by [angle] about [cx], [cy].
bool Function(double, double) bracket(double cx, double cy, double angle) {
  final c = math.cos(angle), s = math.sin(angle);
  return (x, y) {
    final u = (x - cx) * c + (y - cy) * s + 60;
    final v = -(x - cx) * s + (y - cy) * c + 40;
    if (u < 0 || v < 0 || u > 120 || v > 80) return false;
    // Rounded at the bottom.
    for (final mx in [8.0, 112.0]) {
      if ((mx == 8 ? u < 8 : u > 112) && v < 8) {
        if ((u - mx) * (u - mx) + (v - 8) * (v - 8) > 64) return false;
      }
    }
    // Cut off at the top right, 15 by 15.
    if (u + v > 185) return false;
    bool round(double x, double y, double d) =>
        (u - x) * (u - x) + (v - y) * (v - y) < d * d / 4;
    if (round(20, 20, 6.5) || round(100, 20, 11)) return false;
    if (u > 20 && u < 40 && v > 45 && v < 60) return false;
    // A slot 30 long and 7 wide.
    final along = (u - 75).clamp(-11.5, 11.5);
    return !((u - 75 - along) * (u - 75 - along) + (v - 50) * (v - 50) < 12.25);
  };
}
