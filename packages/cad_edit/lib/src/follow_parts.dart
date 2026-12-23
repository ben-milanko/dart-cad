import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'dimension_link.dart';
import 'viewport.dart';

/// Where the point [p] of the block [was], in its own coordinates, is once
/// the block is [now]; null when that can't be told.
typedef CadPointFollower = CadVec3? Function(
  CadBlock was,
  CadBlock now,
  CadVec3 p,
);

/// A [CadPointFollower] for blocks of lines and curves. A point stays on its
/// object, or where it is if there still is something there.
CadVec3? followInBlock(CadBlock was, CadBlock now, CadVec3 p) {
  CadDimensionLink? on(CadEntity e) =>
      CadDimensionLink.find(e, p) ?? CadDimensionLink.find(e, p, along: true);
  final kept = Set<CadEntity>.identity()..addAll(now.entities);
  final same = was.entities.length == now.entities.length;
  for (final (i, e) in was.entities.indexed) {
    final link = on(e);
    if (link == null) continue;
    if (kept.contains(e)) return p;
    if (same) {
      if (link.on(now.entities[i])?.point case final q?) return q;
    }
  }
  return now.entities.any((e) => on(e) != null) ? p : null;
}

/// What an edit does to the block references of model space.
class CadModelEdit {
  CadModelEdit({
    this.replace = const {},
    this.remove = const {},
    this.add = const [],
    this.blocks = const {},
  });

  /// Of model space itself.
  final Map<CadEntity, CadEntity> replace;
  final Set<CadEntity> remove;
  final List<CadEntity> add;

  /// Blocks as they are after it, by upper-case name.
  final Map<String, CadBlock> blocks;

  final _touched = <String, bool>{};

  bool get isEmpty => replace.isEmpty && remove.isEmpty && blocks.isEmpty;

  /// Whether what [e] shows can be somewhere else afterwards.
  bool touches(CadDrawing drawing, CadInsert e) =>
      replace.containsKey(e) ||
      remove.contains(e) ||
      _changes(drawing, e.block);

  /// Whether [e] shows something of another shape afterwards, or is gone. One
  /// that only moved is the same.
  bool reshapes(CadDrawing drawing, CadInsert e) =>
      remove.contains(e) || _changes(drawing, e.block);

  bool _changes(CadDrawing drawing, String name) {
    final key = name.toUpperCase();
    if (_touched[key] case final known?) return known;
    _touched[key] = false; // Also ends one that holds itself.
    return _touched[key] =
        blocks.containsKey(key) ||
        (drawing
                .block(name)
                ?.entities
                .any((e) => e is CadInsert && _changes(drawing, e.block)) ??
            false);
  }

  CadBlock? _now(CadDrawing drawing, String name) =>
      blocks[name.toUpperCase()] ?? drawing.block(name);
}

/// Whether [e] shows a 3D part, itself or in a block inside of it.
bool showsPart(CadDrawing drawing, CadEntity e, [int depth = 0]) {
  if (e is CadFace) return true;
  if (e is! CadInsert || depth > 20) return false;
  final b = drawing.block(e.block);
  return b != null &&
      (b.hasSurfaces ||
          b.entities.any((e) => showsPart(drawing, e, depth + 1)));
}

/// [of] in 3D, with the blocks that [edit] makes when given.
CadScene _sceneOf(
  CadDrawing drawing,
  List<CadEntity> of, [
  CadModelEdit? edit,
]) => CadScene.of(
  CadDrawing(
    layers: drawing.layers,
    linetypes: drawing.linetypes,
    textStyles: drawing.textStyles,
    blocks: {
      ...drawing.blocks,
      for (final b in [...?edit?.blocks.values]) b.name: b,
    },
    modelSpace: of,
  ),
);

/// The parts of [drawing] in 3D, for [followParts].
CadScene sceneOfParts(CadDrawing drawing) => _sceneOf(drawing, [
  for (final e in drawing.modelSpace)
    if (e is CadInsert && showsPart(drawing, e)) e,
]);

