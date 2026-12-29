import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'display_list.dart';
import 'light.dart';
import 'scene.dart';
import 'transform.dart';

part 'scan_render.dart';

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

/// Something to point out on top of a scene, in the coordinates of the
/// drawing: a face about to be chosen, an axis, where two parts clash.
class CadSceneMark {
  const CadSceneMark({
    this.triangles = const [],
    this.lines = const [],
    required this.color,
    this.colors,
    this.opacity = 0.4,
    this.lineWidth = 2,
    this.through = false,
  });

  /// Three corners each.
  final List<CadVec3> triangles;

  /// Two ends each.
  final List<CadVec3> lines;

  /// 0xRRGGBB.
  final int color;

  /// One for each of the [triangles], in place of [color].
  final List<int>? colors;

  /// Of the [triangles], up to 1.
  final double opacity;

  /// How many times as wide as other lines.
  final int lineWidth;

  /// Whether it shows through what is in front of it.
  final bool through;
}

/// What [CadSceneImage.pick] found.
class CadSceneHit {
  const CadSceneHit({
    required this.item,
    required this.point,
    this.normal,
    this.face,
    this.triangle,
    this.line,
    this.scanPoint,
  });

  final CadSceneItem item;

  /// Where, in the coordinates of the drawing: on the face, or on the line
  /// nearest to where was asked.
  final CadVec3 point;

  /// Which way the face faces, of its two sides the one that shows. A unit
  /// vector; null for a line.
  final CadVec3? normal;

  /// The index of the triangle in [CadScene.faces], in threes; null for a
  /// line, a filled area or a scan.
  final int? face;

  /// The corners of that triangle.
  final (CadVec3, CadVec3, CadVec3)? triangle;

  /// The ends of the line; null for a face.
  final (CadVec3, CadVec3)? line;

  /// The index of the point in [CadScan.points]; null for anything but a
  /// scan of points alone.
  final int? scanPoint;

  /// The block reference it is part of; null in model space itself.
  CadPlace? get place => item.place;
}

/// How near to the eye things are still drawn, as a share of the way there
/// from the target.
const _near = 0.98;

/// A finished picture from [CadSceneRenderer].
class CadSceneImage {
  CadSceneImage._(
    this.width,
    this.height,
    this.pixels,
    this._depth,
    this._ids,
    this._scene,
    this._view,
    this._eye,
    this._mx,
    this._my,
  );

  final CadScene _scene;
  final CadMatrix _view;
  final double? _eye;

  /// The pixel the eye is straight before.
  final double _mx, _my;

  final int width, height;

  /// RGBA bytes (alpha premultiplied), row by row from the top. Clear where
  /// there is nothing.
  final Uint8List pixels;

  final Float32List _depth;
  final Int32List _ids;

  /// How far towards the viewer the nearest face is at a pixel, in pixels;
  /// negative infinity where there is none. In perspective this is divided,
  /// as the distances across are, by how far from the eye it is.
  double depthAt(int x, int y) => x < 0 || y < 0 || x >= width || y >= height
      ? double.negativeInfinity
      : _depth[y * width + x];

  /// The index of the item seen nearest to a pixel, at most [reach] pixels
  /// away, or null.
  int? itemAt(double x, double y, {double reach = 0}) =>
      _nearest(x, y, reach, false)?.$1;

