import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'display_list.dart';
import 'scene.dart';
import 'shade.dart';
import 'transform.dart';

/// How a scene is coloured, as 0xRRGGBB.
class CadSceneColors {
  const CadSceneColors({
    this.foreground = 0xFFFFFF,
    this.background = 0,
    this.selected = 0x2F8CFF,
  });

  /// For what the drawing gives colour 7.
  final int foreground;

  /// What hidden-line views fill faces with.
  final int background;
  final int selected;
}

/// A finished picture from [CadSceneRenderer].
class CadSceneImage {
  CadSceneImage._(this.width, this.height, this.pixels, this._depth, this._ids);

  final int width, height;

  /// RGBA bytes (alpha premultiplied), row by row from the top. Clear where
  /// there is nothing.
  final Uint8List pixels;

  final Float32List _depth;
  final Int32List _ids;

  /// How far towards the viewer the nearest face is at a pixel, in pixels;
  /// negative infinity where there is none.
  double depthAt(int x, int y) => x < 0 || y < 0 || x >= width || y >= height
      ? double.negativeInfinity
      : _depth[y * width + x];

  /// The index of the item seen nearest to a pixel, at most [reach] pixels
  /// away, or null.
  int? itemAt(double x, double y, {double reach = 0}) {
    final r = reach.ceil();
    int? best;
    var bestAway = double.infinity;
    final cx = x.floor(), cy = y.floor();
    for (var j = math.max(0, cy - r); j <= math.min(height - 1, cy + r); j++) {
      for (var i = math.max(0, cx - r); i <= math.min(width - 1, cx + r); i++) {
        final id = _ids[j * width + i];
        if (id == 0) continue;
        final dx = i - cx, dy = j - cy;
        final away = (dx * dx + dy * dy).toDouble();
        if (away < bestAway && away <= r * r) {
          bestAway = away;
          best = id - 1;
        }
      }
    }
    return best;
  }
}

/// Draws a [CadScene] from any direction with what is behind something else
/// covered, in plain Dart: no GPU, so it is the same on every platform.
///
/// It keeps its buffers from one picture to the next, so a [CadSceneImage]
/// can only be asked about depth and items until the next one is drawn.
class CadSceneRenderer {
  CadSceneRenderer(this.scene);

  final CadScene scene;

  Float32List _depth = Float32List(0);
  Int32List _ids = Int32List(0);
  late final _view = Float64List(scene.corners.length);

  late Uint32List _out;
  late CadMatrix _m;
  int _w = 0, _h = 0, _line = 1;

  /// A picture of [width] by [height] pixels.
  ///
  /// [view] takes the scene's coordinates to pixels from the top left
  /// corner, X right and Y down, and Z, in the same measure, towards the
  /// viewer.
  ///
  /// [visible] and [selected] say so for each item of the scene; null means
  /// all of them, and none. Lines are [lineWidth] pixels wide.
  CadSceneImage render(
    CadMatrix view,
    int width,
    int height, {
    CadViewStyle style = CadViewStyle.shadedWithEdges,
    CadSceneColors colors = const CadSceneColors(),
    Uint8List? visible,
    Uint8List? selected,
    int lineWidth = 1,
  }) {
    final n = width * height;
    if (_depth.length != n) {
      _depth = Float32List(n);
      _ids = Int32List(n);
    } else {
      _ids.fillRange(0, n, 0);
    }
    _depth.fillRange(0, n, double.negativeInfinity);
    _out = Uint32List(n);
    _m = view;
    _w = width;
    _h = height;
    _line = lineWidth;

    final items = scene.items;
    final shown = <int>[
      for (var i = 0; i < items.length; i++)
        if ((visible == null || visible[i] != 0) && _onPicture(items[i])) i,
    ];
    bool isSelected(int i) => selected != null && selected[i] != 0;
    int color(int i, {bool lit = false}) {
      if (isSelected(i)) return colors.selected;
      final c = items[i].primitive.color;
      // The foreground is white on a dark screen and black on paper, and
      // neither shades: a light grey does for both.
      if (c < 0) return lit ? 0xC0C0C0 : colors.foreground;
      return c & 0xFFFFFF;
    }

    final faces = style != CadViewStyle.wireframe;
    final lit =
        style == CadViewStyle.shaded || style == CadViewStyle.shadedWithEdges;
    for (final i in shown) {
      final item = items[i];
      final (c0, c1) = item.corners;
      if (c0 == c1) continue;
      if (item.primitive is CadSkin) {
        if (!faces) continue;
        _project(c0, c1);
        if (lit) {
          _shaded(item, i + 1, color(i, lit: true));
        } else {
          _flat(item, i + 1, _pack(colors.background));
        }
      }
    }
    // Flat areas after the parts they may lie on, those at the back first.
    for (final through in [false, true]) {
      for (final i in shown) {
        final item = items[i];
        final p = item.primitive;
        if (p is! CadFill || p is CadSkin) continue;
        final tint =
            p.color == foregroundTranslucent ||
            p.color > 0 && p.color & translucentBit != 0;
        final alpha =
            ((tint ? 0.25 : 1) * p.opacity * 256) ~/ CadOpacity.opaque;
        final translucent = alpha < 256;
        if (translucent != through) continue;
        final (c0, c1) = item.corners;
        _project(c0, c1);
        _area(item, i + 1, _pack(color(i)), alpha: alpha, behind: p.behind);
      }
    }
    for (final i in shown) {
      final item = items[i];
      final (l0, l1) = item.lines;
      if (l0 == l1) continue;
      if (item.ofPart && style == CadViewStyle.shaded && !isSelected(i)) {
        continue;
      }
      var c = color(i);
      // Edges would be lost against faces of their own colour.
      if (item.ofPart && lit && !isSelected(i)) {
        c = _darker(color(i, lit: true));
      }
      _lines(l0, l1, i + 1, _pack(c), hide: faces);
    }
    return CadSceneImage._(
      width,
      height,
      _out.buffer.asUint8List(),
      _depth,
      _ids,
    );
  }

