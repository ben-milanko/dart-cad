import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;

CadPolylineVertex v(double x, double y, [double bulge = 0]) =>
    CadPolylineVertex(x, y, bulge: bulge);

Matcher refuses(String words) =>
    throwsA(isA<SolidException>().having((e) => e.message, 'message', words));

void main() {
  final base = rectangleLoop(0, 0, 100, 60);
  SheetMetalPart part({
    double? radius,
    List<Loop> holes = const [],
    List<SheetForm> forms = const [],
    List<SheetFlange> flanges = const [],
  }) => SheetMetalPart(
    outline: base,
    thickness: 2,
    radius: radius,
    holes: holes,
    forms: forms,
    flanges: flanges,
  );

  /// The solid of [part], after comparing it with the part's own mesh.
  Solid check(SheetMetalPart part) {
    final s = solidOfSheetMetal(part);
    expect(s.problems(), isEmpty);
    expect(s.lumps, hasLength(1));
    final mesh = meshSolid(s, tolerance: 0.002, angle: 0.06);
    expect(mesh.isClosed, isTrue);
    final volume = part.mesh(tolerance: 0.002).volume;
    expect(mesh.volume, closeTo(volume, 5e-4 * volume));
    return s;
  }

  int count<T extends Surface>(Solid s) =>
      s.faces.where((f) => f.surface is T).length;

  test('a plate with holes and a round corner', () {
    final s = check(
      SheetMetalPart(
        outline: [v(0, 0), v(100, 0), v(100, 40), v(80, 40, 1), v(50, 40)],
        thickness: 2,
        holes: [circleLoop(20, 5, 3), rectangleLoop(60, 10, 10, 10)],
      ),
    );
    expect(count<CylinderSurface>(s), 3);
    // An arc of more than half a turn is two faces, and the bend after it
    // still finds its side.
    final t = check(
      SheetMetalPart(
        outline: [v(0, 0), v(100, 0), v(100, 40), v(80, 40, 2), v(50, 40)],
        thickness: 2,
        flanges: const [SheetFlange(edge: 4, length: 15)],
      ),
    );
    expect(count<CylinderSurface>(t), 4);
  });

  test('bends are round and holes in flanges go along', () {
    final s = check(
      part(
        flanges: [
          SheetFlange(edge: 0, length: 20, holes: [circleLoop(50, 8, 3)]),
        ],
      ),
    );
    final bends = [
      for (final f in s.faces)
        if (f.surface case final CylinderSurface c) c.radius,
    ]..sort();
    expect(bends, [2, 3, 3, 4]);
    // Bent up from the bottom edge: the hole is 8 up the flat part, which
    // starts 4 above the ground.
    expect(s.locate(const CadVec3(50, -3, 12)), Containment.outside);
    expect(s.locate(const CadVec3(56, -3, 12)), Containment.inside);
  });

  test('a flange with its own shape and a sketched hole', () {
    final s = check(
      part(
        flanges: [
          SheetFlange(
            edge: 0,
            length: 20,
            outline: [v(0, 0), v(100, 0), v(100, 12), v(60, 20), v(0, 20)],
            sketch: Sketch.fromLoops([circleLoop(50, 8, 3)]),
          ),
        ],
      ),
    );
    expect(s.locate(const CadVec3(50, -3, 12)), Containment.outside);
    expect(s.locate(const CadVec3(56, -3, 12)), Containment.inside);
  });

  test('bends whose ends are not square are refused', () {
    for (final end in const [
      BendEnd(overhang: 2),
      BendEnd(flare: 3),
      BendEnd(miter: 1),
    ]) {
      final flange = SheetFlange(
        edge: 0,
        length: 20,
        startInset: 10,
        endInset: 10,
        bendEnd: end,
      );
      expect(
        () => solidOfSheetMetal(part(flanges: [flange])),
        refuses(
          'A bend whose ends aren\'t square can\'t be made into a solid '
          'yet.',
        ),
      );
    }
    check(
      part(
        flanges: const [SheetFlange(edge: 0, length: 20, bendEnd: BendEnd())],
      ),
    );
  });

  test('sharp bends, both ways', () {
    final s = check(
      part(
        radius: 0,
        flanges: const [
          SheetFlange(edge: 0, length: 20),
          SheetFlange(edge: 2, length: 20, down: true),
        ],
      ),
    );
    expect(count<CylinderSurface>(s), 2);
  });

  test('flanges on flanges, shown flat, reliefs and miters', () {
    check(
      part(
        flanges: const [
          SheetFlange(
            edge: 0,
            length: 25,
            angle: 1.2,
            startInset: 10,
            endInset: 15,
            relief: BendRelief(shape: ReliefShape.obround),
            startMiter: 0.3,
            flanges: [SheetFlange(edge: 2, length: 12, down: true)],
          ),
          SheetFlange(edge: 1, length: 20, unbent: true),
        ],
      ),
    );
  });

  test('hems, open and closed', () {
    for (final radius in [0.5, 0.0]) {
      final s = check(
        part(
          radius: radius,
          flanges: const [
            SheetFlange(
              edge: 1,
              length: 10,
              angle: pi,
              measure: FlangeLength.tangent,
            ),
          ],
        ),
      );
      expect(selfCrossing(s), isNull);
    }
  });

  test('a box with closed corners, and a jog', () {
    for (final style in CornerStyle.values) {
      check(
        part(
          flanges: [
            for (var i = 0; i < 4; i++)
              SheetFlange(
                edge: i,
                length: 20,
                position: FlangePosition.materialInside,
                endCorner: CornerJoint(style: style, gap: 0.2),
              ),
          ],
        ),
      );
    }
    check(
      part().addJog(const SheetFlange(edge: 1, length: 20, jog: 10, angle: 1)),
    );
  });

  group('stamps and louvres', () {
    for (final down in [false, true]) {
      for (final angle in [0.8, pi / 2]) {
        final name = '${down ? 'down' : 'up'} at ${angle.toStringAsFixed(1)}';
        test(name, () {
          final round = check(
            part(
              forms: [
                SheetStamp(
                  outline: rectangleLoop(20, 15, 50, 30),
                  depth: 8,
                  angle: angle,
                  cornerRadius: 12,
                  down: down,
                ),
              ],
            ),
          );
          expect(count<TorusSurface>(round), 16);
          final sharp = check(
            part(
              radius: 0,
              forms: [
                SheetStamp(
                  outline: rectangleLoop(20, 15, 50, 30),
                  depth: 8,
                  angle: angle,
                  down: down,
                ),
              ],
            ),
          );
          expect(count<TorusSurface>(sharp), 0);
          final open = check(
            part(
              forms: [
                SheetStamp(
                  outline: circleLoop(50, 30, 15),
                  depth: 8,
                  angle: angle,
                  open: true,
                  down: down,
                ),
              ],
            ),
          );
          final z = down ? -1.0 : 3.0;
          expect(open.locate(CadVec3(50, 30, z)), Containment.outside);
          final vents = check(
            part(
              radius: 1,
              forms: [
                for (final y in [15.0, 40.0])
                  SheetLouvre(
                    x: 50,
                    y: y,
                    length: 60,
                    width: 14,
                    depth: 6,
                    angle: angle,
                    rotation: 0.1,
                    down: down,
                    cornerRadius: y < 20 ? 0 : 8,
                  ),
              ],
            ),
          );
          final up = down ? 2 - 7.0 : 7.0;
          expect(vents.locate(CadVec3(50, 40, up)), Containment.inside);
        });
      }
    }

    test('without room', () {
      expect(
        () => solidOfSheetMetal(
          part(
            forms: [SheetStamp(outline: rectangleLoop(20, 15, 6, 6), depth: 8)],
          ),
        ),
        throwsA(isA<SheetMetalException>()),
      );
      expect(
        () => solidOfSheetMetal(
          part(
            forms: [
              SheetStamp(
                outline: rectangleLoop(20, 15, 30, 30),
                depth: 8,
                angle: 2,
              ),
            ],
          ),
        ),
        throwsA(isA<SheetMetalException>()),
      );
    });
  });

  test('works with the rest of the engine', () {
    final s = check(part(flanges: const [SheetFlange(edge: 0, length: 20)]));
    final drill = cylinderSolid(
      2,
      40,
      frame: frameAt(const CadVec3(50, 10, 10), const CadVec3(0, -1)),
    );
    final drilled = subtractSolids(s, drill);
    expect(drilled.faces.length, s.faces.length + 2);
    expect(
      encodeStep([(name: 'angle', solid: s)]),
      contains('CYLINDRICAL_SURFACE('),
    );
  });

  group('refuses', () {
    test('a hole over the edge', () {
      expect(
        () => solidOfSheetMetal(part(holes: [circleLoop(0, 20, 5)])),
        refuses('Two outlines cross.'),
      );
    });

    test('a flange that goes through the part', () {
      final curled = part(
        flanges: const [
          SheetFlange(
            edge: 0,
            length: 20,
            flanges: [
              SheetFlange(
                edge: 2,
                length: 20,
                flanges: [SheetFlange(edge: 2, length: 40)],
              ),
            ],
          ),
        ],
      );
      expect(
        () => solidOfSheetMetal(curled),
        refuses('Two pieces of the folded part run into each other.'),
      );
    });
  });
}
