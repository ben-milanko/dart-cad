import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const quarter = math.pi / 2;

/// The faces of [mesh] as a drawing stores them, moved to [at].
List<CadSurface> surfaces(TriMesh mesh, {Frame3 at = Frame3.world}) {
  final faces = <int, List<List<int>>>{};
  for (var i = 0; i < mesh.triangleCount; i++) {
    (faces[mesh.faces[i]] ??= []).add(mesh.triangles.sublist(i * 3, i * 3 + 3));
  }
  final points = [for (final p in mesh.points) at.movePoint(p)];
  return [
    for (final f in faces.values)
      for (final part in walls(mesh.points, f))
        CadSurface(const CadEntityProps(), points: points, faces: part),
  ];
}

/// The walls round a flat piece, which a sheet metal mesh has as one face,
/// with each straight or round one by itself. Any other face as it is.
List<List<List<int>>> walls(List<CadVec3> points, List<List<int>> face) {
  CadVec3 side(List<int> t, int i) => points[t[i + 1]] - points[t[i]];
  final up = side(face.first, 1);
  if (face.length.isOdd) return [face];
  for (var i = 0; i < face.length; i += 2) {
    if ((side(face[i], 1) - up).length > 1e-9) return [face];
  }
  final out = <List<List<int>>>[];
  CadVec3? before;
  for (var i = 0; i < face.length; i += 2) {
    final along = side(face[i], 0);
    final round =
        before != null &&
        (along.length - before.length).abs() < 1e-6 &&
        along.dot(before) > 0.8 * along.length * before.length;
    if (!round) out.add([]);
    out.last.addAll([face[i], face[i + 1]]);
    before = along;
  }
  return out;
}

/// Somewhere askew.
final askew = frameAt(
  const CadVec3(1200, -340, 75),
  const CadVec3(1, 2, 3),
  const CadVec3(3, 1, -2),
);

/// Recognises [part] from its shape, and checks that what comes back has the
/// same shape in the same place.
SheetMetalPart roundTrip(SheetMetalPart part, {double tolerance = 0.05}) {
  final mesh = part.mesh(tolerance: tolerance);
  final found = recognizeSheetMetal(surfaces(mesh, at: askew), rule: part.rule);
  expect(found.problem, isNull);
  final again = found.part!;
  expect(again.thickness, closeTo(part.thickness, 1e-6));
  final a = part.mesh(tolerance: 1e-4), b = again.mesh(tolerance: 1e-4);
  expect(b.isClosed, isTrue);
  expect(b.volume, closeTo(a.volume, a.volume * 1e-5));
  expect(b.area, closeTo(a.area, a.area * 1e-5));
  (CadVec3, CadVec3) box(TriMesh m, Frame3 f) => TriMesh(
    [for (final p in m.points) f.movePoint(p)],
    m.triangles,
    m.faces,
  ).bounds;
  final (lo, hi) = box(a, askew);
  final (lo2, hi2) = box(b, found.frame!);
  expect((lo - lo2).length, lessThan(0.01));
  expect((hi - hi2).length, lessThan(0.01));
  final flat = part.flatPattern(), flat2 = again.flatPattern();
  expect(flat2.area, closeTo(flat.area, flat.area * 1e-4));
  expect(flat2.bends.length, flat.bends.length);
  // It can be saved like any other.
  final read = SheetMetalPart.fromJson(again.toJson());
  expect(read.mesh().volume, again.mesh().volume);
  return again;
}

SheetMetalPart plate({
  List<SheetFlange> flanges = const [],
  List<Loop> holes = const [],
}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  radius: 3,
  rule: const KFactorRule(0.4),
  holes: holes,
  flanges: flanges,
);

SheetRecognitionProblem? problem(List<CadSurface> surfaces) =>
    recognizeSheetMetal(surfaces).problem;

