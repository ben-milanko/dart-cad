import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'display_list.dart';
import 'light.dart';

/// Draws parts seen along -Z with what is behind other faces covered, as
/// flat fills and lines from back to front.
///
/// The order comes from splitting space by the plane of one face after
/// another: whatever is behind a plane can't cover what is before it. That
/// is exact, where sorting faces by their depth goes wrong for the long thin
/// ones of sheet metal.
class CadShader {
  CadShader(this.style);

  final CadViewStyle style;

  final _faces = <_Face>[];
  final _edges = <_Edge>[];
  final _bounds = CadBounds();
  double _minZ = double.infinity, _maxZ = -double.infinity;

  bool get isEmpty => _faces.isEmpty && _edges.isEmpty;

  void _grow(CadVec3 p) {
    _bounds.add(p.x, p.y);
    _minZ = math.min(_minZ, p.z);
    _maxZ = math.max(_maxZ, p.z);
  }

  /// Adds faces with [corners] into [points], coloured [color] when lit in
  /// full. [frozenBy] is as in [CadPrimitive.frozenBy].
  void addSurface(
    String layer,
    int color,
    List<CadVec3> points,
    List<List<int>> corners, {
    List<String> frozenBy = const [],
  }) {
    points.forEach(_grow);
    final surface = Object();
    for (final c in corners) {
      if (c.length < 3) continue;
      var n = CadVec3.zero;
      final a = points[c[0]];
      for (var i = 1; i + 1 < c.length; i++) {
        n = n + (points[c[i]] - a).cross(points[c[i + 1]] - a);
      }
      final length = n.length;
      // One seen edge on shows nothing.
      if (length == 0 || n.z.abs() < 1e-6 * length) continue;
      n = n * ((n.z < 0 ? -1 : 1) / length);
      final light = faceBrightness(n.x, n.y, n.z);
      _faces.add(
        _Face(
          n,
          n.dot(a),
          [for (final i in c) points[i]],
          _Style(
            surface,
            layer,
            style.isBlank ? backgroundColor : _lit(color, light),
            0,
            frozenBy,
          ),
        ),
      );
    }
  }

  int _lit(int color, double light) {
    // The foreground is white on a dark screen and black on paper, and
    // neither shades: a light grey does for both.
    final rgb = color < 0 || color > 0xFFFFFF ? 0xC0C0C0 : color;
    return style.lit(rgb, light);
  }

  /// Adds the line through [points].
  void addEdge(
    String layer,
    int color,
    int lineweight,
    List<CadVec3> points, {
    List<String> frozenBy = const [],
  }) {
    if (!style.hasEdges) return;
    points.forEach(_grow);
    final s = _Style(null, layer, color, lineweight, frozenBy);
    for (var i = 0; i + 1 < points.length; i++) {
      final a = points[i], b = points[i + 1];
      // Seen end on.
      if (a.x == b.x && a.y == b.y) continue;
      _edges.add(_Edge(a, b, s));
    }
  }

  /// Everything added, back to front.
  List<CadPrimitive> build() {
    final out = _Out((style.faceOpacity * CadOpacity.opaque).round());
    if (isEmpty) return out.list;
    final size = math.max(
      math.max(_bounds.width, _bounds.height),
      _maxZ - _minZ,
    );
    final eps = size * 1e-9;
    // Edges of a curved face run a little off its flat pieces: count those as
    // on it, well within the thickness of a sheet.
    final near = size * 2e-4;
    final todo = <_Part>[_Part(_faces, _edges)];
    while (todo.isNotEmpty) {
      final part = todo.removeLast();
      if (part.ready || part.faces.isEmpty) {
        out
          ..faces(part.faces)
          ..edges(part.edges);
        continue;
      }
      final pivot = _pivot(part.faces, eps);
      final n = pivot.normal, d = pivot.offset;
      final on = <_Face>[], back = <_Face>[], front = <_Face>[];
      for (final f in part.faces) {
        if (identical(f, pivot)) {
          on.add(f);
        } else {
          f.split(n, d, eps, on, back, front);
        }
      }
      final backEdges = <_Edge>[], frontEdges = <_Edge>[];
      for (final e in part.edges) {
        e.split(n, d, near, backEdges, frontEdges);
      }
      // The last one added comes out first.
      if (front.isNotEmpty || frontEdges.isNotEmpty) {
        todo.add(_Part(front, frontEdges));
      }
      todo.add(_Part(on, const [], ready: true));
      if (back.isNotEmpty || backEdges.isNotEmpty) {
        todo.add(_Part(back, backEdges));
      }
    }
    return out.list;
  }

