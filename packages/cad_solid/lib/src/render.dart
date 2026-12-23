import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'mesh.dart';

/// A parallel view of a part from any direction, turning about [target].
class OrbitCamera {
  const OrbitCamera({
    this.yaw = -math.pi / 3,
    this.pitch = math.pi / 6,
    this.target = CadVec3.zero,
    this.scale = 1,
    this.roll = 0,
  });

  /// Looks with [right] to the right on the screen, and [back] towards the
  /// viewer. Both are unit vectors, square to each other.
  factory OrbitCamera.facing({required CadVec3 right, required CadVec3 back}) {
    final flat = math.sqrt(back.x * back.x + back.y * back.y);
    final c = OrbitCamera(
      // Straight up or down has no way round.
      yaw: flat < 1e-9 ? -math.pi / 2 : math.atan2(back.y, back.x),
      pitch: math.atan2(back.z, flat),
    );
    return c.copyWith(
      roll: math.atan2(-right.dot(c.upAxis), right.dot(c.rightAxis)),
    );
  }

  /// Radians: which way round (0 looks from +X, a quarter turn from +Y),
  /// and how far up (a quarter turn looks straight down).
  final double yaw, pitch;

  /// How far the picture is turned anticlockwise, in radians. At 0 upright
  /// things are upright on the screen.
  final double roll;

  /// Shown at the middle of the view.
  final CadVec3 target;

  /// Pixels per drawing unit.
  final double scale;

  static const top = OrbitCamera(yaw: -math.pi / 2, pitch: math.pi / 2);
  static const front = OrbitCamera(yaw: -math.pi / 2, pitch: 0);
  static const right = OrbitCamera(yaw: 0, pitch: 0);

  /// Unit vectors: screen right, screen up, and towards the viewer.
  CadVec3 get rightAxis {
    final level = CadVec3(-math.sin(yaw), math.cos(yaw), 0);
    return roll == 0
        ? level
        : level * math.cos(roll) - backAxis.cross(level) * math.sin(roll);
  }

  CadVec3 get backAxis {
    final c = math.cos(pitch);
    return CadVec3(c * math.cos(yaw), c * math.sin(yaw), math.sin(pitch));
  }

  CadVec3 get upAxis => backAxis.cross(rightAxis);

  OrbitCamera copyWith({
    double? yaw,
    double? pitch,
    CadVec3? target,
    double? scale,
    double? roll,
  }) => OrbitCamera(
    yaw: yaw ?? this.yaw,
    pitch: pitch ?? this.pitch,
    target: target ?? this.target,
    scale: scale ?? this.scale,
    roll: roll ?? this.roll,
  );

  /// Turns as if dragging the part by [dx], [dy] pixels.
  OrbitCamera orbit(double dx, double dy) {
    // Across and down as if the picture were upright.
    final c = math.cos(roll), s = math.sin(roll);
    return copyWith(
      yaw: yaw - (dx * c - dy * s) * 0.01,
      pitch: (pitch + (dx * s + dy * c) * 0.01).clamp(
        -math.pi / 2,
        math.pi / 2,
      ),
    );
  }

  /// Moves the part by [dx], [dy] pixels.
  OrbitCamera pan(double dx, double dy) => copyWith(
    target: target - rightAxis * (dx / scale) + upAxis * (dy / scale),
  );

  /// Zooms by [factor], keeping the point [x], [y] pixels right of and below
  /// the middle of the view where it is.
  OrbitCamera zoom(double factor, [double x = 0, double y = 0]) {
    final next = (scale * factor).clamp(1e-6, 1e9);
    final k = 1 / scale - 1 / next;
    return copyWith(
      scale: next,
      target: target + rightAxis * (x * k) - upAxis * (y * k),
    );
  }

  /// This direction, moved and zoomed so that [mesh] fills most of a view
  /// of [width] by [height] pixels.
  OrbitCamera fit(TriMesh mesh, double width, double height) {
    if (mesh.points.isEmpty || width <= 0 || height <= 0) return this;
    final r = rightAxis, u = upAxis, b = backAxis;
    var lo = const CadVec3(double.infinity, double.infinity, double.infinity);
    var hi = lo * -1;
    for (final p in mesh.points) {
      final x = p.dot(r), y = p.dot(u), z = p.dot(b);
      lo = CadVec3(math.min(lo.x, x), math.min(lo.y, y), math.min(lo.z, z));
      hi = CadVec3(math.max(hi.x, x), math.max(hi.y, y), math.max(hi.z, z));
    }
    final mid = (lo + hi) * 0.5, size = hi - lo;
    return copyWith(
      target: r * mid.x + u * mid.y + b * mid.z,
      scale:
          0.85 *
          math.min(
            width / math.max(size.x, 1e-9),
            height / math.max(size.y, 1e-9),
          ),
    );
  }

