import 'dart:math' as math;
import 'dart:typed_data';

import 'sketch.dart';

/// What [solveSketch] made of a sketch.
class SketchSolution {
  const SketchSolution({
    required this.sketch,
    required this.failed,
    required this.redundant,
    required this.freedom,
    required this.loose,
  });

  /// Solved, or as it was given when it [failed].
  final Sketch sketch;

  /// Constraints that can't all be true at once; empty when solved.
  final Set<int> failed;

  /// Constraints that say what earlier ones already do. They do no harm
  /// until a size changes.
  final Set<int> redundant;

  /// How many numbers more it would take to pin everything down.
  final int freedom;

  /// Points and circles that can still move or grow.
  final Set<int> loose;

  bool get solved => failed.isEmpty;
}

/// Finds places for the points of [sketch] that meet its constraints, near
/// where they are now. The points in [drag] go as near to those places as
/// the constraints let them.
///
/// The unknowns are the coordinates of points and the radii of circles.
/// Those a constraint makes equal, such as the heights of a horizontal
/// line's ends, are one unknown. The rest are equations, solved by damped
/// Newton steps of the least length, one group of linked equations at a
/// time.
SketchSolution solveSketch(
  Sketch sketch, {
  Map<int, (double, double)> drag = const {},
}) {
  final direct = _Solver(sketch, drag).run();
  if (direct.solved || drag.isNotEmpty) return direct;
  final stepped = _inSteps(sketch);
  if (stepped != null) return stepped;
  // Where things are in line, no small move may help though a sideways one
  // would: a strut standing square between two walls can't get longer until
  // it leans. Start a little off, and take steps that make things worse at
  // first.
  final random = math.Random(1);
  double near(double v) => v + sketch.size * 1e-3 * (random.nextDouble() - 0.5);
  final held = {
    Sketch.origin,
    ...sketch.frame,
    for (final c in sketch.constraints)
      if (c.rule == SketchRule.fixed) c.of[0],
  };
  final off = sketch.moved(
    points: {
      for (final p in sketch.points)
        if (!held.contains(p.id)) p.id: (near(p.x), near(p.y)),
    },
  );
  final leaning = _Solver(off, const {}, bold: true).run();
  return leaning.solved ? leaning : direct;
}

/// Solves [sketch] by changing its sizes a little at a time from what they
/// are, for changes so large that the way gets lost. Null when it fails.
SketchSolution? _inSteps(Sketch sketch) {
  final sized = [
    for (final c in sketch.constraints)
      if (c.rule.isDimension && c.value != null)
        (id: c.id, from: sketch.measure(c), to: c.value!),
  ];
  var s = sketch;
  const steps = 12;
  for (var i = 1; i < steps; i++) {
    for (final d in sized) {
      final v = d.from + (d.to - d.from) * i / steps;
      if (v > 0) s = s.withValue(d.id, v);
    }
    final next = _Solver(s, const {}).run();
    if (!next.solved) return null;
    s = next.sketch;
  }
  for (final d in sized) {
    s = s.withValue(d.id, d.to);
  }
  final last = _Solver(s, const {}).run();
  return last.solved ? last : null;
}

/// A number with its rates of change by an equation's own unknowns.
class _D {
  _D(this.v, this.d);
  final double v;
  final Float64List d;

  _D _mix(double v, double a, _D o, double b) {
    final r = Float64List(d.length);
    for (var i = 0; i < r.length; i++) {
      r[i] = a * d[i] + b * o.d[i];
    }
    return _D(v, r);
  }

  _D operator +(_D o) => _mix(v + o.v, 1, o, 1);
  _D operator -(_D o) => _mix(v - o.v, 1, o, -1);
  _D operator *(_D o) => _mix(v * o.v, o.v, o, v);
  _D operator /(_D o) => _mix(v / o.v, 1 / o.v, o, -v / (o.v * o.v));
  _D times(double k) => _mix(v * k, k, this, 0);
  _D plus(double k) => _D(v + k, d);
}

