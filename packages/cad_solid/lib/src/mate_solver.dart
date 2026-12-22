import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'mate.dart';

class MateSolution {
  const MateSolution(this.places, this.broken);

  final Map<int, Frame3> places;

  /// Ids of the mates that aren't obeyed. Not always the ones at fault:
  /// when two contradict each other, both miss a little.
  final Set<int> broken;
}

/// Finds places near [places] where parts obey [mates].
///
/// Parts in [held] stay. Of the rest, those in [moving] give way before the
/// others, and those in [steady] after them. Parts that already obey all
/// their mates aren't touched.
MateSolution solveMates(
  Map<int, Frame3> places,
  List<Mate> mates, {
  Set<int> held = const {},
  Set<int> moving = const {},
  Set<int> steady = const {},
}) {
  final out = {...places};
  final broken = <int>{};
  for (final group in _groups(places, mates, held)) {
    final s = _System(group, held, out);
    if (s.solved) continue;
    double ease(int part) => moving.contains(part)
        ? 1
        : steady.contains(part)
        ? 1e-3
        : 1 / 30;
    if (!s.solve(ease)) {
      broken.addAll(s.missed);
      continue;
    }
    out.addAll(s.places);
  }
  return MateSolution(out, broken);
}

/// How many ways each part can move without breaking a mate, see
/// `Assembly.freedom`. The mates should be obeyed at [places].
Map<int, int> mateFreedom(
  Map<int, Frame3> places,
  List<Mate> mates, {
  Set<int> held = const {},
}) {
  final out = {for (final id in places.keys) id: held.contains(id) ? 0 : 6};
  for (final group in _groups(places, mates, held)) {
    out.addAll(_System(group, held, places).freedom());
  }
  return out;
}

/// Mates that have to be solved together, as they share parts that move.
List<List<Mate>> _groups(
  Map<int, Frame3> places,
  List<Mate> mates,
  Set<int> held,
) {
  final root = {for (final id in places.keys) id: id};
  int find(int i) {
    while (root[i] != i) {
      i = root[i] = root[root[i]!]!;
    }
    return i;
  }

  for (final m in mates) {
    if (held.contains(m.a.part) || held.contains(m.b.part)) continue;
    root[find(m.a.part)] = find(m.b.part);
  }
  final groups = <int, List<Mate>>{};
  for (final m in mates) {
    final a = held.contains(m.a.part), b = held.contains(m.b.part);
    // Between two held parts there is nothing to move, but it can be wrong.
    final key = a && b ? -1 - m.id : find(a ? m.b.part : m.a.part);
    (groups[key] ??= []).add(m);
  }
  return [...groups.values];
}

class _System {
  _System(this.mates, Set<int> held, Map<int, Frame3> all)
    : places = {
        for (final m in mates)
          for (final id in [m.a.part, m.b.part]) id: all[id]!,
      } {
    for (final id in places.keys) {
      if (!held.contains(id)) free[id] = free.length;
    }
    final anchors = <int, List<CadVec3>>{};
    for (final m in mates) {
      for (final e in [m.a, m.b]) {
        (anchors[e.part] ??= []).add(e.anchor.point);
      }
    }
    // Each part turns about the middle of its anchors.
    var size = 0.0;
    for (final MapEntry(:key, :value) in anchors.entries) {
      final mid =
          value.fold(CadVec3.zero, (s, p) => s + p) * (1 / value.length);
      _pivots[key] = mid;
      for (final p in value) {
        size = math.max(size, (p - mid).length);
      }
    }
    // What turning is measured at, so that it weighs as much as moving.
    reach = size > 1e-9 ? size : 1;
    var far = reach;
    for (final MapEntry(:key, :value) in places.entries) {
      far = math.max(far, value.movePoint(_pivots[key]!).length);
    }
    _close = math.max(1e-9 * reach, 1e-12 * far);
  }

  final List<Mate> mates;

  /// Of every part these mates are on.
  Map<int, Frame3> places;

  /// The parts that can move, numbered.
  final free = <int, int>{};
  final _pivots = <int, CadVec3>{};
  late final double reach;

  /// Errors up to this are none.
  late final double _close;

  int get _size => free.length * 6;

  Iterable<MateEquation> _equations(Map<int, Frame3> at) =>
      mates.expand((m) => m.equations(at[m.a.part]!, at[m.b.part]!, reach));

  double _worst(Map<int, Frame3> at) =>
      _equations(at).fold(0, (w, e) => math.max(w, e.error.abs()));

  bool get solved => _worst(places) <= 1e3 * _close;

  Set<int> get missed => {
    for (final m in mates)
      if (m.error(places[m.a.part]!, places[m.b.part]!, reach: reach) >
          1e3 * _close)
        m.id,
  };

