import 'dart:math' as math;

import 'package:cad_trace/cad_trace.dart';
import 'package:test/test.dart';

final _random = math.Random(5);

double _noise(double size) =>
    size *
    math.sqrt(-2 * math.log(1 - _random.nextDouble())) *
    math.cos(2 * math.pi * _random.nextDouble());

/// Points along lines from each of [corners] to the next, [apart].
List<Pt> _along(List<Pt> corners, double apart, double noise) {
  final out = <Pt>[];
  for (var i = 0; i + 1 < corners.length; i++) {
    final a = corners[i], b = corners[i + 1];
    final l = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
    for (var k = 0; k < l / apart; k++) {
      final t = _random.nextDouble();
      out.add((
        x: a.x + (b.x - a.x) * t + _noise(noise),
        y: a.y + (b.y - a.y) * t + _noise(noise),
      ));
    }
  }
  return out;
}

List<Pt> _round(
  Pt c,
  double r,
  double apart,
  double noise, [
  double from = 0,
  double to = 2 * math.pi,
]) => [
  for (var k = 0; k < r * (to - from) / apart; k++)
    () {
      final a = from + _random.nextDouble() * (to - from);
      final d = r + _noise(noise);
      return (x: c.x + d * math.cos(a), y: c.y + d * math.sin(a));
    }(),
];

void main() {
  test('a noisy room becomes its corners', () {
    final room = <Pt>[
      (x: 0, y: 0),
      (x: 5000, y: 0),
      (x: 5000, y: 2600),
      (x: 3800, y: 2600),
      (x: 3800, y: 4000),
      (x: 0, y: 4000),
      (x: 0, y: 0),
    ];
    final points = _along(room, 4, 4)..shuffle(_random);
    final runs = fitRuns(points);
    expect(runs, hasLength(1));
    final r = runs.single;
    expect(r.closed, isTrue);
    expect(r.vertices, hasLength(6));
    for (final c in room) {
      final best = r.vertices
          .map(
            (v) => math.sqrt(math.pow(v.x - c.x, 2) + math.pow(v.y - c.y, 2)),
          )
          .reduce(math.min);
      expect(best, lessThan(2));
    }
    for (final v in r.vertices) {
      expect(v.bulge, 0);
    }
  });

  test('a door stays open, a pillar is a circle and clutter goes', () {
    final points = [
      ..._along([(x: 0, y: 0), (x: 2000, y: 0)], 4, 3),
      ..._along([(x: 2900, y: 0), (x: 5000, y: 0)], 4, 3),
      ..._round((x: 2500, y: 1500), 200, 4, 3),
      // The top of a table, cut along its surface.
      for (var i = 0; i < 1500; i++)
        (
          x: 500 + _random.nextDouble() * 800,
          y: 2000 + _random.nextDouble() * 600,
        ),
    ]..shuffle(_random);
    final runs = fitRuns(points);
    final circle = runs.singleWhere((r) => r.circle != null).circle!;
    expect(circle.radius, closeTo(200, 1.5));
    expect(circle.center.x, closeTo(2500, 1.5));
    final walls = [
      for (final r in runs)
        if (r.circle == null && r.vertices.every((v) => v.y.abs() < 20)) r,
    ];
    expect(walls, hasLength(2));
    final xs = [for (final w in walls) ...w.vertices.map((v) => v.x)]..sort();
    expect(xs[1], closeTo(2000, 15));
    expect(xs[2], closeTo(2900, 15));
  });

  test('a bend between two sides is an arc that meets both', () {
    final points = [
      ..._along([(x: 0, y: 0), (x: 60, y: 0)], 0.05, 0.03),
      ..._round((x: 60, y: 8), 8, 0.05, 0.03, -math.pi / 2, 0),
      ..._along([(x: 68, y: 8), (x: 68, y: 40)], 0.05, 0.03),
    ]..shuffle(_random);
    final runs = fitRuns(points);
    expect(runs, hasLength(1));
    final v = runs.single.vertices;
    expect(v, hasLength(4));
    final bulge = v.map((v) => v.bulge.abs()).reduce(math.max);
    expect(bulge, closeTo(math.tan(math.pi / 8), 0.03));
    final b = v.firstWhere((v) => v.bulge != 0);
    // From where one side ends, whichever way it runs.
    final below = b.y < 4;
    expect(b.x, closeTo(below ? 60 : 68, below ? 0.6 : 0.05));
    expect(b.y, closeTo(below ? 0 : 8, below ? 0.05 : 0.6));
  });

  test('sizes can be given, and too little gives nothing', () {
    expect(fitRuns(const []), isEmpty);
    expect(fitRuns(List.filled(50, (x: 3.0, y: 4.0))), isEmpty);
    expect(
      fitRuns([
        for (var i = 0; i < 3000; i++)
          (x: _random.nextDouble(), y: _random.nextDouble()),
      ]),
      isEmpty,
    );
    final wall = [
      ..._along([(x: 0, y: 0), (x: 2000, y: 20)], 4, 3),
      ..._along([(x: 2100, y: 21), (x: 4000, y: 40)], 4, 3),
    ];
    expect(fitRuns(wall), hasLength(2));
    final one = fitRuns(
      wall,
      const RunFitOptions(
        tolerance: 12,
        gap: 200,
        shortest: 100,
        square: false,
      ),
    ).single;
    expect(one.vertices, hasLength(2));
    final slope =
        (one.vertices.last.y - one.vertices.first.y) /
        (one.vertices.last.x - one.vertices.first.x);
    expect(slope, closeTo(0.01, 0.001));
  });

  test('few points make whole lines, but an opening stays open', () {
    for (var seed = 1; seed < 9; seed++) {
      final r = math.Random(seed);
      double e() => (r.nextDouble() + r.nextDouble() - 1) * 4;
      final made = fitRuns([
        for (var i = 0; i < 500; i++) ...[
          (x: r.nextDouble() * 5000, y: 4000 + e()),
          (x: 5000 + e(), y: r.nextDouble() * 4000),
          // Two walls in line with a door between them.
          (x: r.nextDouble() * 2000 + (i.isEven ? 0 : 2900), y: e()),
        ],
      ]);
      final long = [
        for (final f in made)
          for (var i = 1; i < f.vertices.length; i++)
            math.max(
              (f.vertices[i].x - f.vertices[i - 1].x).abs(),
              (f.vertices[i].y - f.vertices[i - 1].y).abs(),
            ),
      ]..sort();
      expect(long, hasLength(4), reason: 'seed $seed: $long');
      expect(long[1], lessThan(2200));
      expect(long[2], closeTo(4000, 200));
      expect(long[3], closeTo(5000, 200));
    }
  });
}