  /// Where [p] is on a view of [width] by [height] pixels: X right, Y down,
  /// and Z in drawing units towards the viewer.
  CadVec3 project(CadVec3 p, double width, double height) {
    final d = p - target;
    return CadVec3(
      width / 2 + d.dot(rightAxis) * scale,
      height / 2 - d.dot(upAxis) * scale,
      d.dot(backAxis),
    );
  }
}

/// A finished picture from [MeshRenderer].
class MeshImage {
  MeshImage._(this.width, this.height, this.pixels, this._depth);

  final int width, height;

  /// RGBA bytes, row by row from the top. Clear where the mesh isn't.
  final Uint8List pixels;

  final Float32List _depth;

  /// How near the viewer the surface is at a pixel (as
  /// [OrbitCamera.project]'s Z), or negative infinity off the part.
  double depthAt(int x, int y) => x < 0 || y < 0 || x >= width || y >= height
      ? double.negativeInfinity
      : _depth[y * width + x];
}

/// Draws a mesh shaded, with its sharp edges, in plain Dart: no GPU, so it
/// looks the same on every platform. Reuse one for each mesh; it works out
/// the shading and edges once.
class MeshRenderer {
  MeshRenderer(this.mesh) {
    // Each corner is shaded with the average direction of the surface
    // around it, leaving out triangles across a sharp edge. Curved faces
    // look round and flat ones flat. A flat face keeps its own direction up
    // to its edges, and a curved one that runs into it takes that over.
    final around = List.generate(mesh.points.length, (_) => <int>[]);
    final weighted = <CadVec3>[];
    final unit = <CadVec3>[];
    for (var i = 0; i < mesh.triangleCount; i++) {
      final (a, b, c) = mesh.triangle(i);
      final n = (b - a).cross(c - a);
      weighted.add(n);
      unit.add(n.normalized());
      for (var k = 0; k < 3; k++) {
        around[mesh.triangles[i * 3 + k]].add(i);
      }
    }
    final first = <int, CadVec3>{};
    final curved = <int>{};
    for (final (i, face) in mesh.faces.indexed) {
      final n = first[face] ??= unit[i];
      if (n.dot(unit[i]) < 1 - 1e-9) curved.add(face);
    }
    final limit = math.cos(math.pi / 9);
    for (var i = 0; i < mesh.triangles.length; i++) {
      final own = unit[i ~/ 3];
      if (!curved.contains(mesh.faces[i ~/ 3])) {
        _normals.add(own);
        continue;
      }
      var sum = CadVec3.zero, flat = CadVec3.zero;
      for (final t in around[mesh.triangles[i]]) {
        if (unit[t].dot(own) < limit) continue;
        sum = sum + weighted[t];
        if (!curved.contains(mesh.faces[t])) flat = flat + weighted[t];
      }
      _normals.add((flat.length > 0 ? flat : sum).normalized());
    }
    _creases = mesh.creases();
  }

  final TriMesh mesh;
  final _normals = <CadVec3>[];
  late final List<(int, int)> _creases;

