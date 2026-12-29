part of 'scene_render.dart';

/// Where the box of a cell is on a picture, in the terms of a view matrix.
class _CellView {
  double x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0;

  void look(CadMatrix m, CadScanCell c) {
    final lo = c.low, hi = c.high;
    final cx = (lo.x + hi.x) / 2, cy = (lo.y + hi.y) / 2;
    final cz = (lo.z + hi.z) / 2;
    final hx = (hi.x - lo.x) / 2, hy = (hi.y - lo.y) / 2;
    final hz = (hi.z - lo.z) / 2;
    x = m.a * cx + m.b * cy + m.c * cz + m.tx;
    y = m.d * cx + m.e * cy + m.f * cz + m.ty;
    z = m.g * cx + m.h * cy + m.i * cz + m.tz;
    rx = m.a.abs() * hx + m.b.abs() * hy + m.c.abs() * hz;
    ry = m.d.abs() * hx + m.e.abs() * hy + m.f.abs() * hz;
    rz = m.g.abs() * hx + m.h.abs() * hy + m.i.abs() * hz;
  }

  /// Whether any of it can be within [reach] of the box from [x0], [y0] to
  /// [x1], [y1] on a picture with its middle at [mx], [my].
  bool meets(
    double x0,
    double y0,
    double x1,
    double y1,
    double reach,
    double eye,
    double mx,
    double my,
  ) {
    if (eye == 0) {
      return x + rx >= x0 - reach &&
          x - rx <= x1 + reach &&
          y + ry >= y0 - reach &&
          y - ry <= y1 + reach;
    }
    if (z - rz > eye * _near) return false;
    if (z + rz > eye * _near) return true;
    final k = 1 / (1 - (z + rz) / eye), far = 1 / (1 - (z - rz) / eye);
    // Each side is furthest out at one of the two depths.
    double most(double v) => v * (v > 0 ? k : far);
    double least(double v) => v * (v > 0 ? far : k);
    return mx + most(x - mx + rx) >= x0 - reach &&
        mx + least(x - mx - rx) <= x1 + reach &&
        my + most(y - my + ry) >= y0 - reach &&
        my + least(y - my - ry) <= y1 + reach;
  }
}

/// Whether anything in [c] isn't cut away.
bool _isLeft(CadPast? past, CadScanCell c) =>
    past == null || past.within(c.low, c.high).$1 <= 0;

/// How many spacings the colours of a comparison go in front.
const _ahead = 0.75;

/// The colours of a scan, 0xRRGGBB, or the [plain] one it is drawn in
/// without. [marked] ones are halfway between the two.
class _Colors {
  _Colors(this.all, this.plain, this.marked)
    : _pixel = CadSceneRenderer._pack(plain);

  final Uint32List? all;
  final int plain;
  final bool marked;
  final int _pixel;

  int at(int i) {
    final c = all![i];
    return marked ? (c >> 1 & 0x7F7F7F) + (plain >> 1 & 0x7F7F7F) : c;
  }

  int pixel(int i) => all == null ? _pixel : CadSceneRenderer._pack(at(i));
}

extension on CadSceneRenderer {
  /// Draws the scans among the items [shown].
  void _scans(
    List<int> shown,
    int Function(int item, {bool lit}) color,
    bool Function(int item) isMarked,
    int most,
  ) {
    var first = 0, last = 0;
    for (final i in shown) {
      final item = scene.items[i];
      final p = item.primitive;
      if (p is! CadScanSkin) continue;
      _look(item);
      final m = _m * item.scanMatrix!;
      final past = item.scanPast;
      final own = color(i, lit: true);
      // A selected one shows its own colours through that of the selection.
      final colors = _Colors(p.scan.shades ?? p.scan.colors, own, isMarked(i));
      final view = _CellView();
      final cells = [
        for (final c in p.scan.cells)
          if (_isLeft(past, c) &&
              (view..look(m, c)).meets(
                0,
                0,
                _w.toDouble(),
                _h.toDouble(),
                4,
                _eye,
                _mx,
                _my,
              ))
            c,
      ];
      final faces = cells.fold(
        0,
        (n, c) => n + c.lastTriangle - c.firstTriangle,
      );
      if (faces > 0 && faces <= most && _style.isLit) {
        _surface(p.scan, m, cells, i + 1, colors, past);
      } else {
        _points(p.scan, m, cells, i + 1, colors, most, past);
        if (first == 0) first = i + 1;
        last = i + 1;
      }
    }
    if (first > 0) _edgesOfDepth(first, last);
  }

