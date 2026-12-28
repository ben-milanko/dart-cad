import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'bend_rule.dart';
import 'frame.dart';
import 'profile.dart';
import 'sheet_metal.dart';
import 'sketch.dart';

/// The side view a part is folded from: an open run of lines, one for each
/// flat piece, that is [width] long into the page. Where two lines meet the
/// sheet bends; an arc between them, or a rounded corner, sets the radius
/// of the bend on the drawn face, and a sharp corner leaves it to the part.
class FoldProfile {
  const FoldProfile({
    required this.sketch,
    required this.width,
    required this.base,
    required this.length,
    this.flip = false,
  });

  final Sketch sketch;
  final double width;

  /// The line that the base comes from. Along it, the sheet is on the left
  /// of what is drawn, or on the right when it is to [flip].
  final int base;
  final bool flip;

  /// How long the base is, without the bends beside it.
  final double length;

  /// Whether the bend that leads to [line] is drawn as an arc, which sets
  /// its radius.
  bool rounds(int line) => _Run(sketch, base).rounded(line);

  /// The lines it has, by id: that of the base and one for each flange.
  /// Throws a [SheetMetalException] when they don't make one run.
  Set<int> get lines => {
    for (final (c, _) in _chain(sketch))
      if (c is SketchLine) c.id,
  };

  /// The profile of the part bent the other way: this one upside down.
  FoldProfile get turnedOver => FoldProfile(
    sketch: sketch.mirrored(upsideDown: true),
    width: width,
    base: base,
    length: length,
    flip: !flip,
  );

  /// This with other values in its sketch, the lines being the same.
  FoldProfile withSketch(Sketch sketch) => FoldProfile(
    sketch: sketch,
    width: width,
    base: base,
    length: length,
    flip: flip,
  );

  Map<String, Object?> toJson() => {
    'sketch': sketch.toJson(),
    'width': width,
    'base': base,
    'length': length,
    'flip': flip,
  };

  /// Reads what [toJson] wrote. Throws a [TypeError] or a [FormatException]
  /// for anything else.
  factory FoldProfile.fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    return FoldProfile(
      sketch: Sketch.fromJson(m['sketch']),
      width: (m['width'] as num).toDouble(),
      base: m['base'] as int,
      length: (m['length'] as num).toDouble(),
      flip: m['flip'] as bool,
    );
  }
}

/// Folds a part from [sketch], a single open run of lines and arcs, with
/// its longest line as the base. Throws a [SheetMetalException] when it
/// can't be.
SheetMetalPart foldSheet(
  Sketch sketch, {
  required double width,
  required double thickness,
  double? radius,
  BendRule rule = const KFactorRule(),
  bool flip = false,
}) {
  sketch = _solved(sketch);
  SketchLine? base;
  var longest = 0.0;
  for (final (c, _) in _chain(sketch)) {
    if (c is! SketchLine) continue;
    final (dx, dy) = _along(sketch, c, true);
    final l = math.sqrt(dx * dx + dy * dy);
    // Of two as long, the first drawn, whichever way round they come.
    if (l > longest * (1 + 1e-9) ||
        l > longest * (1 - 1e-9) && c.id < base!.id) {
      (base, longest) = (c, l);
    }
  }
  if (base == null) {
    throw SheetMetalException('The profile has no straight line');
  }
  if (!(width > 0) || !width.isFinite) throw _noWidth();
  return SheetMetalPart(
    outline: rectangleLoop(0, 0, longest, width),
    thickness: thickness,
    radius: radius,
    rule: rule,
    profile: FoldProfile(
      sketch: sketch,
      width: width,
      base: base.id,
      length: longest,
      flip: flip,
    ),
  ).withProfile();
}