/// What a change of the model or of a viewport does to the dimensions on
/// [sheet] that measure block references through a viewport, 3D parts above
/// all: replacements by identity, for the dimensions as they were.
///
/// Those need no links: what they measure is what shows where their points
/// are, nearest the viewer. So it works the same for drawings of other
/// programs. A point that is lost, because its edge is gone or can't be
/// told, has its dimension marked (see [markLost]) instead of left with an
/// old size.
///
/// [edit] is that of the model. [replace] has what else the edit changes on
/// the sheet: viewports, and dimensions that follow other objects. Those in
/// [skip] stay as the edit has them. [parts] is asked for the 3D parts as
/// they were (see [sceneOfParts]) if there are dimensions to look at. Those
/// that turn out to be on none of them go into [unplaced].
Map<CadEntity, CadDimension> followParts(
  CadDrawing drawing,
  List<CadEntity> sheet, {
  required CadScene Function() parts,
  CadModelEdit? edit,
  Map<CadEntity, CadEntity> replace = const {},
  bool Function(CadEntity e)? skip,
  CadPointFollower follow = followInBlock,
  Set<CadEntity>? unplaced,
}) {
  final out = Map<CadEntity, CadDimension>.identity();
  final model = edit ?? CadModelEdit();
  final views = [
    // The first is the sheet itself.
    for (final v in sheet.whereType<CadViewport>().skip(1))
      if (showsModel(v))
        if (replace[v] ?? v case final CadViewport next
            when next.height > 0 && next.viewHeight > 0)
          (v, next),
  ];
  final dims = [
    for (final e in sheet)
      if (e is CadDimension &&
          e.kind != CadDimensionKind.ordinate &&
          e.normal.isUnitZ &&
          !(skip?.call(e) ?? false))
        if (_free(e) case final free when free.isNotEmpty) (e, free),
  ];
  if (views.isEmpty || dims.isEmpty) return out;
  final touched = [
    if (!model.isEmpty)
      for (final e in drawing.modelSpace)
        if (e is CadInsert && model.touches(drawing, e)) e,
  ];
  if (touched.isEmpty && views.every((v) => identical(v.$1, v.$2))) return out;

  final other = [
    for (final e in touched)
      if (!showsPart(drawing, e)) e,
  ];
  final f = _Follower(drawing, model, follow, touched, [
    parts(),
    if (other.isNotEmpty) _sceneOf(drawing, other),
  ], unplaced ?? {});
  if (f.scenes.every((s) => s.items.isEmpty)) return out;
  final seen = [for (final (v, next) in views) _View(f, v, next)];
  for (final (e, free) in dims) {
    final d = replace[e] ?? e;
    if (d is! CadDimension || d.points.length != e.points.length) continue;
    if (f.followed(e, d, free, seen) case final now?) out[e] = now;
  }
  return out;
}

/// The points of [d] that it measures and that are attached to nothing.
List<int> _free(CadDimension d) => [
  for (final i in linkablePoints(d))
    if (d.links.elementAtOrNull(i) == null) i,
];

bool _isRadial(CadDimension d) =>
    d.kind == CadDimensionKind.radius || d.kind == CadDimensionKind.diameter;

/// In the order they count.
enum _Kind { end, center, along }

/// A point of the model that a sheet point shows.
class _Hit {
  _Hit(this.at, this.place, this.kind, this.depth);

  final CadVec3 at;
  final CadPlace place;
  final _Kind kind;

  /// How near it is to the viewer.
  final double depth;

  bool isBefore(_Hit? o) =>
      o == null ||
      kind.index < o.kind.index ||
      kind == o.kind && depth > o.depth;
}

/// Everything one viewport shows, on the sheet.
class _View {
  _View(this._f, this.was, this.now);

  final _Follower _f;
  final CadViewport was, now;

  bool get changes => !identical(was, now);
  late final CadVec3 _toViewer = was.axes.$3;
  late final double _near = 1e-5 * math.max(was.width, was.height);

  bool holds(CadVec3 p) => [
    for (final x in [p.x - _near, p.x + _near])
      for (final y in [p.y - _near, p.y + _near]) viewportHolds(was, x, y),
  ].any((held) => held);

  late final _frozen = {for (final l in was.frozenLayers) l.toUpperCase()};

  bool _shows(CadSceneItem i) => i.primitive.isShown((l) {
    final layer = _f.drawing.layer(l);
    return (layer == null || layer.on && !layer.frozen) &&
        !_frozen.contains(l.toUpperCase());
  });

