import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'area_triangles.dart';
import 'builder.dart';
import 'display_list.dart';
import 'transform.dart';

part 'scene_cut.dart';

/// What a [CadScene] holds of one primitive of the drawing.
class CadSceneItem {
  CadSceneItem._(this.primitive, this.ofPart);

  final CadPrimitive primitive;

  /// Whether this is an edge of a part whose faces are in the scene too.
  final bool ofPart;

  /// The top-level entity this was drawn from.
  CadEntity? get source => primitive.source;

  /// The block reference it is part of, the innermost one; null for what is
  /// in model space itself.
  CadPlace? get place => primitive.place;

  /// Where it is shown instead, from and to coordinates relative to
  /// [CadScene.origin]; null where it was drawn. See [CadScene.move].
  CadMatrix? get moved => _moved;
  CadMatrix? _moved;

  int _corner0 = 0, _corner1 = 0, _face0 = 0, _face1 = 0;
  int _line0 = 0, _line1 = 0, _ring0 = 0, _ring1 = 0;
  double _minX = double.infinity, _maxX = double.negativeInfinity;
  double _minY = double.infinity, _maxY = double.negativeInfinity;
  double _minZ = double.infinity, _maxZ = double.negativeInfinity;

  /// For a [CadScanSkin], from the points of the scan to the coordinates
  /// here, relative to [CadScene.origin].
  CadMatrix? get scanMatrix => _scanMatrix;
  CadMatrix? _scanMatrix;

  /// For a [CadScanSkin] in a scene that is cut open, how far past the plane
  /// its points are. Null when all of it shows.
  CadPast? get scanPast => _scanPast;
  CadPast? _scanPast;

  /// Its box, relative to [CadScene.origin]; empty when [low] is past
  /// [high].
  CadVec3 get low => CadVec3(_minX, _minY, _minZ);
  CadVec3 get high => CadVec3(_maxX, _maxY, _maxZ);

  /// Ranges of the scene's arrays: corners, faces, lines and rings.
  (int, int) get corners => (_corner0, _corner1);
  (int, int) get faces => (_face0, _face1);
  (int, int) get lines => (_line0, _line1);
  (int, int) get rings => (_ring0, _ring1);

  bool get isEmpty => _minX > _maxX;

  /// [low] and [high] of where it is shown, [moved] or not.
  (CadVec3, CadVec3) get box {
    final m = _moved;
    if (m == null || isEmpty) return (low, high);
    final c = m.map((low + high) * 0.5), h = (high - low) * 0.5;
    final r = CadVec3(
      m.a.abs() * h.x + m.b.abs() * h.y + m.c.abs() * h.z,
      m.d.abs() * h.x + m.e.abs() * h.y + m.f.abs() * h.z,
      m.g.abs() * h.x + m.h.abs() * h.y + m.i.abs() * h.z,
    );
    return (c - r, c + r);
  }

  /// The same in a scene that has it this much further on in its arrays, and
  /// where it was drawn.
  CadSceneItem _shifted(int corner, int face, int line, int ring) =>
      CadSceneItem._(primitive, ofPart)
        .._corner0 = _corner0 + corner
        .._corner1 = _corner1 + corner
        .._face0 = _face0 + face
        .._face1 = _face1 + face
        .._line0 = _line0 + line
        .._line1 = _line1 + line
        .._ring0 = _ring0 + ring
        .._ring1 = _ring1 + ring
        .._minX = _minX
        .._maxX = _maxX
        .._minY = _minY
        .._maxY = _maxY
        .._minZ = _minZ
        .._maxZ = _maxZ
        .._scanMatrix = _scanMatrix
        .._scanPast = _scanPast;

  void _grow(double x, double y, double z) {
    if (x < _minX) _minX = x;
    if (x > _maxX) _maxX = x;
    if (y < _minY) _minY = y;
    if (y > _maxY) _maxY = y;
    if (z < _minZ) _minZ = z;
    if (z > _maxZ) _maxZ = z;
  }
}

