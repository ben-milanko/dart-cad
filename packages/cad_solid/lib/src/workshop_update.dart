import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'drawing_view.dart';
import 'flat_pattern.dart';
import 'follow_edges.dart';
import 'frame.dart';
import 'mesh.dart';
import 'openings.dart';
import 'part_edges.dart';
import 'part_source.dart';
import 'profile.dart';
import 'projection.dart';
import 'solid_outline.dart';
import 'thread.dart';
import 'workshop_sheet.dart';

/// Builders for `changePart` that make the views of a [WorkshopSheet] in [d]
/// again, and take the dimensions on them and the text beside them along.
/// Get them before the change: they compare the part with how it is now.
///
/// A dimension isn't tied to an edge. Its points are looked up among the
/// ends and centres of the edges of the old part, and go to where the same
/// ones are on the new part. A point that is on none keeps its place between
/// the sides of the view, or its distance to them.
Map<String, PartBuilder> workshopBuilders(CadDrawing d) {
  final before = {for (final (_, s) in partsOf(d)) s.id: s};
  final shapes = <(PartSource, String), _Shape?>{};
  final meshes = Map<PartSource, TriMesh?>.identity();
  final edges = Map<PartSource, List<PartEdge>>.identity();
  final rounds = Map<PartSource, RoundSides?>.identity();

  /// A part as its own page shows it, however it lies in its block.
  TriMesh? meshOf(PartSource part) =>
      meshes.putIfAbsent(part, part.copyWith(frame: Frame3.world).mesh);

  RoundSides? roundsOf(PartSource part) =>
      rounds.putIfAbsent(part, () => part.rounds);

  final threads = Map<PartSource, List<PartThread>>.identity();
  List<PartThread> threadsOf(PartSource part) => threads.putIfAbsent(
    part,
    () => part.copyWith(frame: Frame3.world).threads,
  );

  /// The outline of what [view] shows of [part]; null for a table and such.
  _Shape? shapeOf(PartSource view, PartSource part) =>
      shapes.putIfAbsent((part, view.id), () {
        if (view.kind == PlacedView.flatKind) {
          final flat = part.sheetMetal?.flatPattern();
          return flat == null || view.data['show'] != 'pattern'
              ? null
              : _Shape.flat(flat);
        }
        final mesh = meshOf(part);
        if (mesh == null) return null;
        return _Shape.view(
          mesh,
          edges.putIfAbsent(part, () => partEdges(mesh)),
          DrawingView.fromJson(view.data),
          roundsOf(part),
          threadsOf(part),
          unitsPerMm(part.units),
        );
      });

  // How the views were placed on every sheet, before any of them changes.
  final placed = [
    for (final list in [
      d.modelSpace,
      for (final b in d.blocks.values) b.entities,
    ])
      (
        list,
        [
          for (final e in list)
            if (e is CadInsert && e.scale.x > 0 && e.normal.z > 0)
              ?() {
                final block = d.block(e.block);
                final s = PartSource.decode(block?.source);
                final part = before[s?.uses.firstOrNull];
                if (s == null || part == null || !_isView(s)) return null;
                try {
                  final shape = shapeOf(s, part);
                  return shape == null ? null : _Placed(block!, e, shape);
                } on Exception {
                  // Broken as it is, so there is nothing to go by.
                  return null;
                }
              }(),
        ],
      ),
  ].where((p) => p.$2.isNotEmpty).toList();

  PartRebuild? build(
    CadBlock old,
    PartSource source,
    PartSource? Function(String id) sourceOf,
    CadBlock? Function(String id) _,
  ) {
    final part = sourceOf(source.uses.firstOrNull ?? '');
    if (part == null) return null;
    final List<CadEntity> entities;
    if (source.kind == PlacedView.flatKind) {
      final flat = part.sheetMetal?.flatPattern();
      if (flat == null) return null;
      entities = drawFlatNote(flat, source.data);
    } else {
      final mesh = meshOf(part);
      if (mesh == null) return null;
      entities = DrawingView.fromJson(source.data)
          .draw(mesh, rounds: roundsOf(part), threads: threadsOf(part));
    }
    final replace = Map<List<CadEntity>, Map<CadEntity, CadEntity>>.identity();
    final shape = shapeOf(source, part);
    if (shape != null) {
      for (final (list, views) in placed) {
        final swaps = Map<CadEntity, CadEntity>.identity();
        for (final v in views) {
          if (!identical(v.block, old)) continue;
          final move = _Move(v, shape);
          for (final e in list) {
            if (_ownerOf(e, views, _reach(d, list)) != v) continue;
            final to = move(e);
            if (to != null) swaps[e] = to;
          }
        }
        if (swaps.isNotEmpty) replace[list] = swaps;
      }
    }
    return PartRebuild(
      CadBlock(
        old.name,
        basePoint: old.basePoint,
        entities: entities,
        source: source.encode(),
      ),
      replace: replace,
    );
  }

  return {PlacedView.viewKind: build, PlacedView.flatKind: build};
}