  void _points(
    CadScan scan,
    CadMatrix m,
    List<CadScanCell> cells,
    int id,
    _Colors colors,
    int most,
    CadPast? past,
  ) {
    final p = scan.points;
    final scale = math.sqrt(m.a * m.a + m.b * m.b + m.c * m.c);
    final apart = scan.spacing * scale;
    // Lines drawn on what was scanned lie in among its points: they go in
    // front of them. Colours that say how far it is from a part have to show
    // where it is just inside of that.
    final back = (scan.shades == null ? 2 : -_ahead) * apart;
    final total = cells.fold(0, (n, c) => n + c.end - c.start);
    final share = total <= most ? 1.0 : most / total;
    final depth = _depth, out = _out, ids = _ids, w = _w, h = _h;
    final eye = _eye, mx = _mx, my = _my, near = eye * _near;
    final ma = m.a, mb = m.b, mc = m.c, mtx = m.tx;
    final md = m.d, me = m.e, mf = m.f, mty = m.ty;
    final mg = m.g, mh = m.h, mi = m.i, mtz = m.tz;
    // Those of a surface show its sides, as its triangles would.
    final lights = scan.triangles != null && _style.isLit
        ? _lightOf(m, scan.normals, _lamp)
        : null;
    final tones = _tonesFor(colors.plain);
    final view = _CellView();
    for (final c in cells) {
      // How far apart they are on the picture, at the near side.
      var here = apart;
      if (eye > 0) {
        view.look(m, c);
        here /= 1 - math.min(near, view.z + view.rz) / eye;
      }
      // More than two to a pixel each way show nothing new.
      final part = math.min(share, math.max(4 * here * here, 1e-4));
      final n = ((c.end - c.start) * part).ceil();
      // Larger than that, as they are not in rows and leave gaps.
      final wide = (here / math.sqrt(part) * 2).ceil();
      final size = math.max(_line, math.min(12 * _line, wide));
      final shift = size / 2;
      final end = (c.start + n) * 3;
      for (var i = c.start * 3; i < end; i += 3) {
        final x = p[i], y = p[i + 1], z = p[i + 2];
        if (past != null && past(x, y, z) > 0) continue;
        var sx = ma * x + mb * y + mc * z + mtx;
        var sy = md * x + me * y + mf * z + mty;
        var sz = mg * x + mh * y + mi * z + mtz;
        if (eye > 0) {
          if (sz > near) continue;
          final k = 1 / (1 - sz / eye);
          sx = mx + (sx - mx) * k;
          sy = my + (sy - my) * k;
          sz *= k;
        }
        sz -= back;
        sx -= shift;
        sy -= shift;
        if (sx <= -size || sy <= -size || sx >= w || sy >= h) continue;
        final x0 = (sx + size).round() - size, y0 = (sy + size).round() - size;
        final int color;
        if (lights == null) {
          color = colors.pixel(i ~/ 3);
        } else {
          final light = lights(i);
          color = colors.all == null
              ? tones[CadSceneRenderer._tone(light)]
              : CadSceneRenderer._pack(_dimmed(colors.at(i ~/ 3), light));
        }
        for (var j = y0 < 0 ? 0 : y0; j < y0 + size && j < h; j++) {
          final row = j * w;
          for (var k = x0 < 0 ? 0 : x0; k < x0 + size && k < w; k++) {
            final at = row + k;
            if (sz <= depth[at]) continue;
            depth[at] = sz;
            out[at] = color;
            ids[at] = id;
          }
        }
      }
    }
  }

  /// Darkens points of the scans from [first] to [last] that are behind
  /// their neighbours on the picture. Points have no sides to light, and
  /// without this they are a flat cloud.
  void _edgesOfDepth(int first, int last) {
    final depth = _depth, out = _out, ids = _ids, w = _w, h = _h;
    final step = 2 * _line;
    final reach = 1 / (40 * _line);
    for (var y = 0; y < h; y++) {
      final row = y * w;
      for (var x = 0; x < w; x++) {
        final at = row + x, id = ids[at];
        if (id < first || id > last) continue;
        final d = depth[at];
        var behind = 0.0;
        // A slope that goes back as fast as across is no edge.
        if (x >= step) behind += _over45(depth[at - step] - d - step, reach);
        if (x + step < w) {
          behind += _over45(depth[at + step] - d - step, reach);
        }
        if (y >= step) {
          behind += _over45(depth[at - step * w] - d - step, reach);
        }
        if (y + step < h) {
          behind += _over45(depth[at + step * w] - d - step, reach);
        }
        if (behind == 0) continue;
        final k = (256 * (1 - 0.18 * behind)).toInt();
        final c = out[at];
        out[at] =
            c & 0xFF000000 |
            ((c & 0xFF) * k >> 8) |
            ((c >> 8 & 0xFF) * k >> 8) << 8 |
            ((c >> 16 & 0xFF) * k >> 8) << 16;
      }
    }
  }