  /// How fast each equation's error grows as the parts move: for each part
  /// three shifts, then three turns, measured at [reach].
  List<({double error, List<(int, List<double>)> terms})> _rows(
    Map<int, Frame3> at,
  ) => [
    for (final m in mates)
      for (final e in m.equations(at[m.a.part]!, at[m.b.part]!, reach))
        (
          error: e.error,
          terms: [
            for (final (end, dp, dd) in [(m.a, e.pa, e.da), (m.b, e.pb, e.db)])
              if (free[end.part] case final i?)
                (
                  i,
                  () {
                    final f = at[end.part]!;
                    final arm = f.moveVector(
                      end.anchor.point - _pivots[end.part]!,
                    );
                    final turn =
                        (arm.cross(dp) +
                            f.moveVector(end.anchor.direction).cross(dd)) *
                        (1 / reach);
                    return [dp.x, dp.y, dp.z, turn.x, turn.y, turn.z];
                  }(),
                ),
          ],
        ),
  ];

  /// Turns and shifts every part by [step].
  Map<int, Frame3> _moved(Map<int, Frame3> at, Float64List step) => {
    for (final MapEntry(key: id, value: f) in at.entries)
      id: switch (free[id]) {
        null => f,
        final i => () {
          final o = i * 6;
          final shift = CadVec3(step[o], step[o + 1], step[o + 2]);
          final turn =
              CadVec3(step[o + 3], step[o + 4], step[o + 5]) * (1 / reach);
          final angle = turn.length;
          final mid = f.movePoint(_pivots[id]!);
          final moved = angle < 1e-15
              ? f
              : turnAbout(mid, turn, angle).moveFrame(f);
          return frameAt(moved.origin + shift, moved.z, moved.x);
        }(),
      },
  };

  bool solve(double Function(int part) ease) {
    if (free.isEmpty) return false;
    final start = places;
    // Facing exactly the wrong way is a balance no small step gets out of.
    if (_descend(_turnedRound(start, -0.999, ease), ease)) return true;
    for (final limit in [0.0, 0.9]) {
      final at = _turnedRound(start, limit, ease);
      if (_descend(at, ease)) return true;
    }
    places = start;
    _descend(start, ease);
    return false;
  }

  /// [at], with parts turned half round where a mate has them face more
  /// than [limit] (as a cosine) away from the right way.
  Map<int, Frame3> _turnedRound(
    Map<int, Frame3> at,
    double limit,
    double Function(int part) ease,
  ) {
    final out = {...at};
    for (final m in mates) {
      final straight = math.sin(m.value).abs() < 1e-9;
      if (m.kind == MateKind.angle && !straight ||
          m.a.anchor.kind != m.b.anchor.kind ||
          m.a.anchor.kind == AnchorKind.point) {
        continue;
      }
      final a = m.a.anchor.moved(out[m.a.part]!);
      final b = m.b.anchor.moved(out[m.b.part]!);
      final same = m.kind == MateKind.angle ? math.cos(m.value) > 0 : m.aligned;
      final s = same ? 1.0 : -1.0;
      if (a.direction.dot(b.direction) * s > limit) continue;
      final aMoves = free.containsKey(m.a.part);
      final useA =
          aMoves &&
          (!free.containsKey(m.b.part) || ease(m.a.part) > ease(m.b.part));
      final (id, anchor) = useA ? (m.a.part, a) : (m.b.part, b);
      if (!free.containsKey(id)) continue;
      out[id] = turnAbout(
        anchor.point,
        ocsAxes(anchor.direction).$1,
        math.pi,
      ).moveFrame(out[id]!);
    }
    return out;
  }

