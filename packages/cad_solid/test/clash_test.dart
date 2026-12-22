import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

Frame3 at(double x, double y, double z) =>
    Frame3(CadVec3(x, y, z), Frame3.world.x, Frame3.world.y, Frame3.world.z);

TriMesh box(double x, double y, double z) => meshSolid(boxSolid(x, y, z));

/// The clash of two meshes, checked to be the same from either side.
Clash? clash(TriMesh a, Frame3 fa, TriMesh b, Frame3 fb) {
  // Also askew, where nothing lines up with the axes.
  final turn = turnAbout(const CadVec3(3, 4, 5), const CadVec3(1, 2, 3), 0.6);
  final all = [
    ClashChecker([(a, fa), (b, fb)]).check(0, 1),
    ClashChecker([(b, fb), (a, fa)]).check(0, 1),
    ClashChecker([(a, turn.moveFrame(fa)), (b, turn.moveFrame(fb))])
        .check(0, 1),
  ];
  expect(all.map((c) => c == null).toSet(), hasLength(1));
  return all.first;
}

void main() {
  test('parts that overlap clash, and those that touch do not', () {
    final b = box(10, 10, 10);
    expect(clash(b, at(0, 0, 0), b, at(20, 0, 0)), isNull);
    expect(clash(b, at(0, 0, 0), b, at(10, 0, 0)), isNull);
    expect(clash(b, at(0, 0, 0), b, at(10, 3, 4)), isNull);
    expect(clash(b, at(0, 0, 0), b, at(9.95, 0, 0)), isNull);
    final c = clash(b, at(0, 0, 0), b, at(7, 6, 5))!;
    expect(c.depth, greaterThan(0.5));
    expect(c.point.x, inInclusiveRange(7, 10));
    expect(c.box.lo.y, greaterThanOrEqualTo(6));
    expect(c.box.hi.z, lessThanOrEqualTo(10));
  });

  test('sharing faces does not hide a clash', () {
    final b = box(10, 10, 10);
    // Slid along, so that all edges run along the other's faces.
    expect(clash(b, at(0, 0, 0), b, at(5, 0, 0)), isNotNull);
    // Exactly the same place.
    expect(clash(b, at(0, 0, 0), b, at(0, 0, 0)), isNotNull);
    // One wholly within the other.
    expect(clash(b, at(0, 0, 0), box(2, 2, 2), at(4, 4, 4)), isNotNull);
    // A bar right through.
    expect(clash(b, at(0, 0, 0), box(30, 2, 2), at(-10, 4, 4)), isNotNull);
  });

  test('a bolt fits its hole but not a smaller one', () {
    TriMesh plate(double r) => SheetMetalPart(
      outline: rectangleLoop(0, 0, 60, 40),
      thickness: 2,
      holes: [circleLoop(20, 20, r)],
    ).mesh();
    final shank = meshSolid(cylinderSolid(4, 20));
    for (final r in [4.0, 4.5]) {
      expect(clash(plate(r), at(0, 0, 0), shank, at(20, 20, -5)), isNull);
    }
    expect(
      clash(plate(3.5), at(0, 0, 0), shank, at(20, 20, -5))!.depth,
      greaterThan(0.2),
    );
    expect(clash(plate(4.5), at(0, 0, 0), shank, at(22, 20, -5)), isNotNull);
  });

  test('one bent part inside another only clashes when it does not fit', () {
    SheetMetalPart channel(double width) => SheetMetalPart(
      outline: rectangleLoop(-width / 2, 0, width, 50),
      thickness: 1.5,
      radius: 1.5,
      flanges: const [
        SheetFlange(edge: 1, length: 20),
        SheetFlange(edge: 3, length: 20),
      ],
    );
    final outer = channel(60).mesh();
    expect(
      clash(outer, at(0, 0, 0), channel(50).mesh(), at(0, 0, 1.5)),
      isNull,
    );
    expect(
      clash(outer, at(0, 0, 0), channel(60).mesh(), at(0, 0, 1.5)),
      isNotNull,
    );
  });

  test('only parts that are close are looked at', () {
    final b = box(10, 10, 10);
    final checker = ClashChecker([
      for (var i = 0; i < 20; i++) (b, at(i * 10.0, 0, i.isEven ? 0 : 50)),
      (b, at(5, 5, 5)),
      (TriMesh([], [], []), Frame3.world),
    ]);
    expect(checker.candidates, [(0, 20)]);
    expect(checker.all.single.b, 20);
    expect(checker.open, {21});
    expect(checker.check(0, 21), isNull);
  });

  test('meshes that are not wound one way are put right', () {
    final b = box(10, 10, 10);
    final r = math.Random(2);
    final mixed = <int>[];
    for (var i = 0; i < b.triangleCount; i++) {
      final [p, q, s] = b.triangles.sublist(i * 3, i * 3 + 3);
      mixed.addAll(r.nextBool() ? [p, q, s] : [p, s, q]);
    }
    final bad = TriMesh(b.points, mixed, b.faces);
    expect(bad.isClosed, isFalse);
    final good = orientMesh(bad);
    expect(good.isClosed, isTrue);
    expect(good.volume, closeTo(1000, 1e-9));
    expect(clash(bad, at(0, 0, 0), bad, at(5, 0, 0)), isNotNull);
    expect(clash(bad, at(0, 0, 0), bad, at(10, 0, 0)), isNull);
    // One with a triangle missing is checked too, but flagged.
    final gap = TriMesh(b.points, b.triangles.sublist(3), b.faces.sublist(1));
    expect(ClashChecker([(gap, Frame3.world)]).open, {0});
  });

  test('agrees with exact solids on random boxes and cylinders', () {
    final r = math.Random(5);
    var clashes = 0;
    for (var i = 0; i < 150; i++) {
      Frame3 place() =>
          turnAbout(
            CadVec3.zero,
            CadVec3(r.nextDouble() - 0.5, r.nextDouble() - 0.5, r.nextDouble()),
            r.nextDouble() * 6,
          ).moveFrame(
            at(r.nextDouble() * 9, r.nextDouble() * 9, r.nextDouble() * 6),
          );
      final a = boxSolid(10, 3 + r.nextDouble() * 9, 4),
          b = cylinderSolid(3, 12);
      final fa = place(), fb = place();
      final double overlap;
      try {
        final s = intersectSolids(a.moved(fa), b.moved(fb));
        overlap = s.isEmpty ? 0 : meshSolid(s).volume;
      } on SolidException {
        continue;
      }
      final c = ClashChecker([
        (meshSolid(a), fa),
        (meshSolid(b), fb),
      ], tolerance: 0.05).check(0, 1);
      if (overlap == 0) expect(c, isNull, reason: 'case $i');
      if (overlap > 1) expect(c, isNotNull, reason: 'case $i, $overlap');
      if (c != null) clashes++;
    }
    expect(clashes, greaterThan(15));
  });
}