typedef _P = (_D, _D);

_P _sub(_P a, _P b) => (a.$1 - b.$1, a.$2 - b.$2);
_D _cross(_P a, _P b) => a.$1 * b.$2 - a.$2 * b.$1;
_D _dot(_P a, _P b) => a.$1 * b.$1 + a.$2 * b.$2;

/// The length of [a]. One of no length grows along X.
_D _len(_P a) {
  final l = math.sqrt(a.$1.v * a.$1.v + a.$2.v * a.$2.v);
  if (l < 1e-300) return a.$1;
  return a.$1._mix(l, a.$1.v / l, a.$2, a.$2.v / l);
}

/// The angle from [a] to [b].
_D _turn(_P a, _P b) {
  final c = _cross(a, b), d = _dot(a, b);
  final q = c.v * c.v + d.v * d.v;
  return c._mix(math.atan2(c.v, d.v), d.v / q, d, -c.v / q);
}

/// One number that must be zero.
class _Equation {
  _Equation(this.constraint, this.scalars, this.at);
  final int constraint;

  /// The unknowns it is about, and its value from them.
  final List<int> scalars;
  final _D Function(List<_D>) at;
}

class _Solver {
  _Solver(this.sketch, this.drag, {this.bold = false}) {
    final frame = sketch.frame.toSet();
    for (final p in sketch.points) {
      _x[p.id] = _value.length;
      final to = drag[p.id];
      _value
        ..add(to?.$1 ?? p.x)
        ..add(to?.$2 ?? p.y);
      for (var i = 0; i < 2; i++) {
        _dragged.add(to != null);
        _still.add(p.id == Sketch.origin || frame.contains(p.id));
      }
    }
    for (final c in sketch.curves) {
      if (c is! SketchRound) continue;
      _r[c.id] = _value.length;
      _value.add(sketch.radiusOf(c.id));
      _dragged.add(false);
      _still.add(false);
    }
    for (final c in sketch.constraints) {
      if (c.rule != SketchRule.fixed) continue;
      final i = _x[c.of[0]]!;
      if (_still[i]) _needless.add(c.id);
      _still[i] = _still[i + 1] = true;
    }
    _parent = [for (var i = 0; i < _value.length; i++) i];
    scale = math.max(sketch.size, 1e-9);
  }

  final Sketch sketch;
  final Map<int, (double, double)> drag;

  /// Takes whole steps, up to half the sketch, even when the errors grow.
  final bool bold;

  /// How far across the sketch is, which errors are measured against.
  late final double scale;

  /// Where a point's X, followed by its Y, and a round's radius are.
  final _x = <int, int>{}, _r = <int, int>{};
  final _value = <double>[];
  final _dragged = <bool>[], _still = <bool>[];
  late final List<int> _parent;
  final _equations = <_Equation>[];
  final _needless = <int>{}, _failed = <int>{};

  int _find(int i) {
    while (_parent[i] != i) {
      i = _parent[i] = _parent[_parent[i]];
    }
    return i;
  }

  /// Makes two unknowns one. Returns whether they weren't already.
  bool _join(int a, int b, int constraint) {
    final p = _find(a), q = _find(b);
    if (p == q) return false;
    if (_still[p] && _still[q]) {
      // The places they are fixed at decide.
      if ((_value[p] - _value[q]).abs() > 1e-9 * scale) {
        _failed.add(constraint);
        return true;
      }
      return false;
    }
    final (keep, drop) = _still[q] ? (q, p) : (p, q);
    _parent[drop] = keep;
    return true;
  }

  /// Which way round things are now, which solving keeps.
  double _sign(double v) => v < 0 ? -1 : 1;

  SketchLine _line(int id) => sketch.curve(id) as SketchLine;

