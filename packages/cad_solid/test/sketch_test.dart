import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const degree = math.pi / 180;

/// Builds a sketch step by step.
class Draw {
  Sketch s = Sketch.empty;

  int point(double x, double y) {
    final (n, id) = s.addPoint(x, y);
    s = n;
    return id;
  }

  int line(int a, int b, {bool construction = false}) {
    final (n, id) = s.addLine(a, b, construction: construction);
    s = n;
    return id;
  }

  int arc(int c, int a, int b) {
    final (n, id) = s.addArc(c, a, b);
    s = n;
    return id;
  }

  int circle(double x, double y, double r) {
    final c = point(x, y);
    final (n, id) = s.addCircle(c, r);
    s = n;
    return id;
  }

  int add(SketchRule rule, List<int> of, [double? value]) {
    final (n, id) = s.constrain(rule, of, value: value)!;
    s = n;
    return id;
  }

  SketchSolution solve() {
    final r = s.solve();
    expect(r.solved, isTrue, reason: 'failed: ${r.failed}');
    s = r.sketch;
    checkConstraints(s);
    return r;
  }

  SketchPoint operator [](int id) => s.point(id);
}

/// Every constraint of [s] checked by its plain meaning, apart from the
/// solver's equations.
void checkConstraints(Sketch s, {double slack = 1e-6}) {
  CadVec3 at(int p) => CadVec3(s.point(p).x, s.point(p).y);
  (CadVec3, CadVec3) ends(int l) {
    final line = s.curve(l) as SketchLine;
    return (at(line.start), at(line.end));
  }

  CadVec3 along(int l) {
    final (a, b) = ends(l);
    return (b - a).normalized();
  }

  double off(CadVec3 p, int l) => (p - ends(l).$1).cross(along(l)).length.abs();
  CadVec3 center(int c) => at((s.curve(c) as SketchRound).center);
  Matcher near(double v) => closeTo(v, slack);

  for (final c in s.curves.whereType<SketchArc>()) {
    expect(
      (at(c.start) - at(c.center)).length,
      near((at(c.end) - at(c.center)).length),
    );
  }
  for (final c in s.constraints) {
    final of = c.of;
    final reason = '${c.rule.name} ${c.id}';
    bool line(int i) => s.hasCurve(i) && s.curve(i) is SketchLine;
    if (c.rule.isDimension) {
      expect(s.measure(c), near(c.value!), reason: reason);
      continue;
    }
    switch (c.rule) {
      case SketchRule.coincident:
        if (s.hasPoint(of[1])) {
          expect((at(of[0]) - at(of[1])).length, near(0), reason: reason);
        } else if (line(of[1])) {
          expect(off(at(of[0]), of[1]), near(0), reason: reason);
        } else {
          expect(
            (at(of[0]) - center(of[1])).length,
            near(s.radiusOf(of[1])),
            reason: reason,
          );
        }
      case SketchRule.horizontal || SketchRule.vertical:
        final (a, b) = of.length == 1 ? ends(of[0]) : (at(of[0]), at(of[1]));
        final d = b - a;
        expect(
          c.rule == SketchRule.horizontal ? d.y : d.x,
          near(0),
          reason: reason,
        );
      case SketchRule.parallel:
        expect(along(of[0]).cross(along(of[1])).length, near(0));
      case SketchRule.perpendicular:
        expect(along(of[0]).dot(along(of[1])), near(0), reason: reason);
      case SketchRule.collinear:
        final (a, b) = ends(of[1]);
        expect(off(a, of[0]) + off(b, of[0]), near(0), reason: reason);
      case SketchRule.tangent:
        final r = s.radiusOf(of[1]);
        if (line(of[0])) {
          expect(off(center(of[1]), of[0]), near(r), reason: reason);
        } else {
          final d = (center(of[0]) - center(of[1])).length;
          final q = s.radiusOf(of[0]);
          expect(
            math.min((d - q - r).abs(), (d - (q - r).abs()).abs()),
            near(0),
            reason: reason,
          );
        }
      case SketchRule.equal:
        double size(int i) {
          if (!line(i)) return s.radiusOf(i);
          final (a, b) = ends(i);
          return (b - a).length;
        }
        expect(size(of[0]), near(size(of[1])), reason: reason);
      case SketchRule.symmetric:
        final p = at(of[0]), q = at(of[1]);
        expect(off((p + q) * 0.5, of[2]), near(0), reason: reason);
        expect((q - p).dot(along(of[2])), near(0), reason: reason);
      case SketchRule.concentric:
        expect((center(of[0]) - center(of[1])).length, near(0));
      case SketchRule.midpoint:
        final (a, b) = ends(of[1]);
        expect((at(of[0]) - (a + b) * 0.5).length, near(0), reason: reason);
      default:
        break;
    }
  }
}

