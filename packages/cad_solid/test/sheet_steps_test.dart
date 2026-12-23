import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const quarter = math.pi / 2;

/// Somewhere askew.
final askew = frameAt(
  const CadVec3(1200, -340, 75),
  const CadVec3(1, 2, 3),
  const CadVec3(3, 1, -2),
);

const props = CadEntityProps();

CadVec3 at(double x, double y, double z) => askew.movePoint(CadVec3(x, y, z));

CadLine line(CadVec3 a, CadVec3 b) => CadLine(props, start: a, end: b);

/// A circle in the plan, or part of one.
CadEllipse round(CadVec3 center, double radius, CadVec3 axis) => CadEllipse(
  props,
  center: center,
  majorAxis: axis.orthogonal * radius,
  ratio: 1,
  normal: axis,
);

extension on CadVec3 {
  /// Some direction square to this one.
  CadVec3 get orthogonal {
    final other = cross(const CadVec3(0, 0, 1));
    return other * (1 / other.length);
  }
}

/// The sides of a hole in a plate, at the height [z].
List<CadLine> sides(List<(double, double)> corners, double z) => [
  for (final (i, (x, y)) in corners.indexed)
    line(at(x, y, z), () {
      final (x2, y2) = corners[(i + 1) % corners.length];
      return at(x2, y2, z);
    }()),
];

List<(double, double)> box(double x, double y, double w, double h) => [
  (x, y),
  (x + w, y),
  (x + w, y + h),
  (x, y + h),
];

CadFeature step(
  String name,
  CadFeatureKind kind, {
  List<CadEntity> edges = const [],
  Map<String, double> sizes = const {},
}) => CadFeature(
  name: name,
  kind: kind,
  edges: edges,
  sizes: [for (final s in sizes.entries) CadFeatureSize(s.key, s.value)],
);

const bend = CadFeatureKind.bend, cutout = CadFeatureKind.cutout;

/// A plate 100 by 60 and 2 thick with an upstand on two of its sides, which
/// turn about lines 3 above its top, and what is asked for.
SheetMetalPart plate({
  List<Loop> holes = const [],
  List<double> lengths = const [20, 30],
}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  radius: 3,
  holes: holes,
  flanges: [
    for (final (i, length) in lengths.indexed)
      SheetFlange(edge: i * 2, angle: quarter, length: length),
  ],
);

final x = askew.moveVector(const CadVec3(1, 0, 0));
final z = askew.moveVector(const CadVec3(0, 0, 1));

/// The arc at an end of the bend along the front side, and of the back one.
final front = round(at(0, 0, 5), 3, x);
final back = round(at(0, 60, 5), 5, x);

