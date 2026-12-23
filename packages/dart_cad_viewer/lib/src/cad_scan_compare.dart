import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_fit/cad_fit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart' show compute;

import 'cad_scans.dart';

/// How far the points of scans are from the parts, and the colours that show
/// it.
class CadScanComparison {
  CadScanComparison._(this._shades, this.half, this.most, this.beyond, double u)
    : scale = _step(most / u) * u;

  final Map<CadScan, Uint32List> _shades;

  /// How near half of the points are, and 95 % of them, of those that are
  /// near a part at all. In the drawing's units.
  final double half, most;

  /// The share of points that aren't near a part.
  final double beyond;

  /// The distance that has the strongest colour.
  final double scale;

  void show() => _shades.forEach((scan, c) => scan.shades = c);
  void hide() => _shades.forEach((scan, c) {
    if (identical(scan.shades, c)) scan.shades = null;
  });

  /// The first round size that [most] fits in.
  static double _step(double most) {
    for (var k = 0.01; k < 1e6; k *= 10) {
      for (final m in const [1, 2, 5]) {
        if (k * m >= most) return k * m;
      }
    }
    return 1e6;
  }
}

/// The colour of a point that is [share] of the way out, from -1 for inside
/// of the part to 1 for outside: from blue over green to red.
int shadeOf(double share) {
  const colors = [0x2B50D8, 0x18A8C8, 0x3DB54A, 0xF2B01E, 0xD8301F];
  final at = (share.clamp(-1.0, 1.0) + 1) * 2;
  final i = math.min(3, at.floor()), t = at - i;
  int mix(int shift) {
    final a = colors[i] >> shift & 0xFF, b = colors[i + 1] >> shift & 0xFF;
    return (a + (b - a) * t).round() << shift;
  }

  return mix(16) | mix(8) | mix(0);
}

/// Of points that aren't near a part.
const _far = 0x8A8A8A;

/// Compares the scans that [scans] place with the parts that [parts] do.
/// Null when no part is near.
Future<CadScanComparison?> compareScans(
  CadDrawing drawing,
  Iterable<CadInsert> scans,
  Iterable<CadInsert> parts,
) async {
  final mesh = meshOfBlock(CadBlock('', entities: [...parts]), drawing.block);
  if (mesh.triangleCount == 0) return null;
  final found = <CadScan, Float32List>{};
  for (final insert in scans) {
    final scan = drawing.block(insert.block)?.scan;
    final at = scanPlace(insert);
    if (scan == null || at == null || scan.isEmpty) continue;
    final (place, scale) = at;
    final back = place.inverse;
    final corners = Float64List(mesh.triangleCount * 9);
    for (var i = 0; i < mesh.triangleCount; i++) {
      final (a, b, c) = mesh.triangle(i);
      for (final (k, p) in [a, b, c].indexed) {
        final q = back.movePoint(p) * (1 / scale) - scan.origin;
        corners[i * 9 + k * 3] = q.x;
        corners[i * 9 + k * 3 + 1] = q.y;
        corners[i * 9 + k * 3 + 2] = q.z;
      }
    }
    final (low, high) = scan.box;
    final limit = math.max(scan.spacing * 4, (high - low).length * 0.01);
    final d = await compute(_distances, (scan.points, corners, limit));
    for (var i = 0; i < d.length; i++) {
      d[i] *= scale;
    }
    found[scan] = d;
  }
  final all = ScanDeviation(
    Float32List.fromList([for (final d in found.values) ...d]),
    double.maxFinite,
  );
  if (all.distances.isEmpty || all.beyond > 0.999) return null;
  final most = all.within(0.95);
  final made = CadScanComparison._(
    {for (final s in found.keys) s: Uint32List(s.pointCount)},
    all.within(0.5),
    most,
    all.beyond,
    unitsPerMm(drawing.units),
  );
  found.forEach((scan, d) {
    final colors = made._shades[scan]!;
    for (var i = 0; i < d.length; i++) {
      colors[i] = d[i].isFinite ? shadeOf(d[i] / made.scale) : _far;
    }
  });
  return made;
}

Float32List _distances((Float32List, Float64List, double) of) =>
    deviationOf(of.$1, of.$2, limit: of.$3).distances;
