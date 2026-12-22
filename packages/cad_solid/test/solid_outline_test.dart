import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;
const x = CadVec3(1, 0), y = CadVec3(0, 1), z = CadVec3.unitZ;
const slant = CadVec3(-1, 2, 0.5);

double length(FaceOutline o) => [
  for (var i = 1; i < o.points.length; i++)
    (o.points[i] - o.points[i - 1]).length,
].fold(0, (a, b) => a + b);

double total(List<FaceOutline> all) => all.fold(0, (sum, o) => sum + length(o));

/// The outlines of [s], after checking that they are on their faces and that
/// those turn away there.
List<FaceOutline> outlines(Solid s, CadVec3 direction) {
  final d = direction.normalized(), size = s.bounds.diagonal;
  final out = faceOutlines(s, direction);
  for (final o in out) {
    for (final p in o.points.skip(1).take(o.points.length - 2)) {
      expect(o.face.surface.distance(p).abs(), lessThan(1e-6 * size));
      expect(o.face.locate(p, 1e-5 * size), isNot(Containment.outside));
      expect(o.face.surface.normal(p).dot(d).abs(), lessThan(1e-5));
    }
  }
  return out;
}

void main() {
  test('flat faces have none', () {
    expect(outlines(boxSolid(1, 2, 3), slant), isEmpty);
  });

  test('a cylinder has two lines, unless seen from its end', () {
    final post = cylinderSolid(2, 5);
    // Along X they are on the faces, along Y where the two halves meet.
    for (final d in [x, y, slant]) {
      final all = outlines(post, d);
      expect(all, hasLength(2));
      expect(all.map((o) => o.curve), everyElement(isA<LineCurve>()));
      expect(all.map((o) => o.points), everyElement(hasLength(2)));
      expect(total(all), closeTo(10, 1e-9));
    }
    expect(outlines(post, z), isEmpty);
  });

  test('a cone, with and without a tip', () {
    for (final top in [1.0, 0.0]) {
      final cone = coneSolid(3, 5, topRadius: top);
      final side = math.sqrt(25 + (3 - top) * (3 - top));
      for (final d in [x, y, slant]) {
        final all = outlines(cone, d);
        expect(all, hasLength(2));
        expect(total(all), closeTo(2 * side, 1e-6));
      }
      expect(outlines(cone, z), isEmpty);
      // Steeper than its side.
      expect(outlines(cone, const CadVec3(0.2, 0, 1)), isEmpty);
    }
  });

  test('a ball has a circle from everywhere', () {
    for (final d in [x, y, z, slant]) {
      final all = outlines(sphereSolid(2), d);
      expect(total(all), closeTo(4 * pi, 0.01));
      final circle = all.first.curve! as EllipseCurve;
      expect(circle.isCircle, isTrue);
      expect(circle.a, 2);
    }
    // Less what a hole takes away.
    final drilled = subtractSolids(
      sphereSolid(2),
      cylinderSolid(0.5, 9, frame: frameAt(const CadVec3(0, 0, -4), z)),
    );
    final all = outlines(drilled, x);
    final half = math.sqrt(4 - 0.25);
    expect(total(all), closeTo(4 * pi - 8 * math.asin(0.25) + 4 * half, 0.02));
  });

  test('a ring from its axis, its side and at a slant', () {
    final ring = torusSolid(5, 1.5);
    expect(total(outlines(ring, z)), closeTo(2 * pi * (6.5 + 3.5), 0.02));
    // From the side: the top and bottom circles and the tube at both ends.
    final side = outlines(ring, const CadVec3(1, 0.5));
    expect(total(side), closeTo(4 * pi * 5 + 4 * pi * 1.5, 0.05));
    expect(side.map((o) => o.curve), everyElement(isA<EllipseCurve>()));
    final all = outlines(ring, slant);
    expect(all.map((o) => o.curve), everyElement(isNull));
    // Two closed lines, one on the outside of the tube, one on the inside:
    // each is half a tube from the other at the same angle.
    expect(total(all), inInclusiveRange(2 * pi * 9, 2 * pi * 13));
    // A face it would leave without crossing an edge.
    final cut = subtractSolids(
      ring,
      boxSolid(8, 8, 8, frame: frameAt(const CadVec3(1, 1, -4), z)),
    );
    expect(total(outlines(cut, slant)), lessThan(total(all)));
  });

  test('a rounded box has lines on its edges and corners', () {
    final box = boxSolid(6, 5, 4);
    final round = filletEdges(box, box.edges.toList(), 0.8);
    final all = outlines(round, const CadVec3(1, 1, 1));
    // Six edges and six corners, the other two corners face the viewer or
    // face away.
    expect(all, hasLength(12));
    expect(
      all.where((o) => o.curve is LineCurve).fold(0.0, (s, o) => s + length(o)),
      closeTo(2 * (4.4 + 3.4 + 2.4), 1e-6),
    );
  });

  test('the sides of lofts', () {
    LoftSection at(double h, Loop l) => (outline: l, height: h);
    final slanted = loft([
      at(0, circleLoop(0, 0, 2)),
      at(4, circleLoop(1, 0, 2)),
    ]);
    // Straight lines, as the pipe leans in the direction of the view.
    final all = outlines(slanted, x);
    expect(total(all), closeTo(2 * math.sqrt(17), 1e-3));
    // Two lines from end to end from any side, as straight as the pipe.
    final leaning = loft([
      at(0, circleLoop(0, 0, 2)),
      at(4, circleLoop(1, 1, 1.2)),
    ]);
    for (var i = 0; i < 40; i++) {
      final two = outlines(
        leaning,
        CadVec3(math.cos(i * 0.157), math.sin(i * 0.157), 0.4 * math.sin(i)),
      );
      expect(two, hasLength(2));
      for (final o in two) {
        final ends = [o.points.first.z, o.points.last.z]..sort();
        expect(ends.first, closeTo(0, 1e-9));
        expect(ends.last, closeTo(4, 1e-9));
        expect(
          length(o),
          closeTo((o.points.last - o.points.first).length, 1e-6),
        );
      }
    }
    final spire = loft([
      at(0, rectangleLoop(-2, -2, 4, 4)),
      at(4, circleLoop(0, 0, 1.5)),
    ]);
    expect(outlines(spire, slant), isNotEmpty);
    expect(outlines(spire, z), isEmpty);
  });
}
