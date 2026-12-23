import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

import 'sheet_recognize_test.dart' show surfaces;
import 'support/slanted_tray.dart';

void main() {
  test('walls that are cut slanting at the corners become square', () {
    final found = recognizeSheetMetal(slantedTray());
    expect(found.problem, isNull);
    expect(found.squared, isTrue);
    final part = found.part!;
    expect(part.thickness, 2);
    expect(part.flanges, hasLength(4));
    for (final f in part.flanges) {
      expect(f.length, closeTo(25, 1e-6));
      expect(f.radius, closeTo(3, 1e-6));
      expect(f.bendStart!.miter, closeTo(1, 1e-3));
      expect(f.bendEnd!.miter, closeTo(1, 1e-3));
    }
    // As wide as the inside of the walls, which touch there.
    final outline = part.outlineAt([0]);
    final wide = outline.map((v) => v.x);
    final width = wide.reduce(math.max) - wide.reduce(math.min);
    expect([106, 66].any((w) => (width - w).abs() < 1e-3), isTrue);
    final (lo, hi) = part.mesh().bounds;
    expect([hi.x - lo.x, hi.y - lo.y, hi.z - lo.z]..sort(), [
      closeTo(25, 1e-3),
      closeTo(70, 1e-3),
      closeTo(110, 1e-3),
    ]);
    expect(solidOfSheetMetal(part).problems(), isEmpty);
  });

  test('a part without them is as it was', () {
    final part = recognizeSheetMetal(slantedTray()).part!;
    final again = recognizeSheetMetal(surfaces(part.mesh()));
    expect(again.part?.flanges, hasLength(4));
    expect(again.squared, isFalse);
  });

  test('something else that is odd still counts', () {
    final found = recognizeSheetMetal(slantedTray(bump: true));
    expect(found.part, isNull);
    expect(found.squared, isFalse);
  });
}