  /// For each scene its items here, and its lines on the sheet.
  late final List<(CadScene, List<CadSceneItem>, Float64List)> _lines = [
    for (final s in _f.scenes)
      (
        s,
        [
          for (final i in s.items)
            if (i.place != null && i.lines.$1 < i.lines.$2 && _shows(i)) i,
        ],
        _projected(s),
      ),
  ];

  Float64List _projected(CadScene s) {
    final l = s.lines, out = Float64List(l.length ~/ 3 * 2);
    for (var k = 0, n = 0; k < l.length; k += 3) {
      final p = was.toSheet(CadVec3(l[k], l[k + 1], l[k + 2]) + s.origin);
      out[n++] = p.x;
      out[n++] = p.y;
    }
    return out;
  }

  /// What is seen at each of [points], and what is on one line with all of
  /// them if [together] and there is one.
  List<_Hit?> at(List<CadVec3> points, {required bool together}) {
    final best = List<_Hit?>.filled(points.length, null);
    List<_Hit>? line;
    for (final (s, items, flat) in _lines) {
      final l = s.lines;
      CadVec3 end(int k) => CadVec3(l[k], l[k + 1], l[k + 2]) + s.origin;
      for (final item in items) {
        for (var k = item.lines.$1; k < item.lines.$2; k++) {
          final x0 = flat[k * 4], y0 = flat[k * 4 + 1];
          final x1 = flat[k * 4 + 2], y1 = flat[k * 4 + 3];
          List<_Hit>? here;
          for (var i = 0; i < points.length; i++) {
            final p = points[i];
            final f = _part(p, x0, y0, x1, y1);
            if (f == null) continue;
            var a = end(k * 6), b = end(k * 6 + 3);
            if (f < 0) {
              // End on: the one towards the viewer.
              if ((b - a).dot(_toViewer) > 0) (a, b) = (b, a);
            }
            final at = f <= 0
                ? a
                : f >= 1
                ? b
                : a + (b - a) * f;
            final hit = _Hit(
              at,
              item.place!,
              f <= 0 || f >= 1 ? _Kind.end : _Kind.along,
              at.dot(_toViewer),
            );
            (here ??= []).add(hit);
            if (hit.isBefore(best[i])) best[i] = hit;
          }
          if (together && here != null && here.length == points.length) {
            if (line == null || here.first.depth > line.first.depth) {
              line = here;
            }
          }
        }
      }
    }
    if (line != null) return line;
    // The middle of a hole has no line through it.
    for (final (i, p) in points.indexed) {
      if (best[i]?.kind == _Kind.end) continue;
      for (final (place, c) in _circles) {
        final q = was.toSheet(c.center);
        if ((q - CadVec3(p.x, p.y)).length > _near) continue;
        final hit = _Hit(
          c.center,
          place,
          _Kind.center,
          c.center.dot(_toViewer),
        );
        if (hit.isBefore(best[i])) best[i] = hit;
      }
    }
    return best;
  }

  /// How much of the line from (x0, y0) to (x1, y1) comes before [p], 0 or 1
  /// at its ends. Null when [p] isn't on it, and -1 when it is a dot there.
  double? _part(CadVec3 p, double x0, double y0, double x1, double y1) {
    if (p.x < math.min(x0, x1) - _near ||
        p.x > math.max(x0, x1) + _near ||
        p.y < math.min(y0, y1) - _near ||
        p.y > math.max(y0, y1) + _near) {
      return null;
    }
    final dx = x1 - x0, dy = y1 - y0, long = dx * dx + dy * dy;
    if (long <= _near * _near) return -1;
    final f = (((p.x - x0) * dx + (p.y - y0) * dy) / long).clamp(0.0, 1.0);
    final ox = x0 + dx * f - p.x, oy = y0 + dy * f - p.y;
    if (ox * ox + oy * oy > _near * _near) return null;
    final slack = _near / math.sqrt(long);
    return f < slack
        ? 0
        : f > 1 - slack
        ? 1
        : f;
  }

  late final List<(CadPlace, _Circle)> _circles = [
    for (final (s, _, _) in _lines)
      for (final (item, c) in _f.circlesOf(s))
        if (_shows(item)) (item.place!, c),
  ];

