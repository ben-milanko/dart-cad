part of 'scene.dart';

/// A plane that a [CadScene] is cut open with, to look inside.
class CadSceneCut {
  const CadSceneCut(this.at, this.normal);

  /// Anywhere on it, in the coordinates of the drawing.
  final CadVec3 at;

  /// To the side that is taken away. Has length 1.
  final CadVec3 normal;

  /// The same plane with the other side taken away.
  CadSceneCut get flipped => CadSceneCut(at, normal * -1);

  @override
  bool operator ==(Object other) =>
      other is CadSceneCut && other.at == at && other.normal == normal;

  @override
  int get hashCode => Object.hash(at, normal);
}

/// How far a point is past the plane of a [CadSceneCut]: above zero for what
/// is taken away.
class CadPast {
  const CadPast._(this.a, this.b, this.c, this.d);

  final double a, b, c, d;

  double call(double x, double y, double z) => a * x + b * y + c * z + d;

  /// The least and the most in the box from [low] to [high].
  (double, double) within(CadVec3 low, CadVec3 high) {
    final m = (low + high) * 0.5, h = (high - low) * 0.5;
    final at = this(m.x, m.y, m.z);
    final r = a.abs() * h.x + b.abs() * h.y + c.abs() * h.z;
    return (at - r, at + r);
  }

  /// The same for points that [m] takes to where these are.
  CadPast before(CadMatrix m) => CadPast._(
    a * m.a + b * m.d + c * m.g,
    a * m.b + b * m.e + c * m.h,
    a * m.c + b * m.f + c * m.i,
    this(m.tx, m.ty, m.tz),
  );
}

extension CadSceneCutting on CadScene {
  /// This without what is past [cut]. Parts that it goes through are closed
  /// there, in a colour that tells the inside of the material from their
  /// other faces, and have an edge round that. Parts are cut where they are
  /// shown now, so after a [move] this has to be made again.
  CadScene cutBy(CadSceneCut cut) => _Cutter(this, cut).cut();
}

/// The colour of the inside of a part drawn in [color]: redder, or bluer
/// when it is much like that already.
int cutFaceColor(int color) {
  final own = color < 0 || color & translucentBit != 0 ? 0x9AA3AD : color;
  int part(int of, int shift) => of >> shift & 0xFF;
  const red = 0xE8704A, blue = 0x4A7FE8, shifts = [16, 8, 0];
  final off = shifts.fold(
    0,
    (sum, s) => sum + (part(own, s) - part(red, s)).abs(),
  );
  final to = off < 0xC0 ? blue : red;
  return shifts.fold(
    0,
    (all, s) => all | (part(own, s) * 2 + part(to, s) * 3) ~/ 5 << s,
  );
}

/// Where one part is cut.
class _Section {
  _Section(this.skin);

  /// The first of its surfaces.
  final CadSceneItem skin;

  /// Two ends for each piece, relative to the origin of the scene.
  final pieces = <CadVec3>[];
}

class _Cutter {
  _Cutter(this._was, CadSceneCut cut)
    : _scene = CadScene._(_was.origin, _was.layers) {
    final n = cut.normal, at = _was.origin - cut.at;
    _past = CadPast._(n.x, n.y, n.z, n.dot(at));
  }

  final CadScene _was, _scene;
  late final CadPast _past;

  final _corners = _Numbers<double, Float64List>(Float64List.new);
  final _faces = _Numbers<int, Int32List>(Int32List.new);
  final _normals = _Numbers<double, Float32List>(Float32List.new);
  final _lines = _Numbers<double, Float64List>(Float64List.new);
  final _rings = _Numbers<int, Int32List>(Int32List.new);

  /// By the object and the block reference that show the part. Some files
  /// have a surface for each of its faces.
  final _sections = <(CadEntity?, CadPlace?), _Section>{};

  /// The first of the edges of each.
  final _edges = <(CadEntity?, CadPlace?), CadSceneItem>{};

  /// In what is being cut.
  late CadPast _here;
  double _tiny = 0;

