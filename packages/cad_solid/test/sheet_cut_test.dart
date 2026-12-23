import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

SheetCut box(CadVec3 at, double x, double y, double z, {double turn = 0}) =>
    SheetCut(
      SolidFeature(
        kind: SolidKind.box,
        sizes: {SolidSize.length: x, SolidSize.width: y, SolidSize.height: z},
        position: at,
        rotation: CadVec3(turn, 0),
      ),
    );

SheetCut rod(CadVec3 at, double r, double h, {CadVec3 turn = CadVec3.zero}) =>
    SheetCut(
      SolidFeature(
        kind: SolidKind.cylinder,
        sizes: {SolidSize.radius: r, SolidSize.height: h},
        position: at,
        rotation: turn,
      ),
    );

/// 100 x 60, 2 thick, with a 40 flange along the far edge.
SheetMetalPart bracket({
  double angle = math.pi / 2,
  bool down = false,
  List<SheetForm> forms = const [],
}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  forms: forms,
  flanges: [SheetFlange(edge: 2, length: 40, angle: angle, down: down)],
);

double flatArea(FlatPattern f) =>
    loopArea(f.outline).abs() -
    f.holes.fold(0.0, (s, h) => s + loopArea(h).abs());

/// [part] with [cuts], after checking that its flat pattern, its folded and
/// its half folded mesh agree.
SheetMetalPart cut(SheetMetalPart part, List<SheetCut> cuts) {
  final out = part.copyWith(cuts: cuts);
  final area = flatArea(out.flatPattern());
  for (final fold in [0.0, 0.4, 1.0]) {
    final m = out.mesh(fold: fold, tolerance: 0.005);
    expect(m.isClosed, isTrue, reason: 'fold $fold');
    if (fold == 0 && part.forms.isEmpty) {
      expect(m.volume, closeTo(area * part.thickness, area * 1e-3));
    }
  }
  return out;
}