  /// The points of [d], a radius or diameter, on a circle seen head-on.
  List<_Hit?> round(CadDimension d) {
    final a = d.points[0], b = d.points[1];
    final whole = d.kind == CadDimensionKind.diameter;
    final middle = whole ? (a + b) * 0.5 : a;
    final r = (b - middle).length;
    _Hit? first, second;
    for (final (place, c) in _circles) {
      if (c.normal.dot(_toViewer).abs() < 1 - 1e-6) continue;
      final m = was.toSheet(c.center);
      final size = c.radius * was.scale, slack = _near + 1e-3 * size;
      if ((m - CadVec3(middle.x, middle.y)).length > slack ||
          (r - size).abs() > slack) {
        continue;
      }
      final way = (was.toModel(b) - was.toModel(middle)).normalized();
      final depth = c.center.dot(_toViewer);
      final hit = _Hit(
        whole ? c.center - way * c.radius : c.center,
        place,
        whole ? _Kind.along : _Kind.center,
        depth,
      );
      if (!hit.isBefore(first)) continue;
      first = hit;
      second = _Hit(c.center + way * c.radius, place, _Kind.along, depth);
    }
    return [first, second];
  }

  /// The box on the sheet of what [source] is seen as in [scenes].
  CadBounds boxOf(CadEntity source, List<CadScene> scenes) {
    final b = CadBounds();
    for (final s in scenes) {
      for (final i in s.itemsOf(source).where(_shows)) {
        final l = s.lines;
        for (var k = i.lines.$1 * 6; k < i.lines.$2 * 6; k += 3) {
          final p = was.toSheet(CadVec3(l[k], l[k + 1], l[k + 2]) + s.origin);
          b.add(p.x, p.y);
        }
      }
    }
    return b;
  }
}

class _Circle {
  _Circle(this.center, this.radius, this.normal);

  final CadVec3 center, normal;
  final double radius;

  bool holds(CadVec3 p) {
    final d = p - center;
    return (d.length - radius).abs() < 1e-3 * radius &&
        d.dot(normal).abs() < 1e-3 * radius;
  }
}

class _Follower {
  _Follower(
    this.drawing,
    this.edit,
    this.follow,
    this.touched,
    this.scenes,
    this.unplaced,
  );

  final CadDrawing drawing;
  final CadModelEdit edit;
  final CadPointFollower follow;

  /// The references that the edit changes.
  final List<CadInsert> touched;

  /// What there was.
  final List<CadScene> scenes;

  /// Gets the dimensions that are on nothing.
  final Set<CadEntity> unplaced;

  /// What the edit puts in place of [touched], and adds.
  late final CadScene _made = _sceneOf(drawing, [
    for (final e in touched)
      if (!edit.remove.contains(e)) edit.replace[e] ?? e,
    ...edit.add,
  ], edit);

  static final _circles = Expando<List<(CadSceneItem, _Circle)>>();

  /// The round edges in [s].
  List<(CadSceneItem, _Circle)> circlesOf(CadScene s) =>
      _circles[s] ??= _circlesIn(s);

  static List<(CadSceneItem, _Circle)> _circlesIn(CadScene s) {
    final byPlace = Map<CadPlace, List<CadSceneItem>>.identity();
    for (final i in s.items) {
      if (i.place case final p?) (byPlace[p] ??= []).add(i);
    }
    return [for (final items in byPlace.values) ..._circlesOf(s, items)];
  }