  /// [_here], but nothing for what is as good as on the plane.
  double _at(double x, double y, double z) {
    final h = _here(x, y, z);
    return h.abs() <= _tiny ? 0 : h;
  }

  CadScene cut() {
    _corners.room(_was.corners.length);
    _faces.room(_was.faces.length);
    _normals.room(_was.normals.length);
    _lines.room(_was.lines.length);
    _rings.room(_was.rings.length);
    for (final item in _was.items) {
      final m = item._moved;
      _here = m == null ? _past : _past.before(m);
      if (item.isEmpty) {
        // Endless lines have no box.
        _tiny = 0;
        _through(item);
        continue;
      }
      final low = item.low, high = item.high;
      _tiny = 1e-9 * (low.length + high.length + _here.d.abs());
      final (least, most) = _here.within(low, high);
      if (most <= _tiny) {
        _keep(item);
      } else if (least < -_tiny) {
        _through(item);
      }
    }
    for (final s in _sections.values) {
      _close(s);
    }
    return _scene
      ..corners = _corners.list
      ..faces = _faces.list
      ..normals = _normals.list
      ..lines = _lines.list
      ..rings = _rings.list;
  }

  void _add(CadSceneItem item) {
    if (item.primitive is CadTextRun) _scene.texts.add(_scene.items.length);
    _scene.items.add(item);
  }

  /// All of [i].
  void _keep(CadSceneItem i) {
    final corner = _corners.length ~/ 3 - i._corner0;
    final face = _faces.length ~/ 3 - i._face0;
    final line = _lines.length ~/ 6 - i._line0;
    final ring = _rings.length ~/ 2 - i._ring0;
    _corners.copy(_was.corners, i._corner0 * 3, i._corner1 * 3);
    _faces.copy(_was.faces, i._face0 * 3, i._face1 * 3, plus: corner);
    _normals.copy(_was.normals, i._face0 * 9, i._face1 * 9);
    _lines.copy(_was.lines, i._line0 * 6, i._line1 * 6);
    _rings.copy(_was.rings, i._ring0 * 2, i._ring1 * 2, plus: corner);
    _add(i._shifted(corner, face, line, ring).._moved = i._moved);
  }

  CadSceneItem _start(CadPrimitive p, bool ofPart, CadMatrix? moved) =>
      CadSceneItem._(p, ofPart)
        .._moved = moved
        .._corner0 = _corners.length ~/ 3
        .._face0 = _faces.length ~/ 3
        .._line0 = _lines.length ~/ 6
        .._ring0 = _rings.length ~/ 2;

  void _end(CadSceneItem item) => _add(
    item
      .._corner1 = _corners.length ~/ 3
      .._face1 = _faces.length ~/ 3
      .._line1 = _lines.length ~/ 6
      .._ring1 = _rings.length ~/ 2,
  );

  int _corner(CadSceneItem item, double x, double y, double z) {
    _corners
      ..add(x)
      ..add(y)
      ..add(z);
    item._grow(x, y, z);
    return _corners.length ~/ 3 - 1;
  }

  /// What is left of [i], which the plane goes through.
  void _through(CadSceneItem i) {
    final item = _start(i.primitive, i.ofPart, i._moved);
    switch (i.primitive) {
      case CadTextRun():
        // All of it or nothing.
        final m = (i.low + i.high) * 0.5;
        if (_at(m.x, m.y, m.z) > 0) return;
        _box(item, i);
      case CadScanSkin():
        // Cut when it is drawn: its points stay in its own arrays.
        final m = i._scanMatrix!;
        item
          .._scanMatrix = m
          .._scanPast = _here.before(m);
        _box(item, i);
      default:
        final key = (i.source, i.place);
        if (i.ofPart) _edges[key] ??= i;
        for (var l = i._line0; l < i._line1; l++) {
          _line(item, l * 6, endless: i.isEmpty);
        }
        for (var r = i._ring0; r < i._ring1; r++) {
          _ring(item, _was.rings[r * 2], _was.rings[r * 2 + 1]);
        }
        if (i._face1 > i._face0) {
          _surface(item, i, (_sections[key] ??= _Section(i)).pieces);
        }
        if (item._line0 == _lines.length ~/ 6 &&
            item._corner0 == _corners.length ~/ 3) {
          return;
        }
    }
    _end(item);
  }