extension ProfiledPart on SheetMetalPart {
  /// The part with its [profile] changed. Pieces whose line is still there
  /// keep what was added to them; those of lines that are gone go, with all
  /// that grows from them.
  SheetMetalPart withProfile({Sketch? sketch, double? width, bool? flip}) {
    final old = profile!;
    final wide = width ?? old.width;
    if (!(wide > 0) || !wide.isFinite) throw _noWidth();
    final drawn = sketch == null ? old.sketch : _solved(sketch);
    final turned = flip ?? old.flip;
    final next = _Run(drawn, old.base);
    final before = _Run(old.sketch, old.base);

    var driven = _driven(flanges);
    final n = next.lines.length, middle = next.base;

    /// The radius inside bend [i], from line i to the next. The drawn face
    /// is the outside one where the sheet turns to its own side.
    double? given(int i, SheetFlange? f) {
      final arc = next.radii[i];
      if (arc == null) {
        final line = f?.line;
        return line == null || before.rounded(line)
            ? null
            : f!.insideRadius(thickness);
      }
      final outside = next.turns[i] > 0 != turned;
      final r = outside ? arc - thickness : arc;
      if (r < -1e-9 * arc) {
        throw SheetMetalException(
          'A bend\'s outside radius can\'t be less than the thickness',
        );
      }
      return math.max(r, 0);
    }

    /// What bend [i] takes off the lines it is between.
    double setback(int i, double? inside) {
      if (next.radii[i] != null) return 0;
      final outside = next.turns[i] > 0 != turned;
      final r = (inside ?? radius) + (outside ? thickness : 0);
      return r * math.tan(next.turns[i].abs() / 2);
    }

    final inside = [
      for (var i = 0; i < n - 1; i++)
        given(i, driven[next.lines[i >= middle ? i + 1 : i].id]),
    ];
    double flat(int i) {
      final whole = next.lengths[i];
      final l =
          whole -
          (i > 0 ? setback(i - 1, inside[i - 1]) : 0) -
          (i < n - 1 ? setback(i, inside[i]) : 0);
      if (l < 1e-6) {
        throw SheetMetalException(
          'A line ${_short(whole)} long is too short for the bends at its '
          'ends: it needs more than ${_short(whole - l)}',
        );
      }
      return l;
    }

    /// The flange of line [i] and those beyond it, going by [step].
    SheetFlange fold(int i, int step, int edge) {
      final id = next.lines[i].id;
      final bend = step > 0 ? i - 1 : i;
      final f = driven[id] ?? SheetFlange(edge: edge, length: 1, line: id);
      final beyond = i + step;
      return f.shaped(
        length: flat(i),
        angle: next.turns[bend].abs(),
        radius: inside[bend],
        thickness: thickness,
        down: next.turns[bend] < 0,
        flanges: beyond < 0 || beyond >= n
            ? _joined(f.flanges, const [])
            : _joined(f.flanges, [fold(beyond, step, _farEdge(f.outline))]),
      );
    }

    final length = flat(middle);
    final base = _resized(length - old.length, wide - old.width);
    driven = _driven(base.flanges);
    return SheetMetalPart(
      outline: base.outline,
      thickness: thickness,
      radius: radius,
      rule: rule,
      holes: base.holes,
      sketch: base.sketch,
      forms: forms,
      cuts: cuts,
      folds: folds,
      flanges: _joined(base.flanges, [
        if (middle < n - 1)
          fold(middle + 1, 1, base._sideAt(length: length, end: true)),
        if (middle > 0)
          fold(middle - 1, -1, base._sideAt(length: length, end: false)),
      ]),
      profile: FoldProfile(
        sketch: drawn,
        width: wide,
        base: old.base,
        length: length,
        flip: turned,
      ),
    ).followSketches();
  }

  /// The part folded from its [profile] again, if it has one: after another
  /// thickness or radius, say. Lines whose flange was deleted go from the
  /// profile. Sketches on flanges follow too, as with [followSketches].
  SheetMetalPart followProfile() {
    final p = profile;
    if (p == null) return followSketches();
    final there = {p.base, ..._driven(flanges).keys};
    final run = _Run(p.sketch, p.base);
    var first = run.base, last = run.base;
    while (first > 0 && there.contains(run.lines[first - 1].id)) {
      first--;
    }
    while (last < run.lines.length - 1 &&
        there.contains(run.lines[last + 1].id)) {
      last++;
    }
    final gone = {
      for (final (i, l) in run.lines.indexed)
        if (i < first || i > last) l.id,
      for (final (i, a) in run.arcs.indexed)
        if (i < first || i >= last) ?a,
    };
    return withProfile(sketch: gone.isEmpty ? null : p.sketch.remove(gone));
  }

