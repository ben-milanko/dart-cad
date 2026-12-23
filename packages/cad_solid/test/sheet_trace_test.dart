import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

import 'sheet_recognize_test.dart' show askew, quarter, surfaces;

/// A plate with a flange that goes up and has one of its own going back down,
/// and another that goes down at a slant.
final part = SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  radius: 3,
  rule: const KFactorRule(0.4),
  holes: [circleLoop(30, 30, 5)],
  flanges: [
    SheetFlange(
      edge: 1,
      length: 40,
      measure: FlangeLength.tangent,
      holes: [circleLoop(20, 15, 3)],
      flanges: const [
        SheetFlange(
          edge: 2,
          length: 15,
          measure: FlangeLength.tangent,
          down: true,
        ),
      ],
    ),
    const SheetFlange(
      edge: 3,
      length: 25,
      measure: FlangeLength.tangent,
      angle: math.pi / 3,
      down: true,
    ),
  ],
);

SheetMetalPart unbent(SheetMetalPart part) {
  List<SheetFlange> flat(List<SheetFlange> flanges) => [
    for (final f in flanges) f.copyWith(unbent: true, flanges: flat(f.flanges)),
  ];
  return part.copyWith(flanges: flat(part.flanges));
}

const still = Frame3(
  CadVec3.zero,
  CadVec3(1, 0, 0),
  CadVec3(0, 1, 0),
  CadVec3(0, 0, 1),
);

/// The bend at [path] in [part], and its piece's frame.
FoldedBend bendAt(SheetMetalPart part, List<int> path) {
  var piece = part.folded();
  late FoldedBend bend;
  for (final i in path) {
    bend = piece.bends.values.firstWhere((b) => b.flange == i);
    piece = bend.beyond;
  }
  return bend;
}

/// A step that made the bends at [paths], with the edges that were picked for
/// it, on the pieces beyond the bends with [inward]. The part is at [at].
CadFeature step(
  List<List<int>> paths, {
  Frame3 at = still,
  double angle = 90,
  double radius = 3,
  double displacement = 0,
  bool inward = false,
}) => CadFeature(
  name: 'Bend $paths',
  kind: CadFeatureKind.bend,
  edges: [
    for (final path in paths)
      () {
        final b = bendAt(part, path);
        CadVec3 end(double x) => at.movePoint(
          inward
              ? b.beyond.frame.at(x, -displacement, b.down ? 0 : part.thickness)
              : b.from.at(x, displacement, b.down ? 0 : part.thickness),
        );
        return CadLine(
          const CadEntityProps(),
          start: end(0),
          end: end(b.width),
        );
      }(),
  ],
  sizes: [
    CadFeatureSize('Radius', radius),
    CadFeatureSize('Angle', angle),
    CadFeatureSize('Displacement', displacement),
  ],
);

CadFeature plain(CadFeatureKind kind, [List<CadEntity> edges = const []]) =>
    CadFeature(name: kind.name, kind: kind, edges: edges, sizes: const []);

List<CadFeature> steps({
  Frame3 at = still,
  double radius = 3,
  double displacement = 0,
}) => [
  plain(CadFeatureKind.sheet),
  step(
    [
      [0],
    ],
    at: at,
    radius: radius,
    displacement: displacement,
  ),
  step(
    [
      [1],
    ],
    at: at,
    angle: 60,
    radius: radius,
    displacement: displacement,
  ),
  step(
    [
      [0, 0],
    ],
    at: at,
    radius: radius,
    displacement: displacement,
  ),
  plain(CadFeatureKind.flatten),
];

SheetRecognition flatFound(List<CadFeature> history) {
  final found = recognizeSheetMetal(
    surfaces(unbent(part).mesh(), at: askew),
    rule: part.rule,
    history: history,
  );
  expect(found.problem, isNull);
  return found;
}