  void _read(SketchConstraint c) {
    final of = c.of;
    bool isPoint(int i) => sketch.hasPoint(i);
    bool isLine(int i) => sketch.hasCurve(i) && sketch.curve(i) is SketchLine;

    /// Adds an equation about points and rounds.
    void equation(
      List<int> points,
      List<int> rounds,
      _D Function(List<_P> p, List<_D> r) at,
    ) => _equations.add(
      _Equation(
        c.id,
        [
          for (final p in points) ...[_x[p]!, _x[p]! + 1],
          for (final r in rounds) _r[r]!,
        ],
        (v) => at([
          for (var i = 0; i < points.length; i++) (v[2 * i], v[2 * i + 1]),
        ], v.sublist(2 * points.length)),
      ),
    );
    void join(List<(int, int)> pairs) {
      var used = false;
      for (final (a, b) in pairs) {
        used = _join(a, b, c.id) || used;
      }
      if (!used) _needless.add(c.id);
    }

    List<int> ends(int line) => [_line(line).start, _line(line).end];

    /// Points where the two curves are joined.
    int? shared() {
      final a = sketch.curve(of[0]).ends, b = sketch.curve(of[1]).ends;
      for (final p in a) {
        for (final q in b) {
          if (_find(_x[p]!) == _find(_x[q]!) &&
              _find(_x[p]! + 1) == _find(_x[q]! + 1)) {
            return p;
          }
        }
      }
      return null;
    }

    double side(int p, int line) {
      final l = _line(line);
      final a = sketch.point(l.start), b = sketch.point(l.end);
      final m = sketch.point(p);
      return (b.x - a.x) * (m.y - a.y) - (b.y - a.y) * (m.x - a.x);
    }

    switch (c.rule) {
      case SketchRule.fixed:
        break;
      case SketchRule.coincident when isPoint(of[1]):
        final a = _x[of[0]]!, b = _x[of[1]]!;
        join([(a, b), (a + 1, b + 1)]);
      case SketchRule.coincident when isLine(of[1]):
        equation([of[0], ...ends(of[1])], [], (p, _) {
          final d = _sub(p[2], p[1]);
          return _cross(d, _sub(p[0], p[1])) / _len(d);
        });
      case SketchRule.coincident:
        equation(
          [of[0], (sketch.curve(of[1]) as SketchRound).center],
          [of[1]],
          (p, r) => _len(_sub(p[0], p[1])) - r[0],
        );
      case SketchRule.horizontal || SketchRule.vertical:
        final [a, b] = of.length == 1 ? ends(of[0]) : of;
        final k = c.rule == SketchRule.horizontal ? 1 : 0;
        join([(_x[a]! + k, _x[b]! + k)]);
      case SketchRule.parallel:
        equation([...ends(of[0]), ...ends(of[1])], [], (p, _) {
          final a = _sub(p[1], p[0]), b = _sub(p[3], p[2]);
          return (_cross(a, b) / (_len(a) * _len(b))).times(scale);
        });
      case SketchRule.perpendicular:
        equation([...ends(of[0]), ...ends(of[1])], [], (p, _) {
          final a = _sub(p[1], p[0]), b = _sub(p[3], p[2]);
          return (_dot(a, b) / (_len(a) * _len(b))).times(scale);
        });
      case SketchRule.collinear:
        for (final e in ends(of[1])) {
          equation([e, ...ends(of[0])], [], (p, _) {
            final d = _sub(p[2], p[1]);
            return _cross(d, _sub(p[0], p[1])) / _len(d);
          });
        }
      case SketchRule.tangent when isLine(of[0]):
        final center = (sketch.curve(of[1]) as SketchRound).center;
        if (shared() case final p?) {
          // Joined at the point they touch, the radius there is square to
          // the line. Comparing distances would be blind to the line
          // turning.
          equation([center, p, ...ends(of[0])], [], (p, _) {
            final a = _sub(p[1], p[0]), b = _sub(p[3], p[2]);
            return _dot(a, b) / _len(b);
          });
        } else {
          final s = _sign(side(center, of[0]));
          equation([center, ...ends(of[0])], [of[1]], (p, r) {
            final d = _sub(p[2], p[1]);
            return (_cross(d, _sub(p[0], p[1])) / _len(d)).times(s) - r[0];
          });
        }
      case SketchRule.tangent:
        final [a, b] = [
          for (final i in of) (sketch.curve(i) as SketchRound).center,
        ];
        if (shared() case final p?) {
          equation([a, b, p], [], (p, _) {
            final u = _sub(p[0], p[2]), v = _sub(p[1], p[2]);
            return (_cross(u, v) / (_len(u) * _len(v))).times(scale);
          });
        } else {
          final p = sketch.point(a), q = sketch.point(b);
          final ra = sketch.radiusOf(of[0]), rb = sketch.radiusOf(of[1]);
          final d = math.sqrt(math.pow(p.x - q.x, 2) + math.pow(p.y - q.y, 2));
          final inside = (d - (ra - rb).abs()).abs() < (d - ra - rb).abs();
          final s = inside ? _sign(ra - rb) : 1.0;
          equation(
            [a, b],
            of,
            (p, r) =>
                _len(_sub(p[0], p[1])) -
                (inside ? (r[0] - r[1]).times(s) : r[0] + r[1]),
          );
        }
      case SketchRule.equal when isLine(of[0]):
        equation(
          [...ends(of[0]), ...ends(of[1])],
          [],
          (p, _) => _len(_sub(p[1], p[0])) - _len(_sub(p[3], p[2])),
        );
      case SketchRule.equal:
        join([(_r[of[0]]!, _r[of[1]]!)]);
      case SketchRule.concentric:
        final [a, b] = [
          for (final i in of) _x[(sketch.curve(i) as SketchRound).center]!,
        ];
        join([(a, b), (a + 1, b + 1)]);
      case SketchRule.symmetric:
        final points = [of[0], of[1], ...ends(of[2])];
        equation(points, [], (p, _) {
          final d = _sub(p[3], p[2]);
          final m = (p[0].$1 + p[1].$1, p[0].$2 + p[1].$2);
          final a = (p[2].$1.times(2), p[2].$2.times(2));
          return (_cross(d, _sub(m, a)) / _len(d)).times(0.5);
        });
        equation(points, [], (p, _) {
          final d = _sub(p[3], p[2]);
          return _dot(d, _sub(p[1], p[0])) / _len(d);
        });
      case SketchRule.midpoint:
        final points = [of[0], ...ends(of[1])];
        equation(
          points,
          [],
          (p, _) => p[0].$1 - (p[1].$1 + p[2].$1).times(0.5),
        );
        equation(
          points,
          [],
          (p, _) => p[0].$2 - (p[1].$2 + p[2].$2).times(0.5),
        );
      case SketchRule.distance when of.length == 1 || isPoint(of[1]):
        equation(
          of.length == 1 ? ends(of[0]) : of,
          [],
          (p, _) => _len(_sub(p[0], p[1])).plus(-c.value!),
        );
      case SketchRule.distance when isPoint(of[0]):
        final s = _sign(side(of[0], of[1]));
        equation([of[0], ...ends(of[1])], [], (p, _) {
          final d = _sub(p[2], p[1]);
          return (_cross(d, _sub(p[0], p[1])) / _len(d))
              .times(s)
              .plus(-c.value!);
        });
      case SketchRule.distance:
        // From the first line to the middle of the second.
        final [e, f] = ends(of[1]);
        final s = _sign(side(e, of[0]) + side(f, of[0]));
        equation([e, f, ...ends(of[0])], [], (p, _) {
          final d = _sub(p[3], p[2]);
          return ((_cross(d, _sub(p[0], p[2])) + _cross(d, _sub(p[1], p[2]))) /
                  _len(d))
              .times(s / 2)
              .plus(-c.value!);
        });
      case SketchRule.distanceX:
        equation(of, [], (p, _) => (p[1].$1 - p[0].$1).plus(-c.value!));
      case SketchRule.distanceY:
        equation(of, [], (p, _) => (p[1].$2 - p[0].$2).plus(-c.value!));
      case SketchRule.radius:
        equation([], of, (_, r) => r[0].plus(-c.value!));
      case SketchRule.diameter:
        equation([], of, (_, r) => r[0].times(2).plus(-c.value!));
      case SketchRule.angle:
        equation([...ends(of[0]), ...ends(of[1])], [], (p, _) {
          final a = _sub(p[1], p[0]);
          final b = c.flip ? _sub(p[2], p[3]) : _sub(p[3], p[2]);
          final t = _turn(a, b);
          final off = t.v - c.value!;
          final whole = 2 * math.pi * (off / (2 * math.pi)).round();
          return t.plus(-c.value! - whole).times(scale / 2);
        });
    }
  }

