import 'dart:math' as math;

import 'sketch.dart';

/// A place where something crosses the curve being cut.
class _Cut {
  _Cut(this.at, this.x, this.y, this.by);

  /// How far along the curve: 0 to 1, or for a circle, radians.
  final double at;
  final double x, y;

  /// The curve that crosses it there.
  final int by;
}

extension SketchTrim on Sketch {
  /// Cuts away the piece of [id] that [x], [y] is on, up to where other
  /// curves cross it on either side, or all of it where none do.
  ///
  /// What is left keeps the id, so that a flange stays on it; cut in two, it
  /// is the first piece that does, and the second stays in line with it. The
  /// new ends stay on the curves they were cut at. Sizes that no longer mean
  /// anything go.
  Sketch trim(int id, double x, double y) {
    if (frameLines.contains(id)) return this;
    final c = curve(id);
    final (before, after) = _around(c, x, y);
    if (c is SketchCircle) return _trimCircle(c, before, after);
    if (before == null && after == null) return remove({id});

    final [first, last] = c.ends;
    // The size of the whole goes from end to end if both stay.
    final sizes = [
      for (final k in constraints)
        if (k.of.contains(id) &&
            (k.rule == SketchRule.midpoint ||
                c is SketchLine &&
                    (k.rule == SketchRule.equal ||
                        k.rule == SketchRule.distance && k.of.length == 1)))
          k,
    ];
    var s = remove({for (final k in sizes) k.id});
    if (before != null && after != null) {
      for (final k in sizes) {
        if (k.rule != SketchRule.distance) continue;
        s =
            s
                .constrain(
                  SketchRule.distance,
                  [first, last],
                  value: k.value,
                  label: k.label,
                )
                ?.$1 ??
            s;
      }
    }
    SketchCurve piece(int id, int a, int b) => switch (c) {
      SketchLine() => SketchLine(id, a, b, construction: c.construction),
      SketchRound() => SketchArc(
        id,
        c.center,
        a,
        b,
        construction: c.construction,
      ),
    };
    if (before != null && after != null) {
      final int p, q, second;
      (s, p) = s._end(before);
      (s, q) = s._end(after);
      s = s.withCurve(piece(id, first, p));
      (s, second) = c is SketchLine
          ? s.addLine(q, last, construction: c.construction)
          : s.addArc(
              (c as SketchArc).center,
              q,
              last,
              construction: c.construction,
            );
      s = s._held(c is SketchLine ? SketchRule.collinear : SketchRule.equal, [
        id,
        second,
      ]);
      s = s._attached(before, p)._attached(after, q);
      s = s._framed(this, c, p)._framed(this, c, q);
    } else if (before != null) {
      final int p;
      (s, p) = s._end(before);
      s = s
          .withCurve(piece(id, first, p))
          ._attached(before, p)
          ._framed(this, c, p);
    } else {
      final int p;
      (s, p) = s._end(after!);
      s = s
          .withCurve(piece(id, p, last))
          ._attached(after, p)
          ._framed(this, c, p);
    }
    return s._tidied({first, last});
  }

  /// The piece that [trim] would cut away there, as places along it. Empty
  /// where it cuts nothing.
  List<(double, double)> trimPath(int id, double x, double y) {
    if (frameLines.contains(id)) return const [];
    final c = curve(id);
    final (before, after) = _around(c, x, y);
    if (c is SketchLine) {
      final a = point(c.start), b = point(c.end);
      return [
        before == null ? (a.x, a.y) : (before.x, before.y),
        after == null ? (b.x, b.y) : (after.x, after.y),
      ];
    }
    final o = point((c as SketchRound).center);
    final r = radiusOf(id);
    final double from, sweep;
    if (c is SketchArc) {
      final a = point(c.start);
      final all = sweepOf(id);
      final first = before?.at ?? 0;
      from = math.atan2(a.y - o.y, a.x - o.x) + first * all;
      sweep = ((after?.at ?? 1) - first) * all;
    } else {
      from = before?.at ?? 0;
      sweep = before == null ? 2 * math.pi : (after!.at - from) % (2 * math.pi);
    }
    final steps = math.max(2, (sweep * 24 / math.pi).ceil());
    return [
      for (var i = 0; i <= steps; i++)
        (
          o.x + r * math.cos(from + sweep * i / steps),
          o.y + r * math.sin(from + sweep * i / steps),
        ),
    ];
  }

  /// The cuts on either side of [x], [y]. A circle has both or neither.
  (_Cut?, _Cut?) _around(SketchCurve c, double x, double y) {
    final cuts = _cuts(c);
    final here = _along(c, x, y);
    if (c is SketchCircle) {
      if (cuts.length < 2) return (null, null);
      return (
        cuts.where((k) => k.at <= here).lastOrNull ?? cuts.last,
        cuts.where((k) => k.at > here).firstOrNull ?? cuts.first,
      );
    }
    // Meeting something at its own end is no cut.
    const edge = 1e-7;
    final inner = cuts.where((k) => k.at > edge && k.at < 1 - edge);
    return (
      inner.where((k) => k.at <= here).lastOrNull,
      inner.where((k) => k.at > here).firstOrNull,
    );
  }

  Sketch _trimCircle(SketchCircle c, _Cut? before, _Cut? after) {
    if (before == null || after == null) return remove({c.id});
    var (s, p) = _end(after);
    final int q;
    (s, q) = s._end(before);
    s = s.withCurve(
      SketchArc(c.id, c.center, p, q, construction: c.construction),
    );
    return s._attached(after, p)._attached(before, q)._tidied(const {});
  }

  /// The point at [k]: one that is there, or a new one.
  (Sketch, int) _end(_Cut k) {
    final slack = 1e-7 * size;
    for (final p in points) {
      if ((p.x - k.x).abs() < slack && (p.y - k.y).abs() < slack) {
        return (this, p.id);
      }
    }
    return addPoint(k.x, k.y);
  }

