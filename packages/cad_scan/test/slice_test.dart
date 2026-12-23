import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_scan/cad_scan.dart';
import 'package:test/test.dart';

/// A tube of [n] sides along Z, from 0 to 10, without ends; with [gap], one
/// side is missing.
CadScan _tube(int n, {bool gap = false}) => CadScan(
  points: Float32List.fromList([
    for (var i = 0; i < n; i++)
      for (final z in [0.0, 10.0]) ...[
        5 * math.cos(2 * math.pi * i / n),
        5 * math.sin(2 * math.pi * i / n),
        z,
      ],
  ]),
  triangles: Int32List.fromList([
    for (var i = 0; i < (gap ? n - 1 : n); i++) ...[
      ...[i * 2, (i * 2 + 2) % (2 * n), i * 2 + 1],
      ...[i * 2 + 1, (i * 2 + 2) % (2 * n), (i * 2 + 3) % (2 * n)],
    ],
  ]),
);

const _x = CadVec3(1, 0), _y = CadVec3(0, 1);

void main() {
  test('goes round a closed surface, and along one with a hole', () {
    final round = sliceScan(
      _tube(40),
      origin: const CadVec3(1, 0, 4),
      x: _x,
      y: _y,
    );
    expect(round.runs, isEmpty);
    final loop = round.loops.single;
    expect(loop, hasLength(80));
    for (final p in loop) {
      final r = math.sqrt(math.pow(p.x + 1, 2) + p.y * p.y);
      expect(r, inInclusiveRange(4.98, 5.0001));
    }
    for (var i = 0; i < loop.length; i++) {
      final a = loop[i], b = loop[(i + 1) % loop.length];
      expect((a.x - b.x).abs() + (a.y - b.y).abs(), lessThan(1));
    }

    final open = sliceScan(
      _tube(40, gap: true),
      origin: const CadVec3(0, 0, 4),
      x: _x,
      y: _y,
    );
    expect(open.loops, isEmpty);
    expect(open.runs.single, hasLength(79));
  });

  test('a plane through the points themselves still gives whole loops', () {
    for (final z in [0.0, 10.0]) {
      final s = sliceScan(_tube(12), origin: CadVec3(0, 0, z), x: _x, y: _y);
      expect(s.loops.length + s.runs.length, lessThanOrEqualTo(1));
    }
    // Along the axis, through two rows of points.
    final along = sliceScan(
      _tube(12),
      origin: CadVec3.zero,
      x: _x,
      y: const CadVec3(0, 0, 1),
    );
    expect(along.runs, hasLength(2));
    for (final r in along.runs) {
      expect((r.first.y - r.last.y).abs(), closeTo(10, 1e-6));
    }
    expect(
      sliceScan(
        _tube(12),
        origin: const CadVec3(0, 0, 11),
        x: _x,
        y: _y,
      ).isEmpty,
      isTrue,
    );
  });

  test('takes the points near the plane, an even part of too many', () {
    final r = math.Random(3);
    final points = Float32List.fromList([
      for (var i = 0; i < 30000; i++) r.nextDouble() * 100,
    ]);
    final scan = CadScan(points: points);
    ScanSlice at(int most) => sliceScan(
      scan,
      origin: const CadVec3(50, 50, 50),
      x: _x,
      y: _y,
      thickness: 10,
      most: most,
    );
    final all = at(10000).points;
    expect(all.length, closeTo(1000, 120));
    expect(all.every((p) => p.x.abs() <= 50 && p.y.abs() <= 50), isTrue);
    expect(at(200).points, hasLength(closeTo(200, 1)));
  });
}