  /// The circles and arcs that lines of [items], all of one part, are drawn
  /// for: some that turn a little from one to the next, always as far from
  /// the same centre.
  static Iterable<(CadSceneItem, _Circle)> _circlesOf(
    CadScene s,
    List<CadSceneItem> items,
  ) sync* {
    final l = s.lines;
    final lines = <(CadVec3, CadVec3, CadSceneItem)>[
      for (final i in items)
        for (var k = i.lines.$1 * 6; k < i.lines.$2 * 6; k += 6)
          (
            CadVec3(l[k], l[k + 1], l[k + 2]) + s.origin,
            CadVec3(l[k + 3], l[k + 4], l[k + 5]) + s.origin,
            i,
          ),
    ];
    (int, int, int) cell(CadVec3 p) =>
        ((p.x * 1e4).round(), (p.y * 1e4).round(), (p.z * 1e4).round());
    final at = <(int, int, int), List<int>>{};
    for (final (i, (a, b, _)) in lines.indexed) {
      (at[cell(a)] ??= []).add(i);
      (at[cell(b)] ??= []).add(i);
    }
    final used = List.filled(lines.length, false);

    /// The lines that go on from [end] of line [i], and where they lead.
    Iterable<(int, CadVec3)> on(int i, CadVec3 end) sync* {
      final c = cell(end);
      for (final j in at[c] ?? const <int>[]) {
        if (j == i) continue;
        final (a, b, _) = lines[j];
        yield (j, cell(a) == c ? b : a);
      }
    }

    for (var i = 0; i < lines.length; i++) {
      if (used[i]) continue;
      final (a, b, item) = lines[i];
      for (final (_, next) in on(i, b).toList()) {
        final u = b - a, v = next - b, n = u.cross(v);
        final turn = math.atan2(n.length, u.dot(v));
        if (turn < 0.004 || turn > 0.64) continue;
        final w = next - a, m = u.cross(w);
        final center =
            a +
            (m.cross(u) * w.dot(w) + w.cross(m) * u.dot(u)) * (0.5 / m.dot(m));
        final c = _Circle(center, (a - center).length, n.normalized());
        final round = {i};
        for (final from in [b, a]) {
          var line = i, end = from;
          while (true) {
            final step = on(
              line,
              end,
            ).where((o) => !round.contains(o.$1) && c.holds(o.$2)).firstOrNull;
            if (step == null) break;
            round.add(step.$1);
            (line, end) = step;
          }
        }
        // Three points are on a circle anyway.
        if (round.length < 4) continue;
        for (final j in round) {
          used[j] = true;
        }
        yield (item, c);
        break;
      }
    }
  }

  /// [d], which was [e] before the edit, after it. [free] says which of its
  /// points can follow what they are over. Null when it stays.
  CadDimension? followed(
    CadDimension e,
    CadDimension d,
    List<int> free,
    List<_View> views,
  ) {
    final measured = [for (final i in linkablePoints(e)) e.points[i]];
    final over = [
      for (final v in views.reversed)
        if (measured.every(v.holds)) v,
    ];
    if (touched.isEmpty && over.isNotEmpty && !over.first.changes) return null;
    final radial = _isRadial(e);
    if (radial && free.length < 2) {
      unplaced.add(e);
      return null;
    }
    final points = [for (final i in free) e.points[i]];
    List<_Hit?> seenIn(_View v) => radial
        ? v.round(e)
        : v.at(
            points,
            together: v.was.isPictorial && _isLength(e) && free.length == 2,
          );

    _View? view = over.firstOrNull;
    var hits = List<_Hit?>.filled(free.length, null);
    for (final v in over) {
      final h = seenIn(v);
      if (h.every((h) => h == null)) continue;
      (view, hits) = (v, h);
      break;
    }
    if (view == null) {
      // Panned out of the window, it still belongs to what is there.
      for (final v in views.reversed) {
        if (touched.isEmpty && !v.changes) continue;
        final h = seenIn(v);
        if (h.any((h) => h == null)) continue;
        (view, hits) = (v, h);
        break;
      }
      if (view == null) {
        unplaced.add(e);
        return null;
      }
    }

    final found = hits.nonNulls.isNotEmpty;
    final after = [for (final h in hits) h == null ? null : _after(h)];
    var lost = false, moved = false;
    for (final (k, h) in hits.indexed) {
      if (h == null) continue;
      final q = after[k];
      lost |= q == null;
      moved |= q != null && (q - h.at).length > _slack(h.at);
    }
    // One end went and it can't be told what the other was on.
    if (moved && hits.contains(null)) lost = true;
    if (!found && !(lost = _changesUnder(view, points))) {
      unplaced.add(e);
      return null;
    }
    if (!lost && !moved && !view.changes) return null;

    final now = view.now;
    final to = [...d.points];
    for (final (k, i) in free.indexed) {
      final h = hits[k];
      final p = h == null ? view.was.toModel(e.points[i]) : h.at;
      final q = h == null ? p : after[k] ?? p;
      if (h == null && !view.changes) continue;
      final by = now.toSheet(q) - view.was.toSheet(p);
      // Following its other end may have moved this one along already.
      if (by.length > 1e-9) to[i] = e.points[i] + by;
    }
    if ((d.copyWith(points: to).measurement ?? 0) < 1e-9 &&
        (e.measurement ?? 0) >= 1e-9) {
      // Seen end on now, it has no size.
      return markLost(d);
    }
    var next = identical(d.points, to) ? d : withMeasuredPoints(d, to);
    if (_isLength(e) && free.length == linkablePoints(e).length) {
      var k = view.was.scale / now.scale;
      final [a, b] = hits;
      final [p, q] = after;
      if (now.isPictorial || view.was.isPictorial) {
        final drawn = e.measurement, then = next.measurement;
        if (a != null && b != null && p != null && q != null) {
          final was = (b.at - a.at).length, is_ = (q - p).length;
          if (drawn != null && then != null && drawn > 1e-9 && then > 1e-9) {
            if (was > 0 && is_ > 0) k = (is_ / then) / (was / drawn);
          }
        }
      }
      if ((k - 1).abs() > 1e-12) next = _times(next, k);
    } else if (radial && view.changes) {
      next = _times(next, view.was.scale / now.scale);
    }
    final typed = d.text.trim().isNotEmpty && !d.text.contains('<>');
    if (typed && !isLost(d) && _changed(_size(e), _size(next))) lost = true;
    return lost ? markLost(next) : next;
  }

