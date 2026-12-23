import 'dart:math' as math;

import 'marker_finder.dart';
import 'marker_sheet.dart';
import 'photo.dart';
import 'solve.dart';

/// Where a photo of a [MarkerSheet] was taken from, and how its lens bends
/// straight lines. The sheet lies in the plane z = 0 with z towards the
/// camera, in millimetres from its lower left corner.
class SheetCamera {
  SheetCamera._(this._v, this._middle, this.error, this.markersUsed)
    : _r = _rotation(_v[0], _v[1], _v[2]);

  /// Turn, place, the logarithm of the focal length and two amounts of bend.
  final List<double> _v;
  final Pt _middle;
  final List<double> _r;

  /// How far the markers' corners are from where they should be, typically,
  /// in millimetres on the sheet.
  final double error;
  final int markersUsed;

  /// Works out the camera from [found] in [photo], or null with too few
  /// markers. [stretchX] and [stretchY] are how many times larger the sheet
  /// was printed than it should be. [focal35] is the lens's focal length as
  /// on 35 mm film.
  static SheetCamera? fit(
    Photo photo,
    MarkerSheet sheet,
    List<FoundMarker> found, {
    double stretchX = 1,
    double stretchY = 1,
    double? focal35,
  }) {
    final byId = {for (final m in sheet.markers) m.id: m};
    final use = [
      for (final f in found)
        if (byId.containsKey(f.id)) f,
    ];
    if (use.length < 4) return null;
    final middle = (x: (photo.width - 1) / 2, y: (photo.height - 1) / 2);
    final diagonal = math.sqrt(
      photo.width * photo.width + photo.height * photo.height,
    );
    // Phones that say nothing are near 26 mm. A photo from straight above
    // can't tell a long lens far away from a short one close by.
    final guess = (focal35 ?? 26) / 43.27 * diagonal;
    final spread = focal35 == null ? 0.2 : 0.04;

    SheetCamera? solve(List<FoundMarker> markers) {
      final from = <Pt>[], to = <Pt>[];
      for (final m in markers) {
        for (final (i, c) in byId[m.id]!.corners.indexed) {
          from.add((x: c.x * stretchX, y: c.y * stretchY));
          to.add(m.corners[i]);
        }
      }
      final h = perspective(from, [
        for (final p in to)
          (x: (p.x - middle.x) / guess, y: (p.y - middle.y) / guess),
      ]);
      if (h == null) return null;
      final start = _start(h);
      if (start == null) return null;
      final v = leastSquares([...start, math.log(guess), 0, 0], (v) {
        final c = SheetCamera._(v, middle, 0, 0);
        return [
          for (var i = 0; i < from.length; i++)
            ...() {
              final p = c.toPhoto(from[i].x, from[i].y);
              return [p.x - to[i].x, p.y - to[i].y];
            }(),
          // A pixel's fifth is about how well corners are found.
          (v[6] - math.log(guess)) / spread / 5,
          v[7] / 0.1 / 5,
          v[8] / 0.05 / 5,
        ];
      }, steps: const [1e-6, 1e-6, 1e-6, 1e-3, 1e-3, 1e-3, 1e-6, 1e-6, 1e-6]);
      final c = SheetCamera._(v, middle, 0, 0);
      var sum = 0.0;
      for (var i = 0; i < from.length; i++) {
        final p = c.toSheet(to[i].x, to[i].y);
        sum += math.pow(distance(p, from[i]), 2);
      }
      return SheetCamera._(
        v,
        middle,
        math.sqrt(sum / from.length),
        markers.length,
      );
    }

    final all = solve(use);
    if (all == null || use.length < 6) return all;
    // One that is creased or half hidden would pull the rest with it.
    double off(FoundMarker m) {
      var worst = 0.0;
      for (final (i, c) in byId[m.id]!.corners.indexed) {
        final p = all.toPhoto(c.x * stretchX, c.y * stretchY);
        worst = math.max(worst, distance(p, m.corners[i]));
      }
      return worst;
    }

    final offs = [for (final m in use) off(m)];
    final usual = ([...offs]..sort())[offs.length ~/ 2];
    final good = [
      for (final (i, m) in use.indexed)
        if (offs[i] <= math.max(0.5, usual * 3)) m,
    ];
    return good.length == use.length || good.length < 4
        ? all
        : solve(good) ?? all;
  }