  /// What is seen nearest to a pixel, at most [reach] pixels away: the
  /// triangle of a part there, or the line. With [lines], a line within
  /// reach goes before the face it is on.
  CadSceneHit? pick(
    double x,
    double y, {
    double reach = 0,
    bool lines = false,
  }) {
    final near =
        (lines ? _nearest(x, y, reach, true) : null) ??
        _nearest(x, y, reach, false);
    if (near == null) return null;
    final (index, px, py) = near;
    final item = _scene.items[index];
    final moved = item.moved ?? CadMatrix.identity;
    final m = _view * moved;
    final o = _scene.origin;
    CadVec3 world(CadVec3 p) => moved.map(p) + o;
    CadVec3 corner(Float64List from, int i) =>
        CadVec3(from[i * 3], from[i * 3 + 1], from[i * 3 + 2]);

    if (item.primitive case CadScanSkin(:final scan)) {
      return _pickScan(item, scan, m * item.scanMatrix!, px, py);
    }
    if (item.primitive is CadFill) {
      final cx = px + 0.5, cy = py + 0.5;
      // What the pixel looks along, from its place at the depth of the
      // target: straight ahead, or away from the eye.
      final from = CadVec3(cx, cy);
      final eyeZ = _eye;
      final eye = CadVec3(_mx, _my, eyeZ ?? 0);
      final rayX = eyeZ == null ? 0.0 : _mx - cx;
      final rayY = eyeZ == null ? 0.0 : _my - cy;
      final rayZ = eyeZ ?? 1.0;
      final f = _scene.faces, c = _scene.corners;
      final most = (eyeZ ?? double.infinity) * _near;
      final ma = m.a, mb = m.b, mc = m.c, mtx = m.tx;
      final md = m.d, me = m.e, mf = m.f, mty = m.ty;
      final mg = m.g, mh = m.h, mi = m.i, mtz = m.tz;
      int? best;
      var bestZ = double.negativeInfinity;
      var bestV = 0.0, bestW = 0.0;
      final (f0, f1) = item.faces;
      for (var t = f0; t < f1; t++) {
        final t3 = t * 3;
        final i0 = f[t3] * 3, i1 = f[t3 + 1] * 3, i2 = f[t3 + 2] * 3;
        final px0 = c[i0], py0 = c[i0 + 1], pz0 = c[i0 + 2];
        final qx0 = c[i1], qy0 = c[i1 + 1], qz0 = c[i1 + 2];
        final rx0 = c[i2], ry0 = c[i2 + 1], rz0 = c[i2 + 2];
        final ax = ma * px0 + mb * py0 + mc * pz0 + mtx;
        final ay = md * px0 + me * py0 + mf * pz0 + mty;
        final az = mg * px0 + mh * py0 + mi * pz0 + mtz;
        final abx = ma * qx0 + mb * qy0 + mc * qz0 + mtx - ax;
        final aby = md * qx0 + me * qy0 + mf * qz0 + mty - ay;
        final abz = mg * qx0 + mh * qy0 + mi * qz0 + mtz - az;
        final adx = ma * rx0 + mb * ry0 + mc * rz0 + mtx - ax;
        final ady = md * rx0 + me * ry0 + mf * rz0 + mty - ay;
        final adz = mg * rx0 + mh * ry0 + mi * rz0 + mtz - az;
        final hx = rayY * adz - rayZ * ady;
        final hy = rayZ * adx - rayX * adz;
        final hz = rayX * ady - rayY * adx;
        final area = abx * hx + aby * hy + abz * hz;
        if (area.abs() < 1e-12) continue;
        final invArea = 1.0 / area;
        final sx = cx - ax, sy = cy - ay, sz = -az;
        final v = (sx * hx + sy * hy + sz * hz) * invArea;
        const slack = -1e-6;
        if (v < slack) continue;
        final kx = sy * abz - sz * aby;
        final ky = sz * abx - sx * abz;
        final kz = sx * aby - sy * abx;
        final w = (rayX * kx + rayY * ky + rayZ * kz) * invArea;
        if (w < slack || 1 - v - w < slack) continue;
        final z = az + abz * v + adz * w;
        if (z <= bestZ || z > most) continue;
        bestZ = z;
        best = t;
        bestV = v;
        bestW = w;
      }
      final back = _view.inverted();
      // Towards the eye from there.
      CadVec3 facing(CadVec3 n, CadVec3 at) {
        final to = eyeZ == null
            ? back.mapVector(const CadVec3(0, 0, 1))
            : back.map(eye) + o - at;
        return n.normalized() * (n.dot(to) < 0 ? -1 : 1);
      }

      if (best != null) {
        final p = corner(c, f[best * 3]), q = corner(c, f[best * 3 + 1]);
        final r = corner(c, f[best * 3 + 2]);
        final at = p + (q - p) * bestV + (r - p) * bestW;
        final (a, b, d) = (world(p), world(q), world(r));
        final point = world(at);
        return CadSceneHit(
          item: item,
          point: point,
          normal: facing((b - a).cross(d - a), point),
          face: best,
          triangle: (a, b, d),
        );
      }
      // A filled area: where its plane is behind the pixel.
      final (r0, r1) = item.rings;
      if (r0 == r1) return null;
      final start = _scene.rings[r0 * 2], end = _scene.rings[r0 * 2 + 1];
      final first = world(corner(c, start));
      var n = CadVec3.zero;
      for (var i = start + 1; i + 1 < end; i++) {
        n += (world(corner(c, i)) - first).cross(
          world(corner(c, i + 1)) - first,
        );
      }
      final p = back.map(from) + o,
          d = back.mapVector(CadVec3(rayX, rayY, rayZ));
      final along = d.dot(n);
      if (along == 0) return null;
      final point = p + d * ((first - p).dot(n) / along);
      return CadSceneHit(item: item, point: point, normal: facing(n, point));
    }

    // The line through the pixel that is in front of the others, and on it
    // the point nearest to what was asked.
    final (l0, l1) = item.lines;
    final all = _scene.lines;
    final ma = m.a, mb = m.b, mc = m.c, mtx = m.tx;
    final md = m.d, me = m.e, mf = m.f, mty = m.ty;
    final mg = m.g, mh = m.h, mi = m.i, mtz = m.tz;
    final eye = _eye;
    final invEye = eye == null ? 0.0 : 1.0 / eye;
    final nearClip = eye == null ? 0.0 : eye * _near;
    final mx = _mx, my = _my;
    final cx = px + 0.5, cy = py + 0.5;
    var bestIdx = -1;
    var bestAway = double.infinity, bestZ = double.negativeInfinity;
    for (var i = l0; i < l1; i++) {
      final o6 = i * 6;
      final p0x = all[o6], p0y = all[o6 + 1], p0z = all[o6 + 2];
      final q0x = all[o6 + 3], q0y = all[o6 + 4], q0z = all[o6 + 5];
      var ax = ma * p0x + mb * p0y + mc * p0z + mtx;
      var ay = md * p0x + me * p0y + mf * p0z + mty;
      var az = mg * p0x + mh * p0y + mi * p0z + mtz;
      var bx = ma * q0x + mb * q0y + mc * q0z + mtx;
      var by = md * q0x + me * q0y + mf * q0z + mty;
      var bz = mg * q0x + mh * q0y + mi * q0z + mtz;
      if (eye != null) {
        if (az > nearClip && bz > nearClip) continue;
        if (az > nearClip) {
          final t0 = (nearClip - az) / (bz - az);
          ax += (bx - ax) * t0;
          ay += (by - ay) * t0;
          az = nearClip;
        } else if (bz > nearClip) {
          final t1 = (nearClip - az) / (bz - az);
          bx = ax + (bx - ax) * t1;
          by = ay + (by - ay) * t1;
          bz = nearClip;
        }
        final ka = 1.0 / (1.0 - az * invEye);
        ax = mx + (ax - mx) * ka;
        ay = my + (ay - my) * ka;
        az *= ka;
        final kb = 1.0 / (1.0 - bz * invEye);
        bx = mx + (bx - mx) * kb;
        by = my + (by - my) * kb;
        bz *= kb;
      }
      final dx = bx - ax, dy = by - ay;
      final len2 = dx * dx + dy * dy;
      var s = len2 < 1e-12 ? 0.0 : ((cx - ax) * dx + (cy - ay) * dy) / len2;
      if (s < 0) {
        s = 0;
      } else if (s > 1) {
        s = 1;
      }
      final ex = ax + dx * s - cx, ey = ay + dy * s - cy;
      final rawAway = ex * ex + ey * ey;
      // Every line nearer than this can be the one drawn there.
      final away = rawAway < 3.0 ? 3.0 : rawAway;
      final z = az + (bz - az) * s;
      if (away > bestAway || (away == bestAway && z <= bestZ)) continue;
      bestAway = away;
      bestZ = z;
      bestIdx = i;
    }
    if (bestIdx < 0) return null;
    final p = corner(all, bestIdx * 2), q = corner(all, bestIdx * 2 + 1);
    final t = _onLine(m.map(p), m.map(q), x, y)!.t;
    return CadSceneHit(
      item: item,
      point: world(p + (q - p) * t),
      line: (world(p), world(q)),
    );
  }

  /// Where the face seen at a pixel is, in the coordinates of the drawing;
  /// null where there is none.
  CadVec3? pointAt(int x, int y) {
    final d = depthAt(x, y);
    if (!d.isFinite) return null;
    var px = x + 0.5, py = y + 0.5, z = d;
    if (_eye case final eye?) {
      z = d / (1 + d / eye);
      final k = 1 - z / eye;
      px = _mx + (px - _mx) * k;
      py = _my + (py - _my) * k;
    }
    return _view.inverted().map(CadVec3(px, py, z)) + _scene.origin;
  }

