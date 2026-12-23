import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;

/// 100 x 60, 2 thick, with a 40 flange along the far edge.
SheetMetalPart bracket({
  double angle = pi / 2,
  double radius = 2,
  bool down = false,
  List<Loop> holes = const [],
  List<SheetStiffener> ribs = const [],
}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  radius: radius,
  holes: holes,
  flanges: [
    SheetFlange(
      edge: 2,
      length: 40,
      angle: angle,
      down: down,
      stiffeners: ribs,
    ),
  ],
);

const rib = SheetStiffener(position: 30, width: 12, length: 20);

Matcher refuses(String words) => throwsA(
  isA<SheetMetalException>().having((e) => '$e', 'message', contains(words)),
);

void main() {
  for (final down in [false, true]) {
    test('reaches across the inside, ${down ? 'down' : 'up'}', () {
      final plain = bracket(down: down);
      final part = bracket(down: down, ribs: const [rib]);
      final mesh = part.mesh();
      expect(mesh.isClosed, isTrue);
      expect(mesh.bounds, plain.mesh().bounds);
      final solid = solidOfSheetMetal(part);
      expect(solid.problems(), isEmpty);
      expect(solid.lumps, hasLength(1));

      // In the middle of the rib. The bend starts at Y 60 and turns up, with
      // the inside corner at 62 and 2 or, down, at 0.
      Containment at(double x, double back, double up) =>
          solid.locate(CadVec3(x, 62 - back, down ? 0 - up : 2 + up));
      const x = 30.0;
      // 20 along both sides: the top is where back and up make 20.
      expect(at(x, 9.9, 9.9), Containment.inside);
      expect(at(x, 10.1, 10.1), Containment.outside);
      // 2 thick, square to the slope.
      const under = 10 - 2 * math.sqrt1_2;
      expect(at(x, under + 0.1, under + 0.1), Containment.inside);
      expect(at(x, under - 0.1, under - 0.1), Containment.outside);
      expect(at(x, 0.5, -0.5), Containment.outside);
      // Its sides are 2 thick too, and the bend is whole beside them.
      expect(at(x + 5, 5, 5), Containment.inside);
      expect(at(x - 5, 5, 5), Containment.inside);
      expect(at(x + 3.9, 4, 4), Containment.outside);
      expect(at(x + 6.1, 5, 5), Containment.outside);
      expect(at(x + 6.1, 1, -1), at(80, 1, -1));
      expect(at(x + 6.1, 20, -1), Containment.inside);

      // The blank is the same, with the rib marked across the bend.
      final (f, g) = (part.flatPattern(), plain.flatPattern());
      expect(loopToJson(f.outline), loopToJson(g.outline));
      expect(f.bends, hasLength(1));
      expect(f.problems, isEmpty);
      final mark = f.forms.single;
      expect(mark.down, down);
      expect(mark.depth, closeTo(20 * math.sqrt1_2, 1e-9));
      final xs = mark.outline.map((v) => v.x),
          ys = mark.outline.map((v) => v.y);
      expect(xs.reduce(math.min), closeTo(24, 1e-9));
      expect(xs.reduce(math.max), closeTo(36, 1e-9));
      expect(ys.reduce(math.min), closeTo(42, 1e-9));
      expect(
        ys.reduce(math.max),
        closeTo(60 + f.bends.single.allowance + 18, 1e-9),
      );
      expect(loopArea(mark.outline), greaterThan(0));

      // Half folded and flat, it is left out.
      for (final fold in [0.0, 0.5]) {
        expect(part.mesh(fold: fold).volume, plain.mesh(fold: fold).volume);
      }
      expect(
        SheetMetalPart.fromJson(jsonDecode(jsonEncode(part.toJson())))
            .mesh()
            .volume,
        mesh.volume,
      );
    });
  }

  test('fits bends of any angle and radius', () {
    for (final angle in [0.4, 1.0, pi / 2, 2.2]) {
      for (final radius in [0.5, 2.0, 6.0]) {
        for (final down in [false, true]) {
          final long = radius * math.tan(angle / 2) + 6;
          final part = bracket(
            angle: angle,
            radius: radius,
            down: down,
            ribs: [
              SheetStiffener(position: 20, width: 9, length: long),
              SheetStiffener(position: 60, width: 14, length: long + 3),
            ],
          );
          final solid = solidOfSheetMetal(part);
          final name = '$angle $radius $down';
          expect(solid.problems(), isEmpty, reason: name);
          expect(solid.lumps, hasLength(1), reason: name);
          expect(part.mesh().isClosed, isTrue, reason: name);
          expect(part.flatPattern().forms, hasLength(2));
        }
      }
    }
  });

  test('goes on a bend across a piece, and with cuts', () {
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      folds: const [SheetFold(edge: 1, distance: 40)],
      cuts: [
        SheetCut(
          SolidFeature(
            kind: SolidKind.cylinder,
            sizes: const {SolidSize.radius: 4, SolidSize.height: 20},
            position: const CadVec3(20, 10, -5),
          ),
        ),
      ],
    ).addStiffener(rib, path: const [], fold: 0);
    expect(part.folds.single.stiffeners, hasLength(1));
    expect(part.mesh().isClosed, isTrue);
    expect(solidOfSheetMetal(part).problems(), isEmpty);
    final flat = part.flatPattern();
    expect(flat.forms, hasLength(1));
    expect(flat.holes, hasLength(1));
    final open = part.copyWith(
      folds: [part.folds.single.copyWith(unbent: true)],
    );
    expect(open.mesh().bounds.$2.z, closeTo(2, 1e-9));
    expect(open.flatPattern().forms, hasLength(1));
    expect(solidOfSheetMetal(open).problems(), isEmpty);
    final other = part.mirrored;
    expect(other.mesh().volume, closeTo(part.mesh().volume, 0.5));

    // On a flange of a flange.
    final deep = bracket()
        .addFlange(const SheetFlange(edge: 2, length: 30), parent: [0])
        .addStiffener(rib, path: [0, 0])
        .addStiffener(rib.copyWith(position: 60), path: [0]);
    expect(deep.flangeAt([0, 0]).stiffeners, hasLength(1));
    expect(deep.mesh().isClosed, isTrue);
    final folded = bracket()
        .addFold(const SheetFold(edge: 2, distance: 15), parent: [0])
        .addStiffener(
          rib.copyWith(position: 20, length: 8),
          path: [0],
          fold: 0,
        );
    expect(folded.flatPattern().forms, hasLength(1));
    expect(folded.mesh().isClosed, isTrue);
  });

  test('is saved with a bend across a piece', () {
    final part = bracket().copyWith(
      folds: const [
        SheetFold(edge: 0, distance: 25, stiffeners: [rib]),
      ],
    );
    final json = jsonEncode(part.toJson());
    final back = SheetMetalPart.fromJson(jsonDecode(json));
    expect(back.folds.single.stiffeners.single.length, rib.length);
    expect(jsonEncode(back.toJson()), json);
  });

  group('in the history', () {
    SheetHistory again(SheetHistory h) =>
        SheetHistory.fromJson(jsonDecode(jsonEncode(h.toJson())));
    List<(int, int?, Type)> steps(SheetHistory h) => [
      for (final s in h.steps) (s.id, s.on, s.shape.runtimeType),
    ];

    test('is a step on its flange or bend', () {
      final part =
          bracket(
                ribs: [
                  for (final x in [30.0, 60.0])
                    rib.copyWith(position: x, length: 14),
                ],
              )
              .addFold(const SheetFold(edge: 0, distance: 15))
              .addFold(const SheetFold(edge: 2, distance: 14), parent: [0])
              .addStiffener(rib.copyWith(length: 8), path: const [], fold: 0)
              .addStiffener(
                rib.copyWith(position: 80, length: 8),
                path: [0],
                fold: 0,
              );
      final h = again(SheetHistory.of(part));
      expect(steps(h), [
        (0, null, BaseShape),
        (1, 0, FoldShape),
        (2, 1, StiffenerShape),
        (3, 0, FlangeShape),
        (4, 3, StiffenerShape),
        (5, 3, StiffenerShape),
        (6, 3, FoldShape),
        (7, 6, StiffenerShape),
      ]);
      expect(
        [for (final s in h.steps) s.isBend],
        [
          false, true, false, true, false, false, true, false, //
        ],
      );
      final b = h.build();
      expect(b.errors, isEmpty);
      expect(jsonEncode(b.part.toJson()), jsonEncode(part.toJson()));
      expect(b.part.flatPattern().forms, hasLength(4));

      // Each is outlined where it is, folded and flat.
      final marks = b.part.flatPattern().forms;
      for (final (i, id) in [2, 4, 5, 7].indexed) {
        for (final fold in [0.0, 0.5, 1.0]) {
          final loop = b.outline(h.step(id), fold: fold).single;
          expect(loop.first, loop.last);
          if (fold > 0) continue;
          final x = loop.map((p) => p.x).reduce(math.min);
          expect(
            marks.where(
              (m) =>
                  (m.outline.map((v) => v.x).reduce(math.min) - x).abs() < 1e-6,
            ),
            isNotEmpty,
            reason: '$i',
          );
        }
      }
      expect(h.family(1), {1, 2});
      expect(h.remove(1).steps, hasLength(6));
      expect(h.mirrored.build().errors, isEmpty);
      expect(
        () => SheetHistory([
          ...h.steps,
          const SheetStep(id: 9, on: 0, shape: StiffenerShape(rib)),
        ]),
        throwsFormatException,
      );
      expect(
        () => SheetHistory([
          ...h.steps,
          SheetStep(id: 9, on: 1, shape: HoleShape(circleLoop(0, 0, 1))),
        ]),
        throwsFormatException,
      );

      // Unfolded, they are only on the blank.
      final open = SheetHistory([
        ...h.steps,
        const SheetStep(id: 9, on: 0, shape: UnfoldShape()),
      ]).build();
      expect(open.errors, isEmpty);
      expect(open.part.mesh().bounds.$2.z, closeTo(2, 1e-9));
      expect(open.part.flatPattern().forms, hasLength(4));
    });

    test('is added, changed and removed by editing the part', () {
      var h = SheetHistory.of(
        bracket().addFold(const SheetFold(edge: 0, distance: 15)),
      );
      SheetHistory change(SheetMetalPart Function(SheetMetalPart) f) {
        final b = h.build();
        expect(b.errors, isEmpty);
        final next = f(b.part);
        h = again(h.edited(b, next));
        expect(h.build().errors, isEmpty);
        expect(jsonEncode(h.build().part.toJson()), jsonEncode(next.toJson()));
        return h;
      }

      change((p) => p.addStiffener(rib, path: [0]));
      change(
        (p) => p.addStiffener(rib.copyWith(length: 8), path: const [], fold: 0),
      );
      expect(steps(h).skip(3), [
        (3, 2, StiffenerShape),
        (4, 1, StiffenerShape),
      ]);
      change(
        (p) => p.updateFlange([
          0,
        ], (f) => f.copyWith(stiffeners: [rib.copyWith(width: 10)])),
      );
      change(
        (p) => p.copyWith(
          folds: [
            p.folds.single.copyWith(
              stiffeners: [p.folds.single.stiffeners.single.copyWith(width: 9)],
            ),
          ],
        ),
      );
      expect(
        [
          for (final id in [3, 4])
            (h.step(id).shape as StiffenerShape).stiffener.width,
        ],
        [10, 9],
      );

      // New bends and flanges bring theirs.
      change(
        (p) => p.addFlange(
          SheetFlange(
            edge: 2,
            length: 30,
            stiffeners: [rib.copyWith(position: 70, length: 8)],
            flanges: [
              SheetFlange(
                edge: 2,
                length: 30,
                stiffeners: [rib.copyWith(length: 8)],
              ),
            ],
          ),
          parent: [0],
        ),
      );
      change(
        (p) => p.addFold(
          SheetFold(
            edge: 2,
            distance: 30,
            down: true,
            stiffeners: [rib.copyWith(length: 8, position: 50)],
          ),
        ),
      ).build();
      expect(h.steps.where((s) => s.shape is StiffenerShape), hasLength(5));
      change((p) => p.copyWith(folds: [p.folds.last]));
      expect(h.steps.where((s) => s.shape is StiffenerShape), hasLength(4));
      change((p) => p.updateFlange([0], (f) => f.copyWith(stiffeners: [])));
      change((p) => p.copyWith(flanges: const []));
      expect(steps(h).map((s) => s.$3), [BaseShape, FoldShape, StiffenerShape]);
    });

    test('goes along with a bend that a jog takes', () {
      var h = SheetHistory.of(
        SheetMetalPart(
          outline: rectangleLoop(0, 0, 100, 60),
          thickness: 2,
          folds: const [SheetFold(edge: 1, distance: 10)],
        ).addStiffener(rib.copyWith(length: 7), path: const [], fold: 0),
      );
      final b = h.build();
      final fold = b.part.folds.single;
      h = again(
        h.edited(
          b,
          b.part.copyWith(
            folds: const [],
            flanges: [
              SheetFlange(edge: 2, length: 30, jog: 12, folds: [fold]),
            ],
          ),
        ),
      );
      expect(steps(h), [
        (0, null, BaseShape),
        (3, 0, FlangeShape),
        (1, 3, FoldShape),
        (2, 1, StiffenerShape),
      ]);
    });
  });

  test('says why it can\'t be made', () {
    void no(SheetMetalPart part, String words) =>
        expect(part.check, refuses(words));
    SheetMetalPart with_(SheetStiffener s, {double angle = pi / 2}) =>
        bracket(angle: angle, ribs: [s]);
    no(with_(rib.copyWith(width: 4)), 'twice the thickness');
    no(with_(rib, angle: 0.1), '10 to 170');
    no(with_(rib.copyWith(length: 4)), 'more than 4.00');
    no(with_(rib.copyWith(position: 3)), 'outside its bend');
    no(with_(rib.copyWith(position: 97)), 'outside its bend');
    no(with_(rib.copyWith(length: 39)), 'no room');
    no(with_(rib.copyWith(length: 70)), 'no room');
    no(
      bracket(ribs: const [rib], holes: [circleLoop(30, 50, 3)]),
      'in the way of a stiffener',
    );
    no(
      bracket(ribs: [rib, rib.copyWith(position: 40)]),
      'in the way of a stiffener',
    );
    no(
      SheetMetalPart(
        outline: rectangleLoop(0, 0, 100, 60),
        thickness: 2,
        flanges: const [
          SheetFlange(edge: 1, length: 20, jog: 10, stiffeners: [rib]),
        ],
      ),
      'A jog can\'t have a stiffener',
    );
    no(
      bracket(ribs: const [rib]).copyWith(
        cuts: [
          SheetCut(
            SolidFeature(
              kind: SolidKind.box,
              sizes: const {
                SolidSize.length: 10,
                SolidSize.width: 30,
                SolidSize.height: 10,
              },
              position: const CadVec3(32, 35, -5),
            ),
          ),
        ],
      ),
      'runs into a stamp, louvre, bead or stiffener',
    );
  });
}