/// Everything in model space, in space, as flat arrays that a renderer can
/// go through many times a second.
class CadScene {
  CadScene._(this.origin, this.layers);

  /// Gathers model space of [drawing], without [hidden], with the layers as
  /// they are in the viewport [through].
  factory CadScene.of(
    CadDrawing drawing, {
    Set<CadEntity> hidden = const {},
    CadViewport? through,
  }) => CadScene.from(
    CadDisplayListBuilder(
      drawing,
      spatial: true,
      hidden: hidden,
      frozenLayers: through?.frozenLayers ?? const [],
      layerLooks: through?.layerLooks ?? const {},
    ).buildModel(),
  );

  /// From a display list built with [CadDisplayListBuilder.spatial]. What
  /// [was] has of the same primitives is copied from there.
  factory CadScene.from(CadDisplayList list, {CadScene? was}) =>
      (_SceneBuilder(list, was)..add(list.primitives)).build();

  /// The surface of one part, to be shown in place of what this scene has of
  /// it in [place], as when it is being folded. It has the same layer, colour
  /// and origin. Null when there is no such part here.
  ///
  /// [points] are x, y, z in the coordinates of the drawing, [faces] three of
  /// them for each triangle and [edges] two for each line. [normals] are x,
  /// y, z too, and [normalOf] says which one each corner of [faces] has.
  CadScene? standIn(
    CadPlace place, {
    required Float64List points,
    required Int32List faces,
    required Int32List edges,
    required Float64List normals,
    required Int32List normalOf,
  }) {
    CadSceneItem? skin, edge;
    for (final i in items) {
      if (!(i.place?.isIn(place) ?? false)) continue;
      if (i.primitive is CadSkin) skin ??= i;
      if (i.ofPart) edge ??= i;
      if (skin != null && edge != null) break;
    }
    if (skin == null) return null;
    final out = CadScene._(origin, layers);
    final corners = Float64List(points.length);
    final whole = CadSceneItem._(
      _like(CadSkin(skin.primitive.layer, skin.primitive.color, [], []), skin),
      false,
    );
    for (var i = 0; i < points.length; i += 3) {
      final x = corners[i] = points[i] - origin.x;
      final y = corners[i + 1] = points[i + 1] - origin.y;
      final z = corners[i + 2] = points[i + 2] - origin.z;
      whole._grow(x, y, z);
    }
    final facing = Float32List(faces.length * 3);
    for (var i = 0, to = 0; i < faces.length; i++) {
      final n = normalOf[i] * 3;
      facing[to++] = normals[n];
      facing[to++] = normals[n + 1];
      facing[to++] = normals[n + 2];
    }
    final lines = Float64List(edges.length * 3);
    for (var i = 0, to = 0; i < edges.length; i++) {
      final p = edges[i] * 3;
      lines[to++] = corners[p];
      lines[to++] = corners[p + 1];
      lines[to++] = corners[p + 2];
    }
    whole
      .._corner1 = points.length ~/ 3
      .._face1 = faces.length ~/ 3;
    out.items.add(whole);
    final from = (edge ?? skin);
    out.items.add(
      CadSceneItem._(
          _like(
            CadSegments(
              from.primitive.layer,
              from.primitive.color,
              Float64List(0),
            ),
            from,
          ),
          true,
        )
        .._corner0 = whole._corner1
        .._corner1 = whole._corner1
        .._face0 = whole._face1
        .._face1 = whole._face1
        .._line1 = edges.length ~/ 2
        .._minX = whole._minX
        .._minY = whole._minY
        .._minZ = whole._minZ
        .._maxX = whole._maxX
        .._maxY = whole._maxY
        .._maxZ = whole._maxZ,
    );
    return out
      ..corners = corners
      ..faces = faces
      ..normals = facing
      ..lines = lines
      ..rings = Int32List(0);
  }

  static CadPrimitive _like(CadPrimitive p, CadSceneItem item) => p
    ..source = item.source
    ..place = item.place
    ..opacity = item.primitive.opacity
    ..frozenBy = item.primitive.frozenBy;