  /// Where the line from [a] to [b] comes nearest to a pixel: how far along,
  /// the square of the distance on the picture, and its depth. Null when all
  /// of it is behind the eye.
  ({double t, double away, double z})? _onLine(
    CadVec3 a,
    CadVec3 b,
    double x,
    double y,
  ) {
    var t0 = 0.0, t1 = 1.0, wa = 1.0, wb = 1.0;
    var p = a, q = b;
    if (_eye case final eye?) {
      final near = eye * _near;
      if (a.z > near && b.z > near) return null;
      if (a.z > near) t0 = (near - a.z) / (b.z - a.z);
      if (b.z > near) t1 = (near - a.z) / (b.z - a.z);
      p = a + (b - a) * t0;
      q = a + (b - a) * t1;
      wa = 1 - p.z / eye;
      wb = 1 - q.z / eye;
      CadVec3 seen(CadVec3 p, double w) =>
          CadVec3(_mx + (p.x - _mx) / w, _my + (p.y - _my) / w, p.z / w);
      p = seen(p, wa);
      q = seen(q, wb);
    }
    final d = q - p;
    final s = _along(p, d, x, y);
    final dx = p.x + d.x * s - x, dy = p.y + d.y * s - y;
    // What is halfway on the picture isn't halfway along.
    final t = s * wa / (wb + s * (wa - wb));
    return (t: t0 + (t1 - t0) * t, away: dx * dx + dy * dy, z: p.z + d.z * s);
  }

  /// How far along [d] from [a], up to 1, it is nearest to a pixel.
  static double _along(CadVec3 a, CadVec3 d, double x, double y) {
    final l = d.x * d.x + d.y * d.y;
    if (l < 1e-12) return 0;
    return math.min(1, math.max(0, ((x - a.x) * d.x + (y - a.y) * d.y) / l));
  }

