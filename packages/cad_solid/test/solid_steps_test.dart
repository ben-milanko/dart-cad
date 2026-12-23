import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;
const up = CadVec3.unitZ;

SolidFeature box(
  double l,
  double w,
  double h, {
  CadVec3 at = CadVec3.zero,
  String name = '',
}) => SolidFeature(
  kind: SolidKind.box,
  sizes: {SolidSize.length: l, SolidSize.width: w, SolidSize.height: h},
  position: at,
  name: name,
);

SolidFeature cylinder(double r, double h, {CadVec3 at = CadVec3.zero}) =>
    SolidFeature(
      kind: SolidKind.cylinder,
      sizes: {SolidSize.radius: r, SolidSize.height: h},
      position: at,
    );

SolidFeature join(SolidKind kind, List<SolidFeature> parts) =>
    SolidFeature(kind: kind, sizes: const {}, parts: parts);

/// [f] with the upright edges near [at] rounded by [r].
SolidFeature rounded(SolidFeature f, double r, List<CadVec3> at) {
  final solid = f.build();
  return SolidFeature(
    kind: SolidKind.fillet,
    sizes: {SolidSize.radius: r},
    parts: [f],
    edges: [
      for (final p in at)
        EdgeMark.of(
          solid,
          solid.edges.firstWhere((e) => (e.middle - p).length < 1e-6),
        ),
    ],
  );
}

/// The number of the highest face that looks up.
int topOf(SolidFeature f) {
  var best = -1, z = double.negativeInfinity;
  for (final (i, s) in f.build().faces.indexed) {
    if (s.surface is! PlaneSurface || s.normal(CadVec3.zero).z < 0.999) {
      continue;
    }
    if (s.uses.first.at(0).z > z) (best, z) = (i, s.uses.first.at(0).z);
  }
  return best;
}

/// [f] with a square of [size] on its top, [x] and [y] from the corner.
SolidFeature onTop(
  SolidFeature f,
  double x,
  double y,
  double size, {
  double height = 10,
  bool cut = false,
  bool through = false,
}) {
  final top = topOf(f);
  final (:frame, :sketch) = f.sketchOn(top)!;
  var s = sketch;
  final p = <int>[];
  for (final (dx, dy) in [(0, 0), (size, 0), (size, size), (0, size)]) {
    final int id;
    (s, id) = s.addPoint(x + dx, y + dy);
    p.add(id);
  }
  for (var i = 0; i < 4; i++) {
    (s, _) = s.addLine(p[i], p[(i + 1) % 4]);
  }
  return f
      .withSketchOn(top, frame, s, height: height, cut: cut, through: through)
      .fitted();
}

SolidFeature again(SolidFeature f) {
  final back = SolidFeature.fromJson(jsonDecode(jsonEncode(f.toJson())));
  expect(jsonEncode(back.toJson()), jsonEncode(f.toJson()));
  return back;
}

/// [f] with part [i] changed.
SolidFeature changed(
  SolidFeature f,
  int i,
  SolidFeature Function(SolidFeature) by,
) => f.copyWith(parts: [...f.parts]..[i] = by(f.parts[i])).fitted();

SolidFeature resized(SolidFeature f, SolidSize size, double v) =>
    f.copyWith(sizes: {...f.sizes, size: v});

Matcher failsWith(String text) => throwsA(
  isA<SolidException>().having((e) => e.message, 'message', contains(text)),
);

Matcher near(double v) => closeTo(v, v * 2e-4);

List<SolidKind> kinds(SolidFeature f) => [
  for (final s in f.history) s.feature.kind,
];