  /// Half the size of [big], each pixel the average of four, for smooth
  /// edges: draw at twice the size and [CadSceneImage.pixels] of that here.
  static Uint8List halved(Uint8List big, int width, int height) {
    final from = Uint32List.sublistView(big);
    final to = Uint32List(width * height);
    for (var y = 0, at = 0; y < height; y++) {
      var a = y * 4 * width, b = a + width * 2;
      for (var x = 0; x < width; x++, at++, a += 2, b += 2) {
        final p = from[a], q = from[a + 1], r = from[b], s = from[b + 1];
        if (p == q && p == r && p == s) {
          to[at] = p;
          continue;
        }
        // Two channels at a time, with room for their sums between them.
        const mask = 0x00FF00FF;
        final low = (p & mask) + (q & mask) + (r & mask) + (s & mask);
        final high =
            (p >>> 8 & mask) +
            (q >>> 8 & mask) +
            (r >>> 8 & mask) +
            (s >>> 8 & mask);
        to[at] =
            (low + 0x00020002) >>> 2 & mask |
            ((high + 0x00020002) >>> 2 & mask) << 8;
      }
    }
    return to.buffer.asUint8List();
  }

  bool _onPicture(CadSceneItem i) {
    // An endless line has no box.
    if (i.isEmpty) return i.lines.$1 != i.lines.$2;
    final c = (i.low + i.high) * 0.5, r = (i.high - i.low) * 0.5;
    final x = _m.mapX(c.x, c.y, c.z), y = _m.mapY(c.x, c.y, c.z);
    final rx = _m.a.abs() * r.x + _m.b.abs() * r.y + _m.c.abs() * r.z + 2;
    final ry = _m.d.abs() * r.x + _m.e.abs() * r.y + _m.f.abs() * r.z + 2;
    return x + rx >= 0 && x - rx <= _w && y + ry >= 0 && y - ry <= _h;
  }

  void _project(int from, int to) {
    final p = scene.corners, v = _view, m = _m;
    for (var i = from * 3; i < to * 3; i += 3) {
      final x = p[i], y = p[i + 1], z = p[i + 2];
      v[i] = m.a * x + m.b * y + m.c * z + m.tx;
      v[i + 1] = m.d * x + m.e * y + m.f * z + m.ty;
      v[i + 2] = m.g * x + m.h * y + m.i * z + m.tz;
    }
  }

  /// 0xRRGGBB as the bytes R, G, B, 255.
  static int _pack(int c) =>
      0xFF000000 | (c & 0xFF) << 16 | c & 0xFF00 | c >> 16 & 0xFF;

  static int _darker(int c) =>
      (c >> 16 & 0xFF) * 3 ~/ 10 << 16 |
      (c >> 8 & 0xFF) * 3 ~/ 10 << 8 |
      (c & 0xFF) * 3 ~/ 10;

