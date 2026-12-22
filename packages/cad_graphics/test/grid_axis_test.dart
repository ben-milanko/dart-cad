import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:test/test.dart';

/// How many of [values] the fullest cell holds.
int _fullest(CadGridAxis axis, List<double> values) {
  final counts = List.filled(axis.cells, 0);
  for (final v in values) {
    counts[axis.cellOf(v)]++;
  }
  return counts.reduce(math.max);
}

void main() {
  group('CadGridAxis', () {
    final row = [for (var i = 0; i < 20000; i++) i * 10.0];

    test('shares evenly spread values out', () {
      expect(_fullest(CadGridAxis(row, 100), row), lessThan(400));
    });

    test('strays do not crowd the rest into one cell', () {
      final values = [-1e12, ...row, 1e8, 1e15];
      expect(_fullest(CadGridAxis(values, 100), values), lessThan(400));
    });

    test('groups far apart each get their share', () {
      final values = [...row, for (final v in row) v + 1e9];
      expect(_fullest(CadGridAxis(values, 100), values), lessThan(800));
    });

    test('cells never decrease along the axis', () {
      final random = math.Random(3);
      final values = [
        for (var i = 0; i < 500; i++) random.nextInt(50) * 1.5,
        for (var i = 0; i < 50; i++) 1e6 + random.nextDouble(),
      ];
      final axis = CadGridAxis(values, 40);
      final probes = [
        -1e300,
        ...values,
        for (var i = 0; i < 500; i++) random.nextDouble() * 100 - 10,
        1e300,
      ]..sort();
      var last = 0;
      for (final v in probes) {
        final cell = axis.cellOf(v);
        expect(cell, inInclusiveRange(last, 39));
        last = cell;
      }
    });

    test('nothing, one cell and all the same value', () {
      expect(CadGridAxis([], 4).cellOf(7), inInclusiveRange(0, 3));
      expect(CadGridAxis([1, 2, 3], 1).cellOf(2), 0);
      final same = CadGridAxis(List.filled(10, 5), 4);
      expect(same.cellOf(4), 0);
      expect(same.cellOf(5), 3);
      expect(same.cellOf(6), 3);
    });
  });
}