  /// This with everything in [other], which has the same origin, after it.
  CadScene joined(CadScene other) {
    final corner = corners.length ~/ 3, face = faceCount, line = lineCount;
    final ring = rings.length ~/ 2;
    return CadScene._(origin, layers)
      ..items.addAll(items)
      ..items.addAll([
        for (final i in other.items)
          i._shifted(corner, face, line, ring).._moved = i._moved,
      ])
      ..texts.addAll(texts)
      ..texts.addAll([for (final i in other.texts) i + items.length])
      ..corners = (Float64List(corners.length + other.corners.length)
        ..setAll(0, corners)
        ..setAll(corners.length, other.corners))
      ..faces = (Int32List(faces.length + other.faces.length)
        ..setAll(0, faces)
        ..setAll(faces.length, [for (final i in other.faces) i + corner]))
      ..normals = (Float32List(normals.length + other.normals.length)
        ..setAll(0, normals)
        ..setAll(normals.length, other.normals))
      ..lines = (Float64List(lines.length + other.lines.length)
        ..setAll(0, lines)
        ..setAll(lines.length, other.lines))
      ..rings = (Int32List(rings.length + other.rings.length)
        ..setAll(0, rings)
        ..setAll(rings.length, [for (final i in other.rings) i + corner]));
  }

  /// What the coordinates below are relative to, so that they stay small
  /// for a drawing far from zero.
  final CadVec3 origin;

  /// Names of the layers in use.
  final List<String> layers;

  final items = <CadSceneItem>[];

  /// The texts, by the index of their item.
  final texts = <int>[];

  /// Corners of faces and rings: x, y, z.
  late final Float64List corners;

  /// Faces as triangles: three corners each.
  late final Int32List faces;

  /// For each corner of each of [faces], the direction the surface faces
  /// there: smooth across the pieces of a curved one. Either side may be
  /// the outside.
  late final Float32List normals;

  /// Lines: x, y, z of both ends.
  late final Float64List lines;

  /// Where in [corners] each ring of the filled areas starts and ends.
  late final Int32List rings;

  /// Goes up with every [move].
  int get moves => _moves;
  int _moves = 0;

  /// Everything drawn from the top-level entity [source].
  Iterable<CadSceneItem> itemsOf(CadEntity source) =>
      items.where((i) => identical(i.source, source));

  /// Everything in the block reference [place], nested ones included.
  Iterable<CadSceneItem> itemsIn(CadPlace place) =>
      items.where((i) => i.place?.isIn(place) ?? false);

  /// Shows [items] moved, turned or both by [by], in the coordinates of the
  /// drawing, from where they were drawn; back there when null. The drawing
  /// stays as it is, so this is for following a pointer or a solver: it
  /// costs nothing to gather.
  void move(Iterable<CadSceneItem> items, CadMatrix? by) {
    final m = by == null
        ? null
        : CadMatrix.translation(-origin.x, -origin.y, -origin.z) *
              by *
              CadMatrix.translation(origin.x, origin.y, origin.z);
    for (final i in items) {
      i._moved = m;
    }
    _moves++;
  }

  int get faceCount => faces.length ~/ 3;
  int get lineCount => lines.length ~/ 6;

