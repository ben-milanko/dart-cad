import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('sorts points into cells, each in no order, with their triangles', () {
    const side = 200;
    final points = Float32List(side * side * 3);
    for (var i = 0; i < side * side; i++) {
      points[i * 3] = (i % side).toDouble();
      points[i * 3 + 1] = (i ~/ side).toDouble();
    }
    final colors = Uint32List.fromList([
      for (var i = 0; i < side * side; i++) i,
    ]);
    final triangles = Int32List.fromList([
      for (var i = 0; i < side - 1; i++) ...[i, i + 1, i + side],
      0, 1, -1, // no such point
      0, 1, side * side,
    ]);
    final s = CadScan(points: points, colors: colors, triangles: triangles);
    expect(s.pointCount, side * side);
    expect(s.triangleCount, side - 1);
    expect(s.box, (CadVec3.zero, const CadVec3(side - 1, side - 1)));
    expect(s.cells.length, greaterThan(8));

    // The points keep their colours, and the triangles their corners.
    for (var i = 0; i < s.pointCount; i++) {
      final p = s.point(i);
      expect(s.colors![i], p.x + p.y * side);
    }
    final t = s.triangles!;
    for (var i = 0; i < t.length; i += 3) {
      expect(s.point(t[i + 1]) - s.point(t[i]), const CadVec3(1, 0));
      expect(s.point(t[i + 2]) - s.point(t[i]), const CadVec3(0, 1));
    }

    var next = 0, nextTriangle = 0;
    for (final c in s.cells) {
      expect(c.start, next);
      expect(c.firstTriangle, nextTriangle);
      next = c.end;
      nextTriangle = c.lastTriangle;
      for (var i = c.start; i < c.end; i++) {
        final p = s.point(i);
        expect(p.x, inInclusiveRange(c.low.x, c.high.x));
        expect(p.y, inInclusiveRange(c.low.y, c.high.y));
      }
      // The first quarter is spread over all of it.
      var least = double.infinity, most = double.negativeInfinity;
      for (var i = c.start; i < c.start + (c.end - c.start) ~/ 4; i++) {
        least = math.min(least, s.point(i).x);
        most = math.max(most, s.point(i).x);
      }
      if (c.end - c.start > 1000) {
        expect(most - least, greaterThan(0.8 * (c.high.x - c.low.x)));
      }
    }
    expect(next, s.pointCount);
  });

  test('leaves out what is no point, and copes with a stray', () {
    final s = CadScan(
      origin: const CadVec3(100, 0),
      points: Float32List.fromList([
        for (var i = 0; i < 9000; i++) ...[i / 1, (i * 7 % 9000) / 1, 0],
        double.nan, 0, 0, //
        1e9, 0, 0,
      ]),
      triangles: Int32List.fromList([0, 1, 9000]),
    );
    expect(s.pointCount, 9001);
    expect(s.triangleCount, 0);
    expect(s.cells.length, greaterThan(3));
    expect(s.box.$2.x, 1e9);
  });

  test('larger, and with Z up instead of Y', () {
    final s = CadScan(
      origin: const CadVec3(1, 2, 3),
      points: Float32List.fromList([0, 0, 0, 1, 0, 0, 0, 1, 0]),
      triangles: Int32List.fromList([0, 1, 2]),
      colors: Uint32List.fromList([1, 2, 3]),
    );
    expect(s.scaled(1), same(s));
    CadVec3 colored(CadScan s, int c) => s.point(s.colors!.indexOf(c));
    final up = s.scaled(10, yUp: true);
    expect(colored(up, 1), const CadVec3(10, -30, 20));
    expect(colored(up, 2), const CadVec3(20, -30, 20));
    expect(colored(up, 3), const CadVec3(10, -30, 30));
    expect(up.box.$2 - up.box.$1, const CadVec3(10, 0, 10));
    final big = s.scaled(2);
    expect(colored(big, 3), const CadVec3(2, 6, 6));
    // Which way it faces turns with it.
    expect(s.normals.sublist(0, 3), [0, 0, 1]);
    expect(up.normals.sublist(0, 3), [0, -1, 0]);
    expect(s.spacing, closeTo(math.sqrt(1 / 3), 1e-6));
  });

  test('of one point, and of none', () {
    final one = CadScan(points: Float32List.fromList([1, 2, 3]));
    expect(one.point(0), const CadVec3(1, 2, 3));
    expect(one.triangleCount, 0);
    final none = CadScan(points: Float32List.fromList([double.nan, 0, 0]));
    expect(none.isEmpty, isTrue);
    expect(none.box, (CadVec3.zero, CadVec3.zero));
  });
}