void main() {
  List<SheetStepMatch> match(SheetMetalPart part, List<CadFeature> history) =>
      matchSheetHistory(part, askew, history);

  test('bends by their arcs, however the steps are ordered', () {
    final sheet = step('Sheet metal', CadFeatureKind.sheet);
    final found = match(plate(), [
      sheet,
      step('Bend (3)', bend, edges: [back]),
      step('Bend (2)', bend, edges: [front]),
    ]);
    expect(found, hasLength(3));
    expect(found[0].feature, same(sheet));
    expect(found[0].isEmpty, isTrue);
    expect(found[1].flanges, [
      [1],
    ]);
    expect(found[2].flanges, [
      [0],
    ]);
  });

  test('two bends of one step', () {
    final found = match(plate(), [
      step('Bend', bend, edges: [front, back]),
    ]);
    expect(found.single.flanges, [
      [0],
      [1],
    ]);
  });

  test('a flange on a flange', () {
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      radius: 3,
      flanges: const [
        SheetFlange(
          edge: 0,
          angle: quarter,
          length: 20,
          flanges: [SheetFlange(edge: 2, angle: quarter, length: 10)],
        ),
      ],
    );
    final found = match(part, [
      step('Bend', bend, edges: [front]),
      step('Bend (2)', bend),
    ]);
    expect(found[0].flanges, [
      [0],
    ]);
    expect(found[1].flanges, [
      [0, 0],
    ]);
  });

  test('bends without their arcs by size, or by where they start', () {
    // The length there leaves out the 5 mm that the bend takes.
    final sized = match(plate(), [
      step('A', bend, sizes: {'Radius': 3, 'Length': 25}),
      step('B', bend, sizes: {'Radius': 3, 'Length': 15}),
      step('C', bend),
    ]);
    expect(sized[0].flanges, [
      [1],
    ]);
    expect(sized[1].flanges, [
      [0],
    ]);
    expect(sized[2].isEmpty, isTrue);

    final lined = match(plate(), [
      step('A', bend, edges: [line(at(0, 60, 2), at(100, 60, 2))]),
      // Not along a bend, and no length at all.
      step(
        'B',
        bend,
        edges: [
          line(at(0, 0, 2), at(0, 60, 2)),
          line(at(0, 0, 2), at(0, 0, 2)),
          const CadPoint(props, position: CadVec3.zero),
        ],
      ),
      step('C', bend),
    ]);
    expect(lined[0].flanges, [
      [1],
    ]);
    expect(lined[1].isEmpty, isTrue);
    expect(lined[2].isEmpty, isTrue);
    // Two steps have nothing, so it isn't known which made this one.
    expect(lined[3].feature, isNull);
    expect(lined[3].flanges, [
      [0],
    ]);
  });

  test('holes by their corners and centres, on either face', () {
    final found = match(
      plate(
        holes: [
          rectangleLoop(10, 10, 12, 8),
          circleLoop(50, 30, 4),
          circleLoop(70, 30, 4),
        ],
      ),
      [
        step('Bend', bend, edges: [front, back]),
        step('Cutout', cutout, edges: sides(box(10, 10, 12, 8), 2)),
        step('Cutout (2)', cutout, edges: [round(at(50, 30, 0), 4, z)]),
        step(
          'Pattern',
          CadFeatureKind.pattern,
          edges: [
            const CadPoint(props, position: CadVec3.zero),
            round(at(70, 30, 2), 4, z),
          ],
        ),
        step('Fillet', CadFeatureKind.fillet),
      ],
    );
    expect(found, hasLength(5));
    expect(
      [for (final f in found) f.holes.map((h) => h.$2).toList()],
      [
        isEmpty,
        [0],
        [1],
        [2],
        isEmpty,
      ],
    );
    expect(found[1].holes.single.$1, isEmpty);
  });

  test('a hole whose corners were rounded later, by its sides', () {
    // 2 mm round corners.
    final bulge = math.tan(quarter / 4);
    final found = match(
      plate(
        lengths: const [],
        holes: [
          [
            const CadPolylineVertex(22, 20),
            CadPolylineVertex(38, 20, bulge: bulge),
            const CadPolylineVertex(40, 22),
            CadPolylineVertex(40, 28, bulge: bulge),
            const CadPolylineVertex(38, 30),
            CadPolylineVertex(22, 30, bulge: bulge),
            const CadPolylineVertex(20, 28),
            CadPolylineVertex(20, 22, bulge: bulge),
          ],
          rectangleLoop(60, 10, 5, 5),
        ],
      ),
      [
        step(
          'Cutout',
          cutout,
          edges: [
            line(at(1, 1, 0), at(1, 1, 0)),
            ...sides(box(20, 20, 20, 10), 2),
          ],
        ),
        step('Cutout (2)', cutout),
      ],
    );
    expect(found[0].holes.single.$2, 0);
    // The only step with nothing made the only hole left.
    expect(found[1].holes.single.$2, 1);
    expect(found, hasLength(2));
  });

  test('a jog is one flange', () {
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      radius: 3,
      flanges: const [
        SheetFlange(edge: 0, angle: quarter, length: 20, jog: 15),
      ],
    );
    expect(match(part, const []).single.flanges, [
      [0],
    ]);
  });

  test('says what no step made', () {
    final found = match(plate(holes: [circleLoop(50, 30, 4)]), const []);
    expect(found.single.feature, isNull);
    expect(found.single.flanges, hasLength(2));
    expect(found.single.holes, hasLength(1));
    expect(match(plate(lengths: const []), const []), isEmpty);
  });

  group('a history', () {
    /// The arc at an end of the bend that leads to the piece at [path].
    CadEllipse arc(SheetMetalPart part, List<int> path) {
      var piece = part.folded();
      late FoldedBend last;
      for (final i in path) {
        last = piece.bends.values.firstWhere((b) => b.flange == i);
        piece = last.beyond;
      }
      final center = last.from.at(0, 0, part.thickness + last.radius);
      return round(
        askew.movePoint(center),
        last.radius,
        askew.moveVector(last.from.x),
      );
    }

    /// A tray whose two walls have a lip each.
    final lips = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      radius: 3,
      flanges: [
        for (final edge in [0, 2])
          SheetFlange(
            edge: edge,
            angle: quarter,
            length: 30,
            flanges: const [SheetFlange(edge: 2, angle: quarter, length: 12)],
          ),
      ],
    );

    test('has the steps by name, in order, with their sizes', () {
      final part = plate(
        holes: [rectangleLoop(10, 10, 12, 8), circleLoop(50, 30, 4)],
      );
      final h = sheetHistoryFrom(part, askew, [
        step('Sheet metal', CadFeatureKind.sheet, sizes: {'Thickness': 2}),
        step('Cutout', cutout, edges: sides(box(10, 10, 12, 8), 2)),
        CadFeature(
          name: 'Bend',
          kind: bend,
          edges: [front, back],
          sizes: const [
            CadFeatureSize('Radius', 3, expression: 't + 1'),
            CadFeatureSize('Angle', 90),
          ],
        ),
        step('Fillet', CadFeatureKind.fillet, sizes: {'Radius': 1}),
        step('Cutout (2)', cutout, edges: [round(at(50, 30, 0), 4, z)]),
      ]);
      expect(
        [for (final s in h.steps) s.name],
        ['Sheet metal', 'Cutout', 'Bend', 'Bend', 'Fillet', 'Cutout (2)'],
      );
      expect(h.steps[0].sizes.single.value, 2);
      expect(h.steps[1].group, isNull);
      final [_, _, one, two, fillet, _] = h.steps;
      expect(one.group, isNotNull);
      expect(two.group, one.group);
      expect(h.run(two.id), [one, two]);
      expect(one.sizes.first.expression, 't + 1');
      expect(one.sizes.last.expression, isNull);
      expect(two.sizes, isEmpty);
      expect((fillet.shape as OtherShape).type, 'fillet');
      expect(fillet.sizes.single.value, 1);
      final made = SheetHistory.fromJson(h.toJson()).build();
      expect(made.errors, isEmpty);
      expect(made.part.mesh().volume, closeTo(part.mesh().volume, 1e-6));
    });

    test('measures a length as the step does', () {
      SheetFlange flange(double angle, double length, double typed) {
        final part = SheetMetalPart(
          outline: rectangleLoop(0, 0, 100, 60),
          thickness: 2,
          radius: 3,
          flanges: [SheetFlange(edge: 0, angle: angle, length: length)],
        );
        final h = sheetHistoryFrom(part, askew, [
          step('Bend', bend, sizes: {'Length': typed}),
        ]);
        final made = h.build().part;
        expect(made.mesh().volume, closeTo(part.mesh().volume, 1e-6));
        return made.flanges.single;
      }

      final square = flange(quarter, 30, 25);
      expect(square.measure, FlangeLength.tangent);
      expect(square.length, 25);
      expect(flange(quarter * 1.5, 30, 25).length, 25);
      final inside = flange(quarter, 30, 28);
      expect((inside.measure, inside.length), (FlangeLength.inside, 28));
      expect(flange(quarter, 30, 30).measure, FlangeLength.outside);
      // One that fits nothing stays as it is.
      expect(flange(quarter, 30, 27).length, 30);
    });

    test('gives a radius, an angle and a K-factor as the step does', () {
      final part = SheetMetalPart(
        outline: rectangleLoop(0, 0, 100, 60),
        thickness: 2,
        rule: const KFactorRule(0.4),
        flanges: const [
          SheetFlange(edge: 0, angle: math.pi / 3, length: 30, radius: 3),
        ],
      );
      SheetFlange flange(Map<String, double> sizes) {
        final h = sheetHistoryFrom(part, askew, [
          step('Bend', bend, sizes: sizes),
        ]);
        return h.build().part.flanges.single;
      }

      final f = flange({'Radius': 5, 'Angle': 120, 'K-factor': 0.45});
      expect((f.radius, f.radiusOutside), (5, true));
      expect(f.angleIncluded, isTrue);
      expect(f.shownAngle, closeTo(2 * math.pi / 3, 1e-9));
      expect(f.angle, closeTo(math.pi / 3, 1e-12));
      expect(f.kFactor, 0.45);
      final same = flange({'Radius': 3, 'Angle': 60, 'K-factor': 0.4});
      expect(same.toJson(), part.flanges.single.toJson());
    });

    test('of a part with none of its own', () {
      final part = plate(holes: [circleLoop(50, 30, 4)]);
      final h = sheetHistoryFrom(part, askew, const []);
      expect(h.steps, hasLength(4));
      expect(h.steps.map((s) => '${s.name}${s.group ?? ''}').join(), isEmpty);
      expect(h.build().part.toJson(), part.toJson());
    });

    test('waits for the piece that a step is on', () {
      final h = sheetHistoryFrom(lips, askew, [
        step(
          'Lips',
          bend,
          edges: [
            arc(lips, [0, 0]),
            arc(lips, [1, 0]),
          ],
        ),
        step(
          'Walls',
          bend,
          edges: [
            arc(lips, [1]),
            arc(lips, [0]),
          ],
        ),
      ]);
      expect(
        [for (final s in h.steps) s.name],
        ['', 'Walls', 'Walls', 'Lips', 'Lips'],
      );
      expect(h.build().part.mesh().volume, lips.mesh().volume);
    });

    test('a step that made a piece and what is on it', () {
      final h = sheetHistoryFrom(lips, askew, [
        step(
          'All',
          bend,
          edges: [
            for (final path in [
              [0, 0],
              [0],
              [1, 0],
              [1],
            ])
              arc(lips, path),
          ],
        ),
      ]);
      expect(h.run(h.steps.last.id), hasLength(4));
      expect(h.build().errors, isEmpty);
    });

    test('splits a step when two of them need each other', () {
      final h = sheetHistoryFrom(lips, askew, [
        step(
          'A',
          bend,
          edges: [
            arc(lips, [0]),
            arc(lips, [1, 0]),
          ],
          sizes: {'Radius': 3},
        ),
        step(
          'B',
          bend,
          edges: [
            arc(lips, [1]),
            arc(lips, [0, 0]),
          ],
        ),
      ]);
      expect([for (final s in h.steps) s.name], ['', 'A', 'B', 'B', 'A']);
      expect(h.steps[1].sizes, hasLength(1));
      expect(h.steps[4].sizes, isEmpty);
      expect(h.build().part.mesh().volume, lips.mesh().volume);
    });
  });
}