  static double _over45(double d, double reach) =>
      d <= 0 ? 0 : (d * reach >= 1 ? 1 : d * reach);

  /// How bright a surface seen by [m] is, by where in [n] the direction it
  /// faces starts.
  static double Function(int i) _lightOf(
    CadMatrix m,
    Float32List n,
    CadSeenLight lamp,
  ) {
    final k = 1 / math.sqrt(m.a * m.a + m.b * m.b + m.c * m.c);
    final a = m.a * k, b = m.b * k, c = m.c * k;
    final d = -m.d * k, e = -m.e * k, f = -m.f * k;
    final g = m.g * k, h = m.h * k, j = m.i * k;
    return (i) {
      final x = n[i], y = n[i + 1], z = n[i + 2];
      final vx = a * x + b * y + c * z, vy = d * x + e * y + f * z;
      final vz = g * x + h * y + j * z;
      return vz < 0 ? lamp.on(-vx, -vy, -vz) : lamp.on(vx, vy, vz);
    };
  }

  /// [color] in this [light], but less so than a part: the colours of a scan
  /// have the light of the day in them already.
  static int _dimmed(int color, double light) {
    final k = (256 * (0.45 + 0.75 * light)).toInt();
    int part(int c) => c * k > 0xFFFF ? 255 : c * k >> 8;
    return part(color >> 16 & 0xFF) << 16 |
        part(color >> 8 & 0xFF) << 8 |
        part(color & 0xFF);
  }

  void _surface(
    CadScan scan,
    CadMatrix m,
    List<CadScanCell> cells,
    int id,
    _Colors colors,
    CadPast? past,
  ) {
    final p = scan.points, count = p.length;
    if (_scanView.length < count) _scanView = Float64List(count);
    if (_scanLight.length < count ~/ 3) _scanLight = Float32List(count ~/ 3);
    final v = _scanView, lights = _scanLight;
    final light = _lightOf(m, scan.normals, _lamp);
    final near = _eye * _near;
    final ahead = scan.shades == null
        ? 0.0
        : _ahead * scan.spacing * math.sqrt(m.a * m.a + m.b * m.b + m.c * m.c);
    for (var i = 0; i < count; i += 3) {
      final x = p[i], y = p[i + 1], z = p[i + 2];
      v[i] = m.a * x + m.b * y + m.c * z + m.tx;
      v[i + 1] = m.d * x + m.e * y + m.f * z + m.ty;
      final depth = v[i + 2] = m.g * x + m.h * y + m.i * z + m.tz + ahead;
      if (_eye > 0) {
        if (depth > near) {
          v[i + 2] = double.infinity;
        } else {
          _divide(v, i);
        }
      }
      if (past != null && past(x, y, z) > 0) v[i + 2] = double.infinity;
      lights[i ~/ 3] = light(i);
    }
    final t = scan.triangles!;
    final all = colors.all;
    final tones = _tonesFor(colors.plain);
    final corners = _view;
    _view = v;
    _cut = false;
    for (final c in cells) {
      for (var i = c.firstTriangle * 3; i < c.lastTriangle * 3; i += 3) {
        final a = t[i], b = t[i + 1], e = t[i + 2];
        // Those this near the eye are left out, and those cut away.
        if (v[a * 3 + 2] + v[b * 3 + 2] + v[e * 3 + 2] == double.infinity) {
          continue;
        }
        final sa = lights[a], sb = lights[b], sc = lights[e];
        final int pixel;
        if (all == null) {
          pixel = tones[CadSceneRenderer._tone((sa + sb + sc) / 3)];
        } else {
          final ca = colors.at(a), cb = colors.at(b), cc = colors.at(e);
          int part(int shift) =>
              ((ca >> shift & 0xFF) +
                  (cb >> shift & 0xFF) +
                  (cc >> shift & 0xFF)) ~/
              3;
          pixel = CadSceneRenderer._pack(
            _dimmed(
              part(16) << 16 | part(8) << 8 | part(0),
              (sa + sb + sc) / 3,
            ),
          );
        }
        _triangle(
          a * 3,
          b * 3,
          e * 3,
          id,
          pixel,
          tones: all == null ? tones : null,
          sa: sa,
          sb: sb,
          sc: sc,
        );
      }
    }
    _view = corners;
  }
}