  /// A picture of [width] by [height] pixels. Colours are 0xRRGGBB.
  ///
  /// [faceColor] gives the colour of a face by its number in
  /// [TriMesh.faces], or null for [color].
  ///
  /// In [style] faces that aren't coloured in are left clear, but for those
  /// that [faceColor] has a colour for.
  ///
  /// With [smooth], edges are softened by drawing at twice the size, which
  /// takes about four times as long.
  MeshImage render(
    OrbitCamera camera,
    int width,
    int height, {
    int color = 0x9fb4cc,
    int? Function(int face)? faceColor,
    int edgeColor = 0x1b2733,
    CadViewStyle style = CadViewStyle.shadedWithEdges,
    bool smooth = false,
  }) {
    if (!smooth) {
      return _render(
        camera,
        width,
        height,
        color,
        faceColor,
        edgeColor,
        style,
        1,
      );
    }
    final big = _render(
      camera.copyWith(scale: camera.scale * 2),
      width * 2,
      height * 2,
      color,
      faceColor,
      edgeColor,
      style,
      2,
    );
    final pixels = Uint8List(width * height * 4);
    final depth = Float32List(width * height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final from = y * 4 * width + x * 2;
        final at = (y * width + x) * 4;
        for (var c = 0; c < 4; c++) {
          final p = from * 4 + c, q = p + width * 8;
          pixels[at + c] =
              (big.pixels[p] +
                  big.pixels[p + 4] +
                  big.pixels[q] +
                  big.pixels[q + 4] +
                  2) >>
              2;
        }
        depth[at >> 2] = big._depth[from];
      }
    }
    return MeshImage._(width, height, pixels, depth);
  }

  MeshImage _render(
    OrbitCamera camera,
    int width,
    int height,
    int color,
    int? Function(int face)? faceColor,
    int edgeColor,
    CadViewStyle style,
    int lineWidth,
  ) {
    final depth = Float32List(width * height)
      ..fillRange(0, width * height, double.negativeInfinity);
    final bytes = Uint8List(width * height * 4);

    // Lit from over the viewer's left shoulder, so every side that shows
    // gets some light and no two sides of a corner look the same.
    final light =
        (camera.backAxis * 0.75 +
                camera.upAxis * 0.55 -
                camera.rightAxis * 0.35)
            .normalized();
    final back = camera.backAxis;
    final view = [
      for (final p in mesh.points)
        camera.project(p, width.toDouble(), height.toDouble()),
    ];
    double shade(int corner) {
      var n = _normals[corner];
      if (n.dot(back) < 0) n = n * -1;
      return 0.42 + 0.58 * math.max(0, n.dot(light));
    }

    final order = [for (var i = 0; i < mesh.triangles.length; i += 3) i];
    final alpha = (style.faceOpacity * 256).round();
    if (alpha < 256) {
      // See-through faces: those at the back first.
      double z(int i) =>
          view[mesh.triangles[i]].z +
          view[mesh.triangles[i + 1]].z +
          view[mesh.triangles[i + 2]].z;
      final depths = {for (final i in order) i: z(i)};
      order.sort((a, b) => depths[a]!.compareTo(depths[b]!));
    }
    final allTones = <int, Uint32List>{};
    for (final i in order) {
      final own = faceColor?.call(mesh.faces[i ~/ 3]);
      if (own == null && style.isWireframe) continue;
      final clear = own == null && style.isBlank;
      final paint = own ?? color;
      final tones = allTones[paint] ??= Uint32List.fromList([
        for (var s = 0; s < 256; s++) style.lit(paint, s / 255),
      ]);
      var a = view[mesh.triangles[i]];
      var b = view[mesh.triangles[i + 1]];
      final c = view[mesh.triangles[i + 2]];
      var sa = shade(i), sb = shade(i + 1);
      final sc = shade(i + 2);
      var area = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
      if (area.abs() < 1e-9) continue;
      if (area < 0) {
        (a, b) = (b, a);
        (sa, sb) = (sb, sa);
        area = -area;
      }
      final x0 = math.max(0, _min3(a.x, b.x, c.x).floor());
      final x1 = math.min(width - 1, _max3(a.x, b.x, c.x).ceil());
      final y0 = math.max(0, _min3(a.y, b.y, c.y).floor());
      final y1 = math.min(height - 1, _max3(a.y, b.y, c.y).ceil());
      // Weights of the corners, stepped across each row of pixel centres.
      final ax = (b.y - c.y) / area, bx = (c.y - a.y) / area;
      for (var y = y0; y <= y1; y++) {
        final py = y + 0.5, px = x0 + 0.5;
        final u0 = ((c.x - b.x) * (py - b.y) - (c.y - b.y) * (px - b.x)) / area;
        final v0 = ((a.x - c.x) * (py - c.y) - (a.y - c.y) * (px - c.x)) / area;
        // The stretch of the row where no weight is negative.
        var lo = 0.0, hi = (x1 - x0).toDouble();
        void keep(double at, double step) {
          final edge = -(at + 1e-9) / step;
          if (step > 0) {
            lo = math.max(lo, edge);
          } else if (step < 0) {
            hi = math.min(hi, edge);
          } else if (at < -1e-9) {
            hi = -1;
          }
        }

        keep(u0, ax);
        keep(v0, bx);
        keep(1 - u0 - v0, -ax - bx);
        if (lo > hi) continue;
        final end = hi.floor();
        for (var k = lo.ceil(); k <= end; k++) {
          final u = u0 + ax * k, v = v0 + bx * k, w = 1 - u - v;
          final z = a.z * u + b.z * v + c.z * w;
          final at = y * width + x0 + k;
          if (z <= depth[at]) continue;
          depth[at] = z;
          if (clear) {
            bytes.fillRange(at * 4, at * 4 + 4, 0);
            continue;
          }
          final s = sa * u + sb * v + sc * w;
          final tone = tones[math.max(0, math.min(255, (s * 255).toInt()))];
          final o = at * 4;
          for (var c = 0; c < 4; c++) {
            final top = c == 3 ? 255 : tone >> 16 - 8 * c & 255;
            bytes[o + c] = (top * alpha + bytes[o + c] * (256 - alpha)) >> 8;
          }
        }
      }
    }

    // Edges lie on the surface, so they win ties by a couple of pixels'
    // worth of depth.
    final bias = 2.5 * lineWidth / camera.scale;
    if (!style.hasEdges) return MeshImage._(width, height, bytes, depth);
    for (final (i, j) in _creases) {
      final a = view[i], b = view[j];
      final dx = b.x - a.x, dy = b.y - a.y;
      final span = math.max(dx.abs(), dy.abs());
      // Only the part of the line on the picture.
      final range = _clip(a, b, width, height);
      if (range == null) continue;
      final first = (range.$1 * span).floor(), last = (range.$2 * span).ceil();
      final n = math.max(span, 1e-9);
      for (var k = first; k <= last; k++) {
        final t = math.min(1.0, k / n);
        final x = (a.x + dx * t).floor(), y = (a.y + dy * t).floor();
        final z = a.z + (b.z - a.z) * t + bias;
        for (var p = 0; p < lineWidth; p++) {
          for (var q = 0; q < lineWidth; q++) {
            final px = x + p, py = y + q;
            if (px < 0 || py < 0 || px >= width || py >= height) continue;
            final at = py * width + px;
            if (alpha == 256 && z < depth[at]) continue;
            final o = at * 4;
            bytes[o] = edgeColor >> 16 & 255;
            bytes[o + 1] = edgeColor >> 8 & 255;
            bytes[o + 2] = edgeColor & 255;
            bytes[o + 3] = 255;
          }
        }
      }
    }
    return MeshImage._(width, height, bytes, depth);
  }

  /// The face nearest the viewer at [x], [y] pixels in a view of [width] by
  /// [height], or null off the part.
  int? faceAt(
    OrbitCamera camera,
    double x,
    double y,
    double width,
    double height,
  ) => hitAt(camera, x, y, width, height)?.face;

  /// Likewise, with how near it is there: Z as [OrbitCamera.project] gives.
  ({int face, double z})? hitAt(
    OrbitCamera camera,
    double x,
    double y,
    double width,
    double height,
  ) {
    ({int face, double z})? hit;
    var near = double.negativeInfinity;
    final view = [
      for (final p in mesh.points) camera.project(p, width, height),
    ];
    for (var i = 0; i < mesh.triangles.length; i += 3) {
      final a = view[mesh.triangles[i]], b = view[mesh.triangles[i + 1]];
      final c = view[mesh.triangles[i + 2]];
      final area = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
      if (area.abs() < 1e-9) continue;
      final u = ((c.x - b.x) * (y - b.y) - (c.y - b.y) * (x - b.x)) / area;
      final v = ((a.x - c.x) * (y - c.y) - (a.y - c.y) * (x - c.x)) / area;
      final w = 1 - u - v;
      if (u < 0 || v < 0 || w < 0) continue;
      final z = a.z * u + b.z * v + c.z * w;
      if (z > near) {
        near = z;
        hit = (face: mesh.faces[i ~/ 3], z: z);
      }
    }
    return hit;
  }

  static double _min3(double a, double b, double c) =>
      math.min(a, math.min(b, c));
  static double _max3(double a, double b, double c) =>
      math.max(a, math.max(b, c));

  /// The stretch of [a] to [b], as fractions, inside the picture; null when
  /// it misses.
  static (double, double)? _clip(CadVec3 a, CadVec3 b, int width, int height) {
    var from = 0.0, to = 1.0;
    for (final (start, delta, size) in [
      (a.x, b.x - a.x, width),
      (a.y, b.y - a.y, height),
    ]) {
      if (delta == 0) {
        if (start < 0 || start > size) return null;
        continue;
      }
      final p = -start / delta, q = (size - start) / delta;
      from = math.max(from, math.min(p, q));
      to = math.min(to, math.max(p, q));
    }
    return from > to ? null : (from, to);
  }
}
