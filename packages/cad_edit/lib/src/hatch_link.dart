import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'dimension_link.dart';
import 'entity_ops.dart';
import 'measure.dart';
import 'region.dart';

/// [h] with another boundary, and [loops] when given. [loopSources] stay
/// as they are for a boundary of the same objects.
CadHatch hatchWithBoundary(
  CadHatch h,
  List<CadEntity> boundary, {
  List<List<CadPolylineVertex>>? loops,
  List<List<int>>? loopSources,
  CadVec3? seed,
}) => CadHatch(
  h.props,
  loops: loops ?? h.loops,
  solid: h.solid,
  pattern: h.pattern,
  patternLines: h.patternLines,
  elevation: h.elevation,
  normal: h.normal,
  boundary: boundary,
  loopSources:
      loopSources ??
      (boundary.length == h.boundary.length ? h.loopSources : const []),
  seed: seed ?? h.seed,
);

/// [entities] with [m] applied to each. A hatch among them follows its
/// boundary's copies if all of those are there too, and nothing otherwise. A
/// dimension is attached to the copies of its objects.
List<CadEntity> transformEntities(Iterable<CadEntity> entities, CadMatrix m) {
  final from = entities.toList();
  final to = linkCopies(from, [for (final e in from) transformEntity(e, m)]);
  // A copy knows what it is a copy of, so that it can be saved like it.
  for (final (i, e) in to.indexed) {
    recordReplacement(from[i], e);
  }
  return to;
}

/// [to], which holds a version of each of [from], with its hatches and
/// dimensions following objects in [to] where the ones in [from] followed
/// objects in [from]. A leader without its note there leads to nothing.
List<CadEntity> linkCopies(List<CadEntity> from, List<CadEntity> to) {
  if (!from.any(
    (e) =>
        e is CadHatch && e.boundary.isNotEmpty ||
        e is CadDimension && e.links.isNotEmpty ||
        e is CadLeader && e.note != null,
  )) {
    return to;
  }
  final now = Map<CadEntity, CadEntity>.identity()
    ..addAll(Map.fromIterables(from, to));
  return [
    for (var i = 0; i < from.length; i++)
      if ((from[i], to[i]) case (final CadHatch was, final CadHatch h)
          when was.boundary.isNotEmpty)
        was.boundary.every(now.containsKey)
            ? hatchWithBoundary(h, [
                for (final e in was.boundary) now[e]!,
              ], loopSources: was.loopSources)
            : hatchWithBoundary(h, const [])
      else if (to[i] case final CadDimension d)
        relinkDimension(d, (e) => now[e])
      else if ((from[i], to[i]) case (
        CadLeader(:final note?),
        final CadLeader l,
      ))
        l.withNote(now[note])
      else
        to[i],
  ];
}

/// What an edit does to the hatches of [list] that follow objects it
/// changes: replacements by identity, for hatches as they would be after the
/// edit. [replace], [remove] and [add] are the edit's; [moved] is the
/// transform it applies, if it is one.
///
/// A hatch moved without its whole boundary, and one with a piece of its
/// outer boundary erased, no longer follow anything. Where an edit leaves a
/// boundary open the hatch stays as it was, and follows again once the
/// boundary is closed, so the ends of two lines can be moved in turn.
Map<CadEntity, CadHatch> followBoundaries(
  List<CadEntity> list,
  CadDrawing drawing, {
  required Map<CadEntity, CadEntity> replace,
  required Set<CadEntity> remove,
  required List<CadEntity> add,
  CadMatrix? moved,
}) {
  final out = Map<CadEntity, CadHatch>.identity();
  for (final was in list) {
    if (was is! CadHatch || was.boundary.isEmpty || remove.contains(was)) {
      continue;
    }
    final h = replace[was] ?? was;
    if (h is! CadHatch) continue;
    final itself = !identical(h.loops, was.loops);
    if (itself && !was.boundary.every(replace.containsKey)) {
      if (h.boundary.isNotEmpty) out[h] = hatchWithBoundary(h, const []);
      continue;
    }
    if (!was.boundary.any(
      (e) => replace.containsKey(e) || remove.contains(e),
    )) {
      continue;
    }
    final after = [
      for (final e in was.boundary) remove.contains(e) ? null : replace[e] ?? e,
    ];
    out[h] = _follow(was, h, after, add, drawing, moved);
  }
  return out;
}