  /// The item nearest to a pixel, and at which one it is.
  (int, int, int)? _nearest(double x, double y, double reach, bool lines) {
    final r = reach.ceil();
    (int, int, int)? best;
    var bestAway = double.infinity;
    final cx = x.floor(), cy = y.floor();
    for (var j = math.max(0, cy - r); j <= math.min(height - 1, cy + r); j++) {
      for (var i = math.max(0, cx - r); i <= math.min(width - 1, cx + r); i++) {
        final id = _ids[j * width + i];
        if (id == 0) continue;
        if (lines && _scene.items[id - 1].primitive is CadFill) continue;
        final dx = i - cx, dy = j - cy;
        final away = (dx * dx + dy * dy).toDouble();
        if (away < bestAway && away <= r * r) {
          bestAway = away;
          best = (id - 1, i, j);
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
  late Float64List _view = Float64List(scene.corners.length);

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
  /// all of them, and none. [tints] gives some a colour other than their
  /// own, 0xRRGGBB, or -1. [materials] are what they are made of, for a
  /// [style] that shows it, in this [light]. Lines are [lineWidth] pixels wide. [marks] go on
  /// top, and can't be picked.
  ///
  /// With an [eye] the picture is in perspective: seen from straight before
  /// its middle, that many pixels in front of where [view] gives a Z of 0.
  /// What is there keeps its size.
  ///
  /// A picture can be a part of a bigger one, to find out what is at one place
  /// without drawing all of it: [middle] is then the middle of the bigger
  /// one, from the top left corner of this.
  ///
  /// Of each scan no more than about [mostOfScans] points or triangles are
  /// drawn: fewer is quicker, and looks thinner or coarser.
  CadSceneImage render(
    CadMatrix view,
    int width,
    int height, {
    CadViewStyle style = CadViewStyle.shadedWithEdges,
    CadSceneColors colors = const CadSceneColors(),
    Uint8List? visible,
    Uint8List? selected,
    Int32List? tints,
    List<CadMaterial?>? materials,
    CadLight light = CadLight.usual,
    int lineWidth = 1,
    List<CadSceneMark> marks = const [],
    double? eye,
    (double, double)? middle,
    int mostOfScans = 1 << 30,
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
    _m = _fixed = view;
    _lamp = light.seenBy(view);
    _w = width;
    _h = height;
    _eye = eye ?? 0;
    _mx = middle?.$1 ?? width / 2;
    _my = middle?.$2 ?? height / 2;
    _line = lineWidth;

    final items = scene.items;
    final shown = <int>[
      for (var i = 0; i < items.length; i++)
        if ((visible == null || visible[i] != 0) && _onPicture(items[i])) i,
    ];
    bool isSelected(int i) => selected != null && selected[i] != 0;
    int color(int i, {bool lit = false}) {
      if (isSelected(i)) return colors.selected;
      if (tints != null && tints[i] >= 0) return tints[i];
      final c = items[i].primitive.color;
      // The foreground is white on a dark screen and black on paper, and
      // neither shades: a light grey does for both.
      if (c < 0) return lit ? 0xC0C0C0 : colors.foreground;
      return c & 0xFFFFFF;
    }

    // What is selected or tinted stays readable without.
    CadMaterial? material(int i) =>
        materials == null ||
            !style.hasMaterials ||
            isSelected(i) ||
            tints != null && tints[i] >= 0
        ? null
        : materials[i];

    final faces = style != CadViewStyle.wireframe;
    final lit = style.isLit;
    _style = style;
    final glass = <int>[];
    for (final i in shown) {
      final item = items[i];
      final (c0, c1) = item.corners;
      if (c0 == c1) continue;
      if (item.primitive is CadSkin) {
        if (!faces) continue;
        if (lit &&
            (style.faceOpacity < 1 ||
                item.primitive.opacity < CadOpacity.opaque)) {
          glass.add(i);
          continue;
        }
        _look(item);
        _project(c0, c1);
        if (lit) {
          final m = material(i);
          _shaded(
            item,
            i + 1,
            m?.color ?? color(i, lit: true),
            finish: m?.finish ?? CadFinish.plain,
          );
        } else {
          _flat(item, i + 1, _pack(colors.background));
        }
      }
    }
    _scans(
      shown,
      color,
      (i) => isSelected(i) || tints != null && tints[i] >= 0,
      mostOfScans,
    );
    // Flat areas after the parts they may lie on, those at the back first.
    for (final through in [false, true]) {
      for (final i in shown) {
        final item = items[i];
        final p = item.primitive;
        if (p is! CadFill || p is CadSkin || p is CadScanSkin) continue;
        final tint =
            p.color == foregroundTranslucent ||
            p.color > 0 && p.color & translucentBit != 0;
        final alpha =
            ((tint ? 0.25 : 1) * p.opacity * 256) ~/ CadOpacity.opaque;
        final translucent = alpha < 256;
        if (translucent != through) continue;
        final (c0, c1) = item.corners;
        _look(item);
        _project(c0, c1);
        _area(item, i + 1, _pack(color(i)), alpha: alpha, behind: p.behind);
      }
    }
    if (glass.isNotEmpty) {
      _seeThrough(glass, (i) => color(i, lit: true), material);
    }
    for (final i in shown) {
      final item = items[i];
      final (l0, l1) = item.lines;
      if (l0 == l1) continue;
      if (item.ofPart && !style.hasEdges && !isSelected(i)) {
        continue;
      }
      var c = color(i);
      // Edges would be lost against faces of their own colour.
      // Through faces they show best as they are.
      if (item.ofPart && lit && !isSelected(i)) {
        c = color(i, lit: true);
        if (style.faceOpacity == 1) c = _darker(c);
      }
      _look(item);
      final sketch = style == CadViewStyle.sketchy && item.ofPart;
      for (var pass = sketch ? 1 : 0; pass <= (sketch ? 2 : 0); pass++) {
        _lines(scene.lines, l0, l1, i + 1, _pack(c), hide: faces, stroke: pass);
      }
    }
    _m = view;
    for (final mark in marks) {
      _mark(mark, hide: faces);
    }
    return CadSceneImage._(
      width,
      height,
      _out.buffer.asUint8List(),
      _depth,
      _ids,
      scene,
      view,
      eye,
      _mx,
      _my,
    );
  }

  late CadMatrix _fixed;
  CadViewStyle _style = CadViewStyle.shadedWithEdges;

  /// What [CadViewStyle.lit] makes of a colour from dark to light, as
  /// pixels.
  CadSeenLight _lamp = CadSeenLight.usual;
  final _tones = <(int, CadFinish), Uint32List>{};

  /// The corners of a scan's triangles on the picture, and their light.
  Float64List _scanView = Float64List(0);
  Float32List _scanLight = Float32List(0);

  CadViewStyle? _tonesOf;

  Uint32List _tonesFor(int color, [CadFinish finish = CadFinish.plain]) {
    if (_tonesOf != _style) {
      _tones.clear();
      _tonesOf = _style;
    }
    return _tones[(color, finish)] ??= Uint32List.fromList([
      for (var i = 0; i < 256; i++)
        _pack(_style.lit(color, i / 255, finish: finish)),
    ]);
  }

  /// See [render]; 0 for a parallel view.
  double _eye = 0, _mx = 0, _my = 0;

  /// Whether [_view] holds corners as they are in space, because some are
  /// too near the eye to be on the picture.
  bool _cut = false;

  /// Looks at [item] from here on, which may have been moved.
  void _look(CadSceneItem item) =>
      _m = item.moved == null ? _fixed : _fixed * item.moved!;

  void _mark(CadSceneMark mark, {required bool hide}) {
    final o = scene.origin;
    Float64List flat(List<CadVec3> all) => Float64List.fromList([
      for (final p in all) ...[p.x - o.x, p.y - o.y, p.z - o.z],
    ]);
    final pixel = _pack(mark.color);
    if (mark.triangles.length >= 3) {
      final corners = _view;
      final v = _view = flat(mark.triangles);
      for (var i = 0; i + 2 < v.length; i += 3) {
        final p = _m.map(CadVec3(v[i], v[i + 1], v[i + 2]));
        v[i] = p.x;
        v[i + 1] = p.y;
        v[i + 2] = p.z;
      }
      _toPicture(0, v.length ~/ 3);
      for (var i = 0; i + 8 < v.length; i += 9) {
        _triangle(
          i,
          i + 3,
          i + 6,
          0,
          mark.colors == null ? pixel : _pack(mark.colors![i ~/ 9]),
          alpha: math.min(255, (mark.opacity * 256).round()),
          // It lies on a face, more often than not.
          lift: mark.through ? double.infinity : 0.5,
        );
      }
      _view = corners;
    }
    if (mark.lines.length >= 2) {
      final line = _line;
      _line *= mark.lineWidth;
      _lines(
        flat(mark.lines),
        0,
        mark.lines.length ~/ 2,
        0,
        pixel,
        hide: hide && !mark.through,
      );
      _line = line;
    }
  }

  /// Draws the see-through skins [glass], those at the back first.
  void _seeThrough(
    List<int> glass,
    int Function(int item) color,
    CadMaterial? Function(int item) material,
  ) {
    final f = scene.faces, n = scene.normals, v = _view;
    final lamp = _lamp;
    final lampX = lamp.x, lampY = lamp.y, lampZ = lamp.z, lampAll = lamp.all;
    final items = scene.items;
    final gCount = glass.length;
    var totalTris = 0;
    for (var gi = 0; gi < gCount; gi++) {
      final (f0, f1) = items[glass[gi]].faces;
      totalTris += f1 - f0;
    }
    if (totalTris == 0) return;

    // Precompute per-item shading state once instead of per triangle.
    final itemIds = Int32List(gCount);
    final itemAlpha = Int32List(gCount);
    final itemCut = Uint8List(gCount);
    final itemTones = List<Uint32List?>.filled(gCount, null);
    final itemLight = Float64List(gCount * 6); // lx, ly, lz, za, zb, zc

    final triZ = Float64List(totalTris);
    final triGroup = Int32List(totalTris);
    final triFace = Int32List(totalTris);
    final wd = _w.toDouble(), hd = _h.toDouble();
    var count = 0;

    for (var gi = 0; gi < gCount; gi++) {
      final i = glass[gi];
      final item = items[i];
      _look(item);
      _project(item.corners.$1, item.corners.$2);
      final isCut = _cut;
      itemIds[gi] = i + 1;
      itemCut[gi] = isCut ? 1 : 0;
      itemAlpha[gi] =
          (item.primitive.opacity * 256 * _style.faceOpacity) ~/
          CadOpacity.opaque;
      final mat = material(i);
      itemTones[gi] = _tonesFor(
        mat?.color ?? color(i),
        mat?.finish ?? CadFinish.plain,
      );
      final m = _m;
      final k = 1 / math.sqrt(m.a * m.a + m.b * m.b + m.c * m.c);
      final xa = m.a * k, xb = m.b * k, xc = m.c * k;
      final ya = -m.d * k, yb = -m.e * k, yc = -m.f * k;
      final za = m.g * k, zb = m.h * k, zc = m.i * k;
      final lo = gi * 6;
      itemLight[lo] = lampX * xa + lampY * ya + lampZ * za;
      itemLight[lo + 1] = lampX * xb + lampY * yb + lampZ * zb;
      itemLight[lo + 2] = lampX * xc + lampY * yc + lampZ * zc;
      itemLight[lo + 3] = za;
      itemLight[lo + 4] = zb;
      itemLight[lo + 5] = zc;

      final (f0, f1) = item.faces;
      for (var t = f0; t < f1; t++) {
        final t3 = t * 3;
        final a = f[t3] * 3, b = f[t3 + 1] * 3, c = f[t3 + 2] * 3;
        if (!isCut) {
          final ax = v[a], bx = v[b], cx = v[c];
          if ((ax < 0.5 && bx < 0.5 && cx < 0.5) ||
              (ax >= wd && bx >= wd && cx >= wd)) {
            continue;
          }
          final ay = v[a + 1], by = v[b + 1], cy = v[c + 1];
          if ((ay < 0.5 && by < 0.5 && cy < 0.5) ||
              (ay >= hd && by >= hd && cy >= hd)) {
            continue;
          }
        }
        triZ[count] = v[a + 2] + v[b + 2] + v[c + 2];
        triGroup[count] = gi;
        triFace[count] = t;
        count++;
      }
    }
    if (count == 0) return;

    final order = Int32List(count);
    for (var i = 0; i < count; i++) {
      order[i] = i;
    }
    _sortByDepth(triZ, order, 0, count - 1);

    for (var oi = 0; oi < count; oi++) {
      final idx = order[oi];
      final gi = triGroup[idx];
      final t = triFace[idx];
      _cut = itemCut[gi] != 0;
      final lo = gi * 6;
      final lx = itemLight[lo], ly = itemLight[lo + 1], lz = itemLight[lo + 2];
      final za = itemLight[lo + 3],
          zb = itemLight[lo + 4],
          zc = itemLight[lo + 5];
      final tones = itemTones[gi]!;
      final alpha = itemAlpha[gi];
      final id = itemIds[gi];
      final i = t * 3;
      final at = i * 3;
      final nx0 = n[at], ny0 = n[at + 1], nz0 = n[at + 2];
      final nx1 = n[at + 3], ny1 = n[at + 4], nz1 = n[at + 5];
      final nx2 = n[at + 6], ny2 = n[at + 7], nz2 = n[at + 8];
      final vz0 = za * nx0 + zb * ny0 + zc * nz0;
      final d0 = lx * nx0 + ly * ny0 + lz * nz0;
      var s0 = vz0 < 0 ? lampAll - d0 : lampAll + d0;
      if (s0 < 0.25) {
        s0 = 0.25;
      } else if (s0 > 1.0) {
        s0 = 1.0;
      }
      if (nx0 == nx1 &&
          ny0 == ny1 &&
          nz0 == nz1 &&
          nx0 == nx2 &&
          ny0 == ny2 &&
          nz0 == nz2) {
        _triangle(
          f[i] * 3,
          f[i + 1] * 3,
          f[i + 2] * 3,
          id,
          tones[(s0 * 255).round()],
          alpha: alpha,
          sa: s0,
          sb: s0,
          sc: s0,
        );
        continue;
      }
      final vz1 = za * nx1 + zb * ny1 + zc * nz1;
      final d1 = lx * nx1 + ly * ny1 + lz * nz1;
      var s1 = vz1 < 0 ? lampAll - d1 : lampAll + d1;
      if (s1 < 0.25) {
        s1 = 0.25;
      } else if (s1 > 1.0) {
        s1 = 1.0;
      }
      final vz2 = za * nx2 + zb * ny2 + zc * nz2;
      final d2 = lx * nx2 + ly * ny2 + lz * nz2;
      var s2 = vz2 < 0 ? lampAll - d2 : lampAll + d2;
      if (s2 < 0.25) {
        s2 = 0.25;
      } else if (s2 > 1.0) {
        s2 = 1.0;
      }
      final low = s0 < s1 ? (s0 < s2 ? s0 : s2) : (s1 < s2 ? s1 : s2);
      final high = s0 > s1 ? (s0 > s2 ? s0 : s2) : (s1 > s2 ? s1 : s2);
      final flat = high - low < 1 / 128;
      _triangle(
        f[i] * 3,
        f[i + 1] * 3,
        f[i + 2] * 3,
        id,
        flat ? tones[((s0 + s1 + s2) / 3 * 255).round()] : 0,
        tones: flat ? null : tones,
        alpha: alpha,
        sa: s0,
        sb: s1,
        sc: s2,
      );
    }
  }

  /// Sorts [order] ascending by `keys[order[k]]` without closure overhead.
  static void _sortByDepth(Float64List keys, Int32List order, int lo, int hi) {
    while (hi - lo > 16) {
      final mid = (lo + hi) >> 1;
      // Median-of-three pivot.
      final a = keys[order[lo]], b = keys[order[mid]], c = keys[order[hi]];
      final pivot = a < b
          ? (b < c ? b : (a < c ? c : a))
          : (a < c ? a : (b < c ? c : b));
      var i = lo - 1, j = hi + 1;
      while (true) {
        do {
          i++;
        } while (keys[order[i]] < pivot);
        do {
          j--;
        } while (keys[order[j]] > pivot);
        if (i >= j) break;
        final tmp = order[i];
        order[i] = order[j];
        order[j] = tmp;
      }
      // Recurse on smaller side first to keep stack O(log n).
      if (j - lo < hi - j) {
        _sortByDepth(keys, order, lo, j);
        lo = j + 1;
      } else {
        _sortByDepth(keys, order, j + 1, hi);
        hi = j;
      }
    }
    for (var i = lo + 1; i <= hi; i++) {
      final v = order[i];
      final kv = keys[v];
      var j = i - 1;
      while (j >= lo && keys[order[j]] > kv) {
        order[j + 1] = order[j];
        j--;
      }
      order[j + 1] = v;
    }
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
    _look(i);
    // An endless line has no box.
    if (i.isEmpty) return i.lines.$1 != i.lines.$2;
    final lo = i.low, hi = i.high;
    final cx = (lo.x + hi.x) * 0.5;
    final cy = (lo.y + hi.y) * 0.5;
    final cz = (lo.z + hi.z) * 0.5;
    final rx0 = (hi.x - lo.x) * 0.5;
    final ry0 = (hi.y - lo.y) * 0.5;
    final rz0 = (hi.z - lo.z) * 0.5;
    final m = _m;
    var x = m.a * cx + m.b * cy + m.c * cz + m.tx;
    var y = m.d * cx + m.e * cy + m.f * cz + m.ty;
    var rx = m.a.abs() * rx0 + m.b.abs() * ry0 + m.c.abs() * rz0 + 2;
    var ry = m.d.abs() * rx0 + m.e.abs() * ry0 + m.f.abs() * rz0 + 2;
    if (_eye > 0) {
      final z = m.g * cx + m.h * cy + m.i * cz + m.tz;
      final rz = m.g.abs() * rx0 + m.h.abs() * ry0 + m.i.abs() * rz0;
      if (z - rz > _eye * _near) return false;
      if (z + rz > _eye * _near) return true;
      // Its box is somewhere between these two sizes.
      final k = 1 / (1 - (z + rz) / _eye), far = 1 / (1 - (z - rz) / _eye);
      x -= _mx;
      y -= _my;
      rx = rx * k + x.abs() * (k - far);
      ry = ry * k + y.abs() * (k - far);
      x = _mx + x * k;
      y = _my + y * k;
    }
    return x + rx >= 0 && x - rx <= _w && y + ry >= 0 && y - ry <= _h;
  }

  void _project(int from, int to) {
    final p = scene.corners, v = _view, m = _m;
    final ma = m.a, mb = m.b, mc = m.c, mtx = m.tx;
    final md = m.d, me = m.e, mf = m.f, mty = m.ty;
    final mg = m.g, mh = m.h, mi = m.i, mtz = m.tz;
    final start = from * 3, end = to * 3;
    if (_eye == 0) {
      _cut = false;
      for (var i = start; i < end; i += 3) {
        final x = p[i], y = p[i + 1], z = p[i + 2];
        v[i] = ma * x + mb * y + mc * z + mtx;
        v[i + 1] = md * x + me * y + mf * z + mty;
        v[i + 2] = mg * x + mh * y + mi * z + mtz;
      }
      return;
    }
    final eye = _eye, invEye = 1 / eye, near = eye * _near;
    var anyCut = false;
    for (var i = start; i < end; i += 3) {
      final x = p[i], y = p[i + 1], z = p[i + 2];
      v[i] = ma * x + mb * y + mc * z + mtx;
      v[i + 1] = md * x + me * y + mf * z + mty;
      final vz = v[i + 2] = mg * x + mh * y + mi * z + mtz;
      if (vz > near) anyCut = true;
    }
    _cut = anyCut;
    if (anyCut) return;
    final mx = _mx, my = _my;
    for (var i = start; i < end; i += 3) {
      final k = 1 / (1 - v[i + 2] * invEye);
      v[i] = mx + (v[i] - mx) * k;
      v[i + 1] = my + (v[i + 1] - my) * k;
      v[i + 2] *= k;
    }
  }

  /// Puts the corners [from] to [to] in [_view] in perspective, if any.
  void _toPicture(int from, int to) {
    _cut = false;
    if (_eye == 0) return;
    final v = _view, near = _eye * _near;
    for (var i = from * 3; i < to * 3; i += 3) {
      if (v[i + 2] > near) {
        _cut = true;
        return;
      }
    }
    for (var i = from * 3; i < to * 3; i += 3) {
      _divide(v, i);
    }
  }

  void _divide(Float64List v, int i) {
    final k = 1 / (1 - v[i + 2] / _eye);
    v[i] = _mx + (v[i] - _mx) * k;
    v[i + 1] = _my + (v[i + 1] - _my) * k;
    v[i + 2] *= k;
  }

  /// [_triangle] for one that may come too near the eye: what is left of it.
  void _cutTriangle(
    List<int> at,
    List<double> light,
    void Function(int a, int b, int c, double sa, double sb, double sc) draw,
  ) {
    final v = _view, near = _eye * _near;
    final points = <double>[], lights = <double>[];
    for (var i = 0; i < 3; i++) {
      final a = at[i], b = at[(i + 1) % 3];
      final za = v[a + 2], zb = v[b + 2];
      if (za <= near) {
        points.addAll([v[a], v[a + 1], za]);
        lights.add(light[i]);
      }
      if ((za <= near) == (zb <= near)) continue;
      final t = (near - za) / (zb - za);
      points.addAll([
        v[a] + (v[b] - v[a]) * t,
        v[a + 1] + (v[b + 1] - v[a + 1]) * t,
        near,
      ]);
      lights.add(light[i] + (light[(i + 1) % 3] - light[i]) * t);
    }
    if (lights.length < 3) return;
    final left = Float64List.fromList(points);
    for (var i = 0; i < left.length; i += 3) {
      _divide(left, i);
    }
    _view = left;
    _cut = false;
    for (var i = 1; i + 1 < lights.length; i++) {
      draw(0, i * 3, i * 3 + 3, lights[0], lights[i], lights[i + 1]);
    }
    _view = v;
    _cut = true;
  }

  /// 0xRRGGBB as the bytes R, G, B, 255.
  static int _pack(int c) =>
      0xFF000000 | (c & 0xFF) << 16 | c & 0xFF00 | c >> 16 & 0xFF;

  /// [light] as an index into tones. Just off the corners of a triangle it
  /// can be a hair out of range.
  static int _tone(double light) => light <= 0
      ? 0
      : light >= 1
      ? 255
      : (light * 255).toInt();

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

  /// Draws the faces of [item], or [only] that one.
  void _shaded(
    CadSceneItem item,
    int id,
    int color, {
    int? only,
    int alpha = 256,
    CadFinish finish = CadFinish.plain,
  }) {
    var (f0, f1) = item.faces;
    if (only != null) (f0, f1) = (only, only + 1);
    final f = scene.faces, n = scene.normals, m = _m;
    final k = 1 / math.sqrt(m.a * m.a + m.b * m.b + m.c * m.c);
    // Rows of the turn from the scene to right, up and towards the viewer.
    final xa = m.a * k, xb = m.b * k, xc = m.c * k;
    final ya = -m.d * k, yb = -m.e * k, yc = -m.f * k;
    final za = m.g * k, zb = m.h * k, zc = m.i * k;
    final lamp = _lamp;
    // Combine the light vector with the view rotation: one dot product per normal.
    final lx = lamp.x * xa + lamp.y * ya + lamp.z * za;
    final ly = lamp.x * xb + lamp.y * yb + lamp.z * zb;
    final lz = lamp.x * xc + lamp.y * yc + lamp.z * zc;
    final lampAll = lamp.all;
    final tones = _tonesFor(color, finish);
    final end = f1 * 3;
    for (var i = f0 * 3; i < end; i += 3) {
      final at = i * 3;
      final nx0 = n[at], ny0 = n[at + 1], nz0 = n[at + 2];
      final nx1 = n[at + 3], ny1 = n[at + 4], nz1 = n[at + 5];
      final nx2 = n[at + 6], ny2 = n[at + 7], nz2 = n[at + 8];
      final vz0 = za * nx0 + zb * ny0 + zc * nz0;
      final d0 = lx * nx0 + ly * ny0 + lz * nz0;
      var s0 = vz0 < 0 ? lampAll - d0 : lampAll + d0;
      if (s0 < 0.25) {
        s0 = 0.25;
      } else if (s0 > 1.0) {
        s0 = 1.0;
      }
      if (nx0 == nx1 &&
          ny0 == ny1 &&
          nz0 == nz1 &&
          nx0 == nx2 &&
          ny0 == ny2 &&
          nz0 == nz2) {
        _triangle(
          f[i] * 3,
          f[i + 1] * 3,
          f[i + 2] * 3,
          id,
          tones[(s0 * 255).round()],
          alpha: alpha,
          sa: s0,
          sb: s0,
          sc: s0,
        );
        continue;
      }
      final vz1 = za * nx1 + zb * ny1 + zc * nz1;
      final d1 = lx * nx1 + ly * ny1 + lz * nz1;
      var s1 = vz1 < 0 ? lampAll - d1 : lampAll + d1;
      if (s1 < 0.25) {
        s1 = 0.25;
      } else if (s1 > 1.0) {
        s1 = 1.0;
      }
      final vz2 = za * nx2 + zb * ny2 + zc * nz2;
      final d2 = lx * nx2 + ly * ny2 + lz * nz2;
      var s2 = vz2 < 0 ? lampAll - d2 : lampAll + d2;
      if (s2 < 0.25) {
        s2 = 0.25;
      } else if (s2 > 1.0) {
        s2 = 1.0;
      }
      final low = s0 < s1 ? (s0 < s2 ? s0 : s2) : (s1 < s2 ? s1 : s2);
      final high = s0 > s1 ? (s0 > s2 ? s0 : s2) : (s1 > s2 ? s1 : s2);
      final flat = high - low < 1 / 128;
      _triangle(
        f[i] * 3,
        f[i + 1] * 3,
        f[i + 2] * 3,
        id,
        flat ? tones[((s0 + s1 + s2) / 3 * 255).round()] : 0,
        tones: flat ? null : tones,
        alpha: alpha,
        sa: s0,
        sb: s1,
        sc: s2,
      );
    }
  }

  /// How far back faces go for the lines that lie on them to show, given how
  /// steep they are.
  double _back(double dzdx, double dzdy) =>
      math.min(24.0, math.max(dzdx.abs(), dzdy.abs())) * _line + 0.25;

  /// Fills the triangle at [a], [b] and [c] in [_view] with [pixel], or with
  /// those of [tones] for the light at each corner. With an [alpha] below 256
  /// it covers nothing behind it, and shows itself when no more than [lift]
  /// behind something.
  void _triangle(
    int a,
    int b,
    int c,
    int id,
    int pixel, {
    Uint32List? tones,
    double sa = 1,
    double sb = 1,
    double sc = 1,
    int alpha = 256,
    double lift = 0,
  }) {
    if (_cut) {
      _cutTriangle(
        [a, b, c],
        [sa, sb, sc],
        (a, b, c, sa, sb, sc) => _triangle(
          a,
          b,
          c,
          id,
          pixel,
          tones: tones,
          sa: sa,
          sb: sb,
          sc: sc,
          alpha: alpha,
          lift: lift,
        ),
      );
      return;
    }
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
    final y0 = ay > 0.5 ? (ay - 0.5).ceil() : 0;
    final y1 = cy - 0.5 < _h ? (cy - 0.5).ceil() - 1 : _h - 1;
    if (y0 > y1) return;
    final w = _w;
    if ((ax < 0.5 && bx < 0.5 && cx < 0.5) || (ax >= w && bx >= w && cx >= w)) {
      return;
    }
    final area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
    if (area.abs() < 1e-9) return;
    // How depth and light change across and down.
    final k = 1 / area;
    final p = (cy - ay) * k, q = (by - ay) * k;
    final s = (cx - ax) * k, t = (bx - ax) * k;
    final dzdx = (bz - az) * p - (cz - az) * q;
    final dzdy = (cz - az) * t - (bz - az) * s;
    final z0 = az - _back(dzdx, dzdy);
    final light = tones != null;
    final dsdx = light ? (sb - sa) * p - (sc - sa) * q : 0.0;
    final dsdy = light ? (sc - sa) * t - (sb - sa) * s : 0.0;

    final long = (cx - ax) / (cy - ay);
    final top = by > ay ? (bx - ax) / (by - ay) : 0.0;
    final bottom = cy > by ? (cx - bx) / (cy - by) : 0.0;
    final depth = _depth, out = _out, ids = _ids;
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
      if (alpha < 256) {
        var s = sa + dsdx * dx + dsdy * dy;
        for (var i = row + x0; i < row + x1; i++, z += dzdx, s += dsdx) {
          if (z + lift < depth[i]) continue;
          final own = tones == null ? pixel : tones[_tone(s)];
          out[i] = _over(own, out[i], alpha);
          // Those at the back come first.
          if (id != 0) ids[i] = id;
        }
        continue;
      }
      if (tones == null) {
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
          out[i] = tones[_tone(s)];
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
    // One that reaches past the eye is left out.
    if (_cut) return;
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

  /// How far a line drawn by hand misses: somewhere from -1 to 1, the same
  /// every time for the same [seed].
  static double _slip(int seed) {
    final s = (seed * 7919 + 104729) % 65521;
    return (s * 31 % 65521) / 32760.5 - 1;
  }

  /// Draws lines [from] to [to] of [l]. Those with no [id] can't be picked.
  /// With a [stroke] other than 0, as that stroke of a hand would go.
  void _lines(
    Float64List l,
    int from,
    int to,
    int id,
    int pixel, {
    required bool hide,
    int stroke = 0,
  }) {
    final m = _m;
    final ma = m.a, mb = m.b, mc = m.c, mtx = m.tx;
    final md = m.d, me = m.e, mf = m.f, mty = m.ty;
    final mg = m.g, mh = m.h, mi = m.i, mtz = m.tz;
    final depth = _depth, out = _out, ids = _ids, w = _w, h = _h;
    final wd = w.toDouble(), hd = h.toDouble();
    final wide = _line;
    final shift = (wide - 1) * 0.5;
    final minBound = -wide.toDouble();
    final eye = _eye, mx = _mx, my = _my;
    final invEye = eye > 0 ? 1 / eye : 0.0;
    final near = eye * _near;
    final end = to * 6;
    for (var i = from * 6; i < end; i += 6) {
      final px = l[i], py = l[i + 1], pz = l[i + 2];
      final qx = l[i + 3], qy = l[i + 4], qz = l[i + 5];
      var ax = ma * px + mb * py + mc * pz + mtx;
      var ay = md * px + me * py + mf * pz + mty;
      var az = mg * px + mh * py + mi * pz + mtz;
      var dx = ma * qx + mb * qy + mc * qz + mtx - ax;
      var dy = md * qx + me * qy + mf * qz + mty - ay;
      var dz = mg * qx + mh * qy + mi * qz + mtz - az;
      if (eye > 0) {
        final bz = az + dz;
        if (az > near && bz > near) continue;
        var ex0 = ax, ey0 = ay, ez0 = az;
        var ex1 = ax + dx, ey1 = ay + dy, ez1 = bz;
        if (az > near) {
          final s0 = (near - az) / dz;
          ex0 = ax + dx * s0;
          ey0 = ay + dy * s0;
          ez0 = near;
        } else if (bz > near) {
          final s1 = (near - az) / dz;
          ex1 = ax + dx * s1;
          ey1 = ay + dy * s1;
          ez1 = near;
        }
        final k0 = 1 / (1 - ez0 * invEye);
        ax = mx + (ex0 - mx) * k0;
        ay = my + (ey0 - my) * k0;
        az = ez0 * k0;
        final k1 = 1 / (1 - ez1 * invEye);
        dx = mx + (ex1 - mx) * k1 - ax;
        dy = my + (ey1 - my) * k1 - ay;
        dz = ez1 * k1 - az;
      }
      if (stroke > 0) {
        final long = math.sqrt(dx * dx + dy * dy);
        // The pieces of a curve are too short to go astray one by one.
        if (long >= 12 * wide) {
          final off = 1.3 * wide;
          final over = math.min(0.05, 9 * wide / long);
          final seed = i ~/ 6 * 4 + stroke * 2;
          ax += _slip(seed) * off - dx * over;
          ay += _slip(seed + 1) * off - dy * over;
          dx = dx * (1 + 2 * over) + _slip(seed + 2) * off;
          dy = dy * (1 + 2 * over) + _slip(seed + 3) * off;
          az -= dz * over;
          dz *= 1 + 2 * over;
        }
      }
      ax -= shift;
      ay -= shift;
      // Fast rejection when both ends are on the same side outside the picture.
      final bx = ax + dx, by = ay + dy;
      if ((ax < minBound && bx < minBound) ||
          (ax > wd && bx > wd) ||
          (ay < minBound && by < minBound) ||
          (ay > hd && by > hd)) {
        continue;
      }
      // The part of it on the picture.
      var t0 = 0.0, t1 = 1.0;
      if (dx == 0) {
        if (ax < minBound || ax > wd) continue;
      } else {
        final invDx = 1 / dx;
        final p = (minBound - ax) * invDx, q = (wd - ax) * invDx;
        final lo = p < q ? p : q, hi = p < q ? q : p;
        if (lo > t0) t0 = lo;
        if (hi < t1) t1 = hi;
      }
      if (dy == 0) {
        if (ay < minBound || ay > hd) continue;
      } else {
        final invDy = 1 / dy;
        final p = (minBound - ay) * invDy, q = (hd - ay) * invDy;
        final lo = p < q ? p : q, hi = p < q ? q : p;
        if (lo > t0) t0 = lo;
        if (hi < t1) t1 = hi;
      }
      if (!(t0 <= t1)) continue;
      final adx = dx < 0 ? -dx : dx, ady = dy < 0 ? -dy : dy;
      final steps = ((adx > ady ? adx : ady) * (t1 - t0)).ceil();
      final k = steps == 0 ? 0.0 : (t1 - t0) / steps;
      var x = ax + dx * t0, y = ay + dy * t0, z = az + dz * t0;
      final sx = dx * k, sy = dy * k, sz = dz * k;
      if (wide == 1) {
        if (hide) {
          if (id != 0) {
            for (var s = 0; s <= steps; s++, x += sx, y += sy, z += sz) {
              if (x >= 0 && x < wd && y >= 0 && y < hd) {
                final at = y.toInt() * w + x.toInt();
                if (z >= depth[at]) {
                  out[at] = pixel;
                  ids[at] = id;
                }
              }
            }
          } else {
            for (var s = 0; s <= steps; s++, x += sx, y += sy, z += sz) {
              if (x >= 0 && x < wd && y >= 0 && y < hd) {
                final at = y.toInt() * w + x.toInt();
                if (z >= depth[at]) out[at] = pixel;
              }
            }
          }
        } else if (id != 0) {
          for (var s = 0; s <= steps; s++, x += sx, y += sy) {
            if (x >= 0 && x < wd && y >= 0 && y < hd) {
              final at = y.toInt() * w + x.toInt();
              out[at] = pixel;
              ids[at] = id;
            }
          }
        } else {
          for (var s = 0; s <= steps; s++, x += sx, y += sy) {
            if (x >= 0 && x < wd && y >= 0 && y < hd) {
              out[y.toInt() * w + x.toInt()] = pixel;
            }
          }
        }
        continue;
      }
      for (var s = 0; s <= steps; s++, x += sx, y += sy, z += sz) {
        final x0 = x.floor(), y0 = y.floor();
        final j0 = y0 < 0 ? 0 : y0;
        final j1 = y0 + wide > h ? h : y0 + wide;
        final i0 = x0 < 0 ? 0 : x0;
        final i1 = x0 + wide > w ? w : x0 + wide;
        for (var j = j0; j < j1; j++) {
          final row = j * w;
          for (var col = i0; col < i1; col++) {
            final at = row + col;
            if (hide && z < depth[at]) continue;
            out[at] = pixel;
            if (id != 0) ids[at] = id;
          }
        }
      }
    }
  }
}
