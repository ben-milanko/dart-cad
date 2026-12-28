import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;

final skew = MirrorPlane(const CadVec3(3, -2, 5), const CadVec3(1, 2, -0.7));
final planes = [
  MirrorPlane(CadVec3.zero, const CadVec3(1, 0)),
  MirrorPlane(const CadVec3(0, 40), const CadVec3(0, 1)),
  MirrorPlane(CadVec3.zero, CadVec3.unitZ),
  skew,
];

/// Expects each of [b] to be among [a] mirrored in [plane].
void expectMirrored(
  Iterable<CadVec3> a,
  Iterable<CadVec3> b,
  MirrorPlane plane, {
  double within = 1e-7,
}) {
  final there = [for (final p in a) plane.point(p)];
  expect(b.length, there.length);
  for (final p in b) {
    expect(
      there.map((q) => (p - q).length).reduce(math.min),
      lessThan(within),
      reason: '$p',
    );
  }
}

SolidFeature again(SolidFeature f) =>
    SolidFeature.fromJson(jsonDecode(jsonEncode(f.toJson())));

/// [f] mirrored, after a check that it is. With [free], round faces may be
/// divided in another place.
SolidFeature solidMirrored(
  SolidFeature f,
  MirrorPlane plane, {
  bool free = false,
}) {
  final m = f.mirrored(plane);
  final a = f.build(), b = m.build();
  expect(b.problems(), isEmpty);
  expect(b.faces.length, a.faces.length);
  if (!free) {
    expect(b.edges.length, a.edges.length);
    expectMirrored(
      a.vertices.map((v) => v.point),
      b.vertices.map((v) => v.point),
      plane,
    );
    expectMirrored(
      a.edges.map((e) => e.middle),
      b.edges.map((e) => e.middle),
      plane,
    );
  }
  expect(m.volume, closeTo(f.volume, 1e-5 * f.volume));
  // Inside and outside are where they should be.
  final random = math.Random(1), box = a.bounds, size = box.hi - box.lo;
  for (var i = 0; i < 40; i++) {
    final p =
        box.lo +
        CadVec3(
          size.x * random.nextDouble(),
          size.y * random.nextDouble(),
          size.z * random.nextDouble(),
        );
    expect(b.locate(plane.point(p)), a.locate(p));
  }
  return again(m);
}

const place = CadVec3(4, 5, 6), turn = CadVec3(0.3, -0.8, 2.1);

final hook = [
  const CadPolylineVertex(5, 0),
  const CadPolylineVertex(30, 0, bulge: 0.4),
  const CadPolylineVertex(28, 12),
  const CadPolylineVertex(12, 9),
  const CadPolylineVertex(5, 20),
];