  /// Where the [profile] is in space: the plane it is drawn in, at the near
  /// side of the base, with Z towards who looks at it.
  Frame3 get profileFrame {
    final p = profile!;
    final run = _Run(p.sketch, p.base), line = run.lines[run.base];
    final (dx, dy) = _along(p.sketch, line, run.forward);
    final l = run.lengths[run.base];
    // The base starts where the bend before it ends.
    var before = 0.0;
    final bend = run.base - 1;
    if (bend >= 0 && run.radii[bend] == null) {
      final f = _driven(flanges)[run.lines[bend].id];
      final outside = run.turns[bend] > 0 != p.flip;
      before =
          ((f?.insideRadius(thickness) ?? radius) + (outside ? thickness : 0)) *
          math.tan(run.turns[bend].abs() / 2);
    }
    final b = CadBounds();
    for (final v in outline) {
      b.add(v.x, v.y);
    }
    // In the page: along the base, and up from its underside.
    final along = CadVec3(dx / l, -dy / l), up = CadVec3(dy / l, dx / l);
    final at = p.sketch.point(run.forward ? line.start : line.end);
    CadVec3 turned(CadVec3 v) => CadVec3(v.x, 0, v.y);
    final start = CadVec3(b.minX - before, b.minY, p.flip ? thickness : 0);
    return this
        .frameAt(const [])
        .moveFrame(
          Frame3(
            start - turned(along) * at.x - turned(up) * at.y,
            turned(along),
            turned(up),
            const CadVec3(0, -1, 0),
          ),
        );
  }

  /// The base made longer and wider, by moving the half of it that is
  /// further along.
  SheetMetalPart _resized(double dx, double dy) {
    final small = 1e-9 * profile!.length;
    if (dx.abs() < small && dy.abs() < small) return this;
    final b = CadBounds();
    for (final v in outline) {
      b.add(v.x, v.y);
    }
    final x = (b.minX + b.maxX) / 2, y = (b.minY + b.maxY) / 2;
    (double, double) move(double px, double py) =>
        (px > x ? px + dx : px, py > y ? py + dy : py);
    if (sketch case final s?) {
      final edge = {
        for (final c in s.loops().first.curves) ...s.curve(c).points,
      };
      final solved = s
          .moved(
            points: {
              for (final p in s.points)
                if (edge.contains(p.id)) p.id: move(p.x, p.y),
            },
          )
          .solve();
      final part = solved.solved ? withSketch(solved.sketch) : this;
      final after = CadBounds();
      for (final v in part.outline) {
        after.add(v.x, v.y);
      }
      if ((after.maxX - after.minX - (b.maxX - b.minX) - dx).abs() > 1e-6 ||
          (after.maxY - after.minY - (b.maxY - b.minY) - dy).abs() > 1e-6) {
        throw SheetMetalException(
          'The base\'s own sketch keeps its size. Take the size off there, '
          'so that the profile can set it',
        );
      }
      return part;
    }
    return copyWith(
      outline: [
        for (final v in outline)
          switch (move(v.x, v.y)) {
            (final x, final y) => CadPolylineVertex(x, y, bulge: v.bulge),
          },
      ],
    );
  }

  /// The edge across the base's [end], where the next piece goes on. Its
  /// ends are to be [length] apart.
  int _sideAt({required double length, required bool end}) {
    var least = double.infinity, most = double.negativeInfinity;
    for (final v in outline) {
      least = math.min(least, v.x);
      most = math.max(most, v.x);
    }
    if ((most - least - length).abs() > 1e-6) {
      throw SheetMetalException(
        'The base is ${_short(length)} long in the profile, and has to be '
        'changed there',
      );
    }
    final x = end ? most : least;
    int? best;
    var longest = 1e-6;
    for (var i = 0; i < outline.length; i++) {
      final a = outline[i], b = outline[(i + 1) % outline.length];
      if ((a.x - x).abs() > 1e-6 || (b.x - x).abs() > 1e-6) continue;
      if (a.bulge == 0 && (b.y - a.y).abs() > longest) {
        (best, longest) = (i, (b.y - a.y).abs());
      }
    }
    if (best == null) {
      throw SheetMetalException(
        'The base has no straight edge left for the profile to go on from',
      );
    }
    return best;
  }
}

/// The flanges that come from a profile, by their line.
Map<int, SheetFlange> _driven(List<SheetFlange> list) => {
  for (final f in list) ...{?f.line: f, ..._driven(f.flanges)},
};

/// The edge furthest from the bend of a flange with this [outline], or with
/// none of its own.
int _farEdge(Loop? outline) {
  if (outline == null) return 2;
  final top = outline.fold(0.0, (y, v) => math.max(y, v.y));
  for (var i = 0; i < outline.length; i++) {
    final a = outline[i], b = outline[(i + 1) % outline.length];
    if (a.bulge == 0 && top - a.y < 1e-6 && top - b.y < 1e-6) return i;
  }
  throw SheetMetalException(
    'A flange has no straight edge left for the profile to go on from',
  );
}