bool _isView(PartSource s) =>
    s.kind == PlacedView.viewKind || s.kind == PlacedView.flatKind;

/// How far from a view its name can be: as far as a [WorkshopSheet] puts it.
double _reach(CadDrawing d, List<CadEntity> list) {
  final layout = d.layouts
      .where((l) => identical(d.block(l.block)?.entities, list))
      .firstOrNull;
  return 23 * (layout?.unitsPerMm ?? unitsPerMm(d.units));
}

/// The view that [e] is about.
_Placed? _ownerOf(CadEntity e, List<_Placed> views, double reach) {
  if (e is CadDimension) {
    final on = _measured(e);
    return views
        .where((v) => on.every((p) => v.distance(p) < 1e-3 * reach))
        .firstOrNull;
  }
  if (e.props.layer != WorkshopSheet.textLayer) return null;
  final at = switch (e) {
    CadText() => e.alignPoint ?? e.position,
    CadLine() => (e.start + e.end) * 0.5,
    CadPolyline(:final vertices) when vertices.isNotEmpty => CadVec3(
      vertices.first.x,
      vertices.first.y,
    ),
    _ => null,
  };
  if (at == null) return null;
  _Placed? best;
  var least = reach;
  for (final v in views) {
    final far = v.distance(at);
    if (far < least) (best, least) = (v, far);
  }
  return best;
}

/// The points of [d] on what it measures, without where its line goes.
List<CadVec3> _measured(CadDimension d) => switch (d.kind) {
  CadDimensionKind.diameter => [(d.points[0] + d.points[1]) * 0.5],
  CadDimensionKind.radius => [d.points[1]],
  _ => d.points.sublist(0, d.points.length - 1),
};

/// A view where it is on a sheet, as it was.
class _Placed {
  _Placed(this.block, this.insert, this.shape);

  final CadBlock block;
  final CadInsert insert;
  final _Shape shape;

  late final _cos = math.cos(insert.rotation), _sin = math.sin(insert.rotation);

  double get scale => insert.scale.x;

  /// A point of the sheet in the view, and back.
  CadVec3 local(CadVec3 p) {
    final q = p - insert.position;
    return CadVec3(q.x * _cos + q.y * _sin, q.y * _cos - q.x * _sin) *
        (1 / scale);
  }

  CadVec3 world(CadVec3 p) =>
      insert.position +
      CadVec3(p.x * _cos - p.y * _sin, p.x * _sin + p.y * _cos) * scale;

  /// How far [p] is outside the view, on the sheet.
  double distance(CadVec3 p) {
    final q = local(p), b = shape.bounds;
    final x = math.max(0.0, math.max(b.minX - q.x, q.x - b.maxX));
    final y = math.max(0.0, math.max(b.minY - q.y, q.y - b.maxY));
    return math.sqrt(x * x + y * y) * scale;
  }
}

