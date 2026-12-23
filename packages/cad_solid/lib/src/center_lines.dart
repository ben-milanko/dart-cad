import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'part_edges.dart';
import 'projection.dart';

/// The layer of centre lines.
const centerLayer = 'CENTER';

/// Centre lines for the round holes and round sides of [pieces], as [seen] in
/// [view]: a cross where one is looked at along its axis, and its axis where
/// it is looked at from the side. Those at a slant get none.
///
/// Only for what the view draws: with [hidden], what is behind something too.
/// [mm] is a millimetre of the paper, in units of the parts. The dashes of the
/// axes are [dashes] times as long as those of the linetype.
List<CadEntity> centerLines(
  Iterable<ModelPiece> pieces,
  Frame3 view,
  PartView seen, {
  required bool hidden,
  required double mm,
  double dashes = 1,
}) {
  final drawn = [
    for (final MapEntry(:key, :value) in seen.lines.entries)
      if (hidden || key != ViewLine.hidden) ...value,
  ];
  final crosses = <CadVec3, double>{};
  final axes = <_Axis>[];
  for (final piece in pieces) {
    final rims = <_Rim>[];
    for (final e in piece.edges) {
      if (e is! RoundEdge || !e.full) continue;
      final at = view.local(e.frame.origin);
      final level = e.frame.z.dot(view.z).abs();
      if (level > 1 - 1e-9) {
        final p = CadVec3(at.x, at.y);
        if (!drawn.any((l) => _isRound(l, p, e.radius))) continue;
        final known = crosses.keys
            .where((q) => (q - p).length < 1e-6)
            .firstOrNull;
        crosses[known ?? p] = math.max(crosses[known] ?? 0, e.radius);
      } else if (level < 1e-9) {
        rims.add(_Rim(at, _way(e.frame.z, view), e.radius));
      }
    }
    _spans(rims, drawn, axes);
  }
  const thin = CadEntityProps(layer: centerLayer);
  CadLine line(CadVec3 a, CadVec3 b, [CadEntityProps props = thin]) =>
      CadLine(props, start: a, end: b);
  final chain = thin.copyWith(
    linetype: const CadLinetypeRef.named('CENTER'),
    linetypeScale: dashes,
  );
  return [
    for (final MapEntry(key: p, value: r) in crosses.entries)
      for (final way in const [CadVec3(1, 0), CadVec3(0, 1)])
        // A small one has no room for gaps.
        if (r + 2 * mm < 5 * mm)
          line(p - way * (r + 2 * mm), p + way * (r + 2 * mm))
        else ...[
          line(p - way * (1.5 * mm), p + way * (1.5 * mm)),
          for (final out in [way, way * -1.0])
            line(p + out * (2.5 * mm), p + out * (r + 2 * mm)),
        ],
    for (final a in axes)
      line(a.from - a.way * (2 * mm), a.to + a.way * (2 * mm), chain),
  ];
}

/// A circle seen from the side: its middle with the depth it is at, and which
/// way its axis goes in the view.
class _Rim {
  _Rim(this.at, this.way, this.radius);

  final CadVec3 at, way;
  final double radius;

  double get along => at.dot(way);
}

class _Axis {
  _Axis(this.from, this.to, this.way);

  CadVec3 from, to;
  final CadVec3 way;
}

/// The axis [z] in the X and Y of [view], one of the two ways it can go.
CadVec3 _way(CadVec3 z, Frame3 view) {
  final w = CadVec3(z.dot(view.x), z.dot(view.y)).normalized();
  return w.x < -1e-9 || (w.x < 1e-9 && w.y < 0) ? w * -1.0 : w;
}

/// Adds to [axes] where two of [rims], next to each other on one axis, have a
/// round side between them that is among the lines [drawn].
void _spans(List<_Rim> rims, List<CadEntity> drawn, List<_Axis> axes) {
  final lines = <List<_Rim>>[];
  for (final r in rims) {
    final same = lines.where((l) {
      final o = l.first, d = r.at - o.at;
      return (o.way - r.way).length < 1e-6 &&
          (o.radius - r.radius).abs() < 1e-6 &&
          (d - o.way * d.dot(o.way)).length < 1e-6;
    }).firstOrNull;
    same == null ? lines.add([r]) : same.add(r);
  }
  for (final l in lines) {
    l.sort((a, b) => a.along.compareTo(b.along));
    for (var i = 1; i < l.length; i++) {
      final a = CadVec3(l[i - 1].at.x, l[i - 1].at.y);
      final b = CadVec3(l[i].at.x, l[i].at.y);
      if ((b - a).length < 1e-6) continue;
      final way = l[i].way, out = CadVec3(-way.y, way.x) * l[i].radius;
      final shown =
          [
            for (final side in [out, out * -1.0])
              for (final t in const [0.25, 0.5, 0.75]) a + (b - a) * t + side,
          ].any(
            (p) =>
                drawn.any((e) => e is CadLine && _isOn(e, p, way, l[i].radius)),
          );
      if (shown) _join(axes, a, b, way);
    }
  }
}

/// Adds the axis from [a] to [b], or makes one it touches longer.
void _join(List<_Axis> axes, CadVec3 a, CadVec3 b, CadVec3 way) {
  for (final o in axes) {
    final d = a - o.from;
    if ((o.way - way).length > 1e-6 ||
        (d - way * d.dot(way)).length > 1e-6 ||
        a.dot(way) > o.to.dot(way) + 1e-6 ||
        b.dot(way) < o.from.dot(way) - 1e-6) {
      continue;
    }
    if (a.dot(way) < o.from.dot(way)) o.from = a;
    if (b.dot(way) > o.to.dot(way)) o.to = b;
    return;
  }
  axes.add(_Axis(a, b, way));
}

/// Whether [e] is a circle or an arc round [at]. Its size can be off by what
/// the mesh is.
bool _isRound(CadEntity e, CadVec3 at, double radius) {
  final (center, r) = switch (e) {
    CadCircle() => (e.center, e.radius),
    CadArc() => (e.center, e.radius),
    _ => (at, -1.0),
  };
  return (r - radius).abs() < 1e-3 * radius && (center - at).length < 1e-4;
}

/// Whether [p], on a side of this [radius], is on [l], which goes along [way].
/// The side of a mesh is a little further in.
bool _isOn(CadLine l, CadVec3 p, CadVec3 way, double radius) {
  final d = l.end - l.start, q = p - l.start;
  final a = d.dot(way), t = q.dot(way);
  return (d - way * a).length < 1e-4 &&
      (q - way * t).length < 1e-2 * radius &&
      t >= math.min(0, a) &&
      t <= math.max(0, a);
}