  void _box(CadSceneItem item, CadSceneItem from) => item
    .._minX = from._minX
    .._minY = from._minY
    .._minZ = from._minZ
    .._maxX = from._maxX
    .._maxY = from._maxY
    .._maxZ = from._maxZ;

  void _line(CadSceneItem item, int at, {required bool endless}) {
    final l = _was.lines;
    var ax = l[at], ay = l[at + 1], az = l[at + 2];
    var bx = l[at + 3], by = l[at + 4], bz = l[at + 5];
    final a = _at(ax, ay, az), b = _at(bx, by, bz);
    // What lies in the plane stays, but edges of a part get new ones there.
    if (a >= 0 && b >= 0 && (item.ofPart || a > 0 || b > 0)) return;
    if (a > 0 || b > 0) {
      final t = a / (a - b);
      final x = ax + (bx - ax) * t, y = ay + (by - ay) * t;
      final z = az + (bz - az) * t;
      if (a > 0) {
        (ax, ay, az) = (x, y, z);
      } else {
        (bx, by, bz) = (x, y, z);
      }
    }
    _lines
      ..add(ax)
      ..add(ay)
      ..add(az)
      ..add(bx)
      ..add(by)
      ..add(bz);
    if (endless) return;
    item
      .._grow(ax, ay, az)
      .._grow(bx, by, bz);
  }

  /// A side that runs along the plane may be there twice or more, which
  /// leaves what is inside the same.
  void _ring(CadSceneItem item, int from, int to) {
    final c = _was.corners, first = _corners.length ~/ 3;
    for (var i = from, j = to - 1; i < to; j = i++) {
      final ax = c[j * 3], ay = c[j * 3 + 1], az = c[j * 3 + 2];
      final bx = c[i * 3], by = c[i * 3 + 1], bz = c[i * 3 + 2];
      final a = _at(ax, ay, az), b = _at(bx, by, bz);
      if (a > 0 && b < 0 || a < 0 && b > 0) {
        final t = a / (a - b);
        _corner(
          item,
          ax + (bx - ax) * t,
          ay + (by - ay) * t,
          az + (bz - az) * t,
        );
      }
      if (b <= 0) _corner(item, bx, by, bz);
    }
    final end = _corners.length ~/ 3;
    if (end == first) return;
    _rings
      ..add(first)
      ..add(end);
  }