  void _flat(CadSceneItem item, int id, int pixel) {
    final (f0, f1) = item.faces;
    final f = scene.faces;
    for (var i = f0 * 3; i < f1 * 3; i += 3) {
      _triangle(f[i] * 3, f[i + 1] * 3, f[i + 2] * 3, id, pixel);
    }
  }

  void _shaded(CadSceneItem item, int id, int color) {
    final (f0, f1) = item.faces;
    final f = scene.faces, n = scene.normals, m = _m;
    final size = math.sqrt(m.a * m.a + m.b * m.b + m.c * m.c);
    // Rows of the turn from the scene to right, up and towards the viewer.
    final k = 1 / size;
    final xa = m.a * k, xb = m.b * k, xc = m.c * k;
    final ya = -m.d * k, yb = -m.e * k, yc = -m.f * k;
    final za = m.g * k, zb = m.h * k, zc = m.i * k;
    double light(int i) {
      final x = n[i], y = n[i + 1], z = n[i + 2];
      final vx = xa * x + xb * y + xc * z;
      final vy = ya * x + yb * y + yc * z;
      final vz = za * x + zb * y + zc * z;
      return vz < 0
          ? faceBrightness(-vx, -vy, -vz)
          : faceBrightness(vx, vy, vz);
    }

    final r = color >> 16 & 0xFF, g = color >> 8 & 0xFF, b = color & 0xFF;
    for (var i = f0 * 3; i < f1 * 3; i += 3) {
      final at = i * 3;
      final s0 = light(at), s1 = light(at + 3), s2 = light(at + 6);
      final low = math.min(s0, math.min(s1, s2));
      final high = math.max(s0, math.max(s1, s2));
      if (high - low < 1 / 128) {
        final s = (s0 + s1 + s2) / 3;
        final pixel =
            0xFF000000 |
            (b * s).round() << 16 |
            (g * s).round() << 8 |
            (r * s).round();
        _triangle(f[i] * 3, f[i + 1] * 3, f[i + 2] * 3, id, pixel);
      } else {
        _triangle(
          f[i] * 3,
          f[i + 1] * 3,
          f[i + 2] * 3,
          id,
          0xFF000000 | b << 16 | g << 8 | r,
          light: true,
          sa: s0,
          sb: s1,
          sc: s2,
        );
      }
    }
  }

  /// How far back faces go for the lines that lie on them to show, given how
  /// steep they are.
  double _back(double dzdx, double dzdy) =>
      math.min(24.0, math.max(dzdx.abs(), dzdy.abs())) * _line + 0.25;