extension on CadSceneImage {
  /// What of [scan] is at a pixel, seen by [m].
  CadSceneHit? _pickScan(
    CadSceneItem item,
    CadScan scan,
    CadMatrix m,
    int px,
    int py,
  ) {
    final eye = _eye ?? 0;
    final x = px + 0.5, y = py + 0.5;
    final mx = _mx, my = _my;
    final o = _scene.origin;
    final place = (item.moved ?? CadMatrix.identity) * item.scanMatrix!;
    final p = scan.points;
    CadVec3 corner(int i) => CadVec3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
    CadVec3 world(CadVec3 q) => place.map(q) + o;
    final past = item.scanPast;
    CadVec3? seen(int i) {
      if (past != null && past(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]) > 0) {
        return null;
      }
      final q = m.map(corner(i));
      if (eye == 0) return q;
      if (q.z > eye * _near) return null;
      final k = 1 / (1 - q.z / eye);
      return CadVec3(mx + (q.x - mx) * k, my + (q.y - my) * k, q.z * k);
    }

    final view = _CellView();
    final depth = depthAt(px, py);
    Iterable<CadScanCell> near(double reach) => scan.cells.where(
      (c) => (view..look(m, c)).meets(x, y, x, y, reach, eye, mx, my),
    );

    if (scan.triangles case final t?) {
      (int, CadVec3)? best;
      var bestZ = double.negativeInfinity;
      for (final c in near(1)) {
        for (var i = c.firstTriangle; i < c.lastTriangle; i++) {
          final a = seen(t[i * 3]), b = seen(t[i * 3 + 1]);
          final e = seen(t[i * 3 + 2]);
          if (a == null || b == null || e == null) continue;
          final area = (b.x - a.x) * (e.y - a.y) - (b.y - a.y) * (e.x - a.x);
          if (area == 0) continue;
          final v = ((x - a.x) * (e.y - a.y) - (y - a.y) * (e.x - a.x)) / area;
          final w = ((b.x - a.x) * (y - a.y) - (b.y - a.y) * (x - a.x)) / area;
          const slack = -1e-6;
          if (v < slack || w < slack || 1 - v - w < slack) continue;
          final z = a.z + (b.z - a.z) * v + (e.z - a.z) * w;
          if (z <= bestZ) continue;
          bestZ = z;
          best = (i, CadVec3(1 - v - w, v, w));
        }
      }
      if (best case (final i, final share)?) {
        // Halfway on the picture isn't halfway along in perspective: weigh
        // each corner by how near the eye it is.
        double weight(int c) =>
            eye == 0 ? 1 : 1 / (1 - m.map(corner(t[i * 3 + c])).z / eye);
        final u = share.x * weight(0), v = share.y * weight(1);
        final w = share.z * weight(2), k = 1 / (u + v + w);
        final a = world(corner(t[i * 3])), b = world(corner(t[i * 3 + 1]));
        final c = world(corner(t[i * 3 + 2]));
        final point = a * (u * k) + b * (v * k) + c * (w * k);
        final n = (b - a).cross(c - a).normalized();
        final back = _view.inverted();
        final to = eye == 0
            ? back.mapVector(const CadVec3(0, 0, 1))
            : back.map(CadVec3(mx, my, eye)) + o - point;
        return CadSceneHit(
          item: item,
          point: point,
          normal: n * (n.dot(to) < 0 ? -1 : 1),
          triangle: (a, b, c),
        );
      }
    }

    // The point drawn there: of those nearest to the pixel, the one at the
    // depth it has.
    const reach = 12.0;
    int? best;
    var bestAway = double.infinity;
    for (final c in near(reach)) {
      for (var i = c.start; i < c.end; i++) {
        final q = seen(i);
        if (q == null) continue;
        final dx = q.x - x, dy = q.y - y;
        final away = dx * dx + dy * dy;
        if (away > reach * reach) continue;
        final dz = q.z - depth;
        final all = away + dz * dz;
        if (all >= bestAway) continue;
        bestAway = all;
        best = i;
      }
    }
    return best == null
        ? null
        : CadSceneHit(item: item, point: world(corner(best)), scanPoint: best);
  }
}