/// A rectangle from the origin with a width and a height.
(Draw, {List<int> sides, int width, int height}) rectangle(double w, double h) {
  final d = Draw()..s = Sketch.fromLoops([rectangleLoop(0, 0, w, h)]);
  final sides = [for (final c in d.s.curves) c.id];
  return (
    d,
    sides: sides,
    width: d.add(SketchRule.distance, [sides[0]]),
    height: d.add(SketchRule.distance, [sides[1]]),
  );
}

void main() {
  test('a rectangle keeps its shape when a dimension changes', () {
    final (d, :sides, :width, :height) = rectangle(100, 50);
    var r = d.solve();
    expect(r.freedom, 0);
    expect(r.redundant, isEmpty);
    expect(r.loose, isEmpty);
    d.s = d.s.setValue(width, 140).setValue(height, 20);
    d.solve();
    final loop = d.s.loops().single;
    expect(loopArea(loop.loop), closeTo(2800, 1e-6));
    expect(loop.curves, sides);
    expect((loop.loop[0].x, loop.loop[0].y), (0, 0));
    expect(loop.loop[2].x, closeTo(140, 1e-9));
    // Back again, it is as it was.
    d.s = d.s.setValue(width, 100).setValue(height, 50);
    r = d.solve();
    expect(loopArea(d.s.loops().single.loop), closeTo(5000, 1e-6));
  });

  test('says what is loose and how much', () {
    final d = Draw()..s = Sketch.fromLoops([rectangleLoop(0, 0, 100, 50)]);
    final side = d.s.curves.first as SketchLine;
    var r = d.solve();
    expect(r.freedom, 2);
    expect(r.loose, hasLength(3));
    d.add(SketchRule.distance, [side.id]);
    r = d.solve();
    expect(r.freedom, 1);
    expect(r.loose, isNot(contains(side.end)));
    d.circle(20, 20, 5);
    r = d.solve();
    expect(r.freedom, 4);
  });

  test('finds needless constraints and ones that disagree', () {
    final (d, :sides, :width, height: _) = rectangle(100, 50);
    final extra = d.add(SketchRule.distance, [sides[2]]);
    var r = d.s.solve();
    expect(r.solved, isTrue);
    expect(r.redundant, {extra});
    d.s = d.s.setValue(extra, 90);
    r = d.s.solve();
    expect(r.solved, isFalse);
    expect(r.failed, containsAll([width, extra]));
    expect(r.sketch, same(d.s));

    // Needless in ways that no equation is left for.
    for (final rule in [SketchRule.parallel, SketchRule.horizontal]) {
      final (d, :sides, width: _, height: _) = rectangle(100, 50);
      final id = rule == SketchRule.parallel
          ? d.add(rule, [sides[0], sides[2]])
          : d.add(rule, [sides[0]]);
      expect(d.s.solve().redundant, {id}, reason: rule.name);
    }
  });

  test('points that are fixed apart can\'t be joined', () {
    final d = Draw();
    final a = d.point(0, 0), b = d.point(3, 4);
    d
      ..add(SketchRule.fixed, [a])
      ..add(SketchRule.fixed, [b]);
    final again = d.add(SketchRule.fixed, [b]);
    expect(d.s.solve().redundant, {again});
    final join = d.add(SketchRule.coincident, [a, b]);
    expect(d.s.solve().failed, contains(join));
    d.s = d.s.remove({join});
    final length = d.add(SketchRule.distance, [a, b], 6);
    expect(d.s.solve().failed, {length});
    d.s = d.s.setValue(length, 5);
    expect(d.s.solve().redundant, contains(length));
    final before = d.s;
    final c = d.point(1, 0);
    d.add(SketchRule.fixed, [c]);
    d.arc(a, b, c);
    expect(d.s.solve().solved, isFalse);
    d.s = before;
    final same = d.add(SketchRule.coincident, [a, Sketch.origin]);
    expect(d.s.solve().redundant, contains(same));
  });

  test('a triangle by three lengths, and one that can\'t be', () {
    final d = Draw();
    final a = Sketch.origin, b = d.point(9, 1), c = d.point(4, 7);
    final sides = [d.line(a, b), d.line(b, c), d.line(c, a)];
    d.add(SketchRule.horizontal, [sides[0]]);
    final long = d.add(SketchRule.distance, [sides[0]], 5);
    d
      ..add(SketchRule.distance, [sides[1]], 4)
      ..add(SketchRule.distance, [sides[2]], 3);
    expect(d.solve().freedom, 0);
    expect(d[b].x, closeTo(5, 1e-9));
    expect(d[c].x, closeTo(9 / 5, 1e-9));
    expect(d[c].y, closeTo(12 / 5, 1e-9));
    d.s = d.s.setValue(long, 8);
    expect(d.s.solve().solved, isFalse);
  });

  test('every constraint holds after it is solved', () {
    final rules = <SketchRule, void Function(Draw)>{
      SketchRule.coincident: (d) {
        final l = d.line(d.point(0, 1), d.point(10, 3));
        final c = d.circle(20, 5, 4);
        d
          ..add(SketchRule.coincident, [l, d.point(4, 8)])
          ..add(SketchRule.coincident, [d.point(29, 6), c])
          ..add(SketchRule.coincident, [d.point(2, 2), d.point(4, 4)]);
      },
      SketchRule.horizontal: (d) => d
        ..add(SketchRule.horizontal, [d.point(1, 2), d.point(5, 3)])
        ..add(SketchRule.vertical, [d.line(d.point(1, 2), d.point(2, 9))]),
      SketchRule.parallel: (d) => d.add(SketchRule.parallel, [
        d.line(d.point(0, 1), d.point(10, 3)),
        d.line(d.point(0, 5), d.point(8, 9)),
      ]),
      SketchRule.perpendicular: (d) => d.add(SketchRule.perpendicular, [
        d.line(d.point(0, 1), d.point(10, 3)),
        d.line(d.point(0, 5), d.point(3, 9)),
      ]),
      SketchRule.collinear: (d) => d.add(SketchRule.collinear, [
        d.line(d.point(0, 1), d.point(10, 3)),
        d.line(d.point(12, 5), d.point(20, 4)),
      ]),
      SketchRule.tangent: (d) {
        final a = d.circle(0, 0, 5), b = d.circle(12, 0, 4);
        final inner = d.circle(1, 1, 2), around = d.circle(1, 0, 9);
        d
          ..add(SketchRule.tangent, [a, d.line(d.point(-8, 7), d.point(9, 6))])
          ..add(SketchRule.tangent, [a, b])
          ..add(SketchRule.tangent, [a, inner])
          ..add(SketchRule.tangent, [inner, around]);
      },
      SketchRule.equal: (d) => d
        ..add(SketchRule.equal, [
          d.line(d.point(0, 1), d.point(10, 3)),
          d.line(d.point(0, 5), d.point(3, 9)),
        ])
        ..add(SketchRule.equal, [d.circle(0, 0, 3), d.circle(9, 0, 4)]),
      SketchRule.symmetric: (d) => d.add(SketchRule.symmetric, [
        d.point(3, 1),
        d.line(d.point(0, 0), d.point(1, 9)),
        d.point(-2, 2),
      ]),
      SketchRule.concentric: (d) =>
          d.add(SketchRule.concentric, [d.circle(0, 0, 3), d.circle(1, 2, 5)]),
      SketchRule.midpoint: (d) => d.add(SketchRule.midpoint, [
        d.line(d.point(0, 0), d.point(10, 2)),
        d.point(4, 4),
      ]),
      SketchRule.distance: (d) {
        final l = d.line(d.point(0, 0), d.point(10, 0));
        final m = d.line(d.point(0, -4), d.point(8, -4));
        d
          ..add(SketchRule.distance, [d.point(5, 3), l], 7)
          ..add(SketchRule.parallel, [l, m])
          ..add(SketchRule.distance, [l, m], 6)
          ..add(SketchRule.distance, [d.point(0, 0), d.point(0, 0)], 2);
      },
      SketchRule.distanceX: (d) {
        final a = d.point(9, 1), b = d.point(2, 8);
        d
          ..add(SketchRule.distanceX, [a, b], 10)
          ..add(SketchRule.distanceY, [b, a], 3);
        expect(d.s.constraints.map((c) => c.of), [
          [b, a],
          [a, b],
        ]);
      },
      SketchRule.radius: (d) => d
        ..add(SketchRule.radius, [d.circle(0, 0, 3)], 8)
        ..add(SketchRule.diameter, [d.circle(9, 0, 3)], 8),
      SketchRule.angle: (d) => d.add(SketchRule.angle, [
        d.line(d.point(0, 0), d.point(10, 1)),
        d.line(d.point(0, 1), d.point(8, 9)),
      ], 30 * degree),
    };
    for (final MapEntry(key: rule, value: build) in rules.entries) {
      final d = Draw();
      build(d);
      final r = d.solve();
      expect(r.redundant, isEmpty, reason: rule.name);
    }
  });

  test('refuses constraints that make no sense', () {
    final d = Draw();
    final a = d.point(0, 0), b = d.point(5, 0);
    final l = d.line(a, b), c = d.circle(0, 0, 3);
    final m = d.line(b, d.point(9, 4));
    for (final (rule, of) in [
      (SketchRule.horizontal, [a]),
      (SketchRule.parallel, [l, c]),
      (SketchRule.parallel, [l, l]),
      (SketchRule.tangent, [l, m]),
      (SketchRule.equal, [l, c]),
      (SketchRule.radius, [l]),
      (SketchRule.fixed, [l]),
      (SketchRule.coincident, [a, 999]),
      // Not parallel, so there is no one distance.
      (SketchRule.distance, [l, m]),
    ]) {
      expect(d.s.constrain(rule, of), isNull, reason: '$rule $of');
    }
    final p = d.line(d.point(0, 2), d.point(5, 2));
    expect(d.s.constrain(SketchRule.angle, [l, p]), isNull);
    expect(() => d.s.radiusOf(l), throwsArgumentError);
    expect(
      () => d.s.measure(const SketchConstraint(1, SketchRule.fixed, [1])),
      throwsArgumentError,
    );
    final length = d.add(SketchRule.distance, [l]);
    for (final v in [0.0, -1.0, double.nan]) {
      expect(() => d.s.setValue(length, v), throwsA(isA<SketchException>()));
    }
    final turn = d.add(SketchRule.angle, [l, m]);
    expect(
      () => d.s.setValue(turn, 7),
      throwsA(
        isA<SketchException>().having((e) => '$e', 'text', contains('turn')),
      ),
    );
    final x = d.add(SketchRule.distanceX, [a, b]);
    expect(d.s.setValue(x, -3).constraint(x).value, -3);
  });

  test('an angle is the one between the lines, or the one pointed at', () {
    // Two lines from one corner, one of them drawn towards it.
    final d = Draw();
    final o = d.point(1, 1), a = d.point(11, 1);
    final b = d.point(1 + 5 * math.cos(1), 1 + 5 * math.sin(1));
    final l = d.line(o, a), m = d.line(b, o);
    double angle(List<int> of, [(double, double)? at]) {
      final (s, id) = d.s.constrain(SketchRule.angle, of, label: at)!;
      expect(s.solve().solved, isTrue);
      return s.constraint(id).value!;
    }

    expect(angle([l, m]), closeTo(1, 1e-9));
    expect(angle([m, l]), closeTo(1, 1e-9));
    expect(angle([l, m], (9, 3)), closeTo(1, 1e-9));
    expect(angle([l, m], (-5, 3)), closeTo(math.pi - 1, 1e-9));
    expect(angle([l, m], (-9, -3)), closeTo(1, 1e-9));
    expect(angle([m, l], (3, -9)), closeTo(math.pi - 1, 1e-9));

    d
      ..add(SketchRule.fixed, [o])
      ..add(SketchRule.fixed, [a]);
    final (s, id) = d.s.constrain(SketchRule.angle, [l, m])!;
    d.s = s.setValue(id, 100 * degree);
    d.solve();
    expect(math.atan2(d[b].y - 1, d[b].x - 1), closeTo(100 * degree, 1e-9));
    // Past half a turn it goes on round.
    d.s = d.s.setValue(id, 200 * degree);
    d.solve();
  });

  group('outlines', () {
    test('come back as they went in', () {
      final slot = [
        const CadPolylineVertex(10, 10),
        const CadPolylineVertex(30, 10, bulge: 1),
        const CadPolylineVertex(30, 20),
        const CadPolylineVertex(10, 20, bulge: 1),
      ];
      final s = Sketch.fromLoops([
        rectangleLoop(0, 0, 100, 50),
        reverseLoop(slot),
        circleLoop(70, 25, 8),
        const [CadPolylineVertex(1, 1)],
      ]);
      final solved = s.solve();
      expect(solved.solved, isTrue);
      expect(solved.redundant, isEmpty);
      checkConstraints(solved.sketch);
      final loops = solved.sketch.loops();
      expect(loops.map((l) => loopArea(l.loop)), [
        closeTo(5000, 1e-6),
        closeTo(200 + math.pi * 25, 1e-6),
        closeTo(math.pi * 64, 1e-6),
      ]);
      expect(loops[2].curves.toSet(), hasLength(1));
      expect(
        s.constraints.where((c) => c.rule == SketchRule.tangent),
        isNotEmpty,
      );
    });

    test('away from the origin stay there', () {
      final s = Sketch.fromLoops([
        for (final h in [rectangleLoop(5, 5, 10, 10), circleLoop(9, 9, 2)]) h,
      ]);
      expect(
        s.constraints.where((c) => c.rule == SketchRule.fixed),
        hasLength(1),
      );
      expect(loopArea(s.solve().sketch.loops().first.loop), closeTo(100, 1e-9));
    });

    test('take the constraints they meet once', () {
      // Two arcs that carry on into each other, closed by a line.
      final wave = Sketch.fromLoops([
        const [
          CadPolylineVertex(0, 0, bulge: 1),
          CadPolylineVertex(10, 0, bulge: -1),
          CadPolylineVertex(20, 0),
          CadPolylineVertex(10, 30),
        ],
      ]);
      expect(
        wave.constraints.where((c) => c.rule == SketchRule.tangent),
        hasLength(1),
      );
      expect(wave.solve().solved, isTrue);
      // A side that two outlines share is level once.
      final two = Sketch.fromLoops([
        rectangleLoop(0, 0, 10, 10),
        rectangleLoop(0, 10, 10, 5),
      ]);
      expect(two.constraints, hasLength(7));
    });

    test('name the curve of every edge, whichever way it was drawn', () {
      for (final clockwise in [false, true]) {
        final d = Draw();
        final a = d.point(0, 0), b = d.point(10, 0), c = d.point(10, 10);
        final e = d.point(0, 10), o = d.point(10, 5);
        final sides = clockwise
            ? [d.line(e, c), d.arc(o, b, c), d.line(b, a), d.line(a, e)]
            : [d.line(a, b), d.arc(o, b, c), d.line(c, e), d.line(e, a)];
        d.line(a, c, construction: true);
        final loop = d.s.loops().single;
        expect(loopArea(loop.loop), closeTo(100 + math.pi * 12.5, 1e-9));
        expect(loop.curves.toSet(), sides.toSet());
        for (final (i, id) in loop.curves.indexed) {
          final v = loop.loop[i], w = loop.loop[(i + 1) % 4];
          final at = {for (final p in d.s.curve(id).ends) (d[p].x, d[p].y)};
          expect(at, {(v.x, v.y), (w.x, w.y)});
          expect(v.bulge != 0, d.s.curve(id) is SketchArc);
        }
      }
    });

    test('must close, without branches', () {
      final d = Draw();
      final a = d.point(0, 0), b = d.point(10.5, 0), c = d.point(10, 10);
      d
        ..line(a, b)
        ..line(b, c);
      Matcher says(String text) => throwsA(
        isA<SketchException>().having((e) => e.message, 'message', text),
      );
      expect(d.s.loops, says('The outline is open at 0, 0'));
      // Ends in one place count as joined.
      d.line(d.point(10, 10), a);
      expect(d.s.loops(), hasLength(1));
      d.line(b, d.point(20, 0));
      expect(d.s.loops, says('More than two lines meet at 10.5, 0'));
    });

    test('join at coincident points before solving', () {
      final d = Draw();
      final a = d.point(0, 0), b = d.point(10, 0), c = d.point(10, 10);
      final e = d.point(0, 2);
      d
        ..line(a, b)
        ..line(b, c)
        ..line(c, e)
        ..add(SketchRule.coincident, [e, a]);
      expect(d.s.loops(), hasLength(1));
      d.solve();
      expect(d.s.loops(), hasLength(1));
    });
  });

  group('rounding a corner', () {
    test('keeps the size to the corner', () {
      final (d, :sides, :width, height: _) = rectangle(100, 50);
      final before = d.s;
      for (final corner in [
        (before.curve(sides[0]) as SketchLine).end,
        (before.curve(sides[0]) as SketchLine).start,
      ]) {
        d.s = before;
        final (s, arc) = d.s.fillet(corner, 10);
        d.s = s;
        final r = d.solve();
        expect(r.freedom, 0);
        expect(r.redundant, isEmpty);
        double cut(double r) => r * r * (1 - math.pi / 4);
        expect(
          loopArea(d.s.loops().single.loop),
          closeTo(5000 - cut(10), 1e-6),
        );
        final radius = d.s.constraints
            .firstWhere((c) => c.rule == SketchRule.radius && c.of[0] == arc)
            .id;
        d.s = d.s.setValue(radius, 20).setValue(width, 80);
        d.solve();
        expect(
          loopArea(d.s.loops().single.loop),
          closeTo(4000 - cut(20), 1e-6),
        );
      }
    });

    test('works for corners either way without dimensions', () {
      for (final top in [10.0, -10.0]) {
        final d = Draw();
        final a = d.point(-10, 0), b = d.point(1, 1), c = d.point(4, top);
        final l = d.line(a, b);
        d.line(b, c);
        final (s, arc) = d.s.fillet(b, 1.5);
        d.s = s;
        expect(d.s.hasPoint(b), isFalse);
        d.solve();
        expect(d.s.sweepOf(arc), lessThan(math.pi));
        expect(d.s.curve(l).ends, contains(a));
      }
    });

    test('refuses what can\'t be rounded', () {
      final (d, :sides, width: _, height: _) = rectangle(100, 50);
      final corner = (d.s.curve(sides[0]) as SketchLine).end;
      for (final (p, r) in [(corner, 60.0), (corner, 0.0), (999, 5.0)]) {
        expect(() => d.s.fillet(p, r), throwsA(isA<SketchException>()));
      }
    });
  });

  test('dragging follows the constraints', () {
    final (d, :sides, :width, height: _) = rectangle(100, 50);
    d.s = d.s.remove({width});
    final corner = (d.s.curve(sides[1]) as SketchLine).start;
    // The height is held, the width isn't.
    var s = d.s.drag({corner: (130, 12)}).sketch;
    expect(s.point(corner).x, closeTo(130, 1e-3));
    expect(s.point(corner).y, closeTo(0, 1e-9));
    checkConstraints(s);

    // A point on a circle goes to the nearest place on it.
    final e = Draw();
    final c = e.circle(0, 0, 10);
    e
      ..add(SketchRule.fixed, [(e.s.curve(c) as SketchCircle).center])
      ..add(SketchRule.radius, [c]);
    final p = e.point(10, 0);
    e.add(SketchRule.coincident, [p, c]);
    s = e.s.drag({p: (20, 20)}).sketch;
    expect(s.point(p).x, closeTo(10 / math.sqrt2, 1e-3));
    expect(s.point(p).y, closeTo(10 / math.sqrt2, 1e-3));
  });

  test('removing something takes what hangs on it', () {
    final (d, :sides, width: _, height: _) = rectangle(100, 50);
    final c = d.circle(50, 25, 5);
    final center = (d.s.curve(c) as SketchCircle).center;
    d.add(SketchRule.radius, [c]);
    var s = d.s.remove({c});
    expect(s.hasCurve(c) || s.hasPoint(center), isFalse);
    expect(s.constraints, hasLength(d.s.constraints.length - 1));
    s = d.s.remove({(d.s.curve(sides[1]) as SketchLine).start});
    expect(s.hasCurve(sides[0]) || s.hasCurve(sides[1]), isFalse);
    expect(s.hasCurve(sides[2]), isTrue);
    // The origin stays, and so do lines that end there.
    s = d.s.remove({Sketch.origin});
    expect(s.hasCurve(sides[0]) && s.hasPoint(Sketch.origin), isTrue);
    // Ids are not used again.
    expect(d.s.remove({c}).addPoint(1, 1).$2, d.s.nextId);
  });

  test('labels, construction and moving points by hand', () {
    final (d, :sides, :width, height: _) = rectangle(100, 50);
    d.s = d.s.setLabel(width, 50, -8).setConstruction(sides[0], true);
    expect(d.s.constraint(width).label, (50, -8));
    expect(d.s.loops, throwsA(isA<SketchException>()));
    final c = d.circle(0, 0, 5);
    d.s = d.s.setConstruction(c, true).moved(radii: {c: 7});
    expect(d.s.radiusOf(c), 7);
    final a = d.arc(d.point(0, 0), d.point(5, 0), d.point(0, 5));
    d.s = d.s.setConstruction(a, true);
    expect(d.s.radiusOf(a), 5);
    expect(d.s.curve(a).points, hasLength(3));
    expect(d.s.size, 100);
  });

  test('files', () {
    final (d, :sides, :width, height: _) = rectangle(100, 50);
    final (s, _) = d.s.fillet((d.s.curve(sides[0]) as SketchLine).end, 10);
    d.s = s.setLabel(width, 50, -8);
    final hole = d.circle(20, 20, 5);
    d.s = d.s.setConstruction(hole, true);
    d.add(SketchRule.angle, [sides[0], sides[1]]);
    final text = jsonEncode(d.s.toJson());
    final back = Sketch.fromJson(jsonDecode(text));
    expect(jsonEncode(back.toJson()), text);
    expect(back.nextId, d.s.nextId);

    Map<String, Object?> json() => jsonDecode(text) as Map<String, Object?>;
    final damaged = <Object?>[
      null,
      json()..remove('points'),
      json()
        ..['curves'] = [
          {
            'id': 500,
            'line': [1, 999],
          },
        ],
      json()
        ..['curves'] = [
          {'id': 1, 'circle': 0, 'radius': 2},
        ],
      json()
        ..['constraints'] = [
          {
            'id': 900,
            'rule': 'sideways',
            'of': [1],
          },
        ],
      json()
        ..['constraints'] = [
          {
            'id': 900,
            'rule': 'radius',
            'of': [1],
            'value': 3,
          },
        ],
    ];
    for (final bad in damaged) {
      expect(() => Sketch.fromJson(bad), throwsFormatException);
    }
  });

  test('random plates follow random changes', () {
    final random = math.Random(7);
    for (var n = 0; n < 200; n++) {
      // A star-shaped outline of lines and arcs, sized every which way.
      final corners = 4 + random.nextInt(6);
      final loop = [
        for (var i = 0; i < corners; i++)
          () {
            final a = 2 * math.pi * i / corners;
            final r = 50 + 40 * random.nextDouble();
            return CadPolylineVertex(
              r * math.cos(a),
              r * math.sin(a),
              bulge: random.nextInt(3) == 0 ? 0.3 * random.nextDouble() : 0,
            );
          }(),
      ];
      final d = Draw()..s = Sketch.fromLoops([loop, circleLoop(1, 2, 9)]);
      for (final c in [...d.s.curves]) {
        final rule = c is SketchLine ? SketchRule.distance : SketchRule.radius;
        final (s, _) = d.s.constrain(rule, [c.id])!;
        final r = s.solve();
        expect(r.solved, isTrue);
        if (r.redundant.isEmpty) d.s = s;
      }
      for (final c in [...d.s.constraints]) {
        if (!c.rule.isDimension) continue;
        final k = 0.9 + 0.2 * random.nextDouble();
        d.s = d.s.setValue(c.id, c.value! * k);
      }
      d.solve();
    }
  });

  test('large changes are met or refused, never half done', () {
    final random = math.Random(3);
    var solved = 0;
    for (var n = 0; n < 150; n++) {
      final corners = 3 + random.nextInt(5);
      final d = Draw()
        ..s = Sketch.fromLoops([
          [
            for (var i = 0; i < corners; i++)
              CadPolylineVertex(
                (50 + 40 * random.nextDouble()) *
                    math.cos(2 * math.pi * i / corners),
                (50 + 40 * random.nextDouble()) *
                    math.sin(2 * math.pi * i / corners),
              ),
          ],
        ]);
      final lines = [for (final c in d.s.curves) c.id];
      for (final (rule, of) in [
        for (final l in lines) (SketchRule.distance, [l]),
        for (var i = 0; i + 1 < corners; i += 2)
          (SketchRule.angle, [lines[i], lines[i + 1]]),
      ]) {
        final next = d.s.constrain(rule, of);
        if (next != null && next.$1.solve().redundant.isEmpty) d.s = next.$1;
      }
      for (final c in [...d.s.constraints]) {
        if (c.rule != SketchRule.distance) continue;
        final k = math.exp(3 * random.nextDouble() - 1.5);
        d.s = d.s.setValue(c.id, c.value! * k);
      }
      final r = d.s.solve();
      if (r.solved) {
        solved++;
        checkConstraints(r.sketch, slack: 1e-5);
      } else {
        expect(r.sketch, same(d.s));
      }
    }
    expect(solved, greaterThan(75));
  });
}
