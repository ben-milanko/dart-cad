import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_trace/cad_trace.dart';
import 'package:test/test.dart';

/// Points every [step] along an outline with arcs, with a little noise,
/// turned by [angle] and moved.
List<Pt> sampled(
  List<CadPolylineVertex> v, {
  double step = 0.2,
  double angle = 0,
  double noise = 0.02,
}) {
  final random = math.Random(3);
  final out = <Pt>[];
  void add(double x, double y) {
    x += (random.nextDouble() - 0.5) * 2 * noise;
    y += (random.nextDouble() - 0.5) * 2 * noise;
    out.add((
      x: 50 + x * math.cos(angle) - y * math.sin(angle),
      y: 30 + x * math.sin(angle) + y * math.cos(angle),
    ));
  }

  for (var i = 0; i < v.length; i++) {
    final a = v[i], b = v[(i + 1) % v.length];
    final dx = b.x - a.x, dy = b.y - a.y;
    final chord = math.sqrt(dx * dx + dy * dy);
    if (a.bulge == 0) {
      final n = (chord / step).ceil();
      for (var k = 0; k < n; k++) {
        add(a.x + dx * k / n, a.y + dy * k / n);
      }
      continue;
    }
    final sweep = 4 * math.atan(a.bulge);
    final h = chord / 2 / math.tan(sweep / 2);
    final cx = (a.x + b.x) / 2 - dy / chord * h;
    final cy = (a.y + b.y) / 2 + dx / chord * h;
    final r = math.sqrt(math.pow(a.x - cx, 2) + math.pow(a.y - cy, 2));
    final from = math.atan2(a.y - cy, a.x - cx);
    final n = (r * sweep.abs() / step).ceil();
    for (var k = 0; k < n; k++) {
      final t = from + sweep * k / n;
      add(cx + r * math.cos(t), cy + r * math.sin(t));
    }
  }
  return out;
}

CadPolylineVertex v(double x, double y, [double bulge = 0]) =>
    CadPolylineVertex(x, y, bulge: bulge);

final quarter = math.tan(math.pi / 8);

/// Checks that [o] has these corners in this order, from any of them.
void expectCorners(
  FittedOutline o,
  List<CadPolylineVertex> want, {
  double within = 0.05,
}) {
  final got = o.vertices;
  expect(got, hasLength(want.length));
  double off(int turn) {
    var worst = 0.0;
    for (var i = 0; i < want.length; i++) {
      final a = got[(i + turn) % got.length], b = want[i];
      worst = [
        worst,
        (a.x - b.x).abs(),
        (a.y - b.y).abs(),
        (a.bulge - b.bulge).abs(),
      ].reduce(math.max);
    }
    return worst;
  }

  final best = [for (var i = 0; i < want.length; i++) off(i)].reduce(math.min);
  expect(
    best,
    lessThan(within),
    reason: [for (final p in got) '${p.x}, ${p.y}, ${p.bulge}'].join('\n'),
  );
}