  /// What is on the plane counts as past it. So a step in a part that lies
  /// right on it is covered by the cut face, and what only touches it from
  /// beyond leaves nothing.
  void _surface(CadSceneItem item, CadSceneItem i, List<CadVec3> pieces) {
    final c = _was.corners, f = _was.faces, n = _was.normals;
    final count = i._corner1 - i._corner0;
    final past = Float64List(count);
    for (var k = 0, p = i._corner0 * 3; k < count; k++, p += 3) {
      past[k] = _at(c[p], c[p + 1], c[p + 2]);
    }
    // Where each corner is now, plus one.
    final now = Int32List(count);
    int kept(int k) => now[k] != 0
        ? now[k] - 1
        : (now[k] =
                  _corner(
                    item,
                    c[(i._corner0 + k) * 3],
                    c[(i._corner0 + k) * 3 + 1],
                    c[(i._corner0 + k) * 3 + 2],
                  ) +
                  1) -
              1;
    void facing(double x, double y, double z) {
      final l = math.sqrt(x * x + y * y + z * z), s = l > 0 ? 1 / l : 0;
      _normals
        ..add(x * s)
        ..add(y * s)
        ..add(z * s);
    }

    for (var t = i._face0; t < i._face1; t++) {
      final at = t * 3;
      var below = 0;
      for (var k = 0; k < 3; k++) {
        if (past[f[at + k] - i._corner0] < 0) below++;
      }
      if (below == 0) continue;
      if (below == 3) {
        for (var k = 0; k < 3; k++) {
          _faces.add(kept(f[at + k] - i._corner0));
        }
        _normals.copy(n, t * 9, t * 9 + 9);
        continue;
      }
      // Turned so that the one alone on its side comes first.
      var first = 0;
      while ((past[f[at + first] - i._corner0] < 0) != (below == 1)) {
        first++;
      }
      final turn = [for (var k = 0; k < 3; k++) (first + k) % 3];
      final own = [for (final k in turn) f[at + k] - i._corner0];

      /// Where the side between two of them crosses, the first of which
      /// stays: the same for the triangle on the other side of it.
      (CadVec3, CadVec3) cross(int stays, int goes) {
        CadVec3 of(List<double> l, int p) =>
            CadVec3(l[p * 3], l[p * 3 + 1], l[p * 3 + 2]);
        final a = past[own[stays]], b = past[own[goes]];
        final p = of(c, i._corner0 + own[stays]);
        final q = of(c, i._corner0 + own[goes]);
        final u = of(n, at + turn[stays]), v = of(n, at + turn[goes]);
        if (b == 0) return (q, v);
        final s = a / (a - b);
        return (p + (q - p) * s, u + (v - u) * s);
      }

      final (p, u) = below == 1 ? cross(0, 1) : cross(1, 0);
      final (q, v) = below == 1 ? cross(0, 2) : cross(2, 0);
      if (p != q) pieces.addAll([p, q]);
      void stays(int k) {
        _faces.add(kept(own[k]));
        final from = (at + turn[k]) * 3;
        _normals.copy(n, from, from + 3);
      }

      final a = _corner(item, p.x, p.y, p.z);
      final b = p == q ? a : _corner(item, q.x, q.y, q.z);
      if (below == 1) {
        stays(0);
        _faces.addAll([a, b]);
        facing(u.x, u.y, u.z);
        facing(v.x, v.y, v.z);
      } else {
        stays(1);
        stays(2);
        _faces.add(a);
        facing(u.x, u.y, u.z);
        if (p == q) continue;
        stays(2);
        _faces.addAll([b, a]);
        facing(v.x, v.y, v.z);
        facing(u.x, u.y, u.z);
      }
    }
  }

  /// Adds the cut face of a part and the edge round it.
  void _close(_Section s) {
    final (closed, open) = _loopsOf(s.pieces);
    if (closed.isEmpty && open.isEmpty) return;
    final skin = s.skin, p = skin.primitive, moved = skin._moved;
    // With a gap left there is no telling what is inside.
    if (open.isEmpty) {
      final flat = CadScene._(_scene.origin, const []);
      final corners = <double>[], rings = <int>[];
      for (final l in closed) {
        rings.add(corners.length ~/ 3);
        for (final c in l) {
          corners.addAll([c.x, c.y, c.z]);
        }
        rings.add(corners.length ~/ 3);
      }
      flat
        ..corners = Float64List.fromList(corners)
        ..rings = Int32List.fromList(rings);
      final t = areaTriangles(
        flat,
        CadSceneItem._(p, false).._ring1 = closed.length,
      );
      if (t.isNotEmpty) {
        final here = moved == null ? _past : _past.before(moved);
        final n = CadVec3(here.a, here.b, here.c).normalized();
        final item = _start(
          CadScene._like(CadSkin(p.layer, cutFaceColor(p.color), [], []), skin),
          false,
          moved,
        );
        for (var i = 0; i < t.length; i += 3) {
          _faces.add(_corner(item, t[i], t[i + 1], t[i + 2]));
          _normals
            ..add(n.x)
            ..add(n.y)
            ..add(n.z);
        }
        _end(item);
      }
    }
    final edge = _edges[(skin.source, skin.place)] ?? skin;
    final item = _start(
      CadScene._like(
        CadSegments(edge.primitive.layer, edge.primitive.color, Float64List(0)),
        edge,
      ),
      true,
      moved,
    );
    for (final (l, round) in [
      for (final l in closed) (l, true),
      for (final l in open) (l, false),
    ]) {
      for (var i = round ? 0 : 1; i < l.length; i++) {
        for (final c in [l[i == 0 ? l.length - 1 : i - 1], l[i]]) {
          _lines
            ..add(c.x)
            ..add(c.y)
            ..add(c.z);
          item._grow(c.x, c.y, c.z);
        }
      }
    }
    _end(item);
  }
}