  SketchSolution run() {
    // Joining unknowns first shows which curves meet, however the points
    // were joined.
    final byRule = [...sketch.constraints]
      ..sort((a, b) {
        int late(SketchConstraint c) => c.rule == SketchRule.tangent ? 1 : 0;
        final d = late(a) - late(b);
        return d != 0 ? d : a.id.compareTo(b.id);
      });
    for (final c in byRule) {
      _read(c);
    }
    for (final c in sketch.curves) {
      if (c is! SketchArc) continue;
      for (final e in c.ends) {
        _equations.add(
          _Equation(_arc, [
            _x[c.center]!,
            _x[c.center]! + 1,
            _x[e]!,
            _x[e]! + 1,
            _r[c.id]!,
          ], (v) => _len((v[2] - v[0], v[3] - v[1])) - v[4]),
        );
      }
    }

    // One value for joined unknowns: a dragged one's, or the average.
    final groups = <int, List<int>>{};
    for (var i = 0; i < _value.length; i++) {
      (groups[_find(i)] ??= []).add(i);
    }
    final unknown = <int, double>{}; // how readily each moves
    for (final MapEntry(key: root, value: members) in groups.entries) {
      if (_still[root]) continue;
      final pulled = [
        for (final i in members)
          if (_dragged[i]) i,
      ];
      final from = pulled.isEmpty ? members : pulled;
      final mean = from.fold(0.0, (s, i) => s + _value[i]) / from.length;
      _value[root] = mean;
      // Moving what is dragged costs much more than moving the rest.
      unknown[root] = (pulled.isEmpty ? 1 : 1e-6) / members.length;
    }

    // Groups of equations with unknowns in common.
    final link = <int, int>{for (final r in unknown.keys) r: r};
    int top(int i) {
      while (link[i] != i) {
        i = link[i] = link[link[i]]!;
      }
      return i;
    }

    List<int> free(_Equation e) => [
      for (final i in e.scalars)
        if (unknown.containsKey(_find(i))) _find(i),
    ];
    for (final e in _equations) {
      final f = free(e);
      for (final i in f.skip(1)) {
        link[top(i)] = top(f.first);
      }
    }
    final parts = <int, List<_Equation>>{};
    for (final e in _equations) {
      final f = free(e);
      if (f.isEmpty) {
        if (_eval(e).v.abs() > _slack) {
          _failed.add(e.constraint);
        } else if (e.constraint != _arc) {
          _needless.add(e.constraint);
        }
        continue;
      }
      (parts[top(f.first)] ??= []).add(e);
    }
    var freedom = 0;
    final loose = <int>{};
    final taken = <int>{};
    for (final part in parts.values) {
      final roots = <int>{for (final e in part) ...free(e)}.toList();
      taken.addAll(roots);
      freedom += _solvePart(part, roots, unknown, loose);
    }
    for (final r in unknown.keys) {
      if (taken.contains(r)) continue;
      freedom++;
      loose.add(r);
    }
    _failed.remove(_arc);
    final solved = _failed.isEmpty && !_broken;
    double at(int i) => _value[_find(i)];
    return SketchSolution(
      sketch: solved
          ? sketch.moved(
              points: {
                for (final p in sketch.points)
                  if (p.id != Sketch.origin)
                    p.id: (at(_x[p.id]!), at(_x[p.id]! + 1)),
              },
              radii: {
                for (final MapEntry(:key, :value) in _r.entries) key: at(value),
              },
            )
          : sketch,
      failed: solved
          ? const {}
          : _failed.isEmpty
          // Only an arc's own shape is in the way.
          ? {for (final c in sketch.constraints) c.id}
          : _failed,
      redundant: {
        for (final c in sketch.constraints)
          if (_needless.contains(c.id) && !_failed.contains(c.id)) c.id,
      },
      freedom: freedom,
      loose: {
        for (final p in sketch.points)
          if (loose.contains(_find(_x[p.id]!)) ||
              loose.contains(_find(_x[p.id]! + 1)))
            p.id,
        for (final MapEntry(:key, :value) in _r.entries)
          if (loose.contains(_find(value))) key,
      },
    );
  }

