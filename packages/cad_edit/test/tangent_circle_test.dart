// Circles that touch two or three others.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:test/test.dart';

const _x = CadSegment(0, 0, 10, 0), _y = CadSegment(0, 0, 0, 10);

CadArcCurve _circle(double x, double y, double r) =>
    CadArcCurve(x, y, r, 0, 2 * math.pi);

void _is(
  ({double x, double y, double r})? c,
  double x,
  double y,
  double r, [
  double within = 1e-7,
]) {
  expect(c, isNotNull);
  expect(c!.x, closeTo(x, within));
  expect(c.y, closeTo(y, within));
  expect(c.r, closeTo(r, within));
}

/// How far [c] is from touching [curve].
double _miss(({double x, double y, double r}) c, CadCurve curve) {
  switch (curve) {
    case CadSegment():
      final dx = curve.x1 - curve.x0, dy = curve.y1 - curve.y0;
      final d = (dx * (c.y - curve.y0) - dy * (c.x - curve.x0)).abs();
      return (d / math.sqrt(dx * dx + dy * dy) - c.r).abs();
    case CadArcCurve():
      final d = math.sqrt(
        math.pow(c.x - curve.cx, 2) + math.pow(c.y - curve.cy, 2),
      );
      return math.min(
        (d - c.r - curve.r).abs(),
        (d - (c.r - curve.r).abs()).abs(),
      );
  }
}

void main() {
  group('two and a radius', () {
    test('lines: the corner the picks are in', () {
      _is(circleTangentTo((_x, (3, 0)), (_y, (0, 3)), 2), 2, 2, 2);
      _is(circleTangentTo((_x, (-3, 0)), (_y, (0, 3)), 2), -2, 2, 2);
      _is(circleTangentTo((_x, (-3, 0)), (_y, (0, -3)), 2), -2, -2, 2);
    });

    test('parallel lines need the right radius, and have endless places', () {
      const top = CadSegment(0, 4, 10, 4);
      expect(circleTangentTo((_x, (5, 0)), (top, (5, 4)), 1), isNull);
      expect(circleTangentTo((_x, (5, 0)), (top, (5, 4)), 2), isNull);
      expect(circleTangentTo((_x, (5, 0)), (_y, (5, 4)), 0), isNull);
    });

    test('a line and a circle, outside or round it', () {
      final c = _circle(0, 5, 2);
      final beside = circleTangentTo((_x, (6, 0)), (c, (2, 5)), 3)!;
      expect(_miss(beside, _x) + _miss(beside, c), lessThan(1e-9));
      expect(beside.x, greaterThan(0));
      // Big enough to take the circle in: touched on the far side.
      final round = circleTangentTo((_x, (0, 0)), (c, (0, 7)), 3.5)!;
      _is(round, 0, 3.5, 3.5, 1e-4);
    });

    test('two circles', () {
      final a = _circle(0, 0, 1), b = _circle(10, 0, 1);
      final up = circleTangentTo((a, (0, 1)), (b, (10, 1)), 5)!;
      _is(up, 5, math.sqrt(11), 5);
      _is(circleTangentTo((a, (1, 0)), (b, (9, 0)), 4), 5, 0, 4);
      expect(circleTangentTo((a, (1, 0)), (b, (9, 0)), 1), isNull);
      // Round both.
      _is(circleTangentTo((a, (-1, 0)), (b, (11, 0)), 6), 5, 0, 6);
      // The same one twice leaves it open.
      expect(circleTangentTo((a, (0, 1)), (a, (1, 0)), 3), isNull);
    });
  });

  group('three', () {
    test('the sides of a triangle, inside and beside it', () {
      const slope = CadSegment(4, 0, 0, 3);
      _is(
        circleTangentToThree((_x, (1, 0)), (_y, (0, 1)), (slope, (2, 1.5))),
        1,
        1,
        1,
      );
      _is(
        circleTangentToThree((_x, (6, 0)), (_y, (0, 6)), (slope, (2.4, 1.2))),
        6,
        6,
        6,
      );
    });

    test('parallel lines and one across', () {
      const top = CadSegment(0, 4, 10, 4);
      _is(
        circleTangentToThree((_x, (3, 0)), (top, (3, 4)), (_y, (0, 2))),
        2,
        2,
        2,
      );
      const third = CadSegment(0, 9, 10, 9);
      expect(
        circleTangentToThree((_x, (3, 0)), (top, (3, 4)), (third, (0, 9))),
        isNull,
      );
      const point = CadSegment(5, 5, 5, 5);
      expect(
        circleTangentToThree((_x, (3, 0)), (point, (5, 5)), (_y, (0, 2))),
        isNull,
      );
    });

    test('three circles, in the gap and round them, far from 0,0', () {
      const ox = 300000.0, oy = 5800000.0;
      final h = math.sqrt(3);
      final cs = [
        _circle(ox - 1, oy, 1),
        _circle(ox + 1, oy, 1),
        _circle(ox, oy + h, 1),
      ];
      final gap = 2 / h - 1;
      final inner = circleTangentToThree(
        (cs[0], (ox - 0.1, oy + 0.4)),
        (cs[1], (ox + 0.1, oy + 0.4)),
        (cs[2], (ox, oy + 0.7)),
      );
      _is(inner, ox, oy + 1 / h, gap, 1e-6);
      final outer = circleTangentToThree(
        (cs[0], (ox - 2, oy - 1)),
        (cs[1], (ox + 2, oy - 1)),
        (cs[2], (ox, oy + 3)),
      );
      _is(outer, ox, oy + 1 / h, gap + 2, 1e-6);
    });

    test('mixtures touch all of them', () {
      final random = math.Random(3);
      double n(double by) => (random.nextDouble() - 0.5) * by;
      var made = 0;
      for (var i = 0; i < 300; i++) {
        final curves = [
          for (var j = 0; j < 3; j++)
            random.nextBool()
                ? CadSegment(n(50), n(50), n(50), n(50))
                : _circle(n(50), n(50), 1 + random.nextDouble() * 9),
        ];
        final c = circleTangentToThree(
          (curves[0], (n(50), n(50))),
          (curves[1], (n(50), n(50))),
          (curves[2], (n(50), n(50))),
        );
        if (c == null) continue;
        made++;
        for (final curve in curves) {
          expect(_miss(c, curve), lessThan(1e-6 * (1 + c.r)), reason: '$i');
        }
      }
      expect(made, greaterThan(250));
    });

    test('circles in a row have a circle through a straight equation', () {
      final a = _circle(0, 0, 2), b = _circle(10, 0, 2);
      final c = circleTangentToThree((_x, (5, 0)), (a, (0, 2)), (b, (10, 2)))!;
      for (final curve in [_x, a, b]) {
        expect(_miss(c, curve), lessThan(1e-7));
      }
    });
  });
}