/// The places of a view that a dimension can be on, in an order that stays
/// the same when only sizes change.
class _Shape {
  _Shape._(
    this.bounds,
    this.points,
    this.circles,
    this.form, {
    this.cuts = const [],
    this.edges = const [],
    this.corners = const {},
    this.threads = const [],
  });

  factory _Shape.view(
    TriMesh mesh,
    List<PartEdge> edges,
    DrawingView view,
    RoundSides? rounds,
    List<PartThread> threads,
    double unitsPerMm,
  ) {
    final f = view.direction.frame;
    CadVec3 flat(CadVec3 p) => CadVec3(p.dot(f.x), p.dot(f.y));
    final bounds = viewBounds(mesh, edges, f, rounds: rounds);
    final points = <CadVec3>[], circles = <(CadVec3, double)>[];
    final corners = <int, CadVec3>{};
    final form = StringBuffer();
    for (final e in edges) {
      form.write('${e.runtimeType} ');
      if (e case RoundEdge(:final frame, :final radius, :final full)) {
        points.add(flat(frame.origin));
        // Only one seen head-on is round.
        if (frame.z.dot(f.z).abs() > 1 - 1e-9) {
          final c = flat(frame.origin);
          circles.add((c, radius));
          points.addAll([
            for (final (x, y) in _sides) c + CadVec3(x * radius, y * radius),
          ]);
          form.write('o ');
        }
        if (full) continue;
      }
      for (final p in [e.points.first, e.points.last]) {
        corners[points.length] = p;
        points.add(flat(p));
      }
    }
    final cuts = openings(mesh, f);
    for (final b in cuts) {
      points.add(CadVec3(b.minX + b.width / 2, b.minY + b.height / 2));
    }
    form.write(cuts.length);
    return _Shape._(
      bounds,
      points,
      circles,
      '$form',
      cuts: cuts,
      edges: edges,
      corners: corners,
      threads: threadCircles(threads, f, unitsPerMm),
    );
  }

  static const _sides = [(1, 0), (0, 1), (-1, 0), (0, -1)];

  factory _Shape.flat(FlatPattern flat) {
    final bounds = CadBounds();
    for (final v in flattenLoop(flat.outline)) {
      bounds.add(v.x, v.y);
    }
    final points = <CadVec3>[], circles = <(CadVec3, double)>[];
    final form = StringBuffer();
    for (final loop in [flat.outline, ...flat.holes]) {
      final at = [for (final v in loop) CadVec3(v.x, v.y)];
      form.write('${at.length} ');
      if (loop.length == 2 &&
          loop.every((v) => (v.bulge.abs() - 1).abs() < 1e-9)) {
        final center = (at[0] + at[1]) * 0.5;
        points.add(center);
        circles.add((center, (at[1] - at[0]).length / 2));
      } else {
        points.addAll(at);
      }
    }
    for (final b in flat.bends) {
      points
        ..add(b.start)
        ..add(b.end);
    }
    form.write('/${flat.bends.length}');
    return _Shape._(bounds, points, circles, '$form');
  }

  final CadBounds bounds;
  final List<CadVec3> points;

  /// The edges of the part, and which of [points] are ends of those, on the
  /// part.
  final List<PartEdge> edges;
  final Map<int, CadVec3> corners;

  /// Centres and radii.
  final List<(CadVec3, double)> circles;

  /// Those of [circles] with a thread; see [threadCircles].
  final List<(CadVec3, double, String)> threads;

  /// Holes that aren't round.
  final List<CadBounds> cuts;