void main() {
  test('a rod makes a round hole', () {
    final p = cut(bracket(), [rod(const CadVec3(30, 20, -5), 5, 20)]);
    final f = p.flatPattern();
    final hole = f.holes.single;
    expect(hole.length, 2);
    expect(hole.every((v) => (v.bulge.abs() - 1).abs() < 1e-9), isTrue);
    expect(loopArea(hole), closeTo(-25 * math.pi, 1e-6));
    expect(f.bends, hasLength(1));
    expect(f.problems, isEmpty);
    final whole = bracket().mesh(tolerance: 0.002).volume;
    expect(whole - p.mesh(tolerance: 0.002).volume, closeTo(50 * math.pi, 0.1));
  });

  test('a box cuts a notch at an edge', () {
    final p = cut(bracket(), [box(const CadVec3(20, -5, -5), 10, 15, 20)]);
    final f = p.flatPattern();
    expect(f.holes, isEmpty);
    expect(f.outline, hasLength(8));
    final plain = bracket().flatPattern();
    expect(flatArea(plain) - flatArea(f), closeTo(100, 1e-6));
  });

  for (final down in [false, true]) {
    test('a slot across a bend ${down ? 'down' : 'up'}', () {
      final start = bracket(down: down);
      final p = cut(start, [box(CadVec3(40, 40, down ? -20 : -5), 20, 30, 25)]);
      final f = p.flatPattern();
      final slot = f.holes.single;
      expect(slot, hasLength(4));
      expect(f.bends, hasLength(2));
      expect(
        f.bends.fold(0.0, (s, b) => s + (b.end - b.start).length),
        closeTo(80, 1e-6),
      );
      final xs = [for (final v in slot) v.x]..sort();
      expect(xs.first, closeTo(40, 1e-6));
      expect(xs.last, closeTo(60, 1e-6));
      expect(flatArea(start.flatPattern()) - flatArea(f), greaterThan(400));
      expect(p.flatPattern().problems, isEmpty);
    });
  }

  test('a rod through a bend, at a slant to it', () {
    final p = cut(bracket(), [
      rod(
        const CadVec3(50, 50, 10),
        6,
        40,
        turn: const CadVec3(-0.75 * math.pi, 0),
      ),
    ]);
    final f = p.flatPattern();
    expect(f.holes, hasLength(1));
    expect(f.bends, hasLength(2));
  });

  test('a rod across both a wall at 120 degrees and the base', () {
    final p = cut(bracket(angle: math.pi * 2 / 3), [
      rod(const CadVec3(50, 52, -5), 3, 60),
    ]);
    // Through the base, and slanted through the wall over it.
    expect(p.flatPattern().holes, hasLength(2));
  });

  test('takes away the end of the flange', () {
    final p = cut(bracket(), [box(const CadVec3(-1, 50, 20), 102, 20, 50)]);
    expect(p.flatPattern().holes, isEmpty);
    expect(p.mesh().bounds.$2.z, closeTo(20, 1e-6));
  });

  test('a cut near a bend is pointed out', () {
    final p = cut(bracket(), [rod(const CadVec3(30, 53, -5), 2, 20)]);
    expect(p.flatPattern().problems, [FlatPatternProblem.holeNearBend]);
  });

  test('keeps stamps and holes', () {
    final p = cut(
      bracket(
        forms: [
          SheetStamp(
            outline: circleLoop(70, 25, 8),
            depth: 4,
            angle: math.pi / 3,
          ),
        ],
      ).addHole(circleLoop(20, 40, 4)),
      [rod(const CadVec3(30, 20, -5), 5, 20)],
    );
    expect(p.flatPattern().holes, hasLength(2));
    expect(p.flatPattern().forms, hasLength(1));
    expect(
      () => p.copyWith(cuts: [rod(const CadVec3(62, 25, -5), 3, 20)]).mesh(),
      throwsA(isA<SheetMetalException>()),
    );
  });

  test('says what is wrong', () {
    Matcher says(String text) => throwsA(
      isA<SheetMetalException>().having(
        (e) => e.message,
        'message',
        contains(text),
      ),
    );
    void fails(SheetCut c, String text) =>
        expect(() => bracket().copyWith(cuts: [c]).flatPattern(), says(text));
    fails(rod(const CadVec3(300, 20, -5), 5, 20), 'through the sheet');
    fails(rod(const CadVec3(30, 20, 1.5), 5, 1), 'through the sheet');
    fails(box(const CadVec3(-1, 20, -1), 102, 5, 4), 'in pieces');
    fails(box(const CadVec3(-10, -10, -10), 200, 200, 200), 'nothing');
    fails(rod(const CadVec3(30, 20, -5), -1, 20), "can't be made");
  });

  test('is saved', () {
    final p = bracket().copyWith(cuts: [rod(const CadVec3(30, 20, -5), 5, 20)]);
    final back = SheetMetalPart.fromJson(jsonDecode(jsonEncode(p.toJson())));
    expect(back.toJson(), p.toJson());
    expect(back.flatPattern().holes, hasLength(1));
  });

  group('as an exact solid', () {
    void agrees(SheetMetalPart p, double within) {
      final solid = solidOfSheetMetal(p);
      expect(solid.problems(), isEmpty);
      expect(solid.lumps, hasLength(1));
      expect(
        meshSolid(solid, tolerance: 0.005).volume,
        closeTo(p.mesh(tolerance: 0.005).volume, within),
      );
    }

    test('square to the sheet', () {
      final p = bracket().copyWith(
        cuts: [rod(const CadVec3(30, 20, -5), 5, 20)],
      );
      agrees(p, 0.8);
      expect(
        solidOfSheetMetal(p).faces.where((f) => f.surface is CylinderSurface),
        hasLength(2 + 2),
      );
    });

    test('slanted through a wall', () {
      agrees(
        bracket(angle: math.pi * 2 / 3)
            .copyWith(cuts: [rod(const CadVec3(50, 52, -5), 3, 60)]),
        0.8,
      );
    });

    test('across a bend', () {
      agrees(
        bracket().copyWith(cuts: [box(const CadVec3(40, 40, -5), 20, 30, 25)]),
        0.8,
      );
    });

    test('that only dents one side elsewhere', () {
      // Through the base, and half a millimetre into the wall.
      final p = bracket().copyWith(
        cuts: [box(const CadVec3(40, 30, -5), 20, 28.5, 25)],
      );
      expect(p.flatPattern().holes, hasLength(1));
      agrees(p, 0.5);
    });

    test('with the flange unfolded', () {
      final p = bracket();
      final open = p.copyWith(
        flanges: [p.flanges.single.copyWith(unbent: true)],
        cuts: [
          box(const CadVec3(40, 40, -5), 20, 30, 25),
          rod(
            const CadVec3(20, 70, 25),
            4,
            20,
            turn: const CadVec3(math.pi / 2, 0),
          ),
        ],
      );
      expect(open.flatPattern().holes, hasLength(2));
      expect(open.mesh().isClosed, isTrue);
      agrees(open, 0.8);
    });
  });

  group('in the history', () {
    final cutting = rod(const CadVec3(30, 20, -5), 5, 20);
    final gone = rod(const CadVec3(300, 20, -5), 5, 20);

    test('is a step on the base', () {
      final p = bracket().copyWith(cuts: [cutting]);
      final h = SheetHistory.of(p);
      expect(h.steps.last.shape, isA<CutShape>());
      expect(h.steps.last.on, h.steps.first.id);
      final back = SheetHistory.fromJson(jsonDecode(jsonEncode(h.toJson())));
      expect(back.toJson(), h.toJson());
      final built = back.build();
      expect(built.errors, isEmpty);
      expect(built.part.flatPattern().holes, hasLength(1));
      final lines = built.outline(back.steps.last);
      expect(lines, hasLength(2));
      expect(lines.last.every((q) => (q.z - 2).abs() < 1e-9), isTrue);
    });

    test('is added, changed and removed by editing the part', () {
      var h = SheetHistory.of(bracket());
      var b = h.build();
      h = h.edited(b, b.part.copyWith(cuts: [cutting]));
      expect(h.steps, hasLength(3));
      b = h.build();
      h = h.edited(
        b,
        b.part.copyWith(cuts: [rod(const CadVec3(40, 20, -5), 6, 20)]),
      );
      expect(h.steps, hasLength(3));
      b = h.build();
      expect(b.part.cuts.single.solid.sizes[SolidSize.radius], 6);
      h = h.edited(b, b.part.copyWith(cuts: const []));
      expect(h.steps, hasLength(2));
    });

    test('is left out when it no longer fits', () {
      final h = SheetHistory.of(bracket().copyWith(cuts: [cutting, gone]));
      final b = h.build();
      expect(b.errors.keys, [h.steps.last.id]);
      expect(b.part.cuts, hasLength(1));
      expect(b.outline(h.steps.last), isEmpty);
      final off = h.suppress(h.steps[2].id, true).build();
      expect(off.part.cuts, isEmpty);
    });
  });

  for (final miter in [1.0, -0.5]) {
    test('goes through a bend with mitred ends, $miter', () {
      final p = SheetMetalPart(
        outline: rectangleLoop(0, 0, 100, 60),
        thickness: 2,
        flanges: [
          SheetFlange(
            edge: 2,
            length: 40,
            bendStart: BendEnd(overhang: 3, miter: miter),
            bendEnd: BendEnd(overhang: 3, miter: miter),
          ),
        ],
      );
      cut(p, [
        box(const CadVec3(-5, 50, 1), 10, 12, 12),
        rod(const CadVec3(97, 54, -5), 2, 20),
      ]);
    });
  }

  test('goes through a jog, a hem and mitred flanges', () {
    final tray = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 1.5,
      flanges: [
        const SheetFlange(edge: 1, length: 20, startMiter: 0.3, endMiter: 0.3),
        SheetFlange(
          edge: 2,
          length: 30,
          flanges: [
            const SheetFlange(edge: 2, length: 10, angle: math.pi, radius: 0.2),
          ],
        ),
        const SheetFlange(edge: 3, length: 15, down: true, jog: 8),
      ],
    );
    cut(tray, [
      rod(const CadVec3(30, 40, 10), 4, 60, turn: const CadVec3(-1.3, 0)),
      box(const CadVec3(90, 20, -5), 20, 12, 12),
      box(const CadVec3(-10, 35, -20), 20, 12, 25),
      rod(const CadVec3(50, 58, 1), 5, 40),
    ]);
  });
}
