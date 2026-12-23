import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;
const y = CadVec3(0, 1), z = CadVec3.unitZ;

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

  group('bends whose ends are not square', () {
    SheetMetalPart ended(
      BendEnd start,
      BendEnd end, {
      bool down = false,
      double angle = pi / 2,
      double? radius,
      bool unbent = false,
    }) => part(
      radius: radius,
      flanges: [
        SheetFlange(
          edge: 0,
          length: 20,
          startInset: 10,
          endInset: 10,
          angle: angle,
          down: down,
          unbent: unbent,
          bendStart: start,
          bendEnd: end,
        ),
      ],
    );

    const kinds = [
      BendEnd(overhang: 1.5),
      BendEnd(flare: 3),
      BendEnd(flare: -3),
      BendEnd(miter: 1),
      BendEnd(overhang: 1, flare: 2, miter: -0.5),
    ];

    test('either way, at any angle, and shown flat', () {
      for (final e in kinds) {
        for (final down in [false, true]) {
          for (final angle in [0.7, pi / 2, pi]) {
            check(
              ended(e, const BendEnd(overhang: 1), down: down, angle: angle),
            );
            check(ended(const BendEnd(), e, down: down, angle: angle));
          }
          final flat = check(ended(e, e, down: down, unbent: true));
          expect(count<PlaneSurface>(flat), flat.faces.length);
        }
      }
    });

    test('a cut by a plane is exact, and so is one that only sticks out', () {
      final cut = check(ended(const BendEnd(miter: 1), const BendEnd()));
      expect(count<BendEndSurface>(cut), 1);
      expect(cut.edges.where((e) => e.curve is CrossingCurve), isEmpty);
      // The inside edge is in the plane that leans by half a right angle.
      final inner = cut.edges
          .map((e) => e.curve)
          .whereType<EllipseCurve>()
          .firstWhere(
            (c) => !c.isCircle && (c.b - 2 * math.sqrt2).abs() < 1e-9,
          );
      expect(inner.x.cross(inner.y).x.abs(), closeTo(math.sqrt1_2, 1e-9));

      const out = BendEnd(overhang: 1.5);
      expect(count<BendEndSurface>(check(ended(out, out))), 0);
    });

    test('at the corners of a box they touch', () {
      const miter = BendEnd(miter: 1);
      check(
        part(
          flanges: [
            for (var i = 0; i < 4; i++)
              SheetFlange(
                edge: i,
                length: 20,
                bendStart: miter,
                bendEnd: miter,
              ),
          ],
        ),
      );
      // Too wide for that.
      const wide = BendEnd(flare: 3);
      expect(
        () => solidOfSheetMetal(
          part(
            flanges: [
              for (var i = 0; i < 4; i++)
                SheetFlange(
                  edge: i,
                  length: 20,
                  bendStart: wide,
                  bendEnd: wide,
                ),
            ],
          ),
        ),
        refuses('Two pieces of the folded part run into each other.'),
      );
    });

    // Walls that touch at the corner, with lips that meet at a mitre there.
    SheetMetalPart plinth(double flare, {int walls = 2}) {
      const wall = BendEnd(flare: 2);
      final lip = BendEnd(flare: flare);
      return SheetMetalPart(
        outline: rectangleLoop(0, 0, 300, 200),
        thickness: 3,
        radius: 2,
        flanges: [
          for (var i = 0; i < walls; i++)
            SheetFlange(
              edge: i,
              length: 80,
              bendStart: wall,
              bendEnd: wall,
              flanges: [
                SheetFlange(
                  edge: 2,
                  length: 38,
                  down: true,
                  startMiter: -pi / 4,
                  endMiter: -pi / 4,
                  bendStart: lip,
                  bendEnd: lip,
                ),
              ],
            ),
        ],
      );
    }

    test('lips that overlap by a sliver at a mitre are joined', () {
      for (final flare in [0.0, 1.0, 2.0, 3.0]) {
        final s = check(plinth(flare));
        expect(selfCrossing(s), isNull);
      }
      // All the way round.
      check(plinth(2, walls: 4));
      // More than that is a mistake.
      expect(
        () => solidOfSheetMetal(plinth(9)),
        refuses('Two pieces of the folded part run into each other.'),
      );
    });

    test('and so are ones further out', () {
      SheetMetalPart nested(double flare) {
        final end = BendEnd(flare: flare);
        return part(
          flanges: [
            SheetFlange(
              edge: 0,
              length: 40,
              flanges: [
                for (final edge in [1, 2])
                  SheetFlange(
                    edge: edge,
                    length: 12,
                    bendStart: end,
                    bendEnd: end,
                  ),
              ],
            ),
          ],
        );
      }

      expect(selfCrossing(check(nested(2.3))), isNull);
      expect(
        () => solidOfSheetMetal(nested(4)),
        refuses('Two pieces of the folded part run into each other.'),
      );
    });

    test('without a radius only square ones', () {
      expect(
        () => solidOfSheetMetal(
          ended(const BendEnd(flare: 3), const BendEnd(), radius: 0),
        ),
        refuses(
          'A bend without a radius can\'t be made into a solid unless its '
          'ends are square.',
        ),
      );
      // There is nothing to cut on the inside of a sharp bend.
      check(ended(const BendEnd(miter: 1), const BendEnd(), radius: 0));
    });

    test('can be moved, cut, seen and exported', () {
      final s = check(
        ended(const BendEnd(flare: 3), const BendEnd(miter: 1, overhang: 1)),
      );
      final ends = [
        for (final f in s.faces)
          if (f.surface is BendEndSurface) f,
      ];
      expect(ends, hasLength(2));
      final m = turnAbout(const CadVec3(5, 0), const CadVec3(1, 2, 3), 1);
      for (final f in ends) {
        final surface = f.surface as BendEndSurface;
        for (final u in f.uses) {
          final p = u.at(0.3);
          expect(surface.distance(p).abs(), lessThan(1e-9));
          expect(
            (surface.fromChart(surface.toChart(p)) - p).length,
            lessThan(1e-9),
          );
          final there = surface.moved(m), q = m.movePoint(p);
          expect(there.distance(q).abs(), lessThan(1e-9));
          expect(
            (there.normal(q) - m.moveVector(surface.normal(p))).length,
            lessThan(1e-9),
          );
        }
        // On its axis it has no slope of its own.
        final o = surface.frame.origin;
        expect(surface.normal(o), surface.frame.z);
        expect(surface.distance(o), 0);
      }

      double volume(Solid s) => meshSolid(s, tolerance: 0.002).volume;
      final hole = cylinderSolid(
        1,
        40,
        frame: frameAt(
          ends.first.uses.first.at(0.5) + const CadVec3(0, -20, 0.5),
          y,
        ),
      );
      final whole = volume(s);
      expect(
        volume(subtractSolids(s, hole)) + volume(intersectSolids(s, hole)),
        closeTo(whole, 1e-4 * whole),
      );

      expect(faceOutlines(s, const CadVec3(1, 2, 3)), isNotEmpty);
      // A bar along the outside of the bend, past both of its ends.
      final barred = uniteSolids(
        s,
        boxSolid(120, 5, 3.9, frame: frameAt(const CadVec3(-10, -6, -3), z)),
      );
      final inner = barred.edges.firstWhere(
        (e) =>
            e.curve is LineCurve &&
            (e.middle.z - 0.9).abs() < 1e-6 &&
            (e.middle.y + math.sqrt(16 - 3.1 * 3.1)).abs() < 1e-6,
      );
      expect(
        () => filletEdges(barred, [inner], 0.2),
        refuses(
          'An inner edge that ends at the end of a bend cannot be blended.',
        ),
      );

      final step = encodeStep([(name: 'part', solid: s)]);
      expect('RATIONAL_B_SPLINE_SURFACE('.allMatches(step), hasLength(2));
    });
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

    for (final section in BeadSection.values) {
      test('beads, ${section.name}', () {
        for (final down in [false, true]) {
          for (final radius in [0.0, 1.0]) {
            final straight = check(
              part(
                radius: radius,
                forms: [
                  SheetBead.straight(
                    x: 50,
                    y: 30,
                    length: 60,
                    width: 16,
                    rotation: 0.3,
                    section: section,
                    depth: 4,
                    angle: 1,
                    down: down,
                  ),
                ],
              ),
            );
            final top = down ? 2 - 5.0 : 5.0;
            expect(straight.locate(CadVec3(50, 30, top)), Containment.inside);
            for (final corner in [0.0, 12.0]) {
              check(
                part(
                  radius: radius,
                  forms: [
                    SheetBead(
                      path: [
                        v(12, 48),
                        v(12, 14),
                        v(60, 14),
                        v(80, 14, 1),
                        v(80, 40),
                        v(50, 40),
                      ],
                      width: 12,
                      section: section,
                      depth: 3,
                      angle: 1.2,
                      cornerRadius: corner,
                      down: down,
                    ),
                  ],
                ),
              );
            }
          }
        }
      });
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
