import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:test/test.dart';

CadStroke _line(String layer, List<double> pts) =>
    CadStroke(layer, 0, Float64List.fromList(pts));

void main() {
  group('CadSnapIndex', () {
    test('finds the nearest vertex within the radius', () {
      final dl = CadDisplayList(
        [
          _line('A', [0, 0, 10, 0, 10, 10]),
          _line('B', [20, 20, 30, 30]),
        ],
        layers: ['A', 'B'],
      );
      final idx = CadSnapIndex(dl);
      expect(idx.length, 5);
      final p = idx.nearest(9.6, 0.3, 1)!;
      expect((p.x, p.y, p.layer), (10.0, 0.0, 'A'));
      expect(idx.nearest(15, 15, 1), isNull);
    });

    test('finds the same vertices when one lies far away', () {
      final random = math.Random(5);
      final pts = [
        for (var i = 0; i < 2000; i++)
          (random.nextDouble() * 100, random.nextDouble() * 100),
        (1e9, -1e9),
      ];
      final idx = CadSnapIndex(
        CadDisplayList(
          [
            for (final (x, y) in pts) _line('A', [x, y]),
          ],
          layers: ['A'],
        ),
      );
      for (var q = 0; q < 200; q++) {
        final x = random.nextDouble() * 110 - 5;
        final y = random.nextDouble() * 110 - 5;
        double d((double, double) p) =>
            math.sqrt(math.pow(p.$1 - x, 2) + math.pow(p.$2 - y, 2));
        final want = pts.reduce((a, b) => d(b) < d(a) ? b : a);
        final got = idx.nearest(x, y, 2);
        expect(got == null ? null : (got.x, got.y), d(want) <= 2 ? want : null);
      }
      final far = idx.nearest(1e9, -1e9, 1)!;
      expect((far.x, far.y), (1e9, -1e9));
    });

    test('skips layers the filter rejects', () {
      final dl = CadDisplayList(
        [
          _line('A', [0, 0, 1, 0]),
          _line('B', [0, 0.1, 5, 5]),
        ],
        layers: ['A', 'B'],
      );
      final idx = CadSnapIndex(dl);
      expect(idx.nearest(0, 0.09, 1)!.layer, 'B');
      expect(idx.nearest(0, 0.09, 1, include: (l) => l != 'B')!.layer, 'A');
    });

    test('ignores hatch segments and viewport geometry outside the clip', () {
      final dl = CadDisplayList(
        [
          CadSegments('H', 0, Float64List.fromList([0, 0, 1, 1])),
          CadSegments(
            'P',
            0,
            Float64List.fromList([20, 20, 22, 20]),
            ofPart: true,
          ),
          CadClipGroup(
            'VP',
            Float64List.fromList([0, 0, 10, 0, 10, 10, 0, 10]),
            [
              _line('M', [5, 5, 50, 50]),
            ],
          ),
        ],
        layers: ['H', 'P', 'VP', 'M'],
      );
      final idx = CadSnapIndex(dl);
      expect(idx.length, 3);
      expect(idx.nearest(0, 0, 0.5), isNull);
      expect(idx.nearest(5, 5, 1)!.layer, 'M');
      expect(idx.nearest(20, 20, 0.5)!.layer, 'P');
      expect(idx.nearest(22, 20, 0.5)!.layer, 'P');
    });

    test('works across many points', () {
      final pts = <double>[];
      for (var i = 0; i < 1000; i++) {
        pts
          ..add(i.toDouble())
          ..add((i * 7 % 13).toDouble());
      }
      final idx = CadSnapIndex(
        CadDisplayList([_line('A', pts)], layers: ['A']),
      );
      final p = idx.nearest(500.2, (500 * 7 % 13) + 0.1, 0.5)!;
      expect(p.x, 500);
    });
  });

  test('bounds can be limited to some layers', () {
    final dl = CadDisplayList(
      [
        _line('A', [0, 0, 1, 1]),
        _line('B', [100, 100, 200, 200]),
      ],
      layers: ['A', 'B'],
    );
    final b = dl.robustBounds(include: (l) => l == 'A');
    expect((b.minX, b.maxX), (0.0, 1.0));
    expect(dl.robustBounds().maxX, 200);
  });

  group('text bounds', () {
    CadTextRun run(CadTextAnchorX ax, {double rotation = 0}) => CadTextRun(
      '0',
      0,
      text: 'ABCDEFGHIJ',
      x: 100,
      y: 0,
      height: 1,
      anchorX: ax,
      rotation: rotation,
    );

    test('extend from the insertion point on the anchored side', () {
      final l = run(CadTextAnchorX.left).bounds;
      expect(l.minX, 100);
      expect(l.maxX, closeTo(107, 1e-9));
      final r = run(CadTextAnchorX.right).bounds;
      expect(r.minX, closeTo(93, 1e-9));
      expect(r.maxX, 100);
    });

    test('turn with the text', () {
      final b = run(CadTextAnchorX.left, rotation: math.pi / 2).bounds;
      expect(b.minY, closeTo(0, 1e-9));
      expect(b.maxY, closeTo(7, 1e-9));
      expect(b.maxX, lessThanOrEqualTo(100 + 1.67 + 1e-9));
    });
  });
}