  /// Fills the triangle at [a], [b] and [c] in [_view] with [pixel], or with
  /// its colour times the [light] at each corner.
  void _triangle(
    int a,
    int b,
    int c,
    int id,
    int pixel, {
    bool light = false,
    double sa = 1,
    double sb = 1,
    double sc = 1,
  }) {
    final v = _view;
    // From top to bottom.
    if (v[b + 1] < v[a + 1]) {
      (a, b) = (b, a);
      (sa, sb) = (sb, sa);
    }
    if (v[c + 1] < v[a + 1]) {
      (a, c) = (c, a);
      (sa, sc) = (sc, sa);
    }
    if (v[c + 1] < v[b + 1]) {
      (b, c) = (c, b);
      (sb, sc) = (sc, sb);
    }
    final ax = v[a], ay = v[a + 1], az = v[a + 2];
    final bx = v[b], by = v[b + 1], bz = v[b + 2];
    final cx = v[c], cy = v[c + 1], cz = v[c + 2];
    final y0 = math.max(0, (ay - 0.5).ceil());
    final y1 = math.min(_h - 1, (cy - 0.5).ceil() - 1);
    if (y0 > y1) return;
    final area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
    if (area.abs() < 1e-9) return;
    // How depth and light change across and down.
    final k = 1 / area;
    final p = (cy - ay) * k, q = (by - ay) * k;
    final s = (cx - ax) * k, t = (bx - ax) * k;
    final dzdx = (bz - az) * p - (cz - az) * q;
    final dzdy = (cz - az) * t - (bz - az) * s;
    final z0 = az - _back(dzdx, dzdy);
    final dsdx = light ? (sb - sa) * p - (sc - sa) * q : 0.0;
    final dsdy = light ? (sc - sa) * t - (sb - sa) * s : 0.0;
    final red = pixel & 0xFF, green = pixel >> 8 & 0xFF;
    final blue = pixel >> 16 & 0xFF;

    final long = (cx - ax) / (cy - ay);
    final top = by > ay ? (bx - ax) / (by - ay) : 0.0;
    final bottom = cy > by ? (cx - bx) / (cy - by) : 0.0;
    final depth = _depth, out = _out, ids = _ids, w = _w;
    for (var y = y0; y <= y1; y++) {
      final py = y + 0.5;
      var left = ax + (py - ay) * long;
      var right = py < by ? ax + (py - ay) * top : bx + (py - by) * bottom;
      if (left > right) (left, right) = (right, left);
      final x0 = left < 0.5 ? 0 : (left - 0.5).ceil();
      final x1 = right > w ? w : (right - 0.5).ceil();
      if (x0 >= x1) continue;
      final dx = x0 + 0.5 - ax, dy = py - ay;
      var z = z0 + dzdx * dx + dzdy * dy;
      final row = y * w;
      if (!light) {
        for (var i = row + x0; i < row + x1; i++, z += dzdx) {
          if (z > depth[i]) {
            depth[i] = z;
            out[i] = pixel;
            ids[i] = id;
          }
        }
        continue;
      }
      var s = sa + dsdx * dx + dsdy * dy;
      for (var i = row + x0; i < row + x1; i++, z += dzdx, s += dsdx) {
        if (z > depth[i]) {
          depth[i] = z;
          // Just off the corners it can be a hair out of range.
          final l = s < 0
              ? 0.0
              : s > 1
              ? 1.0
              : s;
          out[i] =
              0xFF000000 |
              (blue * l).toInt() << 16 |
              (green * l).toInt() << 8 |
              (red * l).toInt();
          ids[i] = id;
        }
      }
    }
  }

  /// Where the sides of an area cross each row of pixels.
  final _crossings = <List<double>>[];

  void _area(
    CadSceneItem item,
    int id,
    int pixel, {
    required int alpha,
    required bool behind,
  }) {
    final (r0, r1) = item.rings;
    final v = _view, rings = scene.rings;
    // Its plane, from the turn all its corners make.
    var nx = 0.0, ny = 0.0, nz = 0.0;
    var low = double.infinity, high = double.negativeInfinity;
    for (var r = r0; r < r1; r++) {
      final from = rings[r * 2] * 3, to = rings[r * 2 + 1] * 3;
      var x = 0.0, y = 0.0, z = 0.0;
      for (var i = from, j = to - 3; i < to; j = i, i += 3) {
        x += (v[j + 1] - v[i + 1]) * (v[j + 2] + v[i + 2]);
        y += (v[j + 2] - v[i + 2]) * (v[j] + v[i]);
        z += (v[j] - v[i]) * (v[j + 1] + v[i + 1]);
        low = math.min(low, v[i + 1]);
        high = math.max(high, v[i + 1]);
      }
      // Rings run either way round.
      if (x * nx + y * ny + z * nz < 0) {
        x = -x;
        y = -y;
        z = -z;
      }
      nx += x;
      ny += y;
      nz += z;
    }
    final size = math.sqrt(nx * nx + ny * ny + nz * nz);
    // Edge on it shows nothing.
    if (r0 == r1 || nz.abs() <= 1e-6 * size) return;
    final y0 = math.max(0, (low - 0.5).ceil());
    final y1 = math.min(_h - 1, (high - 0.5).ceil() - 1);
    if (y0 > y1) return;
    while (_crossings.length <= y1 - y0) {
      _crossings.add([]);
    }
    for (var r = r0; r < r1; r++) {
      final from = rings[r * 2] * 3, to = rings[r * 2 + 1] * 3;
      for (var i = from, j = to - 3; i < to; j = i, i += 3) {
        var (a, b) = (i, j);
        if (v[a + 1] > v[b + 1]) (a, b) = (b, a);
        final ay = v[a + 1], by = v[b + 1];
        final first = math.max(y0, (ay - 0.5).ceil());
        final last = math.min(y1, (by - 0.5).ceil() - 1);
        if (first > last) continue;
        final step = (v[b] - v[a]) / (by - ay);
        for (var y = first; y <= last; y++) {
          _crossings[y - y0].add(v[a] + (y + 0.5 - ay) * step);
        }
      }
    }
    final dzdx = -nx / nz, dzdy = -ny / nz;
    final at = rings[r0 * 2] * 3;
    final back = _back(dzdx, dzdy) * (behind ? 1.5 : 1);
    final z0 =
        v[at + 2] - back - (v[at] - 0.5) * dzdx - (v[at + 1] - 0.5) * dzdy;
    // Areas in one plane go in the drawing's order, give or take rounding.
    const slack = 0.02;
    final depth = _depth, out = _out, ids = _ids, w = _w;
    for (var y = y0; y <= y1; y++) {
      final xs = _crossings[y - y0];
      xs.sort();
      for (var c = 0; c + 1 < xs.length; c += 2) {
        final x0 = xs[c] < 0.5 ? 0 : (xs[c] - 0.5).ceil();
        final x1 = xs[c + 1] > w ? w : (xs[c + 1] - 0.5).ceil();
        for (var x = x0; x < x1; x++) {
          final z = z0 + dzdx * x + dzdy * y;
          final i = y * w + x;
          if (z + slack < depth[i]) continue;
          if (alpha < 256) {
            out[i] = _over(pixel, out[i], alpha);
            if (ids[i] == 0) ids[i] = id;
          } else {
            depth[i] = z;
            out[i] = pixel;
            ids[i] = id;
          }
        }
      }
      xs.clear();
    }
  }