  /// Stands in for a constraint's id in the equations that make an arc one.
  static const _arc = -1;
  bool _broken = false;

  double get _slack => 1e-8 * scale;

  _D _eval(_Equation e) {
    final n = e.scalars.length;
    return e.at([
      for (var i = 0; i < n; i++)
        _D(_value[_find(e.scalars[i])], Float64List(n)..[i] = 1),
    ]);
  }

  /// Solves [part], about [roots]. Returns how free it is left, and adds
  /// what can move to [loose].
  int _solvePart(
    List<_Equation> part,
    List<int> roots,
    Map<int, double> unknown,
    Set<int> loose,
  ) {
    final m = part.length, n = roots.length;
    final column = {for (final (i, r) in roots.indexed) r: i};
    final weight = Float64List.fromList([for (final r in roots) unknown[r]!]);
    final error = Float64List(m);
    // Rates of change, and how large each equation's are before those of
    // joined unknowns are added up.
    final rows = [for (var i = 0; i < m; i++) Float64List(n)];
    final raw = Float64List(m);

    double measure({bool rates = false}) {
      var sum = 0.0;
      for (final (i, e) in part.indexed) {
        final d = _eval(e);
        error[i] = d.v;
        sum += d.v * d.v;
        if (!rates) continue;
        final row = rows[i]..fillRange(0, n, 0);
        var size = 0.0;
        for (final (k, s) in e.scalars.indexed) {
          final c = column[_find(s)];
          size += d.d[k] * d.d[k];
          if (c != null) row[c] += d.d[k];
        }
        raw[i] = math.sqrt(size);
      }
      return sum.isFinite ? sum : double.infinity;
    }

    bool done(double limit) => error.every((e) => e.abs() <= limit);

    var sum = measure(rates: true);
    var damping = 1e-12;
    for (var step = 0; step < 100 && !done(1e-12 * scale); step++) {
      final before = [for (final r in roots) _value[r]];
      var better = false;
      while (damping < 1e6) {
        final move = _leastStep(rows, error, weight, damping);
        if (move != null) {
          if (bold) {
            final far = move.fold(0.0, (m, v) => math.max(m, v.abs()));
            final k = math.min(1, scale / 2 / far);
            for (var j = 0; j < n; j++) {
              move[j] *= k;
            }
          }
          for (var j = 0; j < n; j++) {
            _value[roots[j]] = before[j] - move[j];
          }
          final next = measure();
          if (next < sum || bold && next.isFinite) {
            better = true;
            break;
          }
        }
        damping = math.max(damping * 20, 1e-12);
      }
      if (!better) {
        for (var j = 0; j < n; j++) {
          _value[roots[j]] = before[j];
        }
        sum = measure(rates: true);
        break;
      }
      damping = math.max(damping / 50, 1e-12);
      sum = measure(rates: true);
    }
    final solved = done(_slack);

    // Which equations add anything to the ones before, oldest constraint
    // first: Gram-Schmidt, twice for accuracy.
    final order = [for (var i = 0; i < m; i++) i]
      ..sort((a, b) {
        final d = part[a].constraint.compareTo(part[b].constraint);
        return d != 0 ? d : a.compareTo(b);
      });
    final basis = <Float64List>[];
    final adds = <int>{}, idle = <int>{};
    for (final i in order) {
      final row = Float64List.fromList(rows[i]);
      for (var pass = 0; pass < 2; pass++) {
        for (final b in basis) {
          var dot = 0.0;
          for (var j = 0; j < n; j++) {
            dot += row[j] * b[j];
          }
          for (var j = 0; j < n; j++) {
            row[j] -= dot * b[j];
          }
        }
      }
      var size = 0.0;
      for (final v in row) {
        size += v * v;
      }
      size = math.sqrt(size);
      if (size <= 1e-7 * raw[i] || basis.length == n) {
        idle.add(part[i].constraint);
        if (!solved && error[i].abs() > _slack) _failed.add(part[i].constraint);
        continue;
      }
      adds.add(part[i].constraint);
      for (var j = 0; j < n; j++) {
        row[j] /= size;
      }
      basis.add(row);
    }
    _needless.addAll(idle.difference(adds)..remove(_arc));
    if (!solved) {
      _broken = true;
      for (var i = 0; i < m; i++) {
        if (error[i].abs() > _slack) _failed.add(part[i].constraint);
      }
    }
    for (var j = 0; j < n; j++) {
      var held = 0.0;
      for (final b in basis) {
        held += b[j] * b[j];
      }
      if (held < 1 - 1e-6) loose.add(roots[j]);
    }
    return n - basis.length;
  }