/// The outlines that [pieces] make, two ends each: those that go all the way
/// round, and what is left open.
(List<List<CadVec3>>, List<List<CadVec3>>) _loopsOf(List<CadVec3> pieces) {
  final at = <CadVec3, List<int>>{};
  for (var i = 0; i < pieces.length; i++) {
    (at[pieces[i]] ??= []).add(i ~/ 2);
  }
  final used = Uint8List(pieces.length ~/ 2);

  /// On from [from] until there is nothing more, or back at [start].
  List<CadVec3> follow(CadVec3 from, CadVec3 start) {
    final out = <CadVec3>[];
    var p = from;
    while (true) {
      final next = at[p]!.where((i) => used[i] == 0).firstOrNull;
      if (next == null) return out;
      used[next] = 1;
      p = pieces[next * 2] == p ? pieces[next * 2 + 1] : pieces[next * 2];
      out.add(p);
      if (p == start) return out;
    }
  }

  final closed = <List<CadVec3>>[], open = <List<CadVec3>>[];
  for (var i = 0; i < used.length; i++) {
    if (used[i] != 0) continue;
    final start = pieces[i * 2];
    final on = follow(start, start);
    if (on.last == start) {
      closed.add(on);
    } else {
      final back = follow(start, start);
      open.add([...back.reversed, start, ...on]);
    }
  }
  _join(open, closed);
  return (
    [
      for (final l in closed)
        if (_straightened(l, true) case final l when l.length > 2) l,
    ],
    [for (final l in open) _straightened(l, false)],
  );
}

/// Joins ends of [open] that all but meet, as where the pieces of two faces
/// don't match, and moves what that closes to [closed].
void _join(List<List<CadVec3>> open, List<List<CadVec3>> closed) {
  if (open.isEmpty || open.length > 2000) return;
  var low = open.first.first, high = low;
  for (final p in open.expand((l) => l)) {
    low = CadVec3(
      math.min(low.x, p.x),
      math.min(low.y, p.y),
      math.min(low.z, p.z),
    );
    high = CadVec3(
      math.max(high.x, p.x),
      math.max(high.y, p.y),
      math.max(high.z, p.z),
    );
  }
  final reach = 0.005 * (high - low).length;
  for (var i = 0; i < open.length;) {
    final l = open[i];
    // The nearest other end to where it stops, or its own start.
    var best = (l.first - l.last).length, to = i;
    var turned = false;
    // A short piece on its own isn't round.
    if (l.length < 4) best = double.infinity;
    for (var j = i + 1; j < open.length; j++) {
      for (final (p, back) in [(open[j].first, false), (open[j].last, true)]) {
        final d = (p - l.last).length;
        if (d < best) (best, to, turned) = (d, j, back);
      }
    }
    if (best > reach) {
      // Its other end may still go on.
      var more = false;
      for (var j = i + 1; j < open.length && !more; j++) {
        more =
            (open[j].first - l.first).length <= reach ||
            (open[j].last - l.first).length <= reach;
      }
      if (more) {
        open[i] = l.reversed.toList();
      } else {
        i++;
      }
    } else if (to == i) {
      closed.add(l);
      open.removeAt(i);
    } else {
      final next = open.removeAt(to);
      open[i] = [...l, ...turned ? next.reversed : next];
    }
  }
}

/// [l] without the points in the middle of its straight sides.
List<CadVec3> _straightened(List<CadVec3> l, bool round) {
  final out = <CadVec3>[];
  for (var i = 0; i < l.length; i++) {
    final end = !round && (i == 0 || i == l.length - 1);
    if (!end) {
      final a = out.isEmpty ? l[i == 0 ? l.length - 1 : i - 1] : out.last;
      final u = l[i] - a, v = l[(i + 1) % l.length] - l[i];
      if (u.cross(v).length <= 1e-6 * u.length * v.length && u.dot(v) >= 0) {
        continue;
      }
    }
    out.add(l[i]);
  }
  return out;
}