  /// Keeps [p] on the curve that made the cut [k], if it needs keeping.
  Sketch _attached(_Cut k, int p) => curve(k.by).points.contains(p)
      ? this
      : _held(SketchRule.coincident, [p, k.by]);

  /// Keeps [p], an end that [c] of the sketch [was] got, on the side of the
  /// frame that [c] ran along.
  Sketch _framed(Sketch was, SketchCurve c, int p) {
    if (c is! SketchLine) return this;
    for (final f in was.frameLines) {
      bool on(int e) =>
          was.curve(f).points.contains(e) ||
          was.constraints.any(
            (k) =>
                k.rule == SketchRule.coincident && k.of[0] == e && k.of[1] == f,
          );
      if (c.ends.every(on)) return _held(SketchRule.coincident, [p, f]);
    }
    return this;
  }

  /// With a constraint, unless others see to it.
  Sketch _held(SketchRule rule, List<int> of) {
    final next = constrain(rule, of);
    if (next == null) return this;
    final r = next.$1.solve();
    return r.solved && !r.redundant.contains(next.$2) ? next.$1 : this;
  }

  /// Without those of [old] that no curve has any more, nor constraints that
  /// keep a curve on its own end.
  Sketch _tidied(Set<int> old) {
    final used = {for (final c in curves) ...c.points};
    return remove({
      for (final p in old)
        if (!used.contains(p)) p,
      for (final k in constraints)
        if (k.rule == SketchRule.coincident &&
            hasCurve(k.of[1]) &&
            curve(k.of[1]).points.contains(k.of[0]))
          k.id,
    });
  }

  /// How far along [c] the place on it nearest to [x], [y] is.
  double _along(SketchCurve c, double x, double y) {
    switch (c) {
      case SketchLine():
        final a = point(c.start), b = point(c.end);
        final dx = b.x - a.x, dy = b.y - a.y;
        return ((x - a.x) * dx + (y - a.y) * dy) / (dx * dx + dy * dy);
      case SketchCircle():
        final o = point(c.center);
        return math.atan2(y - o.y, x - o.x) % (2 * math.pi);
      case SketchArc():
        final o = point(c.center), a = point(c.start);
        final from = math.atan2(a.y - o.y, a.x - o.x);
        final sweep = sweepOf(c.id);
        var turn = (math.atan2(y - o.y, x - o.x) - from) % (2 * math.pi);
        // Just before the start is a little less than nothing.
        if (turn > (sweep + 2 * math.pi) / 2) turn -= 2 * math.pi;
        return turn / sweep;
    }
  }

  /// Where the other curves that are cut themselves cross [c], in order.
  List<_Cut> _cuts(SketchCurve c) {
    const slack = 1e-7;
    bool on(SketchCurve c, double at) =>
        c is SketchCircle || at > -slack && at < 1 + slack;
    final out = <_Cut>[];
    for (final o in curves) {
      if (o.id == c.id || o.construction) continue;
      for (final (x, y) in _meetings(c, o)) {
        final at = _along(c, x, y);
        if (!on(c, at) || !on(o, _along(o, x, y))) continue;
        if (out.any((k) => (k.at - at).abs() < slack)) continue;
        out.add(_Cut(at, x, y, o.id));
      }
    }
    return out..sort((a, b) => a.at.compareTo(b.at));
  }

  /// Where [a] and [b] meet, both carried on past their ends.
  List<(double, double)> _meetings(SketchCurve a, SketchCurve b) {
    if (a is SketchRound && b is SketchLine) return _meetings(b, a);
    if (a is SketchLine) {
      final p = point(a.start), q = point(a.end);
      final dx = q.x - p.x, dy = q.y - p.y;
      final l = dx * dx + dy * dy;
      switch (b) {
        case SketchLine():
          final r = point(b.start), s = point(b.end);
          final ex = s.x - r.x, ey = s.y - r.y;
          final cross = dx * ey - dy * ex;
          if (cross.abs() < 1e-9 * math.sqrt(l * (ex * ex + ey * ey))) {
            return const [];
          }
          final t = ((r.x - p.x) * ey - (r.y - p.y) * ex) / cross;
          return [(p.x + dx * t, p.y + dy * t)];
        case SketchRound():
          final o = point(b.center);
          final r = radiusOf(b.id);
          final t = ((o.x - p.x) * dx + (o.y - p.y) * dy) / l;
          final fx = p.x + dx * t, fy = p.y + dy * t;
          final h = r * r - (math.pow(fx - o.x, 2) + math.pow(fy - o.y, 2));
          // Touching counts as meeting once.
          if (h < -1e-7 * r * r) return const [];
          final k = math.sqrt(math.max(h, 0) / l);
          return [
            (fx - dx * k, fy - dy * k),
            if (h > 1e-7 * r * r) (fx + dx * k, fy + dy * k),
          ];
      }
    }
    final o = point((a as SketchRound).center);
    final p = point((b as SketchRound).center);
    final r = radiusOf(a.id), q = radiusOf(b.id);
    final dx = p.x - o.x, dy = p.y - o.y;
    final d2 = dx * dx + dy * dy;
    if (d2 < 1e-14 * r * r) return const [];
    final t = (d2 + r * r - q * q) / (2 * d2);
    final h = r * r / d2 - t * t;
    final least = 1e-7 * r * r / d2;
    if (h < -least) return const [];
    final k = math.sqrt(math.max(h, 0));
    return [
      (o.x + dx * t - dy * k, o.y + dy * t + dx * k),
      if (h > least) (o.x + dx * t + dy * k, o.y + dy * t - dx * k),
    ];
  }
}