void main() {
  test('a turned plate with rounds comes out square, from 0, 0', () {
    final plate = [v(0, 0), v(80, 0), v(80, 30, quarter), v(70, 40), v(0, 40)];
    final fit = fitOutlines([sampled(plate, angle: 0.3)]);
    expectCorners(fit.outlines.single, plate);
    expect(fit.angle, closeTo(0.3, 1e-3));
    // Its own 0, 0 and far corner, back among the points.
    final far = fit.back(80, 0);
    expect(fit.origin.x, closeTo(50, 0.05));
    expect(far.x, closeTo(50 + 80 * math.cos(0.3), 0.05));
    expect(far.y, closeTo(30 + 80 * math.sin(0.3), 0.05));
    expect(fit.outlines.single.error, lessThan(0.03));
  });

  test('round holes and slots', () {
    final fit = fitOutlines([
      sampled([v(0, 0), v(60, 0), v(60, 40), v(0, 40)]),
      sampled([v(7, 10, -1), v(13, 10, -1)]),
      sampled([v(30, 20), v(50, 20, -1), v(50, 12), v(30, 12, -1)]),
    ]);
    final [outside, hole, slot] = fit.outlines;
    expect(outside.isHole, isFalse);
    expect(outside.circle, isNull);
    expect(hole.isHole, isTrue);
    expect(hole.circle!.radius, closeTo(3, 0.02));
    expect(hole.circle!.center.x, closeTo(10, 0.03));
    expect(hole.vertices.first.bulge, -1);
    expectCorners(slot, [v(30, 20), v(50, 20, -1), v(50, 12), v(30, 12, -1)]);
  });

  test('a disc lies with its extent at 0, 0', () {
    final fit = fitOutlines([
      sampled([v(-10, 0, 1), v(10, 0, 1)]),
    ]);
    final c = fit.outlines.single.circle!;
    expect(c.center.x, closeTo(10, 0.03));
    expect(c.center.y, closeTo(10, 0.03));
    expect(fit.outlines.single.vertices.first.bulge, 1);
  });

  test('sizes are rounded and equal ones made the same', () {
    final fit = fitOutlines([
      sampled([
        v(0, 0),
        v(60.04, 0),
        v(60.04, 34.96, quarter),
        v(54.99, 40.01),
        v(5.03, 40.01, quarter),
        v(0, 34.98),
      ]),
      sampled([v(6.97, 10, -1), v(12.99, 10, -1)]),
      sampled([v(27.03, 10, -1), v(33.0, 10, -1)]),
    ], const OutlineFitOptions(roundTo: 0.5));
    expectCorners(fit.outlines.first, [
      v(0, 0),
      v(60, 0),
      v(60, 35, quarter),
      v(55, 40),
      v(5, 40, quarter),
      v(0, 35),
    ], within: 1e-9);
    for (final (i, x) in [(1, 10.0), (2, 30.0)]) {
      expect(fit.outlines[i].circle!.radius, 3);
      expect(fit.outlines[i].circle!.center, (x: x, y: 10.0));
    }
  });

  test('arcs that meet arcs, smoothly and in a corner', () {
    // A lens, and an S made of two half circles with a straight back.
    final lens = [v(0, 0, 0.5), v(40, 0, 0.5)];
    expectCorners(
      fitOutlines([
        sampled(lens),
      ], const OutlineFitOptions(square: false)).outlines.single,
      [v(0, 10, 0.5), v(40, 10, 0.5)],
      within: 0.1,
    );
    final wave = [v(0, 0), v(40, 0), v(40, 20, 0.5), v(20, 20, -0.5), v(0, 20)];
    final got = fitOutlines([sampled(wave)]).outlines.single;
    expect(got.vertices.where((p) => p.bulge > 0.4), hasLength(1));
    expect(got.vertices.where((p) => p.bulge < -0.4), hasLength(1));
    expect(got.vertices, hasLength(5));
  });

  test('slanting sides keep their angle and 45 degrees is kept exactly', () {
    final shape = [v(0, 0), v(60, 0), v(60, 20), v(50, 30), v(20, 30)];
    final got = fitOutlines([sampled(shape)]).outlines.single;
    expectCorners(got, shape);
    final i = got.vertices.indexWhere((p) => (p.x - 60).abs() < 1 && p.y > 10);
    final a = got.vertices[i], b = got.vertices[(i + 1) % 5];
    expect(b.x - a.x, closeTo(a.y - b.y, 1e-9));
  });

  test('rough outlines keep their straight sides when the noise is known', () {
    const square = [
      CadPolylineVertex(0, 0),
      CadPolylineVertex(60, 0),
      CadPolylineVertex(60, 40),
      CadPolylineVertex(0, 40),
    ];
    final fit = fitOutlines([
      sampled(square, step: 0.5, noise: 0.25),
    ], const OutlineFitOptions(noise: 0.2));
    final v = fit.outlines.single.vertices;
    expect(v, hasLength(4));
    expect(v.every((p) => p.bulge == 0), isTrue);
    final long = [
      for (var i = 0; i < 4; i++)
        math.sqrt(
          math.pow(v[(i + 1) % 4].x - v[i].x, 2) +
              math.pow(v[(i + 1) % 4].y - v[i].y, 2),
        ),
    ]..sort();
    expect(long.first, closeTo(40, 0.15));
    expect(long.last, closeTo(60, 0.15));
  });

  test('nothing in, nothing out', () {
    expect(fitOutlines([]).outlines, isEmpty);
  });
}