  /// The box around what [include] accepts, relative to [origin]; null when
  /// that is nothing. Leaves out a few strays far from everything else.
  (CadVec3, CadVec3)? box(bool Function(CadSceneItem item) include) {
    final used = [
      for (final i in items)
        if (!i.isEmpty && include(i)) i,
    ];
    if (used.isEmpty) return null;
    (CadVec3, CadVec3) around(Iterable<CadSceneItem> items) {
      final b = CadSceneItem._(used.first.primitive, false);
      for (final i in items) {
        final (low, high) = i.box;
        b
          .._grow(low.x, low.y, low.z)
          .._grow(high.x, high.y, high.z);
      }
      return (b.low, b.high);
    }

    if (used.length < 50) return around(used);
    (double, double) middle(double Function(CadSceneItem) at) {
      final all = Float64List(used.length);
      for (var i = 0; i < used.length; i++) {
        all[i] = at(used[i]);
      }
      all.sort();
      final skip = (all.length * 0.01).round();
      return (all[skip], all[all.length - 1 - skip]);
    }

    final (x0, x1) = middle((i) => (i._minX + i._maxX) / 2);
    final (y0, y1) = middle((i) => (i._minY + i._maxY) / 2);
    final (z0, z1) = middle((i) => (i._minZ + i._maxZ) / 2);
    // Room for things as large as all of that, on every side.
    final room = math.max(x1 - x0, math.max(y1 - y0, z1 - z0));
    final near = used.where(
      (i) =>
          i._minX >= x0 - room &&
          i._maxX <= x1 + room &&
          i._minY >= y0 - room &&
          i._maxY <= y1 + room &&
          i._minZ >= z0 - room &&
          i._maxZ <= z1 + room,
    );
    return around(near.isEmpty ? used : near);
  }
}

class _SceneBuilder {
  _SceneBuilder(CadDisplayList list, CadScene? was)
    : _scene = CadScene._(_startAt(list.primitives, was), list.layers),
      _was = was {
    if (was == null || was.origin != _scene.origin) {
      _was = null;
      return;
    }
    _corners.room(was.corners.length);
    _faces.room(was.faces.length);
    _normals.room(was.normals.length);
    _lines.room(was.lines.length);
    _rings.room(was.rings.length);
    CadEntity? last;
    for (final (i, item) in was.items.indexed) {
      final entity = _entityOf(item.primitive);
      if (entity == null || identical(entity, last)) continue;
      last = entity;
      _firstOf[entity] ??= i;
    }
  }

  /// What [p] was drawn from. What is inside a clipped reference only knows
  /// its place.
  static CadEntity? _entityOf(CadPrimitive p) =>
      p.source ?? p.place?.path.first;

  final CadScene _scene;

  /// The scene that what hasn't changed is copied from.
  CadScene? _was;

  /// The item of [_was] after the last one copied, and the first of each
  /// entity.
  int _next = 0;
  final _firstOf = Map<CadEntity, int>.identity();
  final _corners = _Numbers<double, Float64List>(Float64List.new);
  final _faces = _Numbers<int, Int32List>(Int32List.new);
  final _normals = _Numbers<double, Float32List>(Float32List.new);
  final _lines = _Numbers<double, Float64List>(Float64List.new);
  final _rings = _Numbers<int, Int32List>(Int32List.new);

  /// The origin of [was] for as long as that is near.
  static CadVec3 _startAt(List<CadPrimitive> all, CadScene? was) {
    final origin = _originOf(all);
    return was != null && (was.origin - origin).length < 1e6
        ? was.origin
        : origin;
  }

  static CadVec3 _originOf(List<CadPrimitive> all) {
    for (final p in all) {
      switch (p) {
        case CadSkin(:final points) when points.isNotEmpty:
          return points.first;
        case CadScanSkin(:final matrix):
          return matrix.map(CadVec3.zero);
        case CadClipGroup(:final children) when children.isNotEmpty:
          return _originOf(children);
        case CadStroke(:final spatial?) || CadSegments(:final spatial?):
          final l = spatial.lines.first;
          if (l.length >= 3) return CadVec3(l[0], l[1], l[2]);
        default:
      }
    }
    return CadVec3.zero;
  }

  late final double _ox = _scene.origin.x;
  late final double _oy = _scene.origin.y;
  late final double _oz = _scene.origin.z;

  /// Outlines of the clipped references around what is being added, seen
  /// from above.
  final _clips = <Float64List>[];

  /// Endless lines, which get a length once the size of the rest is known.
  final _endless = <(CadSceneItem, Float64List)>[];

