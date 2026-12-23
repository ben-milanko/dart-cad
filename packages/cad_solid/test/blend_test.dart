import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;

/// What a unit fillet along a unit of right-angled edge takes away or adds.
const groove = 1 - pi / 4;

double volumeOf(Solid s) {
  expect(s.problems(), isEmpty);
  final mesh = meshSolid(s, tolerance: 5e-5 * s.bounds.diagonal, angle: 0.06);
  expect(mesh.isClosed, isTrue);
  return mesh.volume;
}

Frame3 at(double x, double y, double z) =>
    frameAt(CadVec3(x, y, z), CadVec3.unitZ);

bool level(SolidEdge e, double z) =>
    [0.0, 0.3, 1.0].every((k) => (e.at(k).z - z).abs() < 1e-9);

bool upright(SolidEdge e) => switch (e.curve) {
  LineCurve(:final direction) => direction.z.abs() > 0.999,
  _ => false,
};

SolidEdge edgeAt(Solid s, double x, double y, double z) =>
    s.edges.singleWhere((e) => (e.middle - CadVec3(x, y, z)).length < 1e-6);

Iterable<SolidEdge> rounds(Solid s) => s.edges.where((e) => !_seam(s, e));

bool _seam(Solid s, SolidEdge e) {
  final [f, g] = [
    for (final f in s.faces)
      if (f.uses.any((u) => u.edge == e)) f.normal(e.middle),
  ];
  return f.dot(g) > 0.9999;
}

Matcher refuses(String words) =>
    throwsA(isA<SolidException>().having((e) => e.message, 'message', words));

/// The area of a flat face with straight edges.
double areaOf(SolidFace f) {
  var sum = CadVec3.zero;
  for (final u in f.uses) {
    sum = sum + u.at(0).cross(u.at(1));
  }
  return sum.length / 2;
}