  /// Steps from [at] towards smaller errors, each the smallest move that
  /// should do (Levenberg-Marquardt). Leaves [places] where it ends.
  bool _descend(Map<int, Frame3> at, double Function(int part) ease) {
    final n = _size;
    final weight = Float64List(n);
    for (final MapEntry(key: id, value: i) in free.entries) {
      weight.fillRange(i * 6, i * 6 + 6, ease(id));
    }
    double cost(Map<int, Frame3> at) =>
        _equations(at).fold(0, (s, e) => s + e.error * e.error);
    var now = cost(at), damping = 1e-6, slow = 0;
    for (var round = 0; round < 100; round++) {
      if (_worst(at) <= _close) break;
      final normal = Float64List(n * n), right = Float64List(n);
      for (final (:error, :terms) in _rows(at)) {
        for (final (i, u) in terms) {
          for (var p = 0; p < 6; p++) {
            final up = u[p] * weight[i * 6 + p];
            if (up == 0) continue;
            right[i * 6 + p] -= up * error;
            for (final (j, v) in terms) {
              if (j > i) continue;
              for (var q = 0; q < 6; q++) {
                normal[(i * 6 + p) * n + j * 6 + q] +=
                    up * v[q] * weight[j * 6 + q];
              }
            }
          }
        }
      }
      var better = false;
      while (damping < 1e6) {
        final step = _cholesky(normal, right, n, damping);
        for (var i = 0; i < n; i++) {
          step[i] *= weight[i];
        }
        // Turning far in one go overshoots.
        for (var i = 0; i < n; i += 6) {
          final turn = CadVec3(step[i + 3], step[i + 4], step[i + 5]).length;
          if (turn > 0.7 * reach) {
            for (var k = 3; k < 6; k++) {
              step[i + k] *= 0.7 * reach / turn;
            }
          }
        }
        final next = _moved(at, step), c = cost(next);
        if (c < now) {
          slow = c > now * 0.9999 ? slow + 1 : 0;
          at = next;
          now = c;
          damping = math.max(damping * 0.1, 1e-12);
          better = true;
          break;
        }
        damping *= 10;
      }
      if (!better || slow > 5) break;
    }
    places = at;
    return _worst(at) <= 1e3 * _close;
  }

  /// Solves the symmetric system [a] x = [b], of which only the lower half
  /// is filled in, with [damping] added along its diagonal.
  static Float64List _cholesky(
    Float64List a,
    Float64List b,
    int n,
    double damping,
  ) {
    final l = Float64List.fromList(a), x = Float64List.fromList(b);
    final start = Int32List(n);
    for (var i = 0; i < n; i++) {
      // Most parts have no mates with most others: skip the zeros in front.
      var s = i * n;
      while (s < i * n + i && l[s] == 0) {
        s++;
      }
      start[i] = s - i * n;
      for (var j = start[i]; j <= i; j++) {
        var sum = l[i * n + j];
        if (i == j) sum += damping;
        for (var k = math.max(start[i], start[j]); k < j; k++) {
          sum -= l[i * n + k] * l[j * n + k];
        }
        l[i * n + j] = i == j
            ? math.sqrt(math.max(sum, damping * 1e-3))
            : sum / l[j * n + j];
      }
    }
    for (var i = 0; i < n; i++) {
      for (var k = start[i]; k < i; k++) {
        x[i] -= l[i * n + k] * x[k];
      }
      x[i] /= l[i * n + i];
    }
    for (var i = n - 1; i >= 0; i--) {
      x[i] /= l[i * n + i];
      for (var k = start[i]; k < i; k++) {
        x[k] -= l[i * n + k] * x[i];
      }
    }
    return x;
  }

  Map<int, int> freedom() {
    final n = _size;
    final rows = [
      for (final (error: _, :terms) in _rows(places))
        () {
          final r = Float64List(n);
          for (final (i, u) in terms) {
            for (var k = 0; k < 6; k++) {
              r[i * 6 + k] += u[k];
            }
          }
          return r;
        }(),
    ];
    // What is left free after each equation has fixed one thing in terms of
    // the others.
    final fixed = _reduce(rows, n, 1e-6);
    final open = [
      for (var i = 0; i < n; i++)
        if (!fixed.contains(i)) i,
    ];
    return {
      for (final MapEntry(key: id, value: i) in free.entries)
        id: _reduce(
          [
            for (var k = i * 6; k < i * 6 + 6; k++)
              () {
                final at = fixed.indexOf(k);
                return Float64List.fromList([
                  for (final o in open)
                    at < 0 ? (o == k ? 1.0 : 0.0) : -rows[at][o],
                ]);
              }(),
          ],
          open.length,
          1e-6,
        ).length,
    };
  }

  /// Reduces [rows] so that each of the first ones has a 1 in a column of
  /// its own, where all the others have 0. Returns those columns; the rows
  /// after them are zero to within [tolerance].
  static List<int> _reduce(List<Float64List> rows, int n, double tolerance) {
    final columns = <int>[];
    while (columns.length < rows.length) {
      final done = columns.length;
      var best = tolerance, row = -1, column = -1;
      for (var i = done; i < rows.length; i++) {
        for (var j = 0; j < n; j++) {
          final v = rows[i][j].abs();
          if (v > best) {
            best = v;
            row = i;
            column = j;
          }
        }
      }
      if (row < 0) break;
      final pivot = rows[row];
      rows[row] = rows[done];
      rows[done] = pivot;
      final k = 1 / pivot[column];
      for (var j = 0; j < n; j++) {
        pivot[j] *= k;
      }
      for (final r in rows) {
        final f = r[column];
        if (f == 0 || identical(r, pivot)) continue;
        for (var j = 0; j < n; j++) {
          r[j] -= f * pivot[j];
        }
      }
      columns.add(column);
    }
    return columns;
  }
}
