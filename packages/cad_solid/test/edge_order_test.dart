import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// The ends of the edges of a plate, as fractions of its size, and which are
/// circles.
List<String> _order(PartSource part, double w, double d) {
  String at(CadVec3 p) =>
      '${(p.x / w).round()} ${(p.y / d).round()} ${p.z.round()}';
  return [
    for (final e in partEdges(part.mesh()!))
      e is RoundEdge && e.full
          ? 'circle ${e.frame.origin.z.round()}'
          : '${at(e.points.first)} to ${at(e.points.last)}',
  ];
}

void main() {
  final random = math.Random(3);
  for (final sheet in [true, false]) {
    test('edges of a ${sheet ? 'sheet' : 'solid'} keep their order', () {
      List<String>? first;
      for (var i = 0; i < 60; i++) {
        final w = 60 + 200 * random.nextDouble();
        final d = 60 + 200 * random.nextDouble();
        final hole = circleLoop(
          w * (0.3 + 0.4 * random.nextDouble()),
          d * (0.3 + 0.4 * random.nextDouble()),
          5,
        );
        final outline = rectangleLoop(0, 0, w, d);
        final part = sheet
            ? PartSource.sheetMetal(
                SheetMetalPart(
                  outline: outline,
                  thickness: 2,
                  radius: 2,
                  holes: [hole],
                ),
              )
            : PartSource.solids([
                SolidFeature(
                  kind: SolidKind.extrusion,
                  sizes: const {SolidSize.height: 20},
                  outline: outline,
                  holes: [hole],
                ),
              ]);
        final order = _order(part, w, d);
        expect(order, hasLength(14));
        expect(order, first ??= order, reason: '$w x $d');
      }
    });
  }
}