void main() {
  final box = boxSolid(10, 10, 10);

  group('one edge', () {
    final e = edgeAt(box, 5, 0, 10);

    test('rounds it', () {
      final s = filletEdges(box, [e], 2);
      expect(volumeOf(s), closeTo(1000 - 4 * groove * 10, 0.05));
      final round = s.faces.map((f) => f.surface).whereType<CylinderSurface>();
      expect(round.single.radius, 2);
      expect(s.faces, hasLength(7));
      expect(s.locate(const CadVec3(5, 0.1, 9.9)), Containment.outside);
    });

    test('cuts it off', () {
      final s = chamferEdges(box, [e], 2);
      expect(volumeOf(s), closeTo(980, 1e-6));
      expect(s.faces, hasLength(7));
    });

    test('cuts it off at an angle to a face', () {
      final top = box.faces.firstWhere((f) => f.normal(CadVec3.zero).z > 0.9);
      final s = chamferEdges(box, [e], 3, angle: math.pi / 6, along: {e: top});
      const other = 3 * 0.5773502691896257;
      expect(volumeOf(s), closeTo(1000 - 3 * other / 2 * 10, 1e-6));
      expect(s.locate(const CadVec3(5, 2.9, 10)), Containment.outside);
      expect(s.locate(const CadVec3(5, 3.1, 10)), Containment.boundary);
    });

    test('cuts edges by two distances, each on a side of its own', () {
      // The four upright edges, the first distance always on the left.
      final upright = [
        for (final e in box.edges)
          if ((e.middle.z - 5).abs() < 1e-9) e,
      ];
      final s = chamferEdges(
        box,
        upright,
        3,
        other: 1,
        along: {
          for (final e in upright)
            e: box.faces.firstWhere(
              (f) => f.uses.any((u) => u.edge == e && !u.reversed),
            ),
        },
      );
      expect(volumeOf(s), closeTo(1000 - 4 * 15, 1e-6));
      for (final f in s.faces) {
        final n = f.normal(CadVec3.zero);
        if (n.x.abs() > 0.99 || n.y.abs() > 0.99) {
          expect(areaOf(f), closeTo((10 - 3 - 1) * 10, 1e-6));
        }
      }
    });

    test('carries two distances on round a rounded corner', () {
      final corner = box.edges.firstWhere(
        (e) => (e.middle - const CadVec3(10, 0, 5)).length < 1e-9,
      );
      final round = filletEdges(box, [corner], 4);
      final start = round.edges.firstWhere(
        (e) => (e.middle - const CadVec3(3, 0, 10)).length < 1e-9,
      );
      for (final up in [true, false]) {
        final s = chamferEdges(
          round,
          [start],
          2,
          other: 1,
          along: {
            start: round.faces.firstWhere(
              (f) =>
                  f.uses.any((u) => u.edge == start) &&
                  (f.normal(start.middle).z > 0.9) == up,
            ),
          },
        );
        // How far the rounded corner is cut back at the top and at the side.
        final way = const CadVec3(1, -1).normalized();
        CadVec3 corner(double back, double z) =>
            const CadVec3(6, 4) + way * (4 - back) + CadVec3(0, 0, z);
        final (top, side) = up ? (2.0, 1.0) : (1.0, 2.0);
        expect(s.locate(corner(top + 0.05, 10)), Containment.boundary);
        expect(s.locate(corner(top - 0.05, 10)), Containment.outside);
        expect(s.locate(corner(0, 10 - side - 0.05)), Containment.boundary);
        expect(s.locate(corner(0, 10 - side + 0.05)), Containment.outside);
      }
    });

    test('cuts a round edge at an angle, from either face', () {
      final post = cylinderSolid(5, 10);
      final rims = [
        for (final e in post.edges)
          if (e.curve is EllipseCurve && (e.middle.z - 10).abs() < 1e-9) e,
      ];
      for (final up in [true, false]) {
        final s = chamferEdges(
          post,
          rims,
          1,
          angle: math.atan(2),
          along: {
            for (final e in rims)
              e: post.faces.firstWhere(
                (f) =>
                    f.uses.any((u) => u.edge == e) &&
                    (f.normal(e.middle).z > 0.9) == up,
              ),
          },
        );
        final (top, side) = up ? (1.0, 2.0) : (2.0, 1.0);
        // Less a cylinder, plus a cone with its tip cut off.
        final r = 5 - top;
        final volume =
            math.pi * 25 * (10 - side) +
            math.pi * side / 3 * (25 + 5 * r + r * r);
        expect(volumeOf(s), closeTo(volume, 0.3));
      }
    });

    test('cuts to a face that is round in the section', () {
      // Half a post: its flat side meets the round one along two edges.
      final post = intersectSolids(
        cylinderSolid(10, 10),
        boxSolid(40, 20, 10, frame: at(-20, 0, 0)),
      );
      final e = post.edges.firstWhere(
        (e) => (e.middle - const CadVec3(10, 0, 5)).length < 1e-6,
      );
      final flat = post.faces.firstWhere(
        (f) => f.surface is PlaneSurface && f.uses.any((u) => u.edge == e),
      );
      final s = chamferEdges(
        post,
        [e],
        2,
        angle: math.pi / 4,
        along: {e: flat},
      );
      // Where y = x - 8 (from (8, 0) up at 45 degrees) meets the circle.
      final x = (8 + math.sqrt(64 + 2 * 36)) / 2;
      expect(s.locate(CadVec3(x, x - 8, 5)), Containment.boundary);
      expect(s.locate(CadVec3(x + 0.05, x - 8 - 0.05, 5)), Containment.outside);
      expect(s.locate(const CadVec3(7.9, 0, 5)), Containment.boundary);
      expect(s.problems(), isEmpty);
      final round = post.faces.firstWhere((f) => f.surface is CylinderSurface);
      expect(
        () => chamferEdges(post, [e], 2, angle: 3, along: {e: round}),
        throwsA(isA<SolidException>()),
      );
      // A groove in the top, which a cut that is too steep passes by.
      final grooved = subtractSolids(
        box,
        cylinderSolid(
          3,
          10,
          frame: frameAt(const CadVec3(5, 0, 10), const CadVec3(0, 1)),
        ),
      );
      final rim = edgeAt(grooved, 8, 5, 10);
      final top = grooved.faces.firstWhere(
        (f) => f.uses.any((u) => u.edge == rim) && f.surface is PlaneSurface,
      );
      Solid cut(double angle) =>
          chamferEdges(grooved, [rim], 1, angle: angle, along: {rim: top});
      expect(cut(pi / 6).problems(), isEmpty);
      for (final steep in [1.5, 3.0]) {
        expect(
          () => cut(steep),
          refuses('A cut at that angle does not reach the other face.'),
        );
      }
    });

    test('cuts inner and outer edges that meet by two distances', () {
      // An L from above, and the edges round its top.
      final l = extrude(const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(20, 0),
        CadPolylineVertex(20, 10),
        CadPolylineVertex(10, 10),
        CadPolylineVertex(10, 20),
        CadPolylineVertex(0, 20),
      ], 10);
      final top = l.faces.firstWhere((f) => f.normal(CadVec3.zero).z > 0.9);
      final edges = [for (final u in top.uses) u.edge];
      final s = chamferEdges(
        l,
        edges,
        2,
        other: 1,
        along: {for (final e in edges) e: top},
      );
      expect(s.problems(), isEmpty);
      // The top shrinks by the first distance.
      final left = s.faces.firstWhere(
        (f) => f.normal(CadVec3.zero).z > 0.99 && f.uses.first.at(0).z > 9.9,
      );
      expect(areaOf(left), closeTo(16 * 6 + 10 * 6, 1e-6));
    });

    test('goes on with two distances over an inner edge cut before', () {
      final l = extrude(const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(20, 0),
        CadPolylineVertex(20, 10),
        CadPolylineVertex(10, 10),
        CadPolylineVertex(10, 20),
        CadPolylineVertex(0, 20),
      ], 10);
      final top = l.faces.firstWhere((f) => f.normal(CadVec3.zero).z > 0.9);
      final inner = edgeAt(l, 10, 10, 5);
      final wall = l.faces.firstWhere(
        (f) =>
            f.uses.any((u) => u.edge == inner) &&
            f.normal(CadVec3.zero).x > 0.9,
      );
      final edges = [edgeAt(l, 15, 10, 10), edgeAt(l, 10, 15, 10)];
      final s = chamferEdges(
        l,
        [inner, ...edges],
        2,
        other: 1,
        along: {inner: wall, for (final e in edges) e: top},
      );
      expect(s.problems(), isEmpty);
      // The inner corner is filled up 2 along the wall and 1 along the other,
      // and the top is cut back 2 all along, also there.
      expect(s.locate(const CadVec3(10.45, 11, 5)), Containment.inside);
      expect(s.locate(const CadVec3(10.55, 11, 5)), Containment.outside);
      expect(s.locate(const CadVec3(15, 7.9, 10)), Containment.boundary);
      expect(s.locate(const CadVec3(15, 8.1, 10)), Containment.outside);
      expect(s.locate(const CadVec3(15, 10, 8.9)), Containment.boundary);
      final way = const CadVec3(-2, -1).normalized();
      expect(
        s.locate(const CadVec3(10.5, 11, 10) + way * 1.9),
        Containment.outside,
      );
      expect(
        s.locate(const CadVec3(10.5, 11, 10) + way * 2.1),
        Containment.boundary,
      );
    });

    test('cuts it off by two distances', () {
      final top = box.faces.firstWhere((f) => f.normal(CadVec3.zero).z > 0.9);
      final s = chamferEdges(box, [e], 3, other: 1, along: {e: top});
      expect(volumeOf(s), closeTo(1000 - 15, 1e-6));
      expect(
        s.locate(const CadVec3(5, 2.9, 10)),
        Containment.outside,
        reason: 'the first distance is along the base',
      );
      final front = box.faces.firstWhere(
        (f) => f.normal(CadVec3.zero).y < -0.9,
      );
      final t = chamferEdges(box, [e], 3, other: 1, along: {e: front});
      expect(t.locate(const CadVec3(5, 2.9, 10)), Containment.boundary);
      final bottom = box.faces.firstWhere(
        (f) => f.normal(CadVec3.zero).z < -0.9,
      );
      expect(
        () => chamferEdges(box, [e], 3, other: 1),
        refuses(
          'Each edge needs a face next to it to measure the first '
          'distance along.',
        ),
      );
      expect(
        () => chamferEdges(box, [e], 3, other: 1, along: {e: bottom}),
        refuses(
          'Each edge needs a face next to it to measure the first '
          'distance along.',
        ),
      );
    });

    test('leaves the original alone', () {
      filletEdges(box, [e], 2);
      expect(box.faces, hasLength(6));
      expect(volumeOf(box), closeTo(1000, 1e-9));
    });
  });

  group('corners', () {
    test('all edges of a box', () {
      final s = filletEdges(box, box.edges, 2);
      // The box less its skin, grown back by a ball.
      expect(
        volumeOf(s),
        closeTo(216 + 6 * 36 * 2 + 3 * 6 * pi * 4 + 4 / 3 * pi * 8, 0.3),
      );
      expect(
        s.faces.map((f) => f.surface).whereType<SphereSurface>().length,
        8,
      );
      final c = chamferEdges(box, box.edges, 2);
      expect(volumeOf(c), closeTo(808, 1e-6));
    });

    test('of a solid far away and at an angle', () {
      final m = frameAt(
        const CadVec3(1000, -500, 20),
        const CadVec3(1, 2, 5),
        const CadVec3(1, 0.3, 0),
      );
      final s = box.moved(m);
      final f = filletEdges(s, s.edges, 2);
      expect(
        volumeOf(f),
        closeTo(volumeOf(filletEdges(box, box.edges, 2)), 0.1),
      );
    });

    test('where two of the three edges are rounded', () {
      final s = filletEdges(box, box.edges.where((e) => level(e, 10)), 2);
      // Slices of side 10 - 2x, where x is how far the rounding is in.
      expect(volumeOf(s), closeTo(968.7316, 0.05));
      expect(s.faces, hasLength(10));
    });

    test('that are not square', () {
      final wedge = wedgeSolid(10, 8, 6);
      final s = filletEdges(wedge, wedge.edges, 0.7);
      // Checked against another modeller.
      expect(volumeOf(s), closeTo(222.6606, 0.03));
    });

    test('inside a pocket', () {
      final pocket = subtractSolids(
        boxSolid(20, 16, 8),
        boxSolid(12, 8, 6, frame: at(4, 4, 3)),
      );
      final floor = filletEdges(
        pocket,
        pocket.edges.where((e) => level(e, 3)),
        1,
      );
      expect(volumeOf(floor), closeTo(2088.2006, 0.05));
      final rim = filletEdges(
        pocket,
        pocket.edges.where(
          (e) => level(e, 8) && (e.middle - const CadVec3(10, 8, 8)).length < 7,
        ),
        1,
      );
      expect(volumeOf(rim), closeTo(2071.0324, 0.05));
      final whole = filletEdges(pocket, pocket.edges, 1);
      expect(volumeOf(whole), closeTo(2047.2590, 0.1));
      final flat = chamferEdges(pocket, pocket.edges, 1);
      expect(volumeOf(flat), closeTo(2006.2663, 0.01));
    });

    test('where a post stands on a plate', () {
      final post = uniteSolids(
        boxSolid(20, 16, 4),
        boxSolid(6, 6, 8, frame: at(6, 5, 4)),
      );
      final s = filletEdges(post, post.edges, 0.8);
      expect(volumeOf(s), closeTo(1542.6238, 0.1));
      final foot = post.edges.where(
        (e) => level(e, 4) && (e.middle - const CadVec3(9, 8, 4)).length < 4,
      );
      expect(volumeOf(filletEdges(post, foot, 1)), closeTo(1573.5339, 0.05));
      expect(volumeOf(chamferEdges(post, foot, 1)), closeTo(1581.3333, 1e-3));
    });
  });

  group('round parts', () {
    test('rims of a cylinder', () {
      final rod = cylinderSolid(5, 10);
      // A ring cut off a cylinder: area times the way its middle goes.
      double ring(double r) {
        final middle = 5 - r + (r / 2 - pi / 4 * 4 * r / 3 / pi) / groove;
        return 2 * pi * middle * groove * r * r;
      }

      for (final r in [1.0, 2.0, 4.0]) {
        final s = filletEdges(rod, rod.edges, r);
        expect(volumeOf(s), closeTo(250 * pi - 2 * ring(r), 0.4));
        expect(s.faces, hasLength(8));
      }
      final top = rod.edges.where((e) => level(e, 10));
      final blunt = encodeStep([
        (name: 'rod', solid: filletEdges(rod, top, 4)),
      ]);
      expect(blunt, contains('DEGENERATE_TOROIDAL_SURFACE'));
      final dome = filletEdges(rod, top, 5);
      expect(volumeOf(dome), closeTo(125 * pi + 2 / 3 * pi * 125, 0.4));
      final point = chamferEdges(rod, top, 5);
      expect(volumeOf(point), closeTo(125 * pi + 125 * pi / 3, 0.4));
    });

    test('one half of a rim takes in the other', () {
      final rod = cylinderSolid(5, 10);
      final half = rod.edges.firstWhere((e) => level(e, 10));
      expect(
        volumeOf(filletEdges(rod, [half], 1)),
        closeTo(
          volumeOf(filletEdges(rod, rod.edges.where((e) => level(e, 10)), 1)),
          1e-6,
        ),
      );
    });

    test('holes, bosses and cones', () {
      final slab = boxSolid(20, 16, 4);
      final hole = subtractSolids(
        slab,
        cylinderSolid(3, 10, frame: at(9, 8, -2)),
      );
      expect(
        volumeOf(
          filletEdges(
            hole,
            hole.edges.where((e) => e.curve is EllipseCurve),
            1,
          ),
        ),
        closeTo(1158.2100, 0.1),
      );
      final boss = uniteSolids(slab, cylinderSolid(3, 8, frame: at(9, 8, 4)));
      final foot = boss.edges.where(
        (e) => level(e, 4) && e.curve is EllipseCurve,
      );
      expect(volumeOf(filletEdges(boss, foot, 1)), closeTo(1510.5410, 0.2));
      final cone = coneSolid(8, 3, topRadius: 4);
      expect(filletEdges(cone, cone.edges, 1).faces, hasLength(8));
      final shallow = coneSolid(8, 4, topRadius: 2);
      expect(filletEdges(shallow, shallow.edges, 0.3).faces, hasLength(8));
    });

    test('a ball cut off flat, and a rounding on a rounding', () {
      final dome = intersectSolids(
        sphereSolid(6),
        boxSolid(20, 20, 20, frame: at(-10, -10, 2)),
      );
      expect(volumeOf(filletEdges(dome, dome.edges, 1)), closeTo(212.132, 0.1));
      final ring = intersectSolids(
        torusSolid(6, 2),
        boxSolid(20, 20, 20, frame: at(-10, -10, 1)),
      );
      final s = filletEdges(ring, ring.edges, 0.2);
      expect(volumeOf(s), lessThan(volumeOf(ring)));
      expect(
        s.faces.map((f) => f.surface).whereType<TorusSurface>().length,
        greaterThan(4),
      );
    });

    test('smooth outlines are followed all the way', () {
      final slot = extrude(const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(10, 0, bulge: 1),
        CadPolylineVertex(10, 6),
        CadPolylineVertex(0, 6, bulge: 1),
      ], 5);
      final one = edgeAt(slot, 5, 0, 5);
      expect(volumeOf(filletEdges(slot, [one], 1)), closeTo(433.3357, 0.1));
      expect(volumeOf(chamferEdges(slot, [one], 1)), closeTo(422.9941, 0.1));
    });

    test('part of a rim, and an eighth of a ball', () {
      final flat = subtractSolids(
        cylinderSolid(5, 10),
        boxSolid(10, 20, 20, frame: at(3, -10, -5)),
      );
      final top = flat.edges.where((e) => level(e, 10)).toList();
      expect(volumeOf(filletEdges(flat, top, 1)), closeTo(667.407, 0.4));
      final arc = top.where((e) => e.curve is EllipseCurve).take(1);
      final s = filletEdges(flat, arc, 1);
      expect(volumeOf(s), inExclusiveRange(667.4, volumeOf(flat)));
      final eighth = intersectSolids(sphereSolid(6), boxSolid(9, 9, 9));
      final t = filletEdges(eighth, eighth.edges, 1);
      expect(
        t.faces.map((f) => f.surface).whereType<SphereSurface>().length,
        5,
      );
      expect(volumeOf(t), lessThan(volumeOf(eighth)));
    });

    test('edges along a cylinder', () {
      final flat = subtractSolids(
        cylinderSolid(5, 10),
        boxSolid(10, 20, 20, frame: at(3, -10, -5)),
      );
      final sharp = flat.edges.where((e) => upright(e) && !_seam(flat, e));
      expect(volumeOf(filletEdges(flat, sharp, 1)), closeTo(672.6348, 0.4));
      expect(volumeOf(filletEdges(flat, flat.edges, 1)), closeTo(660.375, 0.4));
      // The points are a straight 1 from the edge.
      final c = chamferEdges(flat, sharp, 1);
      expect(volumeOf(c), closeTo(664.6801, 0.4));
      // Inside a corner between two round walls.
      final eight = uniteSolids(
        cylinderSolid(5, 4),
        cylinderSolid(5, 4, frame: at(7, 0, 0)),
      );
      final waist = eight.edges.where((e) => upright(e) && !_seam(eight, e));
      final s = filletEdges(eight, waist, 1);
      expect(volumeOf(s), greaterThan(volumeOf(eight)));
    });
  });

  group('ends', () {
    test('at faces that are not square to the edge', () {
      final skew = extrude(const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(12, 0),
        CadPolylineVertex(16, 8),
        CadPolylineVertex(4, 8),
      ], 5);
      final s = filletEdges(skew, [edgeAt(skew, 6, 0, 5)], 1);
      expect(volumeOf(s), closeTo(477.4248, 0.01));
    });

    /// A slab with [tool] taken out of the end of its front top edge.
    void bitten(Solid tool) {
      final s = subtractSolids(boxSolid(20, 10, 4), tool);
      final e = s.edges.singleWhere(
        (e) =>
            level(e, 4) &&
            e.curve is LineCurve &&
            e.middle.y.abs() < 1e-9 &&
            e.middle.x < 15,
      );
      final length = (e.end.point - e.start.point).length;
      final gone = volumeOf(s) - volumeOf(filletEdges(s, [e], 0.5));
      expect(gone, closeTo(0.25 * groove * length, 0.02));
    }

    test('at a cylinder, a ball, a cone and a ring', () {
      bitten(cylinderSolid(4, 20, frame: at(20, 0, -5)));
      bitten(sphereSolid(6, frame: at(20, 0, 4)));
      bitten(coneSolid(6, 20, frame: at(20, 0, -5)));
      bitten(coneSolid(0, 20, topRadius: 9, frame: at(20, 0, -5)));
      bitten(torusSolid(8, 3, frame: at(28, 0, 4)));
    });

    test('against material that is in the way', () {
      final step = uniteSolids(boxSolid(20, 10, 4), boxSolid(8, 10, 9));
      final s = filletEdges(step, [edgeAt(step, 14, 0, 4)], 1);
      expect(volumeOf(s), closeTo(1200 - groove * 12, 0.01));
      final post = uniteSolids(
        boxSolid(20, 16, 4),
        cylinderSolid(4, 8, frame: at(20, 0, 0)),
      );
      final e = post.edges.singleWhere(
        (e) => level(e, 4) && e.middle.y.abs() < 1e-9 && e.middle.x < 16,
      );
      final t = filletEdges(post, [e], 1);
      expect(volumeOf(post) - volumeOf(t), closeTo(groove * 16, 0.05));
    });
  });

  group('refuses', () {
    const large =
        'That is too large for the faces next to the edge, or runs into '
        'another part of the solid.';

    test('what does not fit', () {
      expect(
        () => filletEdges(box, box.edges, 5.5),
        throwsA(isA<SolidException>()),
      );
      expect(() => chamferEdges(box, box.edges, 5.5), refuses(large));
      final e = edgeAt(box, 5, 0, 10);
      expect(() => filletEdges(box, [e], 11), refuses(large));
      final two = [e, edgeAt(box, 5, 10, 10)];
      expect(() => filletEdges(box, two, 6), refuses(large));
      expect(volumeOf(filletEdges(box, two, 5)), closeTo(892.699, 0.4));
      final rod = cylinderSolid(5, 10);
      expect(
        () => filletEdges(rod, rod.edges, 6),
        refuses('That is too large for the faces next to the edge.'),
      );
    });

    test('angles that are none, or that miss the other face', () {
      final e = box.edges.first;
      final f = box.faces.firstWhere((f) => f.uses.any((u) => u.edge == e));
      for (final v in [0.0, -1.0, math.pi, double.nan]) {
        expect(
          () => chamferEdges(box, [e], 1, angle: v, along: {e: f}),
          refuses('The angle must be between 0 and 180 degrees.'),
        );
      }
      expect(
        () => chamferEdges(box, [e], 1, angle: 2, along: {e: f}),
        refuses('A cut at that angle does not reach the other face.'),
      );
    });

    test('sizes that are none', () {
      for (final v in [0.0, -1.0, double.nan, double.infinity]) {
        expect(
          () => filletEdges(box, box.edges, v),
          refuses('The radius must be above zero.'),
        );
        expect(
          () => chamferEdges(box, box.edges, 1, other: v),
          refuses('The distance must be above zero.'),
        );
      }
    });

    test('edges of another solid, and edges within a round face', () {
      expect(
        () => filletEdges(box, boxSolid(1, 1, 1).edges, 0.1),
        refuses('An edge is not part of the solid.'),
      );
      final rod = cylinderSolid(5, 10);
      expect(
        () => filletEdges(rod, rod.edges.where(upright), 0.1),
        refuses('The faces at an edge are smooth already.'),
      );
      expect(filletEdges(box, const [], 1), same(box));
    });

    test('where pipes meet', () {
      final tee = uniteSolids(
        cylinderSolid(5, 20),
        cylinderSolid(
          3,
          12,
          frame: frameAt(const CadVec3(0, 0, 10), const CadVec3(1, 0, 0)),
        ),
      );
      final joint = tee.edges.where((e) => e.curve is CrossingCurve);
      expect(joint, isNotEmpty);
      expect(
        () => filletEdges(tee, joint, 1),
        refuses(
          'Only straight edges between flat and cylindrical faces, and '
          'circular edges between faces around the same axis, can be rounded '
          'or chamfered.',
        ),
      );
    });
  });

  test('random parts lose and gain what their edges say', () {
    final r = math.Random(5);
    for (var i = 0; i < 25; i++) {
      double n(int lo, int hi) => lo + r.nextInt(hi - lo + 1).toDouble();
      final w = n(8, 14), h = n(8, 14), a = n(3, 5), b = n(3, 5), d = n(4, 8);
      final ell = extrude([
        const CadPolylineVertex(0, 0),
        CadPolylineVertex(w, 0),
        CadPolylineVertex(w, a),
        CadPolylineVertex(b, a),
        CadPolylineVertex(b, h),
        CadPolylineVertex(0, h),
      ], d);
      final before = w * a + b * (h - a);
      final edges = ell.edges.where(upright).where((_) => r.nextBool());
      final picked = edges.toList();
      if (picked.isEmpty) continue;
      var area = before;
      for (final e in picked) {
        final inner =
            (e.middle.x - b).abs() < 1e-9 && (e.middle.y - a).abs() < 1e-9;
        area += inner ? groove : -groove;
      }
      expect(volumeOf(filletEdges(ell, picked, 1)), closeTo(area * d, 0.05));
      final all = filletEdges(ell, rounds(ell), 1);
      expect(volumeOf(all), lessThan(before * d));
    }
  });
}