  void add(List<CadPrimitive> all) {
    for (var i = 0; i < all.length; i++) {
      final copied = _copy(all, i);
      if (copied > 0) {
        i += copied - 1;
        continue;
      }
      final p = all[i];
      switch (p) {
        case CadClipGroup():
          _clips.add(p.clip);
          add(p.children);
          _clips.removeLast();
        case CadStroke(:final spatial?):
          final l = spatial.lines.first;
          final item = _start(p, spatial.ofPart);
          if (p.endlessFrom != null) {
            _endless.add((item, l));
          } else if (l.length == 3) {
            _line(item, l, 0, 0);
          } else {
            for (var i = 0; i + 5 < l.length; i += 3) {
              _line(item, l, i, i + 3);
            }
            if (p.closed && l.length > 6) _line(item, l, l.length - 3, 0);
          }
          _end(item);
        case CadSegments(:final spatial?):
          final l = spatial.lines.first;
          final item = _start(p, spatial.ofPart);
          for (var i = 0; i + 5 < l.length; i += 6) {
            _line(item, l, i, i + 3);
          }
          _end(item);
        case CadSkin():
          _skin(p);
        case CadScanSkin():
          _scan(p);
        case CadFill(:final spatial?):
          final item = _start(p, false);
          for (final ring in spatial.lines) {
            if (_isClipped(ring)) continue;
            _rings.add(_corners.length ~/ 3);
            _rings.add(_corners.length ~/ 3 + ring.length ~/ 3);
            for (var i = 0; i + 2 < ring.length; i += 3) {
              _corner(item, ring[i], ring[i + 1], ring[i + 2]);
            }
          }
          _end(item);
        case CadTextRun(spatial: CadSpatial(:final plane?)):
          final at = plane.map(CadVec3(p.x, p.y));
          if (_isOutside(at.x, at.y)) continue;
          final item = _start(p, false);
          // A box that its text fits in, whichever way it runs.
          final b = p.bounds;
          for (final (x, y) in [
            (b.minX, b.minY),
            (b.maxX, b.minY),
            (b.maxX, b.maxY),
            (b.minX, b.maxY),
          ]) {
            if (!x.isFinite || !y.isFinite) continue;
            final q = plane.map(CadVec3(x, y));
            item._grow(q.x - _ox, q.y - _oy, q.z - _oz);
          }
          _scene.texts.add(_scene.items.length - 1);
          _end(item);
        default:
      }
    }
  }

  /// Adds as many of [all] from [from] on as [_was] has in that order, and
  /// gives how many those are.
  int _copy(List<CadPrimitive> all, int from) {
    final was = _was;
    if (was == null) return 0;
    final items = was.items;
    bool isAt(int at, CadPrimitive p) =>
        at < items.length &&
        identical(items[at].primitive, p) &&
        // The length of an endless line depends on everything else.
        !(p is CadStroke && p.endlessFrom != null);
    final p = all[from];
    var at = _next;
    if (!isAt(at, p)) {
      final first = _firstOf[_entityOf(p)];
      if (first == null || !isAt(first, p)) return 0;
      at = first;
    }
    var n = 1;
    while (from + n < all.length && isAt(at + n, all[from + n])) {
      n++;
    }
    _next = at + n;
    final a = items[at], b = items[at + n - 1];
    final corner = _corners.length ~/ 3 - a._corner0;
    final face = _faces.length ~/ 3 - a._face0;
    final line = _lines.length ~/ 6 - a._line0;
    final ring = _rings.length ~/ 2 - a._ring0;
    _corners.copy(was.corners, a._corner0 * 3, b._corner1 * 3);
    _faces.copy(was.faces, a._face0 * 3, b._face1 * 3, plus: corner);
    _normals.copy(was.normals, a._face0 * 9, b._face1 * 9);
    _lines.copy(was.lines, a._line0 * 6, b._line1 * 6);
    _rings.copy(was.rings, a._ring0 * 2, b._ring1 * 2, plus: corner);
    for (var i = at; i < at + n; i++) {
      final old = items[i];
      if (old.primitive is CadTextRun) _scene.texts.add(_scene.items.length);
      _scene.items.add(old._shifted(corner, face, line, ring));
    }
    return n;
  }