  /// The one of [cuts] that reaches from [a] to [b] along X, or along Y when
  /// [upright].
  CadBounds? cut(CadVec3 a, CadVec3 b, double near, {required bool upright}) {
    final (p, q) = upright ? (a.y, b.y) : (a.x, b.x);
    return cuts.where((c) {
      final (from, to) = upright ? (c.minY, c.maxY) : (c.minX, c.maxX);
      return (math.min(p, q) - from).abs() < near &&
          (math.max(p, q) - to).abs() < near &&
          a.x > c.minX - near &&
          a.x < c.maxX + near &&
          a.y > c.minY - near &&
          a.y < c.maxY + near;
    }).firstOrNull;
  }

  /// Those of [cuts] with the size of [c], the nearest to it first.
  List<CadBounds> like(CadBounds c, double near) {
    double far(CadBounds o) =>
        (o.minX - c.minX).abs() + (o.minY - c.minY).abs();
    return [
      for (final o in cuts)
        if ((o.width - c.width).abs() < near &&
            (o.height - c.height).abs() < near)
          o,
    ]..sort((a, b) => far(a).compareTo(far(b)));
  }

  /// Which edges there are, whatever their size.
  final String form;

  /// The centres of the circles of [radius] that have the [thread], or none,
  /// once each.
  List<CadVec3> centers(double radius, double near, String? thread) {
    final out = <CadVec3>[];
    for (final (c, r) in circles) {
      if ((r - radius).abs() < near &&
          out.every((o) => (o - c).length > near) &&
          threadAt(threads, c, r, near) == thread) {
        out.add(c);
      }
    }
    return out;
  }

  /// The circle of [radius] closest to [center], to stand in for one that is
  /// gone and had this [thread]. One that has it too goes first.
  (CadVec3, double)? nearest(
    CadVec3 center,
    double radius,
    double near,
    String? thread,
  ) {
    var alike = [
      for (final c in circles)
        if ((c.$2 - radius).abs() < near) c,
    ];
    final same = [
      for (final c in alike)
        if (threadAt(threads, c.$1, c.$2, near) == thread) c,
    ];
    if (same.isNotEmpty) alike = same;
    return alike.isEmpty
        ? null
        : alike.reduce(
            (a, b) => (b.$1 - center).length < (a.$1 - center).length ? b : a,
          );
  }

  /// How many circles in a row are [step] apart, in X or in Y, after one
  /// that is [from] along.
  int steps(double from, double step, double near, {required bool upright}) {
    final at = [for (final (c, _) in circles) upright ? c.y : c.x];
    var n = 0;
    while (at.any((v) => (v - from - (n + 1) * step).abs() < near)) {
      n++;
    }
    return n;
  }
}

/// Takes what is on and beside a view along to its new shape.
class _Move {
  _Move(this.view, this.to)
    : from = view.shape,
      near = 1e-6 * (view.shape.bounds.width + view.shape.bounds.height) {
    // With other edges than before, only those that stayed say anything.
    final same = from.form == to.form;
    for (final (i, p) in from.points.indexed) {
      if (same) {
        _points.add((p, _corner(i) ?? to.points[i]));
      } else if (to.points.any((q) => (q - p).length < near)) {
        _points.add((p, p));
      }
    }
    for (final (i, c) in from.circles.indexed) {
      if (same) {
        _circles.add((c, to.circles[i]));
      } else if (to.circles.any(
        (q) => (q.$1 - c.$1).length < near && (q.$2 - c.$2).abs() < near,
      )) {
        _circles.add((c, c));
      }
    }
  }

  final _Placed view;
  final _Shape from, to;
  final double near;
  final _points = <(CadVec3, CadVec3)>[];
  final _circles = <((CadVec3, double), (CadVec3, double))>[];

  /// Edges between the same two faces, as those round a sheet are, change
  /// order when one moves past another. Their ends can be told apart by what
  /// is round them.
  late final _follower = EdgeFollower(from.edges, to.edges);

