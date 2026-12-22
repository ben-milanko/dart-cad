import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// A plate with a round hole, a slot and two flanges.
SheetMetalPart bracket({double width = 100}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, width, 60),
  thickness: 2,
  radius: 3,
  holes: [
    circleLoop(20, 30, 4),
    [
      const CadPolylineVertex(50, 25),
      const CadPolylineVertex(70, 25, bulge: 1),
      const CadPolylineVertex(70, 35),
      const CadPolylineVertex(50, 35, bulge: 1),
    ],
  ],
  flanges: const [
    SheetFlange(edge: 1, length: 30, angle: math.pi / 2),
    SheetFlange(edge: 3, length: 30, angle: math.pi / 3),
  ],
);

/// Every triangle in one face, as from a program that doesn't tell them
/// apart.
TriMesh faceless(TriMesh m) =>
    TriMesh(m.points, m.triangles, List.filled(m.faces.length, 0));

List<double> radii(Iterable<PartFeature> features) => [
  for (final f in features)
    if (f.anchor.radius case final r?) double.parse(r.toStringAsFixed(6)),
]..sort();

void main() {
  void checkBracket(TriMesh mesh) {
    final f = PartFeatures.of(mesh);
    // The round hole, two slot ends, and two sides of two bends.
    expect(radii(f.faces), [3, 3, 4, 5, 5, 5, 5]);
    // Top and bottom rims of the holes, and the ends of the bends.
    expect(radii(f.edges).where((r) => r == 4), hasLength(2));
    final hole = f.faces.singleWhere((f) => f.anchor.radius?.round() == 4);
    expect(hole.anchor.point.x, closeTo(20, 1e-6));
    expect(hole.anchor.point.y, closeTo(30, 1e-6));
    expect(hole.anchor.point.z, closeTo(1, 1e-6));
    expect(hole.anchor.direction.z.abs(), closeTo(1, 1e-9));
    // Every triangle is on something.
    for (var i = 0; i < mesh.triangleCount; i++) {
      final face = f.faceOf(i)!;
      expect(face.triangles, contains(i));
      if (face.anchor.kind == AnchorKind.plane) {
        expect(mesh.normal(i).dot(face.anchor.direction), closeTo(1, 1e-6));
      }
    }
    expect(f.corners, isNotEmpty);
    expect(
      f.edges.where(
        (e) =>
            e.anchor.radius == null &&
            e.anchor.direction.y.abs() > 0.999 &&
            (e.anchor.point.y - 30).abs() < 1e-6,
      ),
      isNotEmpty,
    );
  }

  test('a bent plate has faces, holes and edges to hold on to', () {
    checkBracket(bracket().mesh());
  });

  test('also when the mesh does not say what its faces are', () {
    checkBracket(faceless(bracket().mesh()));
  });

  test('the two halves of a solid cylinder are one', () {
    final f = PartFeatures.of(meshSolid(cylinderSolid(5, 20)));
    expect(f.faces, hasLength(3));
    expect(radii(f.faces), [5]);
    expect(radii(f.edges), [5, 5]);
    expect(f.corners, isEmpty);
  });

  test('a hole drilled askew has its own axis', () {
    final turn = turnAbout(const CadVec3(0, 0, 5), const CadVec3(1, 0, 0), 0.5);
    final drill = cylinderSolid(3, 60)
        .moved(
          const Frame3(
            CadVec3(0, 0, -25),
            CadVec3(1, 0, 0),
            CadVec3(0, 1, 0),
            CadVec3.unitZ,
          ),
        )
        .moved(turn);
    final block = boxSolid(40, 40, 10).moved(
      const Frame3(
        CadVec3(-20, -20, 0),
        CadVec3(1, 0, 0),
        CadVec3(0, 1, 0),
        CadVec3.unitZ,
      ),
    );
    final f = PartFeatures.of(meshSolid(subtractSolids(block, drill)));
    final hole = f.faces.singleWhere((f) => f.anchor.radius != null).anchor;
    expect(hole.radius, closeTo(3, 1e-5));
    expect(
      hole.direction.dot(turn.moveVector(CadVec3.unitZ)).abs(),
      closeTo(1, 1e-9),
    );
  });

  test('a cone and a ball have no axis to offer, and nothing breaks', () {
    for (final s in [coneSolid(5, 10), sphereSolid(4)]) {
      final f = PartFeatures.of(meshSolid(s));
      expect(f.faces.where((f) => f.anchor.radius != null), isEmpty);
    }
    final none = PartFeatures.of(TriMesh([], [], []));
    expect(none.faces, isEmpty);
    expect(none.find(const MateAnchor.point(CadVec3.zero)), isNull);
  });

  test('an edge in several pieces is one', () {
    // A tee in the middle of a box's edge.
    final m = MeshBuilder();
    const a = CadVec3(0, 0), b = CadVec3(5, 0), c = CadVec3(10, 0);
    const top = CadVec3(5, 8), low = CadVec3(5, 0, -8);
    m
      ..nextFace()
      ..triangle(a, b, top)
      ..triangle(b, c, top)
      ..nextFace()
      ..triangle(b, a, low)
      ..triangle(c, b, low);
    final f = PartFeatures.of(m.build());
    final long = f.edges.where((e) => e.edges.length == 2);
    expect(long.single.anchor.point, b);
    expect(f.faces, hasLength(2));
  });

  test('anchors are found again after the part has changed', () {
    final before = PartFeatures.of(bracket().mesh());
    final after = PartFeatures.of(bracket(width: 140).mesh());
    // The outside of the flange on the right has moved out by 40.
    final side = before.faces
        .where((f) => f.anchor.kind == AnchorKind.plane)
        .map((f) => f.anchor)
        .reduce((a, b) => a.point.x > b.point.x ? a : b);
    final moved = after.find(side)!;
    expect(moved.point.x - side.point.x, closeTo(40, 1e-6));
    expect(moved.direction.dot(side.direction), closeTo(1, 1e-9));
    // The hole is where it was, whichever way its axis was held.
    final hole = after.find(
      const MateAnchor.axis(CadVec3(20, 30, 9), CadVec3(0, 0, -1), radius: 4),
    )!;
    expect(hole.point.x, closeTo(20, 1e-6));
    expect(hole.direction.z, closeTo(-1, 1e-9));
    final corner = after.find(const MateAnchor.point(CadVec3(1, 0, 0)))!;
    expect(corner.point.length, lessThan(8));
    // Nothing points this way.
    expect(
      after.find(
        MateAnchor.plane(CadVec3.zero, const CadVec3(1, 2, 3).normalized()),
      ),
      isNull,
    );
  });
}