  /// The opaque [top] over [under], at [alpha] of 256.
  static int _over(int top, int under, int alpha) {
    const mask = 0x00FF00FF;
    final rest = 256 - alpha;
    // In two goes, as 32 bits don't hold the products of both channels
    // on the web.
    int two(int a, int b) =>
        ((a & 0xFF) * alpha + (b & 0xFF) * rest) >> 8 |
        ((a >> 16) * alpha + (b >> 16) * rest) >> 8 << 16;
    return two(top & mask, under & mask) |
        two(top >>> 8 & mask, under >>> 8 & mask) << 8;
  }

  void _lines(int from, int to, int id, int pixel, {required bool hide}) {
    final l = scene.lines, m = _m;
    final depth = _depth, out = _out, ids = _ids, w = _w, h = _h;
    final wide = _line;
    final shift = (wide - 1) / 2;
    for (var i = from * 6; i < to * 6; i += 6) {
      final px = l[i], py = l[i + 1], pz = l[i + 2];
      final qx = l[i + 3], qy = l[i + 4], qz = l[i + 5];
      final ax = m.a * px + m.b * py + m.c * pz + m.tx - shift;
      final ay = m.d * px + m.e * py + m.f * pz + m.ty - shift;
      final az = m.g * px + m.h * py + m.i * pz + m.tz;
      final dx = m.a * qx + m.b * qy + m.c * qz + m.tx - shift - ax;
      final dy = m.d * qx + m.e * qy + m.f * qz + m.ty - shift - ay;
      final dz = m.g * qx + m.h * qy + m.i * qz + m.tz - az;
      // The part of it on the picture.
      var t0 = 0.0, t1 = 1.0;
      if (dx == 0) {
        if (ax < -wide || ax > w) continue;
      } else {
        final p = (-wide - ax) / dx, q = (w - ax) / dx;
        t0 = math.max(t0, math.min(p, q));
        t1 = math.min(t1, math.max(p, q));
      }
      if (dy == 0) {
        if (ay < -wide || ay > h) continue;
      } else {
        final p = (-wide - ay) / dy, q = (h - ay) / dy;
        t0 = math.max(t0, math.min(p, q));
        t1 = math.min(t1, math.max(p, q));
      }
      if (!(t0 <= t1)) continue;
      final steps = (math.max(dx.abs(), dy.abs()) * (t1 - t0)).ceil();
      final k = steps == 0 ? 0.0 : (t1 - t0) / steps;
      var x = ax + dx * t0, y = ay + dy * t0, z = az + dz * t0;
      final sx = dx * k, sy = dy * k, sz = dz * k;
      for (var s = 0; s <= steps; s++, x += sx, y += sy, z += sz) {
        final x0 = x.floor(), y0 = y.floor();
        for (var j = y0; j < y0 + wide; j++) {
          if (j < 0 || j >= h) continue;
          for (var i = x0; i < x0 + wide; i++) {
            if (i < 0 || i >= w) continue;
            final at = j * w + i;
            if (hide && z < depth[at]) continue;
            out[at] = pixel;
            ids[at] = id;
          }
        }
      }
    }
  }
}