  CadSceneItem _start(CadPrimitive p, bool ofPart) {
    final item = CadSceneItem._(p, ofPart)
      .._corner0 = _corners.length ~/ 3
      .._face0 = _faces.length ~/ 3
      .._line0 = _lines.length ~/ 6
      .._ring0 = _rings.length ~/ 2;
    _scene.items.add(item);
    return item;
  }

  void _end(CadSceneItem item) => item
    .._corner1 = _corners.length ~/ 3
    .._face1 = _faces.length ~/ 3
    .._line1 = _lines.length ~/ 6
    .._ring1 = _rings.length ~/ 2;

  void _corner(CadSceneItem item, double x, double y, double z) {
    x -= _ox;
    y -= _oy;
    z -= _oz;
    _corners
      ..add(x)
      ..add(y)
      ..add(z);
    item._grow(x, y, z);
  }

  void _line(CadSceneItem item, Float64List l, int a, int b) {
    if (_clips.isEmpty) {
      _piece(item, l, a, b, 0, 1);
      return;
    }
    // Cut where it crosses an outline, and keep the pieces inside them all.
    final ax = l[a], ay = l[a + 1], dx = l[b] - ax, dy = l[b + 1] - ay;
    final cuts = [0.0, 1.0];
    for (final c in _clips) {
      for (var i = 0; i + 1 < c.length; i += 2) {
        final j = (i + 2) % c.length;
        final ex = c[j] - c[i], ey = c[j + 1] - c[i + 1];
        final det = dx * ey - dy * ex;
        if (det == 0) continue;
        final px = c[i] - ax, py = c[i + 1] - ay;
        final t = (px * ey - py * ex) / det, s = (px * dy - py * dx) / det;
        if (t > 0 && t < 1 && s >= 0 && s <= 1) cuts.add(t);
      }
    }
    cuts.sort();
    for (var i = 0; i + 1 < cuts.length; i++) {
      final mid = (cuts[i] + cuts[i + 1]) / 2;
      if (_isOutside(ax + dx * mid, ay + dy * mid)) continue;
      _piece(item, l, a, b, cuts[i], cuts[i + 1]);
    }
  }

  void _piece(
    CadSceneItem item,
    Float64List l,
    int a,
    int b,
    double from,
    double to,
  ) {
    for (final t in [from, to]) {
      final x = l[a] + (l[b] - l[a]) * t - _ox;
      final y = l[a + 1] + (l[b + 1] - l[a + 1]) * t - _oy;
      final z = l[a + 2] + (l[b + 2] - l[a + 2]) * t - _oz;
      _lines
        ..add(x)
        ..add(y)
        ..add(z);
      item._grow(x, y, z);
    }
  }

  bool _isOutside(double x, double y) {
    for (final c in _clips) {
      var inside = false;
      for (var i = 0, j = c.length - 2; i + 1 < c.length; j = i, i += 2) {
        if ((c[i + 1] > y) != (c[j + 1] > y) &&
            x < (c[j] - c[i]) * (y - c[i + 1]) / (c[j + 1] - c[i + 1]) + c[i]) {
          inside = !inside;
        }
      }
      if (!inside) return true;
    }
    return false;
  }

  /// Whether the middle of the corners [p] is outside a clipped reference.
  /// A face or area that crosses the outline is drawn whole or not at all.
  bool _isClipped(Float64List p) {
    if (_clips.isEmpty) return false;
    var x = 0.0, y = 0.0;
    for (var i = 0; i + 2 < p.length; i += 3) {
      x += p[i];
      y += p[i + 1];
    }
    final n = p.length ~/ 3;
    return _isOutside(x / n, y / n);
  }

  void _scan(CadScanSkin p) {
    final item = _start(p, false);
    final m = item._scanMatrix =
        CadMatrix.translation(-_ox, -_oy, -_oz) * p.matrix;
    for (final c in p.scan.cells) {
      final a = c.low, b = c.high;
      for (final x in [a.x, b.x]) {
        for (final y in [a.y, b.y]) {
          for (final z in [a.z, b.z]) {
            final q = m.map(CadVec3(x, y, z));
            item._grow(q.x, q.y, q.z);
          }
        }
      }
    }
    _end(item);
  }

