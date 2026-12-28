// Dimensions on 2D views of 3D parts. A view has a scale of its own and can
// be broken, so what is drawn is seldom as long as what it is of.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';

/// Where in the model two points of a view seen from a corner are, given in
/// its coordinates with nothing left out. Null when it can't be told.
typedef ViewedPoints = (CadVec3, CadVec3)? Function(
  ModelView view,
  CadVec3 a,
  CadVec3 b,
);

/// What the source of a block says about the view it is.
class _Source {
  _Source._(this.model, {this.isSlanted = false})
    : broken = model == null || model.breaks.isEmpty ? null : model.broken;

  static final _known = Expando<(_Source?,)>();

  static _Source? of(CadBlock block) =>
      (_known[block] ??= (_read(block.source),)).$1;

  static _Source? _read(String? text) {
    final s = PartSource.decode(text);
    if (s == null) return null;
    try {
      return switch (s.kind) {
        ModelView.kind => () {
          final v = ModelView.fromJson(s.data);
          // A section is square to its line however that lies.
          return _Source._(v, isSlanted: v.cut.isEmpty && !_isSquare(v.look));
        }(),
        PlacedView.viewKind => _Source._(
          null,
          isSlanted: !_isSquare(DrawingView.fromJson(s.data).direction.frame),
        ),
        PlacedView.flatKind when s.data['show'] == 'pattern' => _Source._(null),
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  static bool _isSquare(Frame3 f) =>
      [f.z.x, f.z.y, f.z.z].any((v) => v.abs() > 1 - 1e-9);

  /// Null for a view on a workshop drawing.
  final ModelView? model;
  final BrokenView? broken;

  /// Whether lengths in it are shortened by the way it looks.
  final bool isSlanted;
}

/// A 2D view of 3D parts where it is in a drawing, or where [through], a
/// viewport that looks straight down on it, shows it on a sheet.
class ViewInPlace {
  ViewInPlace._(this.insert, this.block, this._source, this.through)
    : _to = _placed(insert, block);

  /// The view [e] is, with what it shows in [block]. Null when it is
  /// something else, or is mirrored or stretched.
  static ViewInPlace? of(CadEntity e, CadBlock? block, [CadViewport? through]) {
    if (block == null || e is! CadInsert || !e.normal.isUnitZ) return null;
    final s = e.scale;
    if (s.x <= 0 || (s.y - s.x).abs() > 1e-9 * s.x) return null;
    final source = _Source.of(block);
    return source == null ? null : ViewInPlace._(e, block, source, through);
  }

  /// The topmost view of [entities] that has all of [points] on it.
  static ViewInPlace? at(
    CadDrawing d,
    List<CadEntity> entities,
    List<CadVec3> points, {
    CadViewport? through,
  }) {
    final frozen = {
      for (final l in through?.frozenLayers ?? const <String>[])
        l.toUpperCase(),
    };
    for (final e in entities.reversed) {
      if (e is! CadInsert || !e.props.visible) continue;
      final v = of(e, d.block(e.block), through);
      if (v == null) continue;
      final l = d.layer(e.props.layer);
      if (l != null && (!l.on || l.frozen) ||
          frozen.contains(e.props.layer.toUpperCase())) {
        continue;
      }
      if (points.every(v.holds)) return v;
    }
    return null;
  }

  final CadInsert insert;
  final CadBlock block;
  final CadViewport? through;
  final _Source _source;
  final CadMatrix _to;
  late final CadMatrix _back = _to.inverted();

  double get scale => insert.scale.x * (through?.scale ?? 1);

  /// The point [p] of the drawing in the view as it is drawn, and back.
  CadVec3 local(CadVec3 p) => _back.map(through?.toModel(p) ?? p);
  CadVec3 world(CadVec3 p) {
    final q = _to.map(p);
    return through?.toSheet(q) ?? q;
  }

  /// The point at [p] of the drawing in the view with nothing left out, and
  /// back.
  CadVec3 whole(CadVec3 p) {
    final q = local(p);
    return _source.broken?.whole(q) ?? q;
  }

  CadVec3 shown(CadVec3 p) => world(_source.broken?.place(p) ?? p);

  /// How far its lines reach, as [local] gives it, without the zigzags of a
  /// break, which go on beyond the part.
  CadBounds get bounds => _drawnIn(block, zigzags: _source.broken != null);

  /// The view a block is of; null when it is something else.
  static ModelView? modelOf(CadBlock block) => _Source.of(block)?.model;

  bool holds(CadVec3 p) {
    final b = bounds, q = local(p);
    if (b.isEmpty) return false;
    final near = 1e-6 * (b.width + b.height);
    return q.x >= b.minX - near &&
        q.x <= b.maxX + near &&
        q.y >= b.minY - near &&
        q.y <= b.maxY + near;
  }

  /// The real size of what [d], a length on this, measures. Null when that
  /// can't be told.
  double? lengthOf(CadDimension d, ViewedPoints find) {
    final a = d.points[0], b = d.points[1];
    final p = whole(a), q = whole(b);
    // Between the two halves of a broken view there is nothing.
    if (_source.broken case final o? when o.leavesOut(p) || o.leavesOut(q)) {
      return null;
    }
    if (_source.isSlanted) {
      final model = _source.model;
      final ends = model == null ? null : find(model, p, q);
      return ends == null ? null : (ends.$2 - ends.$1).length;
    }
    if (d.kind == CadDimensionKind.aligned) return (q - p).length;
    final along = CadVec3(math.cos(d.angle), math.sin(d.angle));
    return (q - p).dot((local(a + along) - local(a)).normalized()).abs();
  }

  /// Whether [d], an angle on this, is that of the part.
  bool hasAngleOf(CadDimension d) {
    if (_source.isSlanted) return false;
    final drawn = d.measurement;
    final real = d.copyWith(points: [...d.points.map(whole)]).measurement;
    return drawn != null && real != null && (drawn - real).abs() < 1e-9;
  }

  /// [d], a dimension on this, once this is [now]: on the same points of the
  /// parts, as far beside them, and with the same size. Null when it stays.
  CadDimension? moved(CadDimension d, ViewInPlace now, CadDimStyle? style) {
    if (d.kind == CadDimensionKind.ordinate) return null;
    final measured = linkablePoints(d).toSet();
    final to = [
      for (final (i, p) in d.points.indexed)
        measured.contains(i) ? now.shown(whole(p)) : _beside(p, now),
    ];
    final far = [for (final (i, p) in to.indexed) (p - d.points[i]).length]
        .reduce(math.max);
    if (far <= 1e-9 * (1 + d.points.first.length)) return null;
    final text = d.textPosition;
    final placed = d.copyWith(
      points: to,
      textPosition: text == null ? null : _beside(text, now),
    );
    final next = placed.redrawn() ?? placed;
    if (isAngle(d)) {
      // A break puts lines at an angle out of line with themselves.
      final was = hasAngleOf(d), is_ = now.hasAngleOf(next);
      return was && !is_
          ? markLost(next)
          : is_ && !was
          ? unmarkLost(next, style)
          : next;
    }
    final before = d.measurement ?? 0, after = next.measurement ?? 0;
    if (before < 1e-9) return next;
    return after < 1e-9 ? markLost(next) : timesLength(next, before / after);
  }

  /// The line, circle or arc of this nearest to [p] of the drawing and no
  /// further than [near] from it, as it is there. What shows comes before what
  /// is behind something.
  CadEntity? lineAt(CadVec3 p, double near) {
    final q = local(p), reach = near / scale;
    double far(CadEntity e) => switch (e) {
      CadLine(:final start, :final end) => () {
        final d = end - start, long = d.dot(d);
        final f = long == 0 ? 0.0 : (q - start).dot(d) / long;
        return (start + d * f.clamp(0.0, 1.0) - q).length;
      }(),
      CadCircle(:final center, :final radius) =>
        ((q - center).length - radius).abs(),
      CadArc(:final center, :final radius) => () {
        final at = curveAt(e, (q.x, q.y));
        final way = q - center;
        return at is CadArcCurve && at.contains(math.atan2(way.y, way.x))
            ? (way.length - radius).abs()
            : double.infinity;
      }(),
      _ => double.infinity,
    };
    CadEntity? best;
    var least = double.infinity;
    for (final e in block.entities) {
      final d = far(e);
      if (d > reach) continue;
      final rank = d + (e.props.layer == DrawingView.hiddenLayer ? reach : 0);
      if (rank < least) (best, least) = (e, rank);
    }
    if (best == null) return null;
    final at = world(CadVec3.zero), x = world(const CadVec3(1, 0)) - at;
    return transformEntity(
      best,
      CadMatrix.translation(at.x, at.y) *
          CadMatrix.rotationZ(math.atan2(x.y, x.x)) *
          CadMatrix.scale(scale, scale, scale),
    );
  }

  /// The view this is of, null for one on a workshop drawing.
  ModelView? get model => _source.model;

  /// [d], a dimension on this, as it would be on a sheet with nothing but the
  /// whole view at full size.
  CadDimension atFullSize(CadDimension d) => d.copyWith(
    points: [...d.points.map(whole)],
    angle: d.angle - insert.rotation - (through?.twist ?? 0),
    links: const [],
  );

  /// [d], a dimension on this, once the one [atFullSize] made of it, [was], is
  /// [now].
  CadDimension followed(CadDimension d, CadDimension was, CadDimension now) {
    if (isLost(now) && !isLost(was)) return markLost(d);
    final to = [
      for (final (i, p) in d.points.indexed)
        now.points[i] == was.points[i] ? p : shown(now.points[i]),
    ];
    final next = withMeasuredPoints(d, to);
    if (isAngle(d)) return hasAngleOf(next) ? next : markLost(next);
    double real(CadDimension d) =>
        (d.measurement ?? 0) * d.style.number(CadDimVar.lengthFactor);
    final a = real(was), b = real(now);
    final before = d.measurement ?? 0, after = next.measurement ?? 0;
    if ([a, b, before, after].any((v) => v < 1e-9)) return markLost(next);
    // How much it is shortened can only be told for one from a corner.
    if (_source.isSlanted &&
        !viewportLookingAs(model!.look, 1).isPictorial &&
        (a - b).abs() > 1e-9 * a) {
      return markLost(next);
    }
    return timesLength(next, b / a * before / after);
  }

  /// Where something at [p] beside this goes to be as far from it when it is
  /// [now].
  CadVec3 _beside(CadVec3 p, ViewInPlace now) {
    final q = local(p), a = bounds, b = now.bounds;
    if (a.isEmpty || b.isEmpty) return p;
    final k = scale / now.scale;
    double along(double v, double lo, double hi, double newLo, double newHi) =>
        v <= lo
        ? newLo + (v - lo) * k
        : v >= hi
        ? newHi + (v - hi) * k
        : newLo + (v - lo) / (hi - lo) * (newHi - newLo);
    return now.world(
      CadVec3(
        along(q.x, a.minX, a.maxX, b.minX, b.maxX),
        along(q.y, a.minY, a.maxY, b.minY, b.maxY),
      ),
    );
  }
}

/// A viewport that sees the model as [look] does, at full size, with sheet
/// coordinates that are those of [look]. Points up to [reach] from the middle
/// matter.
CadViewport viewportLookingAs(Frame3 look, double reach) {
  CadViewport turned(double twist) => CadViewport(
    const CadEntityProps(),
    center: CadVec3.zero,
    width: 2 * reach,
    height: 2 * reach,
    viewCenter: CadVec3.zero,
    viewHeight: 2 * reach,
    viewTarget: look.origin,
    viewDirection: look.z,
    twist: twist,
  );
  final (x, y, _) = turned(0).axes;
  return turned(math.atan2(-look.x.dot(y), look.x.dot(x)));
}

bool isLength(CadDimension d) =>
    d.kind == CadDimensionKind.linear || d.kind == CadDimensionKind.aligned;

/// From the coordinates of [block] to where [e] puts it.
CadMatrix _placed(CadInsert e, CadBlock block) =>
    CadMatrix.translation(e.position.x, e.position.y) *
    CadMatrix.rotationZ(e.rotation) *
    CadMatrix.scale(e.scale.x, e.scale.y, e.scale.x) *
    CadMatrix.translation(-block.basePoint.x, -block.basePoint.y);

/// How far the lines of [block] reach. Those of a view that is broken have
/// [zigzags], which don't count.
CadBounds _drawnIn(CadBlock block, {bool zigzags = false}) {
  if (_drawnBounds[block] case final known?) return known;
  final b = _drawnBounds[block] = CadBounds();
  void round(CadVec3 c, double r) => b
    ..add(c.x - r, c.y - r)
    ..add(c.x + r, c.y + r);
  for (final e in block.entities) {
    switch (e) {
      case CadLine():
        b
          ..add(e.start.x, e.start.y)
          ..add(e.end.x, e.end.y);
      case CadPolyline()
          when !zigzags || e.props.layer != DrawingView.tangentLayer:
        for (final v in e.vertices) {
          b.add(v.x, v.y);
        }
      case CadCircle():
        round(e.center, e.radius);
      case CadArc():
        round(e.center, e.radius);
      case CadEllipse():
        round(e.center, e.majorAxis.length);
      default:
    }
  }
  return b;
}

final _drawnBounds = Expando<CadBounds>();

bool isAngle(CadDimension d) =>
    d.kind == CadDimensionKind.angularLines ||
    d.kind == CadDimensionKind.angularPoints;

/// [d] showing [k] times the size it did.
CadDimension timesLength(CadDimension d, double k) {
  if ((k - 1).abs() < 1e-12) return d;
  final next = d.copyWith(
    style: d.style.withValues({
      CadDimVar.lengthFactor: d.style.number(CadDimVar.lengthFactor) * k,
    }),
  );
  return next.redrawn() ?? next;
}

/// The points of [d] that are on what it measures.
List<CadVec3> measuredPoints(CadDimension d) => [
  for (final i in linkablePoints(d)) d.points[i],
];

/// The view on which [d], of [space], measures something: one in that space,
/// or on a sheet one of the model that a viewport shows there. Null when it
/// is on objects of the drawing instead.
ViewInPlace? viewMeasured(
  CadDrawing d,
  List<CadEntity> space,
  CadDimension dim,
) => !dim.normal.isUnitZ || dim.links.nonNulls.length > 1
    ? null
    : viewUnderPoints(d, space, measuredPoints(dim));

/// The view that all of [points] of [space] are on; see [viewMeasured].
ViewInPlace? viewUnderPoints(
  CadDrawing d,
  List<CadEntity> space,
  List<CadVec3> points,
) {
  if (points.isEmpty) return null;
  if (ViewInPlace.at(d, space, points) case final view?) return view;
  if (identical(space, d.modelSpace)) return null;
  // The first is the sheet itself.
  final windows = space.whereType<CadViewport>().skip(1);
  for (final v in windows.toList().reversed) {
    if (!v.on || !points.every((p) => viewportHolds(v, p.x, p.y))) continue;
    return v.isPlan
        ? ViewInPlace.at(d, d.modelSpace, points, through: v)
        : null;
  }
  return null;
}

/// What an edit of the parts does to the dimensions on views of them, for
/// each space of [d]. They follow the edges they are on, and are marked where
/// those are gone. [follow] finds points of a block again (see [followParts]).
Map<List<CadEntity>, Map<CadEntity, CadEntity>> followOnViews(
  CadDrawing d,
  CadModelEdit edit, {
  required CadPointFollower follow,
  required bool Function(CadInsert part) isPart,
}) {
  final out = Map<List<CadEntity>, Map<CadEntity, CadEntity>>.identity();
  final touched = Set<CadEntity>.identity()
    ..addAll([
      for (final e in d.modelSpace)
        if (e is CadInsert && isPart(e) && edit.touches(d, e)) e,
    ]);
  if (touched.isEmpty) return out;
  final shown = Map<CadBlock, List<CadInsert>>.identity();
  List<CadInsert> partsOn(ViewInPlace v) => shown[v.block] ??= [
    for (final e in v.model!.of(d.modelSpace) ?? const <CadEntity>[])
      if (e is CadInsert && isPart(e)) e,
  ];

  /// Whether what a view of [parts] measures can be another size afterwards.
  bool resizes(List<CadInsert> parts) =>
      parts.any((e) => edit.reshapes(d, e)) ||
      parts.length > 1 && parts.any(touched.contains);

  /// Marks [e], which can't follow, unless what it is on stays the same.
  void mark(List<CadEntity> space, CadDimension e, List<CadInsert> parts) {
    if (resizes(parts)) (out[space] ??= Map.identity())[e] = markLost(e);
  }

  for (final space in _spacesOf(d)) {
    final on = <CadInsert, (ViewInPlace, Map<CadDimension, CadDimension>)>{};
    for (final e in space) {
      if (e is! CadDimension || isLost(e)) continue;
      if (e.kind == CadDimensionKind.ordinate) continue;
      final view = viewMeasured(d, space, e);
      if (view == null) {
        if (!e.normal.isUnitZ || e.links.nonNulls.length > 1) continue;
        if (_pictureAt(d, space, measuredPoints(e)) case final insert?) {
          final near = ViewInPlace.of(insert, d.block(insert.block));
          mark(
            space,
            e,
            near?.model == null ? _solidsOf(d, insert) : partsOn(near!),
          );
        }
        continue;
      }
      if (view.model == null || !partsOn(view).any(touched.contains)) continue;
      final (_, dims) = on[view.insert] ??= (view, Map.identity());
      dims[e] = view.atFullSize(e);
    }
    for (final (view, dims) in on.values) {
      final look = view.model!.look;
      final points = [for (final e in dims.values) ...measuredPoints(e)];
      final reach = points.fold(
        0.0,
        (r, p) => math.max(r, math.max(p.x.abs(), p.y.abs())),
      );
      // Only what is under those points matters, and a scene of everything
      // takes long to make.
      final boxes = [
        for (final e in partsOn(view))
          (e, piecesBox(modelPieces([e], d.block), look)),
      ];
      List<CadInsert> partsUnder(List<CadVec3> points) => [
        for (final (e, (lo, hi)) in boxes)
          if (_isUnder(points, lo, hi)) e,
      ];
      void unknown(CadDimension e, CadDimension was) {
        final parts = partsUnder(measuredPoints(was));
        mark(space, e, parts.isEmpty ? partsOn(view) : parts);
      }

      final under = partsUnder(points);
      if (!under.any(touched.contains)) {
        for (final MapEntry(key: e, value: was) in dims.entries) {
          if (partsUnder(measuredPoints(was)).isEmpty) unknown(e, was);
        }
        continue;
      }
      final model = CadDrawing(
        layers: d.layers,
        linetypes: d.linetypes,
        textStyles: d.textStyles,
        blocks: d.blocks,
        modelSpace: under,
      );
      final window = viewportLookingAs(look, 2 * reach + 1);
      final unplaced = Set<CadEntity>.identity();
      final moved = followParts(
        model,
        [window, window, ...dims.values],
        parts: () => sceneOfParts(model),
        edit: edit,
        follow: follow,
        unplaced: unplaced,
      );
      dims.forEach((e, was) {
        if (moved[was] case final now?) {
          (out[space] ??= Map.identity())[e] = view.followed(e, was, now);
        } else if (unplaced.contains(was)) {
          unknown(e, was);
        }
      });
    }
  }
  return out;
}

/// The 2D view that [points] of [space] are on or right beside, when it is a
/// picture of another program, or they aren't quite on a view of ours: they
/// may be from before its part was last changed.
CadInsert? _pictureAt(
  CadDrawing d,
  List<CadEntity> space,
  List<CadVec3> points,
) {
  CadInsert? on(List<CadEntity> entities, List<CadVec3> points) {
    for (final e in entities.reversed) {
      if (e is! CadInsert || !e.props.visible || !e.normal.isUnitZ) continue;
      if (e.scale.x == 0 || e.scale.y == 0) continue;
      final block = d.block(e.block);
      if (block == null) continue;
      final view = ViewInPlace.modelOf(block);
      if (block.readView == null && view == null) continue;
      final b = _drawnIn(block, zigzags: view?.breaks.isNotEmpty ?? false);
      if (b.isEmpty) continue;
      final near = 0.005 * (b.width + b.height);
      final back = _placed(e, block).inverted();
      if (points
          .map(back.map)
          .every(
            (p) =>
                p.x > b.minX - near &&
                p.x < b.maxX + near &&
                p.y > b.minY - near &&
                p.y < b.maxY + near,
          )) {
        return e;
      }
    }
    return null;
  }

  if (points.isEmpty) return null;
  if (on(space, points) case final e?) return e;
  if (identical(space, d.modelSpace)) return null;
  for (final v in space.whereType<CadViewport>().skip(1).toList().reversed) {
    if (!v.on || !points.every((p) => viewportHolds(v, p.x, p.y))) continue;
    return v.isPlan ? on(d.modelSpace, [...points.map(v.toModel)]) : null;
  }
  return null;
}

/// The solids that [view], a picture of another program, says it is of.
List<CadInsert> _solidsOf(CadDrawing d, CadInsert view) {
  final names = {
    for (final n in d.block(view.block)?.view?.solids ?? const <String>[])
      n.toUpperCase(),
  };
  return [
    for (final e in d.modelSpace)
      if (e is CadInsert && names.contains(e.block.toUpperCase())) e,
  ];
}

bool _isUnder(List<CadVec3> points, CadVec3 lo, CadVec3 hi) {
  final near = 1e-3 * (hi.x - lo.x + hi.y - lo.y);
  return points.any(
    (p) =>
        p.x > lo.x - near &&
        p.x < hi.x + near &&
        p.y > lo.y - near &&
        p.y < hi.y + near,
  );
}

List<List<CadEntity>> _spacesOf(CadDrawing d) => [
  d.modelSpace,
  for (final l in d.layouts) ?d.block(l.block)?.entities,
];

/// What an edit that changes views does to the dimensions on them, for each
/// space of [d]: they stay on the same points of the parts and keep their
/// size. [replace] has the views it changes, and [blocks] what they show
/// then.
Map<List<CadEntity>, Map<CadEntity, CadEntity>> dimensionsOnViews(
  CadDrawing d,
  Map<CadEntity, CadEntity> replace,
  Map<String, CadBlock> blocks,
) {
  final now = {for (final b in blocks.values) b.name.toUpperCase(): b};
  final out = Map<List<CadEntity>, Map<CadEntity, CadEntity>>.identity();
  for (final space in _spacesOf(d)) {
    final swaps = Map<CadEntity, CadEntity>.identity();
    for (final e in space) {
      if (e is! CadDimension) continue;
      final view = viewMeasured(d, space, e);
      if (view == null) continue;
      final block = now[view.block.name.toUpperCase()];
      final insert = replace[view.insert];
      if (block == null && insert == null) continue;
      final next = ViewInPlace.of(
        insert ?? view.insert,
        block ?? view.block,
        view.through,
      );
      if (next == null) continue;
      if (view.moved(e, next, d.dimStyle(e.style.name)) case final to?) {
        swaps[e] = to;
      }
    }
    if (swaps.isNotEmpty) out[space] = swaps;
  }
  return out;
}