  /// The shortest step, by [weight], that takes [error] away to first
  /// order: W Jt (J W Jt + damping)^-1 error. Null when it can't be found.
  static Float64List? _leastStep(
    List<Float64List> rows,
    Float64List error,
    Float64List weight,
    double damping,
  ) {
    final m = rows.length, n = weight.length;
    final weighted = [
      for (final r in rows)
        Float64List.fromList([for (var j = 0; j < n; j++) r[j] * weight[j]]),
    ];
    final a = [for (var i = 0; i < m; i++) Float64List(m)];
    var trace = 0.0;
    for (var i = 0; i < m; i++) {
      for (var k = 0; k <= i; k++) {
        var s = 0.0;
        final p = weighted[i], q = rows[k];
        for (var j = 0; j < n; j++) {
          s += p[j] * q[j];
        }
        a[i][k] = s;
      }
      trace += a[i][i];
    }
    final add = damping * math.max(trace / m, 1e-300);
    // Cholesky, in place.
    for (var i = 0; i < m; i++) {
      for (var k = 0; k <= i; k++) {
        var s = a[i][k];
        if (i == k) s += add;
        for (var j = 0; j < k; j++) {
          s -= a[i][j] * a[k][j];
        }
        if (i == k) {
          if (!(s > 0)) return null;
          a[i][i] = math.sqrt(s);
        } else {
          a[i][k] = s / a[k][k];
        }
      }
    }
    final y = Float64List.fromList(error);
    for (var i = 0; i < m; i++) {
      for (var k = 0; k < i; k++) {
        y[i] -= a[i][k] * y[k];
      }
      y[i] /= a[i][i];
    }
    for (var i = m - 1; i >= 0; i--) {
      for (var k = i + 1; k < m; k++) {
        y[i] -= a[k][i] * y[k];
      }
      y[i] /= a[i][i];
    }
    final out = Float64List(n);
    for (var i = 0; i < m; i++) {
      for (var j = 0; j < n; j++) {
        out[j] += weighted[i][j] * y[i];
      }
    }
    return out.every((v) => v.isFinite) ? out : null;
  }
}