  /// Pieces of a surface that meet at less than this look like one curve.
  static final _smooth = math.cos(math.pi / 6);

  void _skin(CadSkin p) {
    final item = _start(p, false);
    final base = _corners.length ~/ 3;
    final face0 = _faces.length;
    final pts = p.points;
    final count = pts.length;
    _corners.room(count * 3);
    for (var i = 0; i < count; i++) {
      final c = pts[i];
      _corner(item, c.x, c.y, c.z);
    }
    // One number for the corners of neighbours, which come as points of
    // their own in most files.
    final same = Int32List(count);
    final seen = <CadVec3, int>{};
    for (var i = 0; i < count; i++) {
      same[i] = seen.putIfAbsent(pts[i], () => i);
    }
    // Estimate triangle count to avoid resizing typed arrays.
    var estTris = 0;
    for (final f in p.faces) {
      if (f.length >= 3) estTris += f.length - 2;
    }
    _faces.room(estTris * 3);
    final wVec = Float64List(estTris * 3);
    final uVec = Float64List(estTris * 3);
    var triCount = 0;
    // Sides of triangles that aren't to look smooth, as two of [same].
    final sharp = <int>{};
    final hidden = p.hiddenEdges;
    int side(int a, int b) => a < b ? a * count + b : b * count + a;
    final around = List<List<int>?>.filled(count, null);
    for (var at = 0; at < p.faces.length; at++) {
      final f = p.faces[at];
      final flen = f.length;
      var bad = false;
      for (var i = 0; i < flen; i++) {
        final idx = f[i];
        if (idx < 0 || idx >= count) {
          bad = true;
          break;
        }
      }
      if (bad) continue;
      final f0 = f[0];
      final a = pts[f0];
      final ax = a.x, ay = a.y, az = a.z;
      final s0 = same[f0];
      final hid = hidden == null ? 0 : hidden[at];
      for (var k = 1; k + 1 < flen; k++) {
        final fk = f[k], fk1 = f[k + 1];
        final b = pts[fk], c = pts[fk1];
        final ux = b.x - ax, uy = b.y - ay, uz = b.z - az;
        final vx = c.x - ax, vy = c.y - ay, vz = c.z - az;
        final nx = uy * vz - uz * vy;
        final ny = uz * vx - ux * vz;
        final nz = ux * vy - uy * vx;
        final l = math.sqrt(nx * nx + ny * ny + nz * nz);
        if (l == 0 || !l.isFinite) continue;
        if (_clips.isNotEmpty) {
          if (_isOutside((ax + b.x + c.x) / 3, (ay + b.y + c.y) / 3)) continue;
        }
        final t = triCount++;
        final sk = same[fk], sk1 = same[fk1];
        _faces
          ..add(base + f0)
          ..add(base + fk)
          ..add(base + fk1);
        (around[s0] ??= []).add(t);
        (around[sk] ??= []).add(t);
        (around[sk1] ??= []).add(t);
        if (hidden != null) {
          if (k == 1 && (hid & 1) == 0) {
            sharp.add(side(s0, same[f[1]]));
          }
          if ((hid >> k & 1) == 0) {
            sharp.add(side(sk, sk1));
          }
          if (k + 2 == flen && (hid >> (k + 1) & 1) == 0) {
            sharp.add(side(sk1, s0));
          }
        }
        final o = t * 3;
        wVec[o] = nx;
        wVec[o + 1] = ny;
        wVec[o + 2] = nz;
        final inv = 1 / l;
        uVec[o] = nx * inv;
        uVec[o + 1] = ny * inv;
        uVec[o + 2] = nz * inv;
      }
    }
    // Those of [all], the triangles around the corner [s], that [from] goes
    // over into without crossing a sharp side.
    final queue = <int>[];
    final hasSharp = sharp.isNotEmpty;
    List<int> joined(int from, int s, List<int> all) {
      if (!hasSharp || all.length <= 1) return all;
      queue
        ..clear()
        ..add(from);
      for (var qi = 0; qi < queue.length; qi++) {
        final curBase = face0 + queue[qi] * 3;
        for (var k = 0; k < 3; k++) {
          final o = same[_faces[curBase + k] - base];
          if (o == s || sharp.contains(side(s, o))) continue;
          for (var ai = 0; ai < all.length; ai++) {
            final t = all[ai];
            var present = false;
            for (var qj = 0; qj < queue.length; qj++) {
              if (queue[qj] == t) {
                present = true;
                break;
              }
            }
            if (present) continue;
            final tBase = face0 + t * 3;
            if (same[_faces[tBase] - base] == o ||
                same[_faces[tBase + 1] - base] == o ||
                same[_faces[tBase + 2] - base] == o) {
              queue.add(t);
            }
          }
        }
      }
      return queue;
    }

    final faceEnd = _faces.length;
    _normals.room((faceEnd - face0) * 3);
    for (var i = face0; i < faceEnd; i++) {
      final from = (i - face0) ~/ 3;
      final fo = from * 3;
      final ox = uVec[fo], oy = uVec[fo + 1], oz = uVec[fo + 2];
      final s = same[_faces[i] - base];
      final tris = joined(from, s, around[s]!);
      var x = 0.0, y = 0.0, z = 0.0;
      for (var ti = 0; ti < tris.length; ti++) {
        final to = tris[ti] * 3;
        final d = uVec[to] * ox + uVec[to + 1] * oy + uVec[to + 2] * oz;
        // Files don't always go round every face the same way.
        if (d.abs() < _smooth) continue;
        if (d < 0) {
          x -= wVec[to];
          y -= wVec[to + 1];
          z -= wVec[to + 2];
        } else {
          x += wVec[to];
          y += wVec[to + 1];
          z += wVec[to + 2];
        }
      }
      final inv = 1 / math.sqrt(x * x + y * y + z * z);
      _normals
        ..add(x * inv)
        ..add(y * inv)
        ..add(z * inv);
    }
    _end(item);
  }

