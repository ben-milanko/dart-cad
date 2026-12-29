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
        if (i._line1 > i._line0) {
          _cutLines(item, i._line0, i._line1, endless: i.isEmpty);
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

  void _cutLines(CadSceneItem item, int from, int to, {required bool endless}) {
    final l = _was.lines;
    final ha = _here.a, hb = _here.b, hc = _here.c, hd = _here.d;
    final tiny = _tiny, ofPart = item.ofPart;
    var minX = item._minX, maxX = item._maxX;
    var minY = item._minY, maxY = item._maxY;
    var minZ = item._minZ, maxZ = item._maxZ;
    final end = to * 6;
    for (var at = from * 6; at < end; at += 6) {
      var ax = l[at], ay = l[at + 1], az = l[at + 2];
      var bx = l[at + 3], by = l[at + 4], bz = l[at + 5];
      var a = ha * ax + hb * ay + hc * az + hd;
      if (a.abs() <= tiny) a = 0;
      var b = ha * bx + hb * by + hc * bz + hd;
      if (b.abs() <= tiny) b = 0;
      // What lies in the plane stays, but edges of a part get new ones there.
      if (a >= 0 && b >= 0 && (ofPart || a > 0 || b > 0)) continue;
      if (a > 0 || b > 0) {
        final t = a / (a - b);
        final x = ax + (bx - ax) * t, y = ay + (by - ay) * t;
        final z = az + (bz - az) * t;
        if (a > 0) {
          ax = x;
          ay = y;
          az = z;
        } else {
          bx = x;
          by = y;
          bz = z;
        }
      }
      _lines.room(6);
      final out = _lines._all;
      final len = _lines.length;
      out[len] = ax;
      out[len + 1] = ay;
      out[len + 2] = az;
      out[len + 3] = bx;
      out[len + 4] = by;
      out[len + 5] = bz;
      _lines.length = len + 6;
      if (!endless) {
        if (ax < minX) minX = ax;
        if (ax > maxX) maxX = ax;
        if (ay < minY) minY = ay;
        if (ay > maxY) maxY = ay;
        if (az < minZ) minZ = az;
        if (az > maxZ) maxZ = az;
        if (bx < minX) minX = bx;
        if (bx > maxX) maxX = bx;
        if (by < minY) minY = by;
        if (by > maxY) maxY = by;
        if (bz < minZ) minZ = bz;
        if (bz > maxZ) maxZ = bz;
      }
    }
    if (!endless) {
      item
        .._minX = minX
        .._maxX = maxX
        .._minY = minY
        .._maxY = maxY
        .._minZ = minZ
        .._maxZ = maxZ;
    }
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
    final c0 = i._corner0;
    final count = i._corner1 - c0;
    final past = Float64List(count);
    final ha = _here.a, hb = _here.b, hc = _here.c, hd = _here.d;
    final tiny = _tiny;
    for (var k = 0, p = c0 * 3; k < count; k++, p += 3) {
      final h = ha * c[p] + hb * c[p + 1] + hc * c[p + 2] + hd;
      past[k] = h.abs() <= tiny ? 0 : h;
    }
    // Where each corner is now, plus one.
    final now = Int32List(count);
    int kept(int k) {
      final idx = now[k];
      if (idx != 0) return idx - 1;
      final p = (c0 + k) * 3;
      final id = _corner(item, c[p], c[p + 1], c[p + 2]);
      now[k] = id + 1;
      return id;
    }

    void facing(double x, double y, double z) {
      final l = math.sqrt(x * x + y * y + z * z), s = l > 0 ? 1 / l : 0;
      _normals
        ..add(x * s)
        ..add(y * s)
        ..add(z * s);
    }

    for (var t = i._face0; t < i._face1; t++) {
      final at = t * 3;
      final k0 = f[at] - c0, k1 = f[at + 1] - c0, k2 = f[at + 2] - c0;
      final b0 = past[k0] < 0, b1 = past[k1] < 0, b2 = past[k2] < 0;
      final below = (b0 ? 1 : 0) + (b1 ? 1 : 0) + (b2 ? 1 : 0);
      if (below == 0) continue;
      if (below == 3) {
        _faces
          ..add(kept(k0))
          ..add(kept(k1))
          ..add(kept(k2));
        _normals.copy(n, t * 9, t * 9 + 9);
        continue;
      }
      // Turned so that the one alone on its side comes first.
      final want = below == 1;
      final int t0, t1, t2, o0, o1, o2;
      if (b0 == want) {
        t0 = 0;
        t1 = 1;
        t2 = 2;
        o0 = k0;
        o1 = k1;
        o2 = k2;
      } else if (b1 == want) {
        t0 = 1;
        t1 = 2;
        t2 = 0;
        o0 = k1;
        o1 = k2;
        o2 = k0;
      } else {
        t0 = 2;
        t1 = 0;
        t2 = 1;
        o0 = k2;
        o1 = k0;
        o2 = k1;
      }

      /// Where the side between two of them crosses, the first of which
      /// stays: the same for the triangle on the other side of it.
      (double, double, double, double, double, double) cross(
        int stayOwn,
        int stayTurn,
        int goOwn,
        int goTurn,
      ) {
        final a = past[stayOwn], b = past[goOwn];
        final po = (c0 + stayOwn) * 3, qo = (c0 + goOwn) * 3;
        final uo = (at + stayTurn) * 3, vo = (at + goTurn) * 3;
        if (b == 0) {
          return (c[qo], c[qo + 1], c[qo + 2], n[vo], n[vo + 1], n[vo + 2]);
        }
        final s = a / (a - b);
        final px = c[po], py = c[po + 1], pz = c[po + 2];
        final ux = n[uo], uy = n[uo + 1], uz = n[uo + 2];
        return (
          px + (c[qo] - px) * s,
          py + (c[qo + 1] - py) * s,
          pz + (c[qo + 2] - pz) * s,
          ux + (n[vo] - ux) * s,
          uy + (n[vo + 1] - uy) * s,
          uz + (n[vo + 2] - uz) * s,
        );
      }

      final (px, py, pz, ux, uy, uz) = want
          ? cross(o0, t0, o1, t1)
          : cross(o1, t1, o0, t0);
      final (qx, qy, qz, vx, vy, vz) = want
          ? cross(o0, t0, o2, t2)
          : cross(o2, t2, o0, t0);
      final samePQ = px == qx && py == qy && pz == qz;
      if (!samePQ) {
        pieces
          ..add(CadVec3(px, py, pz))
          ..add(CadVec3(qx, qy, qz));
      }
      final a = _corner(item, px, py, pz);
      final b = samePQ ? a : _corner(item, qx, qy, qz);
      if (want) {
        _faces
          ..add(kept(o0))
          ..add(a)
          ..add(b);
        final from0 = (at + t0) * 3;
        _normals.copy(n, from0, from0 + 3);
        facing(ux, uy, uz);
        facing(vx, vy, vz);
      } else {
        final from1 = (at + t1) * 3, from2 = (at + t2) * 3;
        final kStay2 = kept(o2);
        _faces
          ..add(kept(o1))
          ..add(kStay2)
          ..add(a);
        _normals.copy(n, from1, from1 + 3);
        _normals.copy(n, from2, from2 + 3);
        facing(ux, uy, uz);
        if (samePQ) continue;
        _faces
          ..add(kStay2)
          ..add(b)
          ..add(a);
        _normals.copy(n, from2, from2 + 3);
        facing(vx, vy, vz);
        facing(ux, uy, uz);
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
      final list = at[p]!;
      var next = -1;
      for (var k = 0; k < list.length; k++) {
        final idx = list[k];
        if (used[idx] == 0) {
          next = idx;
          break;
        }
      }
      if (next < 0) return out;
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
  final first = open.first.first;
  var minX = first.x, minY = first.y, minZ = first.z;
  var maxX = minX, maxY = minY, maxZ = minZ;
  for (var li = 0; li < open.length; li++) {
    final l = open[li];
    for (var pi = 0; pi < l.length; pi++) {
      final p = l[pi];
      if (p.x < minX) minX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.z < minZ) minZ = p.z;
      if (p.x > maxX) maxX = p.x;
      if (p.y > maxY) maxY = p.y;
      if (p.z > maxZ) maxZ = p.z;
    }
  }
  final dx = maxX - minX, dy = maxY - minY, dz = maxZ - minZ;
  final reach = 0.005 * math.sqrt(dx * dx + dy * dy + dz * dz);
  final reach2 = reach * reach;
  for (var i = 0; i < open.length;) {
    final l = open[i];
    final last = l.last;
    final lx = last.x, ly = last.y, lz = last.z;
    // The nearest other end to where it stops, or its own start.
    var best2 = double.infinity;
    var to = i;
    var turned = false;
    // A short piece on its own isn't round.
    if (l.length >= 4) {
      final f = l.first;
      final fx = f.x - lx, fy = f.y - ly, fz = f.z - lz;
      best2 = fx * fx + fy * fy + fz * fz;
    }
    for (var j = i + 1; j < open.length; j++) {
      final oj = open[j];
      final a = oj.first;
      final ax = a.x - lx, ay = a.y - ly, az = a.z - lz;
      final da = ax * ax + ay * ay + az * az;
      if (da < best2) {
        best2 = da;
        to = j;
        turned = false;
      }
      final b = oj.last;
      final bx = b.x - lx, by = b.y - ly, bz = b.z - lz;
      final db = bx * bx + by * by + bz * bz;
      if (db < best2) {
        best2 = db;
        to = j;
        turned = true;
      }
    }
    if (best2 > reach2) {
      // Its other end may still go on.
      final f = l.first;
      final fx = f.x, fy = f.y, fz = f.z;
      var more = false;
      for (var j = i + 1; j < open.length; j++) {
        final oj = open[j];
        final a = oj.first;
        final ax = a.x - fx, ay = a.y - fy, az = a.z - fz;
        if (ax * ax + ay * ay + az * az <= reach2) {
          more = true;
          break;
        }
        final b = oj.last;
        final bx = b.x - fx, by = b.y - fy, bz = b.z - fz;
        if (bx * bx + by * by + bz * bz <= reach2) {
          more = true;
          break;
        }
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