  static CadDimension _times(CadDimension d, double k) {
    final next = d.copyWith(
      style: d.style.withValues({
        CadDimVar.lengthFactor: d.style.number(CadDimVar.lengthFactor) * k,
      }),
    );
    return next.redrawn() ?? next;
  }

  static double _size(CadDimension d) =>
      (d.measurement ?? 0) *
      (d.kind == CadDimensionKind.angularLines ||
              d.kind == CadDimensionKind.angularPoints
          ? 1
          : d.style.number(CadDimVar.lengthFactor));

  static bool _changed(double a, double b) =>
      (a - b).abs() > 1e-6 * math.max(a.abs(), b.abs());

  static double _slack(CadVec3 p) => 10 * CadDimensionLink.tolerance(p);

  /// Whether [points] are over a part that is seen differently afterwards,
  /// such as on the outline of something round, which has no edge there.
  bool _changesUnder(_View v, List<CadVec3> points) {
    for (final e in touched) {
      final b = v.boxOf(e, scenes);
      if (b.isEmpty) continue;
      final near = 1e-3 * (b.width + b.height);
      if (!points.every(
        (p) =>
            p.x > b.minX - near &&
            p.x < b.maxX + near &&
            p.y > b.minY - near &&
            p.y < b.maxY + near,
      )) {
        continue;
      }
      final a = edit.remove.contains(e)
          ? CadBounds()
          : v.boxOf(edit.replace[e] ?? e, [_made]);
      if (a.isEmpty ||
          [
            a.minX - b.minX,
            a.minY - b.minY,
            a.maxX - b.maxX,
            a.maxY - b.maxY,
          ].any((d) => d.abs() > 1e-6 * near)) {
        return true;
      }
    }
    return false;
  }

  /// Where [h] is after the edit.
  CadVec3? _after(_Hit h) {
    final chain = <CadPlace>[];
    for (CadPlace? p = h.place; p != null; p = p.parent) {
      chain.insert(0, p);
    }
    if (!touched.any((e) => identical(e, chain.first.insert))) return h.at;
    return _along(chain, h) ?? (_stillThere(h) ? h.at : null);
  }

  CadVec3? _along(List<CadPlace> chain, _Hit h) {
    final top = chain.first.insert;
    CadEntity? now = edit.remove.contains(top)
        ? null
        : edit.replace[top] ?? top;
    var m = CadMatrix.identity;
    for (final (k, place) in chain.indexed) {
      if (now is! CadInsert ||
          place.row >= math.max(1, now.rows) ||
          place.column >= math.max(1, now.columns)) {
        return null;
      }
      final was = drawing.block(place.insert.block);
      final block = edit._now(drawing, now.block);
      if (was == null || block == null) return null;
      m = m * placementOf(now, block.basePoint, place.row, place.column);
      if (k == chain.length - 1) {
        final p = place.matrix.inverted().map(h.at);
        final q = identical(was, block) ? p : follow(was, block, p);
        return q == null ? null : m.map(q);
      }
      now = _inside(was, block, chain[k + 1].insert);
    }
    return null;
  }