  CadScene build() {
    if (_endless.isNotEmpty) {
      final box = _scene.box((_) => true);
      final size = box == null ? 0.0 : (box.$2 - box.$1).length;
      final reach = size > 0 ? size * 100 : 1e6;
      for (final (item, l) in _endless) {
        final d = CadVec3(l[3] - l[0], l[4] - l[1], l[5] - l[2]).normalized();
        final a = CadVec3(l[0] - _ox, l[1] - _oy, l[2] - _oz);
        final p = l.length > 6 ? a - d * reach : a, q = a + d * reach;
        item._line0 = _lines.length ~/ 6;
        _lines.addAll([p.x, p.y, p.z, q.x, q.y, q.z]);
        item._line1 = _lines.length ~/ 6;
      }
    }
    return _scene
      ..corners = _corners.list
      ..faces = _faces.list
      ..normals = _normals.list
      ..lines = _lines.list
      ..rings = _rings.list;
  }
}

/// A list of numbers of one size, growing without boxing them.
class _Numbers<T extends num, L extends List<T>> {
  _Numbers(this._make) : _all = _make(1024);

  final L Function(int length) _make;
  L _all;
  int length = 0;

  /// Makes room for [more].
  void room(int more) {
    if (length + more <= _all.length) return;
    final next = _make(math.max(length + more, _all.length * 2));
    _all = next..setRange(0, length, _all);
  }

  void add(T x) {
    if (length == _all.length) room(1);
    _all[length++] = x;
  }

  T operator [](int i) => _all[i];

  void addAll(List<T> xs) => copy(xs, 0, xs.length);

  /// Adds those of [from] between [start] and [end], each with [plus].
  void copy(List<T> from, int start, int end, {int plus = 0}) {
    final at = length, n = end - start;
    room(n);
    _all.setRange(at, at + n, from, start);
    length += n;
    if (plus == 0) return;
    for (var i = at; i < length; i++) {
      _all[i] = _all[i] + plus as T;
    }
  }

  L get list =>
      length == _all.length ? _all : (_make(length)..setRange(0, length, _all));
}