void main() {
  /// Whether [found] is [part] as it was unfolded, and folds as it did.
  void check(SheetRecognition found, List<CadFeature> history) {
    final again = found.part!;
    final flat = unbent(part).mesh();
    expect(again.mesh().volume, closeTo(flat.volume, 1e-6 * flat.volume));
    final made = sheetHistoryFrom(again, found.frame!, history);
    expect(
      made.build().part.mesh().volume,
      closeTo(flat.volume, 1e-6 * flat.volume),
    );
    final unfold = made.steps.singleWhere((s) => s.shape is UnfoldShape);
    final folded = made.suppress(unfold.id, true).build().part;
    final (lo, hi) = folded.mesh().bounds;
    final (lo2, hi2) = part.mesh().bounds;
    expect(folded.mesh().volume, closeTo(part.mesh().volume, 0.5));
    final size = [hi.x - lo.x, hi.y - lo.y, hi.z - lo.z]..sort();
    final was = [hi2.x - lo2.x, hi2.y - lo2.y, hi2.z - lo2.z]..sort();
    for (var i = 0; i < 3; i++) {
      expect(size[i], closeTo(was[i], 0.05));
    }
  }

  group('an unfolded part', () {
    test('gets its flanges back from its history', () {
      final history = steps(at: askew);
      final found = flatFound(history);
      expect(found.part!.flanges, hasLength(2));
      check(found, history);
      final matches = matchSheetHistory(found.part!, found.frame!, history);
      expect(
        [for (final m in matches) m.flanges.length],
        [
          ...[0, 1, 1, 1, 0],
          // The holes, which no step made.
          0,
        ],
      );
    });

    test('that was moved along itself', () {
      final by = askew.moveVector(const CadVec3(12, -7, 0));
      final history = steps(
        at: Frame3(askew.origin + by, askew.x, askew.y, askew.z),
      );
      check(flatFound(history), history);
    });

    test('that was turned over', () {
      final history = steps();
      check(flatFound(history), history);
    });

    test('whose radius is that of the outside', () {
      final history = steps(at: askew, radius: 5);
      check(flatFound(history), history);
    });

    test('whose bends were moved out', () {
      final history = steps(at: askew, displacement: 4);
      check(flatFound(history), history);
    });

    test('whose history starts from another piece', () {
      // That piece stays where it is.
      final flat = unbent(part);
      final at = askew
          .moveFrame(flat.frameAt([0]))
          .moveFrame(part.frameAt([0]).inverse);
      final all = steps(at: at);
      final first = step(
        [
          [0],
        ],
        at: at,
        inward: true,
      );
      final history = [all[0], all[3], first, all[2], all[4]];
      final found = flatFound(history);
      check(found, history);
      expect(loopArea(found.part!.outline).abs(), closeTo(40 * 60, 1e-3));
    });

    test('stays a plate without the steps that bent it', () {
      final all = steps(at: askew);
      final far = CadLine(
        const CadEntityProps(),
        start: const CadVec3(0, 0, 9000),
        end: const CadVec3(10, 0, 9000),
      );
      CadFeature changed(
        CadFeature s, {
        List<CadEntity>? edges,
        Map<String, double> sizes = const {},
      }) => CadFeature(
        name: s.name,
        kind: s.kind,
        edges: edges ?? s.edges,
        sizes: [for (final e in sizes.entries) CadFeatureSize(e.key, e.value)],
      );
      for (final history in [
        // One is missing.
        [all[0], all[1], all[2]],
        [
          all[1],
          changed(all[2], edges: [far]),
          all[3],
        ],
        // Not the edges that it bent.
        [
          for (final s in all.sublist(1, 4))
            changed(s, edges: const [], sizes: {'Radius': 3, 'Angle': 90}),
        ],
        // With sizes that can't be.
        [
          for (final s in all.sublist(1, 4))
            changed(s, sizes: {'Radius': 3, 'Angle': 180}),
        ],
        [
          for (final s in all.sublist(1, 4)) changed(s, sizes: {'Angle': 90}),
        ],
        [
          for (final s in all.sublist(1, 4))
            changed(s, sizes: {'Radius': 9, 'Angle': 90}),
        ],
        // Edges that stand up.
        [
          for (final s in all.sublist(1, 4))
            CadFeature(
              name: s.name,
              kind: s.kind,
              edges: [
                CadLine(
                  const CadEntityProps(),
                  start: CadVec3.zero,
                  end: const CadVec3(0, 0, 60),
                ),
              ],
              sizes: s.sizes,
            ),
        ],
      ]) {
        final found = flatFound(history);
        expect(found.part!.flanges, isEmpty);
        expect(found.part!.holes, hasLength(2));
      }
    });
  });

  test('an unfolded part is still compared with the solid', () {
    // The hole in its base is countersunk from below.
    CadVec3 wider(CadVec3 p) {
      final out = CadVec3(p.x - 30, p.y - 30);
      return p.z.abs() < 1e-9 && (out.length - 5).abs() < 1e-6
          ? CadVec3(30 + out.x * 1.2, 30 + out.y * 1.2)
          : p;
    }

    final found = recognizeSheetMetal([
      for (final s in surfaces(unbent(part).mesh()))
        CadSurface(
          s.props,
          points: [for (final p in s.points) wider(p)],
          faces: s.faces,
        ),
    ], history: steps());
    expect(found.problem, SheetRecognitionProblem.otherShape);
  });

  test('a plate with a patch as wide as a bend is only a plate', () {
    const k = KFactorRule(0.4);
    final wide = k.allowance(angle: quarter, radius: 3, thickness: 2);
    final plate = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      holes: [rectangleLoop(20, 20, 30, wide)],
    );
    bool inside(CadVec3 p) =>
        p.x > 19 && p.x < 51 && p.y > 19 && p.y < 21 + wide;
    CadSurface patch(double z) {
      final corners = [
        CadVec3(20, 20, z),
        CadVec3(50, 20, z),
        CadVec3(50, 20 + wide, z),
        CadVec3(20, 20 + wide, z),
      ];
      return CadSurface(
        const CadEntityProps(),
        points: z > 0 ? corners : corners.reversed.toList(),
        faces: const [
          [0, 1, 2],
          [0, 2, 3],
        ],
      );
    }

    final found = recognizeSheetMetal([
      for (final s in surfaces(plate.mesh()))
        if (!s.faces.every((f) => f.every((i) => inside(s.points[i])))) s,
      patch(2),
      patch(0),
    ], history: steps());
    expect(found.part!.flanges, isEmpty);
    expect(found.part!.holes, isEmpty);
  });

  group('a folded part', () {
    test('has the bends of its steps by the edges they bent', () {
      final by = askew.moveVector(const CadVec3(40, 30, 0));
      for (final at in [
        askew,
        Frame3(askew.origin + by, askew.x, askew.y, askew.z),
        still,
      ]) {
        final history = steps(at: at);
        final found = matchSheetHistory(part, askew, history);
        expect(
          [for (final m in found.take(5)) m.flanges],
          [
            isEmpty,
            [
              [0],
            ],
            [
              [1],
            ],
            [
              [0, 0],
            ],
            isEmpty,
          ],
        );
        final made = sheetHistoryFrom(part, askew, history);
        final unfold = made.steps.firstWhere((s) => s.name == 'flatten');
        expect(unfold.shape, isA<UnfoldShape>());
        expect(unfold.suppressed, isTrue);
        expect(made.build().part.mesh().volume, part.mesh().volume);
      }
    });

    test('from another of its pieces', () {
      final history = steps(at: askew);
      final first = step(
        [
          [0],
        ],
        at: askew,
        inward: true,
      );
      final found = matchSheetHistory(part, askew, [
        history[3],
        first,
        history[2],
      ]);
      expect(
        [for (final m in found.take(3)) m.flanges.single],
        [
          [0, 0],
          [0],
          [1],
        ],
      );
    });

    test('not by an edge that runs another way', () {
      final odd = CadFeature(
        name: 'Odd',
        kind: CadFeatureKind.bend,
        sizes: const [],
        edges: [
          CadLine(
            const CadEntityProps(),
            start: askew.movePoint(const CadVec3(0, 0, 2)),
            end: askew.movePoint(const CadVec3(30, 20, 2)),
          ),
        ],
      );
      final found = matchSheetHistory(part, askew, [odd, odd]);
      expect(found[0].isEmpty, isTrue);
      expect(found[1].isEmpty, isTrue);
    });

    test('though some of its edges lead nowhere', () {
      final history = steps(at: askew);
      final odd = CadFeature(
        name: 'Odd',
        kind: CadFeatureKind.bend,
        sizes: history[1].sizes,
        edges: [
          ...history[1].edges,
          const CadLine(
            CadEntityProps(),
            start: CadVec3(0, 0, 9000),
            end: CadVec3(10, 0, 9000),
          ),
        ],
      );
      final found = matchSheetHistory(part, askew, [odd, history[2]]);
      expect(found[0].flanges.first, [0]);
      expect(found[1].flanges.first, [1]);
    });
  });

  group('the step that unfolds', () {
    final folded = SheetHistory.of(part);
    final history = SheetHistory([
      ...folded.steps,
      SheetStep(id: 99, on: 0, shape: const UnfoldShape()),
    ]);

    test('lays the part flat until it is suppressed or rolled back', () {
      final made = history.build();
      expect(made.unfolds, {99});
      expect(made.places, isNot(contains(99)));
      final (lo, hi) = made.part.mesh().bounds;
      expect(hi.z - lo.z, closeTo(2, 1e-9));
      for (final other in [
        history.suppress(99, true).build(),
        history.build(count: history.steps.length - 1),
      ]) {
        expect(other.unfolds, isEmpty);
        expect(other.part.mesh().volume, part.mesh().volume);
      }
    });

    test('is saved with the part', () {
      final read = SheetHistory.fromJson(history.toJson());
      expect(read.steps.last.shape, isA<UnfoldShape>());
      expect(read.build().unfolds, {99});
    });

    test('lays a bend across a piece flat as well', () {
      const across = SheetFold(edge: 3, distance: 12);
      final plate = SheetHistory.of(
        SheetMetalPart(outline: rectangleLoop(0, 0, 100, 60), thickness: 2),
      );
      final history = SheetHistory([
        ...plate.steps,
        const SheetStep(id: 1, on: 0, shape: FoldShape(across)),
        const SheetStep(id: 2, on: 0, shape: UnfoldShape()),
      ]);
      double height(SheetHistory h) {
        final (lo, hi) = h.build().part.mesh().bounds;
        return hi.z - lo.z;
      }

      expect(height(history), closeTo(2, 1e-9));
      expect(height(history.suppress(2, true)), greaterThan(5));

      // Changing one and adding another leaves both to bend again.
      final before = history.build();
      final now = history.edited(
        before,
        before.part
            .copyWith(folds: [before.part.folds.single.copyWith(distance: 14)])
            .addFold(const SheetFold(edge: 1, distance: 15)),
      );
      final folds = [
        for (final s in now.steps)
          if (s.shape case FoldShape(:final fold)) fold,
      ];
      expect([for (final f in folds) f.distance], [14, 15]);
      expect(folds.any((f) => f.unbent), isFalse);
      expect(height(now), closeTo(2, 1e-9));
      expect(now.suppress(2, true).build().errors, isEmpty);

      // One that is unbent by itself stays so.
      final own = history.reshape(1, FoldShape(across.copyWith(unbent: true)));
      final made = own.build();
      final moved = own.edited(
        made,
        made.part.copyWith(
          folds: [made.part.folds.single.copyWith(distance: 16)],
        ),
      );
      expect((moved.step(1).shape as FoldShape).fold.unbent, isTrue);
      expect(height(moved.suppress(2, true)), closeTo(2, 1e-9));
    });

    test('a jog put in while it is flat takes its flanges along bent', () {
      final before = history.build();
      final now = history.edited(
        before,
        before.part
            .updateFlange(const [0], (f) => f.copyWith(flanges: const []))
            .addFlange(
              SheetFlange(
                edge: 2,
                length: 10,
                jog: 8,
                flanges: before.part.flanges.first.flanges,
              ),
              parent: const [0],
            ),
      );
      final unbent = [
        for (final s in now.steps)
          if (s.shape case FlangeShape(:final flange)) flange.unbent,
      ];
      expect(unbent, everyElement(isFalse));
    });

    test('stays the only one after a change', () {
      final before = history.build();
      final after = before.part.updateFlange(const [
        0,
      ], (f) => f.copyWith(length: 50));
      final now = history.edited(before, after);
      final flanges = [
        for (final s in now.steps)
          if (s.shape case FlangeShape(:final flange)) flange,
      ];
      expect(flanges.first.length, 50);
      expect(flanges.any((f) => f.unbent), isFalse);
    });
  });
}