  /// What [e] in the block [was] is once that is [now].
  static CadEntity? _inside(CadBlock was, CadBlock now, CadInsert e) {
    if (now.entities.any((o) => identical(o, e))) return e;
    final i = was.entities.indexWhere((o) => identical(o, e));
    if (i >= 0 && was.entities.length == now.entities.length) {
      return now.entities[i];
    }
    final like = [
      for (final o in now.entities)
        if (o is CadInsert && o.block.toUpperCase() == e.block.toUpperCase()) o,
    ];
    return like.length == 1 ? like.single : null;
  }

  /// Whether what the edit makes has a point like [h] in the same place, as
  /// when parts become one.
  bool _stillThere(_Hit h) {
    final slack = _slack(h.at);
    if (h.kind == _Kind.center) {
      return circlesOf(_made).any((c) => (c.$2.center - h.at).length <= slack);
    }
    final l = _made.lines, o = _made.origin;
    for (var k = 0; k < l.length; k += 6) {
      final a = CadVec3(l[k], l[k + 1], l[k + 2]) + o;
      final b = CadVec3(l[k + 3], l[k + 4], l[k + 5]) + o;
      if (h.kind == _Kind.end) {
        if ((a - h.at).length <= slack || (b - h.at).length <= slack) {
          return true;
        }
        continue;
      }
      final d = b - a, long = d.dot(d);
      if (long == 0) continue;
      final f = ((h.at - a).dot(d) / long).clamp(0.0, 1.0);
      if ((a + d * f - h.at).length <= slack) return true;
    }
    return false;
  }
}

bool _isLength(CadDimension d) =>
    d.kind == CadDimensionKind.linear || d.kind == CadDimensionKind.aligned;

/// From the coordinates of a block with [base] to where [e] puts it, for one
/// copy of an array.
CadMatrix placementOf(CadInsert e, CadVec3 base, int row, int column) =>
    CadMatrix.ocs(e.normal) *
    CadMatrix.translation(e.position.x, e.position.y, e.position.z) *
    CadMatrix.rotationZ(e.rotation) *
    CadMatrix.translation(column * e.columnSpacing, row * e.rowSpacing) *
    CadMatrix.scale(e.scale.x, e.scale.y, e.scale.z) *
    CadMatrix.translation(-base.x, -base.y, -base.z);

const _lostColor = CadIndexColor(1);

/// Whether [d] is marked as no longer matching what it measured.
bool isLost(CadDimension d) =>
    d.style.color(CadDimVar.textColor) == _lostColor && d.text.contains('?');

/// [d] in red with a question mark where its size was, because that may be
/// wrong now. A text that was typed stays, with the mark after it. This is
/// part of the dimension as any program shows it, and [unmarkLost] takes it
/// away.
CadDimension markLost(CadDimension d) {
  if (isLost(d)) return d;
  final next = d.copyWith(
    text: d.text.trim().isEmpty
        ? '?'
        : d.text.contains('<>')
        ? d.text.replaceAll('<>', '?')
        : '${d.text} ?',
    style: d.style.withValues(const {
      CadDimVar.textColor: _lostColor,
      CadDimVar.lineColor: _lostColor,
      CadDimVar.extensionColor: _lostColor,
    }),
  );
  return next.redrawn() ?? next;
}

/// [d] with its size again, in the colours of [style], its dimension style.
CadDimension unmarkLost(CadDimension d, CadDimStyle? style) {
  if (!isLost(d)) return d;
  final next = d.copyWith(
    text: d.text == '?'
        ? ''
        : d.text.endsWith(' ?')
        ? d.text.substring(0, d.text.length - 2)
        : d.text.replaceAll('?', '<>'),
    style: d.style.withValues({
      for (final c in const [
        CadDimVar.textColor,
        CadDimVar.lineColor,
        CadDimVar.extensionColor,
      ])
        c: style?.color(c) ?? CadColor.byBlock,
    }),
  );
  return next.redrawn() ?? next;
}