void main() {
  group('solids', () {
    SolidFeature plain(SolidKind kind, Map<SolidSize, double> sizes) =>
        SolidFeature(kind: kind, sizes: sizes, position: place, rotation: turn);

    final features = {
      'box': plain(SolidKind.box, {
        SolidSize.length: 30,
        SolidSize.width: 20,
        SolidSize.height: 10,
      }),
      'wedge': plain(SolidKind.wedge, {
        SolidSize.length: 30,
        SolidSize.width: 20,
        SolidSize.height: 10,
      }),
      'cylinder': plain(SolidKind.cylinder, {
        SolidSize.radius: 8,
        SolidSize.height: 10,
      }),
      'cone': plain(SolidKind.cone, {
        SolidSize.radius: 8,
        SolidSize.topRadius: 3,
        SolidSize.height: 10,
      }),
      'sphere': plain(SolidKind.sphere, {SolidSize.radius: 8}),
      'torus': plain(SolidKind.torus, {
        SolidSize.radius: 12,
        SolidSize.tube: 3,
      }),
      'extrusion': SolidFeature(
        kind: SolidKind.extrusion,
        sizes: const {SolidSize.height: 9, SolidSize.taper: 0.1},
        outline: hook,
        holes: [circleLoop(20, 5, 2)],
        others: [
          (
            outline: rectangleLoop(50, 0, 10, 12),
            holes: [circleLoop(54, 5, 2)],
          ),
        ],
        position: place,
        rotation: turn,
      ),
      'part of a turn': SolidFeature(
        kind: SolidKind.revolution,
        sizes: const {SolidSize.angle: 2},
        outline: hook,
        axis: (const CadVec3(-2, 0), const CadVec3(0, 10)),
        position: place,
        rotation: turn,
      ),
      'sweep': SolidFeature(
        kind: SolidKind.sweep,
        sizes: const {},
        outline: [
          const CadPolylineVertex(-1, -2),
          const CadPolylineVertex(3, -2),
          const CadPolylineVertex(-1, 2),
        ],
        path: const [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(40, 0, bulge: 0.41421356237309503),
          CadPolylineVertex(60, 20),
        ],
        position: place,
        rotation: turn,
      ),
      'loft': SolidFeature(
        kind: SolidKind.loft,
        sizes: const {},
        sections: [
          (outline: hook, height: 0),
          (outline: rectangleLoop(8, 2, 14, 7), height: 12),
          (outline: circleLoop(16, 9, 5), height: 25),
        ],
        position: place,
        rotation: turn,
      ),
    };
    features.forEach((name, f) {
      test(name, () {
        for (final p in planes) {
          final m = solidMirrored(f, p);
          expect(m.sizes, f.sizes);
          // Twice gives the first one back.
          expectMirrored(
            f.build().vertices.map((v) => p.point(v.point)),
            m.mirrored(p).build().vertices.map((v) => v.point),
            p,
          );
        }
      });
    });

    test('a plain box stays unturned', () {
      final m = features['box']!
          .copyWith(rotation: CadVec3.zero)
          .mirrored(planes.first);
      expect(m.rotation.length, 0);
      expect(m.position, const CadVec3(-34, 5, 6));
    });

    test('combinations and blends keep to their edges', () {
      final post = SolidFeature(
        kind: SolidKind.cylinder,
        sizes: const {SolidSize.radius: 3, SolidSize.height: 30},
        position: const CadVec3(8, 7, -5),
      );
      final cut = SolidFeature(
        kind: SolidKind.subtraction,
        sizes: const {},
        parts: [
          features['box']!.copyWith(
            position: CadVec3.zero,
            rotation: CadVec3.zero,
          ),
          post,
        ],
      );
      final solid = cut.build();
      final corner = solid.edges.firstWhere(
        (e) => (e.middle - const CadVec3(30, 0, 5)).length < 1e-6,
      );
      final rim = solid.edges.firstWhere(
        (e) =>
            e.curve is! LineCurve &&
            (e.middle.z - 10).abs() < 1e-9 &&
            e.middle.y > 9,
      );
      for (final (kind, size) in [
        (SolidKind.fillet, SolidSize.radius),
        (SolidKind.chamfer, SolidSize.distance),
      ]) {
        final f = SolidFeature(
          kind: kind,
          sizes: {size: 1.5},
          parts: [cut],
          edges: [EdgeMark.of(solid, corner), EdgeMark.of(solid, rim)],
          position: place,
          rotation: turn,
        );
        for (final p in planes) {
          final m = solidMirrored(f, p, free: true);
          expect(m.position, f.position);
          // It can still be changed.
          expect(m.copyWith(sizes: {size: 1}).build().problems(), isEmpty);
        }
      }
    });

    test('what is left out stays out, and fits when it is back', () {
      SolidFeature box(double side, double height) => SolidFeature(
        kind: SolidKind.box,
        sizes: {
          SolidSize.length: side,
          SolidSize.width: side,
          SolidSize.height: height,
        },
      );
      SolidFeature raise(SolidFeature f, double r) {
        final faces = f.build().faces;
        final top = [
          for (var i = 0; i < faces.length; i++)
            if (f.sketchOn(i) case final on? when on.frame.z.z > 0.9) (i, on),
        ].reduce((a, b) => b.$2.frame.origin.z > a.$2.frame.origin.z ? b : a);
        final (:frame, :sketch) = top.$2;
        final at = frame.inverse.movePoint(const CadVec3(15, 15));
        final (s, center) = sketch.addPoint(at.x, at.y);
        return f.withSketchOn(
          top.$1,
          frame,
          s.addCircle(center, r).$1,
          height: 5,
          cut: false,
        );
      }

      final tower = raise(raise(box(30, 10), 8), 4);
      final volume = tower.volume;
      SolidFeature out(SolidFeature f, bool suppressed) => f
          .copyWith(
            parts: [
              f.parts.first,
              f.parts[1].copyWith(name: 'Post', suppressed: suppressed),
              ...f.parts.skip(2),
            ],
          )
          .fitted();
      final low = out(tower, true);
      for (final p in planes) {
        final m = low.mirrored(p);
        expect(m.parts[1].name, 'Post');
        expect(m.parts[1].suppressed, isTrue);
        expect(m.volume, closeTo(9000, 1e-6));
        final back = out(m, false);
        expect([for (final s in back.parts) s.problem], everyElement(isNull));
        expect(back.volume, closeTo(volume, 1e-6));
      }

      final gone = SolidFeature(
        kind: SolidKind.fillet,
        sizes: const {SolidSize.radius: 1},
        parts: [box(30, 10).copyWith(suppressed: true)],
        edges: [
          EdgeMark.of(box(30, 10).build(), box(30, 10).build().edges.first),
        ],
      );
      for (final p in planes) {
        final m = gone.mirrored(p);
        expect(m.isOut, isTrue);
        final back = m
            .copyWith(parts: [m.parts.single.copyWith(suppressed: false)])
            .fitted();
        expect(back.problem, isNull);
        expect(back.build().faces, hasLength(7));
      }
    });

    group('sketches', () {
      Sketch hole(Sketch s) {
        final int c;
        (s, c) = s.addPoint(9, 6);
        (s, _) = s.addCircle(c, 2.5);
        (s, _) = s.constrain(SketchRule.distanceX, [s.frame[0], c])!;
        (s, _) = s.constrain(SketchRule.distance, [c, s.frameLines[0]])!;
        return s;
      }

      SolidFeature drilled({bool cut = true}) {
        final block = SolidFeature(
          kind: SolidKind.box,
          sizes: const {
            SolidSize.length: 30,
            SolidSize.width: 20,
            SolidSize.height: 10,
          },
        );
        final face = block.build().faces.indexWhere(
          (f) => f.normal(CadVec3.zero).z > 0.9,
        );
        final (:frame, :sketch) = block.sketchOn(face)!;
        return block.withSketchOn(
          face,
          frame,
          hole(sketch),
          height: 4,
          cut: cut,
        );
      }

      for (final cut in [true, false]) {
        test(cut ? 'a cut on a face' : 'a boss on a face', () {
          final f = drilled(cut: cut);
          for (final p in planes) {
            final m = solidMirrored(f, p);
            expect(m.parts[1].face!.lost, isFalse);
            // Nothing is off, so nothing moves.
            expect(
              jsonEncode(m.followFaces().toJson()),
              jsonEncode(m.toJson()),
            );
            // A longer box keeps the hole where its sizes say.
            SolidFeature grown(SolidFeature f) => f
                .copyWith(
                  parts: [
                    f.parts[0].copyWith(
                      sizes: {...f.parts[0].sizes, SolidSize.width: 26},
                    ),
                    f.parts[1],
                  ],
                )
                .followFaces();
            final g = grown(m);
            expect(g.parts[1].face!.lost, isFalse);
            expect(g.volume, closeTo(grown(f).volume, 0.01));
            final size = g.parts[1].sketch!.constraints.where(
              (c) => c.rule.isDimension,
            );
            for (final c in size) {
              expect(g.parts[1].sketch!.measure(c), closeTo(c.value!, 1e-9));
            }
          }
        });
      }

      test('a face that is gone stays gone', () {
        final f = drilled();
        final lost = f.copyWith(
          parts: [
            f.parts[0],
            SolidFeature.fromJson({
              ...f.parts[1].toJson(),
              'face': {
                ...f.parts[1].toJson()['face']! as Map<String, Object?>,
                'lost': true,
              },
            }),
          ],
        );
        final m = lost.mirrored(skew);
        expect(m.parts[1].face!.lost, isTrue);
        expect(m.volume, closeTo(f.volume, 0.01));
        final far = f.copyWith(
          parts: [
            f.parts[0],
            SolidFeature.fromJson({
              ...f.parts[1].toJson(),
              'face': {
                ...f.parts[1].toJson()['face']! as Map<String, Object?>,
                'index': 77,
              },
            }),
          ],
        );
        expect(far.mirrored(skew).parts[1].face!.lost, isTrue);
      });

      test('a revolution turns the same way after an edit', () {
        final f = features['part of a turn']!;
        final drawn = f.withSketch(f.drawing);
        for (final p in planes) {
          final m = solidMirrored(drawn, p);
          final edited = m.withSketch(m.sketch!);
          expectMirrored(
            drawn.build().vertices.map((v) => v.point),
            edited.build().vertices.map((v) => v.point),
            p,
          );
        }
      });
    });
  });

  group('a sketch', () {
    test('holds its sizes either way', () {
      var s = Sketch.fromLoops([hook]);
      final lines = s.curves.whereType<SketchLine>().toList();
      final ends = [for (final l in lines) l.start];
      (s, _) = s.constrain(SketchRule.angle, [lines[1].id, lines[2].id])!;
      (s, _) = s.constrain(SketchRule.distanceX, [ends[0], ends[2]])!;
      (s, _) = s.constrain(
        SketchRule.distanceY,
        [ends[0], ends[2]],
        label: (3, 4),
      )!;
      (s, _) = s.addCircle(ends[0], 2);
      for (final upsideDown in [false, true]) {
        final m = s.mirrored(upsideDown: upsideDown);
        for (final c in m.constraints.where((c) => c.rule.isDimension)) {
          expect(m.measure(c), closeTo(c.value!, 1e-12));
        }
        final solved = m.solve();
        expect(solved.solved, isTrue);
        for (final p in solved.sketch.points) {
          final q = s.point(p.id);
          expect(p.x, closeTo(upsideDown ? q.x : -q.x, 1e-9));
          expect(p.y, closeTo(upsideDown ? -q.y : q.y, 1e-9));
        }
        expect(m.loops().length, s.loops().length);
        expect(
          jsonEncode(m.mirrored(upsideDown: upsideDown).toJson()),
          jsonEncode(s.toJson()),
        );
      }
      final turned = s.turnLine(lines[1].id);
      for (final c in turned.constraints.where((c) => c.rule.isDimension)) {
        expect(turned.measure(c), closeTo(c.value!, 1e-12));
      }
    });

    test('only takes an order its frame can have', () {
      final box = rectangleLoop(0, 0, 10, 5);
      final s = Sketch.empty.withFrame(box);
      expect(s.withFrameOrder(box.sublist(1)), isNull);
      expect(s.withFrameOrder(rectangleLoop(0, 0, 10, 6)), isNull);
      expect(s.withFrameOrder([box[0], box[2], box[1], box[3]]), isNull);
      final back = s.withFrameOrder(reverseLoop(box))!;
      expect(back.frame, s.frame.reversed);
    });
  });

  group('sheet metal', () {
    final sketch = Sketch.fromLoops([
      rectangleLoop(0, 0, 80, 50),
      circleLoop(12, 9, 4),
    ]);
    SheetMetalPart bracket({FoldProfile? profile}) => SheetMetalPart(
      outline: rectangleLoop(0, 0, 80, 50),
      thickness: 2,
      radius: 3,
      forms: const [
        SheetLouvre(
          x: 40,
          y: 25,
          length: 20,
          width: 8,
          rotation: 0.3,
          depth: 4,
          radius: 0.5,
        ),
      ],
      flanges: [
        SheetFlange(
          edge: 0,
          length: 25,
          angle: 1.2,
          endCorner: const CornerJoint(style: CornerStyle.firstOver, gap: 0.5),
          holes: [circleLoop(15, 9, 3)],
          forms: [
            SheetStamp(outline: circleLoop(45, 8, 5), depth: 4, radius: 0.5),
          ],
          flanges: const [
            SheetFlange(
              edge: 2,
              length: 12,
              startInset: 10,
              endInset: 4,
              startMiter: 0.3,
            ),
          ],
        ),
        const SheetFlange(
          edge: 1,
          length: 30,
          position: FlangePosition.materialInside,
        ),
        const SheetFlange(
          edge: 2,
          length: 14,
          angle: pi / 4,
          jog: 9,
          startInset: 12,
          down: true,
        ),
        const SheetFlange(
          edge: 3,
          length: 20,
          startInset: 5,
          endInset: 5,
          bendStart: BendEnd(flare: 2),
          bendEnd: BendEnd(miter: 1),
        ),
      ],
    ).withSketch(sketch);

    test('is the same blank bent the other way', () {
      final part = bracket(), other = part.mirrored;
      for (final plane in planes) {
        const at = Frame3.world;
        final place = other.mirroredFrame(
          Frame3(const CadVec3(1, 2, 3), at.y, at.z, at.x),
          plane,
        );
        expect(place.x.cross(place.y).dot(place.z), closeTo(1, 1e-12));
        expectMirrored(
          part.mesh().points.map(
            Frame3(const CadVec3(1, 2, 3), at.y, at.z, at.x).movePoint,
          ),
          other.mesh().points.map(place.movePoint),
          plane,
        );
      }
      expect(
        other.mesh(tolerance: 0.001).volume,
        closeTo(part.mesh(tolerance: 0.001).volume, 0.3),
      );
      final a = part.flatPattern(), b = other.flatPattern();
      expect(b.problems, a.problems);
      expect(loopToJson(b.outline), loopToJson(a.outline));
      expect(b.holes.map(loopToJson), a.holes.map(loopToJson));
      for (final (i, bend) in b.bends.indexed) {
        expect(bend.down, !a.bends[i].down);
        expect(bend.angle, a.bends[i].angle);
        expect(bend.allowance, a.bends[i].allowance);
      }
      expect(other.sketch, same(part.sketch));
      expect(jsonEncode(other.mirrored.toJson()), jsonEncode(part.toJson()));
      expect(solidOfSheetMetal(bracketWithoutForms(other)).problems(), isEmpty);
    });

    test('with its history', () {
      final history = SheetHistory.of(bracket());
      final named = history
          .rename(1, 'Vent')
          .suppress(history.steps.last.id, true);
      final whole = SheetHistory([
        ...named.steps,
        const SheetStep(id: 99, on: 0, shape: OtherShape('weld', data: 3)),
      ]);
      final other = whole.mirrored;
      expect(other.step(1).name, 'Vent');
      expect(other.step(99).shape, same(whole.step(99).shape));
      expect(other.steps.map((s) => s.id), whole.steps.map((s) => s.id));
      expect(
        jsonEncode(other.build().part.toJson()),
        jsonEncode(whole.build().part.mirrored.toJson()),
      );
      expect(jsonEncode(other.mirrored.toJson()), jsonEncode(whole.toJson()));
    });

    test('with bends along a line, folded and unfolded', () {
      final part = SheetMetalPart(
        outline: rectangleLoop(0, 0, 80, 50),
        thickness: 2,
        radius: 3,
        folds: const [SheetFold(edge: 0, distance: 15, angle: 0.8)],
        flanges: const [
          SheetFlange(
            edge: 2,
            length: 40,
            folds: [SheetFold(edge: 2, distance: 12, angle: 1, down: true)],
          ),
        ],
      );
      final other = part.mirrored;
      expect(other.folds.single.down, isTrue);
      expect(other.flanges.single.folds.single.down, isFalse);
      expectMirrored(
        part.mesh().points,
        other.mesh().points.map(
          other.mirroredFrame(Frame3.world, planes.last).movePoint,
        ),
        planes.last,
      );
      final history = SheetHistory([
        ...SheetHistory.of(part).steps,
        const SheetStep(id: 99, on: 0, shape: UnfoldShape()),
      ]);
      for (final count in [null, history.steps.length - 1]) {
        expect(
          jsonEncode(history.mirrored.build(count: count).part.toJson()),
          jsonEncode(history.build(count: count).part.mirrored.toJson()),
        );
      }
    });

    test('folded from a profile, which still drives it', () {
      var s = Sketch.empty;
      final ids = <int>[];
      for (final (x, y) in [
        (0.0, 20.0),
        (0.0, 0.0),
        (50.0, 0.0),
        (70.0, 25.0),
      ]) {
        final int id;
        (s, id) = s.addPoint(x, y);
        ids.add(id);
      }
      for (var i = 0; i < 3; i++) {
        (s, _) = s.addLine(ids[i], ids[i + 1]);
      }
      final part = foldSheet(s, width: 30, thickness: 2);
      final other = part.mirrored;
      expect(other.profile!.flip, isTrue);
      final again = other.withProfile(width: 40);
      final plane = MirrorPlane(const CadVec3(0, 0, 1), CadVec3.unitZ);
      expectMirrored(
        part.withProfile(width: 40).mesh().points,
        again.mesh().points,
        plane,
      );
    });
  });
}

SheetMetalPart bracketWithoutForms(SheetMetalPart p) => p
    .copyWith(forms: const [])
    .updateFlange([0], (f) => f.copyWith(forms: const []));