CadHatch _follow(
  CadHatch was,
  CadHatch h,
  List<CadEntity?> after,
  List<CadEntity> add,
  CadDrawing drawing,
  CadMatrix? moved,
) {
  final kept = [...after.nonNulls];
  final alone = hatchWithBoundary(h, const []);
  final seed = pointInHatch(was);
  if (seed == null || kept.isEmpty && add.isEmpty) return alone;

  final before = _finder(was.boundary, drawing);
  final old = before.at(seed.x, seed.y);
  if (old != null) {
    // A hatch from a file can be of something these objects don't show.
    final area = areaOf(was)?.area ?? 0;
    if ((old.area - area).abs() > old.area * 0.01) return alone;
  }
  final erased = after.length > kept.length;
  if (erased && old == null) return alone;

  // Pieces the edit added can be parts of what it changed (TRIM, EXPLODE).
  final all = [...after, ...add];
  final f = _finder(all, drawing);
  CadRegion? now;
  var at = seed;
  if (moved != null && was.boundary.every((e) => !after.contains(e))) {
    // All of it moved, so what was picked did too.
    at = moved.map(seed);
    now = f.at(at.x, at.y);
  } else if (old == null || erased || add.isNotEmpty) {
    now = f.at(seed.x, seed.y);
  }
  if (old != null) now ??= _match(before, old, f, seed);
  // With a wall gone the room is another one, unless what is left makes the
  // same shape (JOIN).
  if (now != null &&
      erased &&
      add.isEmpty &&
      (now.area - old!.area).abs() > old.area * 1e-6 &&
      before
          .edgesOf(old, outerOnly: true)
          .any((e) => after[e.entity] == null)) {
    return alone;
  }
  if (now == null) {
    return erased
        ? alone
        : hatchWithBoundary(h, kept, loopSources: was.loopSources);
  }
  if (!now.contains(at.x, at.y)) {
    final (x, y) = now.interior;
    at = CadVec3(x, y);
  }
  final link = f.linkOf(now, all, keep: after.length);
  return hatchWithBoundary(
    h,
    link.boundary,
    loops: now.loops,
    loopSources: link.loopSources,
    seed: at,
  );
}

/// Ends that met in the whole drawing should still meet among these few.
CadRegionFinder _finder(List<CadEntity?> es, CadDrawing drawing) =>
    CadRegionFinder(es, drawing, relativeTolerance: 1e-6);

/// The area of [f] that [old] of [before] has become: the one with the most
/// of the same edges, on the same side of them. The point picked can't tell,
/// as a wall or an island may have moved over it.
CadRegion? _match(
  CadRegionFinder before,
  CadRegion old,
  CadRegionFinder f,
  CadVec3 seed,
) {
  final edges = before.edgesOf(old);
  final pieces = {for (final e in edges) (e.entity, e.part)};
  final outer = {
    for (final e in before.edgesOf(old, outerOnly: true)) e.entity,
  };
  CadRegion? best;
  var most = 0.0;
  for (final r in f.all()) {
    final around = {for (final e in f.edgesOf(r, outerOnly: true)) e.entity}
        .intersection(outer)
        .length;
    // An island left when its room fell open isn't the room.
    if (around * 2 < outer.length) continue;
    var score = 2.0 * around + (r.contains(seed.x, seed.y) ? 0.25 : 0);
    for (final e in f.edgesOf(r)) {
      score += edges.contains(e)
          ? 1.5
          : pieces.contains((e.entity, e.part))
          ? 0.5
          : -0.1;
    }
    if (score > most) {
      most = score;
      best = r;
    }
  }
  return best;
}