  /// Where the one of the points of the old shape with this number is now,
  /// null when that isn't the end of an edge or can't be told.
  CadVec3? _corner(int i) {
    final p = from.corners[i];
    final now = p == null ? null : _follower.follow(p);
    return now == null
        ? null
        : to.corners.entries
              .where((e) => (e.value - now).length < near)
              .map((e) => to.points[e.key])
              .firstOrNull;
  }

  /// [e] in its new place, or null when that is where it was.
  CadEntity? call(CadEntity e) {
    switch (e) {
      case CadDimension():
        return _dimension(e);
      case CadText():
        final by = _besideBy(e.alignPoint ?? e.position);
        if (by == null) return null;
        return CadText(
          e.props,
          text: e.text,
          position: e.position + by,
          alignPoint: e.alignPoint == null ? null : e.alignPoint! + by,
          height: e.height,
          rotation: e.rotation,
          widthFactor: e.widthFactor,
          oblique: e.oblique,
          hAlign: e.hAlign,
          vAlign: e.vAlign,
          style: e.style,
        );
      case CadLine():
        final by = _besideBy((e.start + e.end) * 0.5);
        if (by == null) return null;
        return CadLine(e.props, start: e.start + by, end: e.end + by);
      case CadPolyline():
        final by = _besideBy(CadVec3(e.vertices.first.x, e.vertices.first.y));
        if (by == null) return null;
        return CadPolyline(
          e.props,
          closed: e.closed,
          vertices: [
            for (final v in e.vertices)
              CadPolylineVertex(
                v.x + by.x,
                v.y + by.y,
                bulge: v.bulge,
                startWidth: v.startWidth,
                endWidth: v.endWidth,
              ),
          ],
        );
      default:
        return null;
    }
  }

  CadVec3? _besideBy(CadVec3 p) {
    final by = _beside(p) - p;
    return by.length < near * view.scale ? null : by;
  }

  CadDimension? _dimension(CadDimension d) {
    var text = d.text;
    List<CadVec3> points;
    var textAt = d.textPosition;
    final round =
        d.kind == CadDimensionKind.diameter ||
        d.kind == CadDimensionKind.radius;
    if (round) {
      final [a, b] = [for (final p in d.points) view.local(p)];
      final diameter = d.kind == CadDimensionKind.diameter;
      final center = diameter ? (a + b) * 0.5 : a;
      final radius = (b - center).length;
      // A radius can be drawn from anywhere on the way to its centre.
      bool here((CadVec3, double) c) =>
          (c.$1 - center).length < near && (c.$2 - radius).abs() < near;
      final was = diameter
          ? threadAt(from.threads, center, radius, near)
          : null;
      final on =
          _circles.where((c) => here(c.$1)).firstOrNull?.$2 ??
          (from.circles.any(here)
              ? to.nearest(center, radius, near, was)
              : null);
      if (on == null) {
        points = [for (final p in d.points) _on(p)];
        if (textAt != null) textAt = _beside(textAt);
      } else {
        final (c, r) = on;
        final way = (b - center) * (1 / radius);
        points = [
          view.world(diameter ? c - way * r : c),
          view.world(c + way * r),
        ];
        if (textAt != null) {
          // As far from the curve as it was.
          final out = view.local(textAt) - center;
          final more = out.dot(way) < 0 ? radius - r : r - radius;
          textAt = view.world(c + out + way * more);
        }
        final now = diameter ? threadAt(to.threads, c, r, near) : null;
        text = _counted(
          text,
          from.centers(radius, near, was).length,
          to.centers(r, near, now).length,
          was: was ?? '<>',
          now: now ?? '<>',
        );
      }
    } else {
      points = [for (final p in _measured(d)) _on(p), _beside(d.points.last)];
      if (textAt != null) textAt = _beside(textAt);
      if (d.kind == CadDimensionKind.linear) {
        final upright = math.sin(d.angle - view.insert.rotation).abs() > 0.5;
        CadBounds? cut(_Shape s, List<CadVec3> at) => s.cut(
          view.local(at[0]),
          view.local(at[1]),
          10 * near,
          upright: upright,
        );
        // The size of a hole that is gone goes to the nearest one like it.
        if (cut(from, d.points) case final gone? when cut(to, points) == null) {
          if (to.like(gone, 10 * near).firstOrNull case final c?) {
            final by = CadVec3(c.minX - gone.minX, c.minY - gone.minY);
            CadVec3 move(CadVec3 p) => view.world(view.local(p) + by);
            points = d.points.map(move).toList();
            textAt = d.textPosition == null ? null : move(d.textPosition!);
          }
        }
        int steps(_Shape s, List<CadVec3> at) {
          final a = view.local(at[0]), b = view.local(at[1]);
          if (cut(s, at) case final c?) return s.like(c, 10 * near).length;
          final (p, q) = upright ? (a.y, b.y) : (a.x, b.x);
          return (q - p).abs() < near
              ? 0
              : s.steps(p, q - p, 10 * near, upright: upright);
        }

        text = _counted(text, steps(from, d.points), steps(to, points));
      }
    }
    final still = [
      for (final (i, p) in points.indexed) (p - d.points[i]).length,
    ].every((v) => v < near * view.scale);
    if (still && text == d.text) return null;
    return d
        .copyWith(points: points, text: text, textPosition: textAt)
        .redrawn();
  }