  /// A face whose plane cuts few others and leaves about as many on each
  /// side, out of a few tried on some of [faces].
  static _Face _pivot(List<_Face> faces, double eps) {
    final n = faces.length;
    if (n < 3) return faces.first;
    var best = faces.first;
    var bestScore = double.infinity;
    final tries = math.min(n, 6), step = math.max(1, n ~/ 48);
    for (var t = 0; t < tries; t++) {
      final p = faces[(2 * t + 1) * n ~/ (2 * tries)];
      var cut = 0, back = 0, front = 0;
      for (var i = 0; i < n; i += step) {
        switch (faces[i].side(p.normal, p.offset, eps)) {
          case -1:
            back++;
          case 1:
            front++;
          case 2:
            cut++;
        }
      }
      final score = cut * 4.0 + (back - front).abs();
      if (score < bestScore) {
        bestScore = score;
        best = p;
      }
    }
    return best;
  }
}

class _Part {
  _Part(this.faces, this.edges, {this.ready = false});
  final List<_Face> faces;
  final List<_Edge> edges;

  /// Whether the faces are in one plane, so that any order does.
  final bool ready;
}

class _Style {
  _Style(this.surface, this.layer, this.color, this.lineweight, this.frozenBy);

  /// Which surface a face is of.
  final Object? surface;
  final String layer;
  final int color, lineweight;
  final List<String> frozenBy;

  bool matches(_Style o) =>
      identical(surface, o.surface) &&
      layer == o.layer &&
      color == o.color &&
      lineweight == o.lineweight &&
      frozenBy == o.frozenBy;
}

class _Face {
  _Face(this.normal, this.offset, this.points, this.style);

  /// Towards the viewer.
  final CadVec3 normal;
  final double offset;
  final List<CadVec3> points;
  final _Style style;

  /// Where this is of the plane: -1 behind, 1 before, 0 on it, 2 across it.
  int side(CadVec3 n, double d, double eps) {
    final nx = n.x, ny = n.y, nz = n.z;
    final negEps = -eps;
    var behind = false, before = false;
    final pts = points;
    for (var i = 0; i < pts.length; i++) {
      final p = pts[i];
      final h = nx * p.x + ny * p.y + nz * p.z - d;
      if (h < negEps) {
        if (before) return 2;
        behind = true;
      } else if (h > eps) {
        if (behind) return 2;
        before = true;
      }
    }
    return behind ? -1 : (before ? 1 : 0);
  }

  void split(
    CadVec3 n,
    double d,
    double eps,
    List<_Face> on,
    List<_Face> back,
    List<_Face> front,
  ) {
    final nx = n.x, ny = n.y, nz = n.z;
    final negEps = -eps;
    final pts = points;
    final len = pts.length;
    var behind = false, before = false;
    // Fast classification without allocating distances unless the face crosses.
    for (var i = 0; i < len; i++) {
      final p = pts[i];
      final h = nx * p.x + ny * p.y + nz * p.z - d;
      if (h < negEps) {
        behind = true;
      } else if (h > eps) {
        before = true;
      }
    }
    if (!behind && !before) {
      on.add(this);
      return;
    }
    if (!before) {
      back.add(this);
      return;
    }
    if (!behind) {
      front.add(this);
      return;
    }
    final a = <CadVec3>[], b = <CadVec3>[];
    var p = pts[0];
    var hp = nx * p.x + ny * p.y + nz * p.z - d;
    final h0 = hp;
    for (var i = 0; i < len; i++) {
      final nextIdx = i + 1 == len ? 0 : i + 1;
      final q = pts[nextIdx];
      final hq = nextIdx == 0 ? h0 : nx * q.x + ny * q.y + nz * q.z - d;
      if (hp <= eps) a.add(p);
      if (hp >= negEps) b.add(p);
      if (hp < negEps && hq > eps || hp > eps && hq < negEps) {
        final t = hp / (hp - hq);
        final x = CadVec3(
          p.x + (q.x - p.x) * t,
          p.y + (q.y - p.y) * t,
          p.z + (q.z - p.z) * t,
        );
        a.add(x);
        b.add(x);
      }
      p = q;
      hp = hq;
    }
    if (a.length > 2) back.add(_Face(normal, offset, a, style));
    if (b.length > 2) front.add(_Face(normal, offset, b, style));
  }
}