/// [old] with the flanges that come from the profile replaced by [next],
/// each in the place it had.
List<SheetFlange> _joined(List<SheetFlange> old, List<SheetFlange> next) {
  final left = [...next];
  final out = <SheetFlange>[];
  for (final f in old) {
    if (f.line == null) {
      out.add(f);
      continue;
    }
    final i = left.indexWhere((n) => n.line == f.line);
    if (i >= 0) out.add(left.removeAt(i));
  }
  return out..addAll(left);
}

/// The lines of a profile in the direction of the base's, and the bends
/// between them.
class _Run {
  _Run(Sketch sketch, int baseLine) {
    var chain = _chain(sketch);
    final at = chain.indexWhere((e) => e.$1.id == baseLine);
    if (at < 0) {
      throw SheetMetalException(
        'The line that the base comes from can\'t be removed',
      );
    }
    forward = chain[at].$2;
    if (!forward) {
      chain = [for (final (c, forward) in chain.reversed) (c, !forward)];
    }
    if (chain.first.$1 is! SketchLine || chain.last.$1 is! SketchLine) {
      throw SheetMetalException(
        'The profile has to begin and end with a straight line',
      );
    }
    (double, double)? heading;
    SketchArc? arc;
    var sweep = 0.0;
    for (final (c, forward) in chain) {
      if (c is SketchArc) {
        if (arc != null) {
          throw SheetMetalException(
            'Two arcs in the profile need a straight line between them',
          );
        }
        arc = c;
        sweep = sketch.sweepOf(c.id) * (forward ? 1 : -1);
        continue;
      }
      final (dx, dy) = _along(sketch, c as SketchLine, forward);
      if (heading case (final hx, final hy)?) {
        final turn = math.atan2(hx * dy - hy * dx, hx * dx + hy * dy);
        if (arc != null) {
          if (sweep.abs() > math.pi + 1e-6) {
            throw SheetMetalException('A bend can\'t turn past a half turn');
          }
          final off = (sweep - turn + math.pi) % (2 * math.pi) - math.pi;
          final o = sketch.point(arc.center);
          final a = sketch.point(lines.last.start);
          final aside =
              (hx * (o.y - a.y) - hy * (o.x - a.x)) /
              math.sqrt(hx * hx + hy * hy);
          final r = sketch.radiusOf(arc.id) * sweep.sign;
          if (off.abs() > 1e-5 || (aside - r).abs() > 1e-5 * r.abs()) {
            throw SheetMetalException(
              'An arc in the profile has to run smoothly into the lines '
              'beside it',
            );
          }
          turns.add(sweep.clamp(-math.pi, math.pi));
        } else {
          if (turn.abs() < 1e-6) {
            throw SheetMetalException(
              'Two lines of the profile run straight on: draw them as one',
            );
          }
          if (turn.abs() > math.pi - 1e-6) {
            throw SheetMetalException(
              'The profile folds flat back on itself; use an arc there',
            );
          }
          turns.add(turn);
        }
        radii.add(arc == null ? null : sketch.radiusOf(arc.id));
        arcs.add(arc?.id);
      }
      arc = null;
      if (c.id == baseLine) base = lines.length;
      lines.add(c);
      lengths.add(math.sqrt(dx * dx + dy * dy));
      heading = (dx, dy);
    }
  }

  final lines = <SketchLine>[];
  final lengths = <double>[];

  /// Whether the base's line is drawn the way the run goes.
  late final bool forward;

  /// Which of [lines] the base is.
  int base = 0;

  /// Of the bend after each line but the last: the turn, to the left more
  /// than nothing, and the radius of the arc that is drawn there.
  final turns = <double>[];
  final radii = <double?>[];
  final arcs = <int?>[];

  /// Whether the bend that leads to [line] from the base is drawn as an arc.
  bool rounded(int line) {
    final i = lines.indexWhere((l) => l.id == line);
    return i >= 0 && i != base && radii[i > base ? i - 1 : i] != null;
  }
}

(double, double) _along(Sketch s, SketchLine l, bool forward) {
  final a = s.point(l.start), b = s.point(l.end);
  return forward ? (b.x - a.x, b.y - a.y) : (a.x - b.x, a.y - b.y);
}

List<(SketchCurve, bool)> _chain(Sketch sketch) {
  try {
    return sketch.chain();
  } on SketchException catch (e) {
    throw SheetMetalException(e.message);
  }
}

Sketch _solved(Sketch sketch) {
  final s = sketch.solve();
  if (!s.solved) {
    throw SheetMetalException('The sizes in the sketch can\'t all be met');
  }
  return s.sketch;
}

SheetMetalException _noWidth() =>
    SheetMetalException('The width must be more than zero');

String _short(double v) => v.toStringAsFixed(2);