void main() {
  group('leaving parts out', () {
    final plate = join(SolidKind.subtraction, [
      box(40, 40, 10, name: 'Plate'),
      cylinder(5, 10, at: const CadVec3(10, 10)),
      cylinder(5, 10, at: const CadVec3(30, 30)),
    ]);
    const hole = pi * 25 * 10;

    test('a suppressed part is as if it were not there', () {
      expect(plate.volume, near(16000 - 2 * hole));
      final f = changed(plate, 1, (p) => p.copyWith(suppressed: true));
      expect(f.volume, near(16000 - hole));
      expect(again(f).volume, near(16000 - hole));
      expect(again(f).parts.first.name, 'Plate');
      expect(f.scaled(2).parts[1].suppressed, isTrue);
      final back = changed(f, 1, (p) => p.copyWith(suppressed: false));
      expect(back.volume, near(16000 - 2 * hole));
    });

    test('nothing is left without what the others are cut from', () {
      final f = changed(plate, 0, (p) => p.copyWith(suppressed: true));
      expect(f.isOut, isTrue);
      expect(f.build, failsWith('Nothing would be left'));
      final source = PartSource.solids([f, box(1, 1, 1)]);
      expect(source.mesh()!.volume, closeTo(1, 1e-9));
      expect(source.rounds!.solids, hasLength(1));
    });

    test('a union does without any of its parts but the last', () {
      final f = join(SolidKind.union, [
        box(10, 10, 10).copyWith(suppressed: true),
        box(10, 10, 5),
      ]);
      expect(f.fitted().volume, near(500));
      expect(changed(f, 1, (p) => p.copyWith(suppressed: true)).isOut, isTrue);
    });

    test('what is sketched on a part goes with it', () {
      final boss = onTop(box(40, 40, 10), 10, 10, 20);
      final both = boss.withSketchOn(
        topOf(boss),
        boss.sketchOn(topOf(boss))!.frame,
        boss.parts[1].sketch!,
        height: 5,
      );
      final top = onTop(boss, 5, 5, 10, height: 5);
      expect(top.parts, hasLength(3));
      expect(both.parts, hasLength(3));
      expect(top.volume, near(16000 + 4000 + 500));
      final less = changed(top, 1, (p) => p.copyWith(suppressed: true));
      expect(less.volume, near(16000));
      expect(less.parts[2].face!.lost, isFalse);
      // A new sketch doesn't land on what isn't there.
      expect(onTop(less, 1, 1, 5).parts.last.face!.part, 0);
    });

    test('a suppressed blend gives the edges back', () {
      final f = rounded(box(10, 10, 10), 2, [const CadVec3(0, 0, 5)]);
      final square = f.copyWith(suppressed: true).fitted();
      expect(f.volume, near(1000 - (4 - pi) * 10));
      expect(square.volume, near(1000));
      expect(square.isOut, isFalse);
    });
  });

  group('parts that no longer fit', () {
    test('a blend whose edge is gone', () {
      final solid = join(SolidKind.union, [
        box(20, 20, 10),
        box(10, 10, 10, at: const CadVec3(5, 5, 10)),
      ]);
      final f = rounded(solid, 1, [const CadVec3(5, 5, 15)]);
      SolidFeature with_(bool suppressed) => f
          .copyWith(
            parts: [
              changed(solid, 1, (p) => p.copyWith(suppressed: suppressed)),
            ],
          )
          .fitted();
      final less = with_(true);
      expect(less.problem, contains('no longer there'));
      expect(less.volume, near(4000));
      expect(identical(less.fitted(), less), isTrue);
      expect(again(less).fitted().problem, less.problem);
      expect(
        () => less.copyWith(position: up).followFaces(),
        failsWith('no longer there'),
      );
      final back = less.copyWith(parts: [solid]).fitted();
      expect(back.problem, isNull);
      expect(back.volume, near(f.volume));
    });

    test('a blend keeps its edge through a change and a later part', () {
      final f = rounded(box(10, 10, 10), 2, [const CadVec3(10, 10, 5)]);
      final wide = changed(f, 0, (p) => resized(p, SolidSize.length, 30));
      expect(wide.edges.single.middle.x, closeTo(30, 1e-9));
      final more = changed(
        wide,
        0,
        (p) => join(SolidKind.union, [
          p,
          box(5, 5, 5, at: const CadVec3(2, 2, 10)),
        ]),
      );
      expect(more.problem, isNull);
      expect(more.volume, near(3000 + 125 - (4 - pi) * 10));
    });

    test('one part says so and the others stay', () {
      final f = join(SolidKind.subtraction, [
        box(20, 20, 10),
        cylinder(3, 10, at: const CadVec3(10, 10)),
        box(30, 30, 30, at: const CadVec3(-5, -5, -5)),
      ]);
      expect(f.followFaces, failsWith('Nothing would be left'));
      final fit = f.fitted();
      expect(fit.parts[2].problem, contains('Nothing would be left'));
      expect(fit.volume, near(4000 - 90 * pi));
      final less = changed(fit, 2, (p) => resized(p, SolidSize.height, 10));
      expect(less.parts[2].problem, isNull);
      expect(less.volume, near(2000 - 45 * pi));
      expect(fit.separate().last.problem, isNull);
    });

    test('the first part has to be there', () {
      final f = join(SolidKind.union, [box(-1, 1, 1), box(1, 1, 1)]);
      expect(f.fitted, throwsA(isA<SolidException>()));
    });

    test('a reason under a blend of its own', () {
      final big = box(30, 30, 30, at: const CadVec3(-5, -5, -5));
      final f = join(SolidKind.subtraction, [
        box(20, 20, 10),
        rounded(big, 1, [const CadVec3(-5, -5, 10)]),
      ]).fitted();
      expect(f.parts[1].problem, isNull);
      expect(f.parts[1].parts.single.problem, contains('Nothing'));
      final step = f.history.last;
      expect(step.problem, contains('Nothing'));
      expect(step.path, [1]);
      expect(step.owner, [1, 0]);
      expect(f.volume, near(4000));
    });
  });

  group('history', () {
    // A plate, a boss on it, a hole in the boss, its corner rounded and a
    // block beside it.
    late SolidFeature f;
    setUp(() {
      f = onTop(box(40, 40, 10, name: 'Plate'), 10, 10, 20);
      f = onTop(f, 5, 5, 10, cut: true, through: true);
      f = rounded(f, 2, [const CadVec3(0, 0, 5)]);
      f = join(SolidKind.union, [
        f,
        box(10, 10, 8, at: const CadVec3(40, 0)),
      ]).copyWith(name: 'Bracket', position: const CadVec3(100, 0)).fitted();
    });
    const plate = 16000.0, boss = 4000.0, cut = 2000.0, block = 800.0;
    const corner = (4 - pi) * 10;

    test('lists the steps in order', () {
      expect(kinds(f), [
        SolidKind.box,
        SolidKind.extrusion,
        SolidKind.extrusion,
        SolidKind.fillet,
        SolidKind.box,
      ]);
      final h = f.history;
      expect(
        [for (final s in h) s.combined],
        [null, SolidKind.union, SolidKind.subtraction, null, SolidKind.union],
      );
      expect(
        [for (final s in h) s.path.join()],
        ['0000', '0001', '001', '0', '1'],
      );
      expect(h.first.name, 'Plate');
      expect(h[3].owner, h[3].path);
      expect(h[3].problem, isNull);
      expect(h.any((s) => s.suppressed), isFalse);
      expect(h[1].onStep, 0);
      expect(h[2].onStep, isNull);
      expect(f.volume, near(plate + boss - cut - corner + block));
    });

    test('rolls back to any of them', () {
      for (final (n, v) in [
        (1, plate),
        (2, plate + boss),
        (3, plate + boss - cut),
        (4, plate + boss - cut - corner),
        (5, plate + boss - cut - corner + block),
      ]) {
        final back = f.rolledBack(n);
        expect(back.history, hasLength(n));
        expect(back.fitted().volume, near(v), reason: '$n');
        final box = meshFeature(back.fitted(), tolerance: 0.01).bounds;
        expect(box.$1.x, closeTo(100, 1e-6), reason: '$n');
      }
      expect(f.rolledBack(5), same(f));
      expect(f.rolledBack(2).name, 'Bracket');
    });

    test('a part keeps where it is rolled back to', () {
      final all = [box(5, 5, 5), f];
      final s = PartSource.decode(
        PartSource.solids(all, rolled: (1, 1)).encode(),
      )!;
      expect(s.rolled, (1, 1));
      expect(s.solids![1].history, hasLength(5));
      expect(s.mesh()!.volume, near(plate + 125));
      expect(s.rounds!.solids, hasLength(2));
      expect(PartSource.solids(all).rolled, isNull);
    });

    test('goes on from where it was rolled back to', () {
      for (final n in [1, 2, 3, 4]) {
        final more = onTop(f.rolledBack(n).fitted(), 1, 1, 5);
        final all = f.continued(n, more).fitted();
        expect(all.history, hasLength(6));
        expect(
          [for (final s in all.history) s.problem],
          everyElement(isNull),
          reason: '$n',
        );
        expect(all.history[n].feature.face!.lost, isFalse);
        expect(all.history.any((s) => s.feature.face?.lost ?? false), isFalse);
        expect(
          all.volume,
          near(
            f.volume +
                (n == 1 ? 250 : more.volume - f.rolledBack(n).fitted().volume),
          ),
          reason: '$n',
        );
        expect(all.position.x, 100);
      }
    });

    test('moves a step, and marks find their faces and edges', () {
      // The rounding first, then the block, before anything on the plate.
      expect(f.stepRange(0), (0, 0));
      expect(f.stepRange(1), (1, 4));
      expect(f.stepRange(3), (1, 4));
      var g = f.withStepMoved(3, 1).fitted();
      expect(kinds(g)[1], SolidKind.fillet);
      expect(g.volume, near(f.volume));
      g = g.withStepMoved(4, 1).fitted();
      expect(g.history[1].feature.kind, SolidKind.box);
      expect(g.volume, near(f.volume));
      expect(g.history.any((s) => s.feature.face?.lost ?? false), isFalse);
      expect(g.history.map((s) => s.problem), everyElement(isNull));
      expect(g.name, 'Bracket');
      expect(g.position.x, 100);
      expect(g.withStepMoved(2, 2), same(g));
      // They still follow.
      final path = g.history.first.path;
      SolidFeature taller(SolidFeature f, List<int> path) => path.isEmpty
          ? resized(f, SolidSize.height, 12)
          : f.copyWith(
              parts: [...f.parts]
                ..[path.first] = taller(f.parts[path.first], path.sublist(1)),
            );
      final h = taller(g, path).fitted();
      expect(h.volume, near(f.volume + 2 * (1600 - 100) - 2 * (4 - pi)));
    });

    test('keeps a step after the one it is on', () {
      final both = onTop(onTop(box(40, 40, 10), 10, 10, 20), 5, 5, 10);
      expect(both.history[2].onStep, 1);
      expect(both.stepRange(2), (2, 2));
      expect(both.stepRange(1), (1, 1));
      expect(both.withStepMoved(2, 1), same(both));
      final more = join(SolidKind.union, [
        ...both.parts,
        box(10, 10, 10, at: const CadVec3(40, 0)),
      ]).fitted();
      final g = more.withStepMoved(3, 1).fitted();
      expect(g.parts[3].face!.part, 2);
      expect(g.volume, near(more.volume));
    });

    test('goes on without a step', () {
      expect(f.withoutStep(4).fitted().volume, near(f.volume - block));
      expect(f.withoutStep(3).fitted().volume, near(f.volume + corner));
      final flat = f.withoutStep(1).fitted();
      expect(flat.history, hasLength(4));
      expect(flat.history[1].feature.face!.lost, isTrue);
      final both = onTop(onTop(box(40, 40, 10), 10, 10, 20), 5, 5, 10);
      expect(both.withoutStep(1).parts[1].face!.lost, isTrue);
      expect(
        join(SolidKind.union, [box(1, 1, 1), box(2, 2, 2)]).withoutStep(0),
        isA<SolidFeature>().having((f) => f.volume, 'volume', near(8)),
      );
      expect(() => box(1, 1, 1).withoutStep(0), failsWith('first one'));
      expect(
        () => join(SolidKind.subtraction, [
          box(2, 2, 2),
          box(1, 1, 1),
        ]).withoutStep(0),
        failsWith('first one'),
      );
    });

    test('adds up the places of solids inside others', () {
      final inner = join(SolidKind.union, [
        rounded(box(10, 10, 10), 2, [const CadVec3(0, 0, 5)]).copyWith(
          position: const CadVec3(0, 5),
          rotation: const CadVec3(0, 0, pi / 2),
        ),
        box(5, 5, 5, at: const CadVec3(0, 5, 10)),
      ]).copyWith(position: const CadVec3(3, 0));
      final g = join(SolidKind.union, [
        inner,
        box(5, 5, 5, at: const CadVec3(3, 0)),
      ]).fitted();
      final h = g.withStepMoved(3, 1).fitted();
      expect(h.history.map((s) => s.problem), everyElement(isNull));
      expect(h.volume, near(g.volume));
      final a = meshFeature(g, tolerance: 0.01).bounds;
      final b = meshFeature(h, tolerance: 0.01).bounds;
      expect((a.$1 - b.$1).length, closeTo(0, 1e-6));
      expect((a.$2 - b.$2).length, closeTo(0, 1e-6));
    });
  });
}