void main() {
  group('finds', () {
    test('a plate with holes and round corners', () {
      final p = roundTrip(
        SheetMetalPart(
          outline: [
            const CadPolylineVertex(5, 0),
            CadPolylineVertex(95, 0, bulge: math.tan(quarter / 4)),
            const CadPolylineVertex(100, 5),
            const CadPolylineVertex(100, 60),
            // More than half a turn, inwards.
            const CadPolylineVertex(60, 60, bulge: -1.5),
            const CadPolylineVertex(40, 60),
            const CadPolylineVertex(0, 60),
            CadPolylineVertex(0, 5, bulge: math.tan(quarter / 4)),
          ],
          thickness: 1.6,
          holes: [circleLoop(20, 20, 4), rectangleLoop(60, 10, 12, 8)],
        ),
      );
      expect(p.thickness, 1.6);
      expect(p.radius, 1.6);
      expect(p.flanges, isEmpty);
      expect(p.holes, hasLength(2));
      final round = p.holes.firstWhere((h) => h.any((v) => v.bulge != 0));
      expect(round, hasLength(2));
      expect(loopArea(round).abs(), closeTo(math.pi * 16, 1e-3));
      expect(p.outline.where((v) => v.bulge != 0), hasLength(4));
    });

    test('bends of any angle, up and down, and flanges on flanges', () {
      final p = roundTrip(
        plate(
          holes: [circleLoop(30, 30, 5)],
          flanges: [
            SheetFlange(
              edge: 1,
              length: 40,
              holes: [circleLoop(20, 15, 3)],
              flanges: [const SheetFlange(edge: 2, length: 15, down: true)],
            ),
            const SheetFlange(edge: 3, length: 25, angle: math.pi / 3),
            const SheetFlange(
              edge: 0,
              length: 30,
              angle: 2 * math.pi / 3,
              radius: 1,
              startInset: 20,
              endInset: 30,
            ),
          ],
        ),
      );
      expect(p.radius, 3);
      expect(p.holes, hasLength(1));
      final lengths = {
        for (final f in p.flanges) (f.angle * 180 / math.pi).round(): f,
      };
      expect(lengths.keys, unorderedEquals([90, 60, 120]));
      expect(lengths[90]!.length, closeTo(40, 1e-6));
      expect(lengths[90]!.outline, isNull);
      expect(lengths[90]!.holes, hasLength(1));
      expect(lengths[90]!.down, isFalse);
      expect(lengths[90]!.flanges.single.down, isTrue);
      expect(lengths[90]!.flanges.single.length, closeTo(15, 1e-6));
      expect(lengths[60]!.length, closeTo(25, 1e-6));
      expect(lengths[120]!.radius, 1);
    });

    test('a part that bends down as one that bends up', () {
      final p = roundTrip(
        plate(
          flanges: [
            for (final edge in [1, 3])
              SheetFlange(edge: edge, length: 20, down: true),
          ],
        ),
      );
      expect(p.flanges.map((f) => f.down), [false, false]);
    });

    test('a hem', () {
      final p = roundTrip(
        plate(
          flanges: [
            const SheetFlange(edge: 1, length: 12, angle: math.pi, radius: 1),
          ],
        ),
      );
      expect(p.flanges.single.angle, math.pi);
      expect(p.radius, 1);
    });

    test('miters, and flanges of any shape', () {
      final p = roundTrip(
        plate(
          flanges: [
            const SheetFlange(
              edge: 1,
              length: 30,
              startMiter: 0.3,
              endMiter: -0.2,
            ),
            SheetFlange(
              edge: 3,
              length: 0,
              outline: [
                const CadPolylineVertex(0, 0),
                const CadPolylineVertex(60, 0),
                CadPolylineVertex(60, 20, bulge: math.tan(quarter / 4)),
                const CadPolylineVertex(50, 30),
                const CadPolylineVertex(0, 30),
              ],
            ),
          ],
        ),
      );
      final plain = p.flanges.firstWhere((f) => f.outline == null);
      expect(plain.startMiter, closeTo(0.3, 1e-6));
      expect(plain.endMiter, closeTo(-0.2, 1e-6));
      final shaped = p.flanges.firstWhere((f) => f.outline != null);
      expect((shaped.length, shaped.measure), (30, FlangeLength.tangent));
      expect(shaped.outline, hasLength(5));
    });

    test('bends that meet at the corners of a box', () {
      for (final end in const [
        BendEnd(flare: 3),
        BendEnd(miter: 1),
        BendEnd(overhang: 1.5),
      ]) {
        final p = roundTrip(
          plate(
            flanges: [
              for (var i = 0; i < 4; i++)
                SheetFlange(edge: i, length: 20, bendStart: end, bendEnd: end),
            ],
          ),
        );
        for (final f in p.flanges) {
          for (final e in [f.bendStart!, f.bendEnd!]) {
            expect(e.flare, closeTo(end.flare, 1e-3));
            expect(e.miter, closeTo(end.miter, 1e-3));
            expect(e.overhang, closeTo(end.overhang, 1e-3));
          }
          expect(f.outline, isNull);
        }
      }
    });

    test('a disc, and a hole that is neither round nor straight', () {
      final p = roundTrip(
        SheetMetalPart(outline: circleLoop(0, 0, 30), thickness: 2),
      );
      expect(p.outline, hasLength(2));

      final oval = [
        for (var i = 0; i < 24; i++)
          CadPolylineVertex(
            50 + 20 * math.cos(i * math.pi / 12),
            30 + 10 * math.sin(i * math.pi / 12),
          ),
      ];
      final mesh = plate(holes: [oval]).mesh();
      final wall = mesh.faces.last;
      final found = recognizeSheetMetal([
        ...surfaces(
          TriMesh(
            mesh.points,
            [
              for (final (i, p) in mesh.triangles.indexed)
                if (mesh.faces[i ~/ 3] != wall) p,
            ],
            [
              for (final f in mesh.faces)
                if (f != wall) f,
            ],
          ),
        ),
        CadSurface(
          const CadEntityProps(),
          points: mesh.points,
          faces: [
            for (var i = 0; i < mesh.triangleCount; i++)
              if (mesh.faces[i] == wall)
                mesh.triangles.sublist(i * 3, i * 3 + 3),
          ],
        ),
      ]);
      expect(found.part!.holes.single, hasLength(24));
    });

    test('faces stored inside out or in pieces', () {
      final mesh = plate(flanges: [const SheetFlange(edge: 1, length: 30)])
          .mesh();
      final turned = [
        for (final s in surfaces(mesh))
          CadSurface(
            s.props,
            points: s.points,
            faces: [for (final f in s.faces) f.reversed.toList()],
          ),
      ];
      expect(recognizeSheetMetal(turned).part!.flanges, hasLength(1));
      final pieces = [
        for (final s in surfaces(mesh))
          for (final f in s.faces)
            CadSurface(s.props, points: s.points, faces: [f]),
      ];
      // A curved face is only known by having all its facets together.
      expect(problem(pieces), isNotNull);
      final split = [
        for (final s in surfaces(mesh))
          if (s.faces.length < 4)
            for (final f in s.faces)
              CadSurface(s.props, points: s.points, faces: [f])
          else ...[
            CadSurface(
              s.props,
              points: s.points,
              faces: s.faces.sublist(0, s.faces.length ~/ 4 * 2),
            ),
            CadSurface(
              s.props,
              points: s.points,
              faces: s.faces.sublist(s.faces.length ~/ 4 * 2),
            ),
          ],
      ];
      expect(recognizeSheetMetal(split).part!.flanges, hasLength(1));
    });

    test('the stretch nanoCAD uses unless told', () {
      final p = recognizeSheetMetal(surfaces(plate().mesh())).part!;
      expect((p.rule as KFactorRule).k, 0.4);
    });
  });

  group('refuses', () {
    final flat = plate().mesh();

    test('gaps and nothing at all', () {
      expect(problem([]), SheetRecognitionProblem.open);
      expect(problem(surfaces(flat).sublist(1)), SheetRecognitionProblem.open);
    });

    test('two solids', () {
      expect(
        problem([...surfaces(flat), ...surfaces(flat, at: askew)]),
        SheetRecognitionProblem.severalBodies,
      );
    });

    test('a ball', () {
      expect(
        problem(surfaces(meshSolid(sphereSolid(10)))),
        SheetRecognitionProblem.noSheet,
      );
    });

    /// A strip bent once, 40 deep: [plate]'s sheet with a flange.
    Solid angle() => extrude([
      const CadPolylineVertex(0, 0),
      CadPolylineVertex(50, 0, bulge: math.tan(quarter / 4)),
      const CadPolylineVertex(55, 5),
      const CadPolylineVertex(55, 40),
      const CadPolylineVertex(53, 40),
      CadPolylineVertex(53, 5, bulge: -math.tan(quarter / 4)),
      const CadPolylineVertex(50, 2),
      const CadPolylineVertex(0, 2),
    ], 40);

    test('what a sheet can\'t be bent or cut into', () {
      expect(recognizeSheetMetal(surfaces(meshSolid(angle()))).part, isNotNull);
      final top = frameAt(const CadVec3(20, 2.5, 20), const CadVec3(0, -1));
      final corner = frameAt(const CadVec3(40, 15, 20), const CadVec3(1, -1));
      final changed = {
        'a pocket': subtractSolids(angle(), cylinderSolid(4, 1.5, frame: top)),
        'a countersink': subtractSolids(angle(), coneSolid(5, 4, frame: top)),
        'a flange narrower than its bend': subtractSolids(
          angle(),
          boxSolid(
            10,
            60,
            10,
            frame: frameAt(
              const CadVec3(50, 5, -1),
              CadVec3.unitZ,
              const CadVec3(1, 0),
            ),
          ),
        ),
        'a flange that leaves its bend twice': subtractSolids(
          angle(),
          boxSolid(
            10,
            10,
            15,
            frame: frameAt(
              const CadVec3(50, 5, 15),
              const CadVec3(0, 1),
              CadVec3.unitZ,
            ),
          ),
        ),
        'a stud': uniteSolids(angle(), cylinderSolid(4, 1.5, frame: top)),
        'a hole in the bend': subtractSolids(
          angle(),
          cylinderSolid(1, 40, frame: corner),
        ),
      };
      changed.forEach((name, solid) {
        expect(
          problem(surfaces(meshSolid(solid))),
          name.contains('twice')
              ? SheetRecognitionProblem.ring
              : SheetRecognitionProblem.otherShape,
          reason: name,
        );
      });
    });

    test('a closed tube', () {
      Loop round(double inset, double r) {
        final b = math.tan(quarter / 4);
        final lo = inset, hi = 50 - inset;
        return [
          CadPolylineVertex(lo + r, lo),
          CadPolylineVertex(hi - r, lo, bulge: b),
          CadPolylineVertex(hi, lo + r),
          CadPolylineVertex(hi, hi - r, bulge: b),
          CadPolylineVertex(hi - r, hi),
          CadPolylineVertex(lo + r, hi, bulge: b),
          CadPolylineVertex(lo, hi - r),
          CadPolylineVertex(lo, lo + r, bulge: b),
        ];
      }

      expect(
        problem(
          surfaces(meshSolid(extrude(round(0, 5), 80, holes: [round(2, 3)]))),
        ),
        SheetRecognitionProblem.ring,
      );
    });

    test('and says why', () {
      expect(
        SheetRecognitionProblem.values.map((p) => p.reason).toSet(),
        hasLength(SheetRecognitionProblem.values.length),
      );
    });
  });
}