  /// The camera's turn and place from how it sees the sheet.
  static List<double>? _start(List<double> h) {
    var a = [h[0], h[3], h[6]], b = [h[1], h[4], h[7]], t = [h[2], h[5], h[8]];
    double long(List<double> v) =>
        math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
    var by = 2 / (long(a) + long(b));
    if (!by.isFinite) return null;
    if (t[2] < 0) by = -by;
    a = [for (final v in a) v * by];
    b = [for (final v in b) v * by];
    t = [for (final v in t) v * by];
    final la = long(a);
    a = [for (final v in a) v / la];
    final along = a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
    b = [for (var i = 0; i < 3; i++) b[i] - along * a[i]];
    final lb = long(b);
    b = [for (final v in b) v / lb];
    final c = [
      a[1] * b[2] - a[2] * b[1],
      a[2] * b[0] - a[0] * b[2],
      a[0] * b[1] - a[1] * b[0],
    ];
    // The turn as an axis times an angle. It is near half a turn, as the
    // sheet's y runs up and the picture's down, where the usual formula from
    // the differences fails; so this goes by way of a quaternion.
    final m = [a[0], b[0], c[0], a[1], b[1], c[1], a[2], b[2], c[2]];
    final q = [
      1 + m[0] + m[4] + m[8],
      1 + m[0] - m[4] - m[8],
      1 - m[0] + m[4] - m[8],
      1 - m[0] - m[4] + m[8],
    ];
    var k = 0;
    for (var i = 1; i < 4; i++) {
      if (q[i] > q[k]) k = i;
    }
    final r = math.sqrt(q[k]) / 2, s = 1 / (4 * r);
    var (qw, qx, qy, qz) = switch (k) {
      0 => (r, (m[7] - m[5]) * s, (m[2] - m[6]) * s, (m[3] - m[1]) * s),
      1 => ((m[7] - m[5]) * s, r, (m[1] + m[3]) * s, (m[2] + m[6]) * s),
      2 => ((m[2] - m[6]) * s, (m[1] + m[3]) * s, r, (m[5] + m[7]) * s),
      _ => ((m[3] - m[1]) * s, (m[2] + m[6]) * s, (m[5] + m[7]) * s, r),
    };
    if (qw < 0) (qw, qx, qy, qz) = (-qw, -qx, -qy, -qz);
    final sin = math.sqrt(qx * qx + qy * qy + qz * qz);
    final turn = sin < 1e-12 ? 0.0 : 2 * math.atan2(sin, qw) / sin;
    return [qx * turn, qy * turn, qz * turn, ...t];
  }

  static List<double> _rotation(double x, double y, double z) {
    final t = math.sqrt(x * x + y * y + z * z);
    if (t < 1e-12) return const [1, 0, 0, 0, 1, 0, 0, 0, 1];
    final (a, b, c) = (x / t, y / t, z / t);
    final s = math.sin(t), k = math.cos(t), v = 1 - k;
    return [
      k + a * a * v,
      a * b * v - c * s,
      a * c * v + b * s,
      a * b * v + c * s,
      k + b * b * v,
      b * c * v - a * s,
      a * c * v - b * s,
      b * c * v + a * s,
      k + c * c * v,
    ];
  }

  late final double _focal = math.exp(_v[6]);

  /// The lens, millimetres from the sheet's corner and above it.
  late final ({double x, double y, double z}) place = (
    x: -(_r[0] * _v[3] + _r[3] * _v[4] + _r[6] * _v[5]),
    y: -(_r[1] * _v[3] + _r[4] * _v[4] + _r[7] * _v[5]),
    z: -(_r[2] * _v[3] + _r[5] * _v[4] + _r[8] * _v[5]),
  );

  /// Where in the photo a point of the sheet is.
  Pt toPhoto(double x, double y) {
    final cx = _r[0] * x + _r[1] * y + _v[3];
    final cy = _r[3] * x + _r[4] * y + _v[4];
    final cz = _r[6] * x + _r[7] * y + _v[5];
    final u = cx / cz, v = cy / cz;
    final r = u * u + v * v;
    final f = _focal * (1 + r * (_v[7] + r * _v[8]));
    return (x: _middle.x + f * u, y: _middle.y + f * v);
  }

  /// The point of the sheet at a pixel.
  Pt toSheet(double px, double py) {
    final du = (px - _middle.x) / _focal, dv = (py - _middle.y) / _focal;
    var u = du, v = dv;
    for (var i = 0; i < 12; i++) {
      final r = u * u + v * v;
      final by = 1 + r * (_v[7] + r * _v[8]);
      u = du / by;
      v = dv / by;
    }
    final x = _r[0] * u + _r[3] * v + _r[6];
    final y = _r[1] * u + _r[4] * v + _r[7];
    final z = _r[2] * u + _r[5] * v + _r[8];
    final t = -place.z / z;
    return (x: place.x + x * t, y: place.y + y * t);
  }
}