class _Edge {
  _Edge(this.a, this.b, this.style);
  final CadVec3 a, b;
  final _Style style;

  /// An edge on the plane goes before it, to be drawn on top of the faces it
  /// is the edge of.
  void split(
    CadVec3 n,
    double d,
    double near,
    List<_Edge> back,
    List<_Edge> front,
  ) {
    final nx = n.x, ny = n.y, nz = n.z;
    final off = near - d;
    final ha = nx * a.x + ny * a.y + nz * a.z + off;
    final hb = nx * b.x + ny * b.y + nz * b.z + off;
    if (ha >= 0 && hb >= 0) {
      front.add(this);
    } else if (ha <= 0 && hb <= 0) {
      back.add(this);
    } else {
      final t = ha / (ha - hb);
      final x = CadVec3(
        a.x + (b.x - a.x) * t,
        a.y + (b.y - a.y) * t,
        a.z + (b.z - a.z) * t,
      );
      (ha < 0 ? back : front).add(_Edge(a, x, style));
      (ha < 0 ? front : back).add(_Edge(x, b, style));
    }
  }
}

/// Gathers neighbours in the order that look the same into one primitive.
class _Out {
  _Out(this.opacity);

  /// Of the faces.
  final int opacity;
  final list = <CadPrimitive>[];

  void faces(List<_Face> faces) {
    if (faces.isEmpty) return;
    // By surface: where two overlap in one plane, as one fill they would
    // cancel each other.
    final groups = <(_Style, List<Float64List>)>[];
    final bySurface = faces.length > 8
        ? Map<Object?, List<int>>.identity()
        : null;
    for (var i = 0; i < faces.length; i++) {
      final f = faces[i];
      final s = f.style;
      final p = f.points;
      final xy = Float64List(p.length * 2);
      for (var k = 0; k < p.length; k++) {
        xy[2 * k] = p[k].x;
        xy[2 * k + 1] = p[k].y;
      }
      var placed = false;
      if (bySurface != null) {
        final bucket = bySurface[s.surface];
        if (bucket != null) {
          for (var bi = 0; bi < bucket.length; bi++) {
            final g = groups[bucket[bi]];
            if (g.$1.matches(s)) {
              g.$2.add(xy);
              placed = true;
              break;
            }
          }
        }
        if (!placed) {
          (bySurface[s.surface] ??= []).add(groups.length);
          groups.add((s, [xy]));
        }
      } else {
        for (var gi = 0; gi < groups.length; gi++) {
          final g = groups[gi];
          if (g.$1.matches(s)) {
            g.$2.add(xy);
            placed = true;
            break;
          }
        }
        if (!placed) groups.add((s, [xy]));
      }
    }
    for (var gi = 0; gi < groups.length; gi++) {
      final (s, rings) = groups[gi];
      list.add(
        CadFill(s.layer, s.color, rings)
          ..frozenBy = s.frozenBy
          ..opacity = opacity,
      );
    }
  }

  void edges(List<_Edge> edges) {
    var i = 0;
    while (i < edges.length) {
      final s = edges[i].style;
      var end = i + 1;
      while (end < edges.length && edges[end].style.matches(s)) {
        end++;
      }
      final xy = Float64List((end - i) * 4);
      for (var k = 0; i < end; i++, k += 4) {
        final e = edges[i];
        xy[k] = e.a.x;
        xy[k + 1] = e.a.y;
        xy[k + 2] = e.b.x;
        xy[k + 3] = e.b.y;
      }
      list.add(
        CadSegments(s.layer, s.color, xy, lineweight: s.lineweight)
          ..frozenBy = s.frozenBy,
      );
    }
  }
}