  /// [text] such as `15x <>`, when that was how many there [were]. In place
  /// of the size there can be a thread: what it [was] called and is [now].
  static String _counted(
    String text,
    int were,
    int are, {
    String was = '<>',
    String now = '<>',
  }) {
    final one = now == '<>' ? '' : now;
    if ((text.isEmpty ? '<>' : text) == was) return was == now ? text : one;
    return text != '${were}x $was' || are == 0
        ? text
        : are == 1
        ? one
        : '${are}x $now';
  }

  /// Where a point on the part goes.
  CadVec3 _on(CadVec3 p) {
    final q = view.local(p);
    final whole = _most([
      for (final (a, b) in _points)
        if ((a - q).length < near) b,
    ]);
    if (whole != null) return view.world(whole);
    // A linear dimension only needs one of the two, so the other can be
    // that of something else.
    double along(double Function(CadVec3) of, double v, List<double> ends) {
      final [lo, hi, newLo, newHi] = ends;
      if ((v - lo).abs() < near) return newLo;
      if ((v - hi).abs() < near) return newHi;
      final on = _most([
        for (final (a, b) in _points)
          if ((of(a) - v).abs() < near) CadVec3(of(b), 0),
      ]);
      return on?.x ?? _stretch(v, ends);
    }

    return view.world(
      CadVec3(along((v) => v.x, q.x, _across), along((v) => v.y, q.y, _up)),
    );
  }

  /// Where something beside the part goes.
  CadVec3 _beside(CadVec3 p) {
    final q = view.local(p);
    return view.world(CadVec3(_stretch(q.x, _across), _stretch(q.y, _up)));
  }

  late final _across = [
    from.bounds.minX,
    from.bounds.maxX,
    to.bounds.minX,
    to.bounds.maxX,
  ];
  late final _up = [
    from.bounds.minY,
    from.bounds.maxY,
    to.bounds.minY,
    to.bounds.maxY,
  ];

  static double _stretch(double v, List<double> ends) {
    final [lo, hi, newLo, newHi] = ends;
    if (v <= lo) return v - lo + newLo;
    if (v >= hi) return v - hi + newHi;
    return newLo + (v - lo) / (hi - lo) * (newHi - newLo);
  }

  /// What most of [list] come to: edges behind each other can part.
  CadVec3? _most(List<CadVec3> list) {
    CadVec3? best;
    var most = 0;
    for (final a in list) {
      final n = list.where((b) => (b - a).length < near).length;
      if (n > most) (best, most) = (a, n);
    }
    return best;
  }
}
