import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const quarter = math.pi / 2;

/// A 100 x 60 plate, 2 thick, with 3 inside radius and a K-factor of 0.4.
SheetMetalPart plate({List<SheetFlange> flanges = const []}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  radius: 3,
  rule: const KFactorRule(0.4),
  flanges: flanges,
);

/// Flat length of a quarter turn on [plate].
const ba = quarter * (3 + 0.4 * 2);

Matcher failsWith(String text) => throwsA(
  isA<SheetMetalException>().having((e) => '$e', 'message', contains(text)),
);

(double, double, double) size(TriMesh m) {
  final (lo, hi) = m.bounds;
  return (hi.x - lo.x, hi.y - lo.y, hi.z - lo.z);
}

/// Checks that [part] is one closed solid whose volume matches its blank:
/// the flat pieces keep their volume and each bend is an exact sector.
void checkSolid(SheetMetalPart part) {
  final flat = part.flatPattern();
  final mesh = part.mesh(tolerance: 1e-4);
  expect(mesh.isClosed, isTrue);
  var volume = flat.area * part.thickness;
  for (final b in flat.bends) {
    final r = b.radius, t = part.thickness;
    volume +=
        b.length *
        (b.angle / 2 * ((r + t) * (r + t) - r * r) - b.allowance * t);
  }
  expect(mesh.volume, closeTo(volume, volume * 1e-4));
  final open = part.mesh(tolerance: 1e-4, fold: 0);
  expect(open.isClosed, isTrue);
  expect(open.volume, closeTo(flat.area * part.thickness, volume * 1e-4));
  expect(part.mesh(fold: 0.5).isClosed, isTrue);
}

/// Checks that [part] is the same as an exact solid, as STEP files have it.
void checkExact(SheetMetalPart part) {
  final solid = solidOfSheetMetal(part);
  expect(solid.problems(), isEmpty);
  final mesh = meshSolid(solid, tolerance: 0.002, angle: 0.06);
  expect(mesh.isClosed, isTrue);
  final volume = part.mesh(tolerance: 0.002).volume;
  expect(mesh.volume, closeTo(volume, 5e-4 * volume));
}

void main() {
  test('a plate is a box, whichever way its outline runs', () {
    final p = SheetMetalPart(
      outline: reverseLoop(rectangleLoop(0, 0, 100, 60)),
      thickness: 2,
    );
    expect(p.radius, 2);
    expect(loopArea(p.outline), 6000);
    expect(size(p.mesh()), (100, 60, 2));
    expect(p.mesh().volume, closeTo(12000, 1e-6));
    checkSolid(p);
  });

  test('one flange: folded size, flat length and bend table', () {
    final p = plate(flanges: [const SheetFlange(edge: 1, length: 30)]);
    // The bend starts at the edge: 100, then radius and thickness. The
    // outside length runs from the underside.
    final (x, y, z) = size(p.mesh(tolerance: 1e-4));
    expect(x, closeTo(105, 1e-6));
    expect(y, closeTo(60, 1e-6));
    expect(z, closeTo(30, 1e-6));

    final flat = p.flatPattern();
    expect(flat.problems, isEmpty);
    expect(flat.area, closeTo((100 + ba + 25) * 60, 1e-6));
    final b = flat.bends.single;
    expect(b.path, [0]);
    expect(b.length, closeTo(60, 1e-9));
    expect(b.start.x, closeTo(100 + ba / 2, 1e-9));
    expect(b.start.y, closeTo(0, 1e-9));
    expect(b.end.y, closeTo(60, 1e-9));
    expect(b.allowance, closeTo(ba, 1e-9));
    // Outside lengths 105 and 30 less the deduction give the flat length.
    expect(105 + 30 - b.deduction!, closeTo(100 + ba + 25, 1e-9));
    checkSolid(p);
  });

  test('flange positions keep the size their names promise', () {
    double width(FlangePosition position) => size(
      plate(flanges: [SheetFlange(edge: 1, length: 30, position: position)])
          .mesh(tolerance: 1e-5),
    ).$1;
    expect(width(FlangePosition.bendOutside), closeTo(105, 1e-6));
    expect(width(FlangePosition.materialOutside), closeTo(102, 1e-6));
    expect(width(FlangePosition.materialInside), closeTo(100, 1e-6));
  });

  test('an offset moves the bend out or in', () {
    for (final position in FlangePosition.values) {
      for (final offset in [-12.0, 0.0, 12.0]) {
        SheetMetalPart part(double offset) => plate(
          flanges: [
            // In from the ends, with reliefs, and right to them.
            SheetFlange(
              edge: 1,
              length: 30,
              position: position,
              offset: offset,
              startInset: 15,
              endInset: 10,
            ),
            SheetFlange(
              edge: 2,
              length: 30,
              position: position,
              offset: offset,
              endCorner: const CornerJoint(style: CornerStyle.meet),
            ),
            SheetFlange(
              edge: 3,
              length: 30,
              position: position,
              offset: offset,
            ),
          ],
        );
        final p = part(offset);
        expect(p.flatPattern().problems, isEmpty);
        checkSolid(p);
        final (x, y, _) = size(p.mesh(tolerance: 1e-5));
        final (x0, y0, _) = size(part(0).mesh(tolerance: 1e-5));
        // Beside the flange that is set in, the plate itself stays.
        if (offset > 0) expect(x - x0, closeTo(2 * offset, 1e-6));
        expect(y - y0, closeTo(offset, 1e-6));
        expect(
          SheetMetalPart.fromJson(p.toJson()).flanges.first.offset,
          offset,
        );
      }
    }
    expect(
      () => plate(
        flanges: [
          const SheetFlange(edge: 1, length: 30, offset: double.infinity),
        ],
      ).mesh(),
      throwsA(isA<SheetMetalException>()),
    );
  });

  test('tangent placement keeps the bend inside the edge', () {
    for (final angle in [0.3, math.pi / 3, quarter, 2 * math.pi / 3, math.pi]) {
      final p = plate(
        flanges: [
          SheetFlange(
            edge: 1,
            length: 30,
            angle: angle,
            position: FlangePosition.tangent,
          ),
        ],
      );
      checkSolid(p);
      final bend = p.folded().bends.values.single;
      // The furthest that the outside of the bend goes.
      final out = 5 * (angle < quarter ? math.sin(angle) : 1);
      expect(bend.from.origin.x + out, closeTo(100, 1e-9));
      expect(p.toJson(), SheetMetalPart.fromJson(p.toJson()).toJson());
    }
  });

  test('a radius given on the outside', () {
    SheetMetalPart part(SheetFlange f, {double thickness = 2}) =>
        plate(flanges: [f]).copyWith(thickness: thickness);
    const inside = SheetFlange(edge: 1, length: 30, radius: 4);
    final outside = inside.measuredOutside(true, 2);
    expect((outside.radius, outside.radiusOutside), (6, true));
    expect(outside.measuredOutside(false, 2).radius, 4);
    expect(part(outside).mesh().volume, part(inside).mesh().volume);
    checkSolid(part(outside));
    // It stays when the sheet gets thicker, and may be as sharp as can be.
    double bend(SheetMetalPart p) => p.flatPattern().bends.single.radius;
    expect(bend(part(outside, thickness: 3)), 3);
    expect(bend(part(outside.copyWith(radius: 2))), 0);
    // One that has none of its own goes on without.
    final plain = const SheetFlange(
      edge: 1,
      length: 30,
    ).measuredOutside(true, 2);
    expect(plain.radius, isNull);
    expect(bend(part(plain)), 3);
    expect(SheetFlange.fromJson(outside.toJson()).insideRadius(2), 4);
  });

  test('an angle given between the faces', () {
    final f = const SheetFlange(
      edge: 1,
      length: 30,
      angleIncluded: true,
    ).withShownAngle(math.pi / 3);
    expect(f.angle, closeTo(2 * math.pi / 3, 1e-12));
    expect(SheetFlange.fromJson(f.toJson()).shownAngle, f.shownAngle);
    expect(f.copyWith(angleIncluded: false).shownAngle, f.angle);
  });

  test('a bend with a K-factor of its own', () {
    double flat(SheetFlange f) =>
        plate(flanges: [f]).flatPattern().bends.first.allowance;
    const f = SheetFlange(edge: 1, length: 30, kFactor: 0.5);
    expect(flat(f), closeTo(quarter * 4, 1e-9));
    expect(flat(f.copyWith(allowance: 7)), closeTo(quarter * 4, 1e-9));
    expect(flat(f.copyWith(kFactor: () => null)), closeTo(ba, 1e-9));
    expect(flat(SheetFlange.fromJson(f.toJson())), closeTo(quarter * 4, 1e-9));
    checkSolid(plate(flanges: [f]));
    // Both bends of a jog.
    final jog = plate(flanges: [f.copyWith(jog: 12)]).flatPattern();
    expect(jog.bends, hasLength(2));
    for (final b in jog.bends) {
      expect(b.allowance, closeTo(quarter * 4, 1e-9));
    }
  });

  test('a flange wider than its bend at the sides', () {
    for (final (start, end) in [(8.0, 0.0), (0.0, 5.0), (8.0, 5.0)]) {
      for (final inset in [0.0, 10.0]) {
        final f = SheetFlange(
          edge: 1,
          length: 30,
          startInset: inset,
          endInset: inset,
          startExtension: start,
          endExtension: end,
        );
        final p = plate(flanges: [f]);
        final flat = p.flatPattern();
        expect(flat.problems, isEmpty);
        expect(flat.bends.single.length, closeTo(60 - 2 * inset, 1e-9));
        checkSolid(p);
        checkExact(p);
        final folded = p.folded().bends.values.single.beyond.outline;
        final xs = [for (final v in folded) v.x];
        final wide = xs.reduce(math.max) - xs.reduce(math.min);
        expect(wide, closeTo(60 - 2 * inset + start + end, 1e-9));
        // The start of the flange is at the start of its edge.
        final (lo, hi) = p.mesh().bounds;
        expect(lo.y, closeTo(math.min(0, inset - start), 1e-6));
        expect(hi.y, closeTo(math.max(60, 60 - inset + end), 1e-6));
        // Its own sides can still bend, and be cut at an angle.
        checkSolid(
          plate(
            flanges: [
              f.copyWith(
                startMiter: 0.2,
                flanges: [
                  const SheetFlange(edge: 1, length: 15),
                  const SheetFlange(edge: 3, length: 15),
                ],
              ),
            ],
          ),
        );
        expect(SheetMetalPart.fromJson(p.toJson()).toJson(), p.toJson());
      }
    }
  });

  test('a bend that goes on past the ends of its edge', () {
    for (final position in FlangePosition.values) {
      final p = plate(
        flanges: [
          SheetFlange(
            edge: 1,
            length: 30,
            position: position,
            startInset: -4,
            endInset: -6,
          ),
        ],
      );
      final flat = p.flatPattern();
      expect(flat.problems, isEmpty);
      expect(p.mesh(tolerance: 1e-4).isClosed, isTrue);
      final (lo, hi) = p.mesh().bounds;
      expect(lo.y, closeTo(-4, 1e-6));
      expect(hi.y, closeTo(66, 1e-6));
      checkExact(p);
    }
    // Also where a bend across the plate cuts the edge short.
    final folded = plate(
      flanges: [const SheetFlange(edge: 1, length: 20, startInset: -4)],
    ).addFold(const SheetFold(edge: 3, distance: 40));
    expect(folded.mesh().isClosed, isTrue);
  });

  test('a length from the inside faces', () {
    for (final angle in [math.pi / 3, math.pi / 2, 2 * math.pi / 3]) {
      double height(FlangeLength measure, double length) => plate(
        flanges: [
          SheetFlange(edge: 1, length: length, angle: angle, measure: measure),
        ],
      ).flatPattern().area;
      final reach = math.min<double>(1, math.tan(angle / 2));
      expect(
        height(FlangeLength.inside, 30),
        closeTo(height(FlangeLength.outside, 30 + 2 * reach), 1e-6),
      );
    }
  });

  test('bending down goes below the plate and keeps the same blank', () {
    const up = SheetFlange(edge: 1, length: 30);
    final p = plate(flanges: [up.copyWith(down: true)]);
    final (lo, hi) = p.mesh(tolerance: 1e-4).bounds;
    expect(hi.z, closeTo(2, 1e-6));
    expect(lo.z, closeTo(-28, 1e-6));
    expect(
      p.flatPattern().area,
      closeTo(plate(flanges: [up]).flatPattern().area, 1e-9),
    );
    checkSolid(p);
  });

  test('acute, obtuse and half-turn bends', () {
    for (final (angle, position) in [
      (math.pi / 6, FlangePosition.materialInside),
      (math.pi * 2 / 3, FlangePosition.materialInside),
      (math.pi, FlangePosition.bendOutside),
    ]) {
      checkSolid(
        plate(
          flanges: [
            SheetFlange(
              edge: 0,
              length: 20,
              angle: angle,
              position: position,
              measure: FlangeLength.tangent,
            ),
          ],
        ),
      );
    }
    final hem = plate(
      flanges: [const SheetFlange(edge: 0, length: 20, angle: math.pi)],
    );
    expect(hem.flatPattern().bends.single.deduction, isNull);
    // Sheet, gap of twice the radius, sheet.
    expect(size(hem.mesh(tolerance: 1e-4)).$3, closeTo(10, 1e-6));
  });

  test('a tray: four sides keep the outside size and notch the corners', () {
    final tray = plate(
      flanges: [
        for (var i = 0; i < 4; i++)
          SheetFlange(
            edge: i,
            length: 20,
            position: FlangePosition.materialInside,
          ),
      ],
    );
    final (x, y, z) = size(tray.mesh(tolerance: 1e-5));
    expect(x, closeTo(100, 1e-6));
    expect(y, closeTo(60, 1e-6));
    expect(z, closeTo(20, 1e-6));
    final flat = tray.flatPattern();
    expect(flat.problems, isEmpty);
    expect(flat.bends.map((b) => b.length.round()), [90, 50, 90, 50]);
    final side = ba + 15;
    expect(flat.area, closeTo(90 * 50 + 2 * (90 + 50) * side, 1e-6));
    checkSolid(tray);
  });

  test('a strip no wider than its relief goes with it', () {
    // End flanges set in between two walls, as on a bracket: the bends of
    // the walls run on past the notches.
    SheetMetalPart bracket(double gap) => plate(
      flanges: [
        for (final edge in [1, 3]) SheetFlange(edge: edge, length: 40),
        for (final edge in [0, 2])
          SheetFlange(
            edge: edge,
            length: 15,
            startInset: gap,
            endInset: gap,
            position: FlangePosition.materialInside,
          ),
      ],
    );
    final p = bracket(1);
    checkSolid(p);
    final flat = p.flatPattern();
    // The bends start 5 in and the reliefs go 5 past that.
    final wall = ba + 35, end = ba + 10;
    expect(
      flat.area,
      closeTo(100 * 60 + 2 * 60 * wall + 2 * 98 * (end - 5) - 4 * 10, 1e-6),
    );
    expect(meshSolid(solidOfSheetMetal(p)).volume, closeTo(p.mesh().volume, 2));
    // The gap is there when folded, and gets a strip once it has room.
    checkSolid(bracket(2));
    expect(
      p.flatPattern().outline.length,
      lessThan(bracket(2.5).flatPattern().outline.length),
    );

    // Without a wall beside it, the corner of the plate goes.
    for (final f in const [
      SheetFlange(edge: 0, length: 20, startInset: 1),
      SheetFlange(edge: 0, length: 20, endInset: 1),
    ]) {
      final p = plate(flanges: [f]);
      checkSolid(p);
      expect(p.flatPattern().area, closeTo(6000 + 99 * (ba + 15) - 5, 1e-6));
      expect(p.folded().outline, hasLength(6));
    }

    // Two flanges that would each cut the other's bend still need room, and
    // so does one at a corner that isn't square.
    expect(
      plate(
        flanges: const [
          SheetFlange(edge: 0, length: 20, endInset: 1),
          SheetFlange(edge: 1, length: 20, startInset: 3),
        ],
      ).flatPattern,
      failsWith('strip'),
    );
    expect(
      SheetMetalPart(
        outline: const [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(100, 0),
          CadPolylineVertex(120, 60),
          CadPolylineVertex(0, 60),
        ],
        thickness: 2,
        flanges: const [SheetFlange(edge: 0, length: 20, endInset: 1)],
      ).flatPattern,
      failsWith('strip'),
    );
    // Nor can a lip cut into the bend its wall hangs from.
    expect(
      plate(
        flanges: const [
          SheetFlange(
            edge: 0,
            length: 40,
            flanges: [SheetFlange(edge: 1, length: 20, startInset: 1)],
          ),
        ],
      ).flatPattern,
      failsWith('strip'),
    );
  });

  test('rounds the far corners of a flange', () {
    final cut = (4 - math.pi) / 2; // two corners of radius 1
    SheetMetalPart wall(SheetFlange f) => plate(flanges: [f]);
    const f = SheetFlange(edge: 0, length: 20, cornerRadius: 5);
    final p = wall(f);
    checkSolid(p);
    expect(
      p.flatPattern().area,
      closeTo(6000 + 100 * (ba + 15) - 25 * cut, 1e-6),
    );
    expect(p.flatPattern().bends.single.length, 100);
    expect(meshSolid(solidOfSheetMetal(p)).volume, closeTo(p.mesh().volume, 1));
    expect(SheetFlange.fromJson(f.toJson()).cornerRadius, 5);
    expect(
      const SheetFlange(edge: 0, length: 9).toJson(),
      isNot(contains('cornerRadius')),
    );

    // All the way across, on a miter, and past a jog.
    checkSolid(
      wall(
        const SheetFlange(
          edge: 1,
          length: 40,
          startInset: 20,
          endInset: 20,
          cornerRadius: 10,
        ),
      ),
    );
    checkSolid(
      wall(f.copyWith(startMiter: math.pi / 6, endMiter: -math.pi / 9)),
    );
    final jog = wall(f.copyWith(jog: 12));
    checkSolid(jog);
    expect(
      wall(f.copyWith(jog: 12, cornerRadius: 0)).flatPattern().area -
          jog.flatPattern().area,
      closeTo(25 * cut, 1e-6),
    );

    // A lip along the far edge takes both corners.
    final lip = wall(
      f.copyWith(flanges: const [SheetFlange(edge: 2, length: 10)]),
    );
    checkSolid(lip);
    expect(
      lip.flatPattern().area,
      closeTo(6000 + 100 * (2 * ba + 15 + 5), 1e-6),
    );

    expect(wall(f.copyWith(cornerRadius: 16)).flatPattern, failsWith('fit'));
    expect(
      wall(f.copyWith(cornerRadius: -1)).flatPattern,
      failsWith('negative'),
    );
  });

  test('a flange part-way along an edge gets reliefs', () {
    SheetMetalPart tab(BendRelief relief) => plate(
      flanges: [
        SheetFlange(
          edge: 2,
          length: 20,
          startInset: 30,
          endInset: 40,
          relief: relief,
        ),
      ],
    );
    final tabArea = 30 * (ba + 15);
    final plain = tab(BendRelief.none);
    expect(plain.flatPattern().area, closeTo(6000 + tabArea, 1e-6));
    // Thickness wide, thickness plus radius deep, both sides.
    final cut = tab(const BendRelief());
    expect(cut.flatPattern().area, closeTo(6000 + tabArea - 20, 1e-6));
    final round = tab(
      const BendRelief(shape: ReliefShape.obround, width: 4, depth: 6),
    );
    expect(
      round.flatPattern().area,
      closeTo(6000 + tabArea - 2 * (4 * 4 + math.pi * 2), 1e-6),
    );
    // Too shallow to round: stays square.
    final shallow = tab(
      const BendRelief(shape: ReliefShape.obround, width: 4, depth: 1),
    );
    expect(shallow.flatPattern().area, closeTo(6000 + tabArea - 8, 1e-6));
    [plain, cut, round, shallow].forEach(checkSolid);
  });

  test('several flanges on one edge, apart, close and touching', () {
    SheetMetalPart two(double gap, {BendRelief relief = const BendRelief()}) =>
        plate(
          flanges: [
            SheetFlange(
              edge: 0,
              length: 15,
              startInset: 40 + gap,
              position: FlangePosition.materialInside,
              relief: relief,
            ),
            SheetFlange(
              edge: 0,
              length: 20,
              endInset: 60,
              down: true,
              relief: relief,
            ),
          ],
        );
    for (final gap in [0.0, 1.0, 10.0]) {
      final p = two(gap);
      expect(p.flatPattern().bends, hasLength(2));
      checkSolid(p);
      checkSolid(two(gap, relief: BendRelief.none));
    }
    // Paths follow the order the flanges were added in, not the edge.
    expect(two(10).flatPattern().bends.map((b) => b.path.single), [1, 0]);
  });

  test('the edge steps back out after a flange that moved it in', () {
    const f = SheetFlange(
      edge: 0,
      length: 20,
      endInset: 60,
      position: FlangePosition.materialInside,
      relief: BendRelief.none,
    );
    final p = plate(flanges: [f, f.copyWith(startInset: 60, endInset: 0)]);
    // 5 in under each flange, nothing in the 20 between them.
    expect(
      p.flatPattern().area,
      closeTo(6000 - 2 * 40 * 5 + 2 * 40 * (ba + 15), 1e-6),
    );
    checkSolid(p);
  });

  test('flanges on flanges, holes and miters', () {
    final p = plate()
        .addFlange(
          const SheetFlange(
            edge: 1,
            length: 40,
            startMiter: 0.1,
            endMiter: 0.2,
          ),
        )
        .addFlange(const SheetFlange(edge: 2, length: 15), parent: [0])
        .addFlange(
          const SheetFlange(
            edge: 1,
            length: 12,
            position: FlangePosition.materialInside,
          ),
          parent: [0],
        )
        .addFlange(const SheetFlange(edge: 3, length: 12), parent: [0])
        .addHole(circleLoop(50, 30, 10))
        .addHole(rectangleLoop(20, 15, 8, 8), parent: [0]);
    final flat = p.flatPattern();
    expect(flat.problems, isEmpty);
    expect(flat.holes, hasLength(2));
    expect(flat.bends.map((b) => b.path.join('.')), ['0', '0.1', '0.0', '0.2']);
    checkSolid(p);
    expect(p.flangeAt([0, 1]).length, 12);
    expect(p.removeFlange([0, 1]).flangeAt([0]).flanges, hasLength(2));
    final flatter = p.updateFlange([0], (f) => f.copyWith(unbent: true));
    expect(size(flatter.mesh()).$1, greaterThan(size(p.mesh()).$1 + 30));
    expect(flatter.mesh().isClosed, isTrue);
  });

  test('an outline with arcs and slanted sides', () {
    final p = SheetMetalPart(
      outline: [
        const CadPolylineVertex(0, 0),
        const CadPolylineVertex(80, 0),
        const CadPolylineVertex(100, 50, bulge: 0.5),
        const CadPolylineVertex(20, 50),
      ],
      thickness: 1.5,
      rule: const Din6935Rule(),
      flanges: [
        const SheetFlange(
          edge: 0,
          length: 20,
          position: FlangePosition.materialInside,
        ),
        const SheetFlange(
          edge: 1,
          length: 20,
          endInset: 10,
          position: FlangePosition.materialOutside,
        ),
      ],
      holes: [circleLoop(50, 25, 5)],
    );
    checkSolid(p);
    final curved = p.addFlange(const SheetFlange(edge: 2, length: 20));
    expect(curved.mesh, failsWith('straight edge'));
    final reaches = p.addFlange(
      const SheetFlange(
        edge: 3,
        length: 20,
        position: FlangePosition.materialInside,
      ),
    );
    expect(reaches.mesh, failsWith('curved corner'));
  });

  test('neighbouring edges in one line', () {
    final p = SheetMetalPart(
      outline: [
        const CadPolylineVertex(0, 0),
        const CadPolylineVertex(50, 0),
        const CadPolylineVertex(100, 0),
        const CadPolylineVertex(100, 60),
        const CadPolylineVertex(0, 60),
      ],
      thickness: 2,
      flanges: [
        const SheetFlange(
          edge: 0,
          length: 20,
          position: FlangePosition.materialInside,
        ),
      ],
    );
    checkSolid(p);
  });

  test('problems the workshop would send back', () {
    List<FlatPatternProblem> problems(SheetMetalPart p) =>
        p.flatPattern().problems;
    // Long flanges either side of an inside corner run into each other.
    final notched = SheetMetalPart(
      outline: [
        const CadPolylineVertex(0, 0),
        const CadPolylineVertex(100, 0),
        const CadPolylineVertex(100, 40),
        const CadPolylineVertex(40, 40),
        const CadPolylineVertex(40, 100),
        const CadPolylineVertex(0, 100),
      ],
      thickness: 1,
      flanges: [
        const SheetFlange(edge: 2, length: 30),
        const SheetFlange(edge: 3, length: 30),
      ],
    );
    expect(problems(notched), [FlatPatternProblem.overlap]);
    expect(problems(plate().addHole(circleLoop(100, 30, 5))), [
      FlatPatternProblem.holeOutside,
    ]);
    expect(problems(plate().addHole(circleLoop(300, 30, 5))), [
      FlatPatternProblem.holeOutside,
    ]);
    // Centred exactly on an edge, where only corners meet it.
    expect(problems(plate().addHole(circleLoop(0, 30, 5))), [
      FlatPatternProblem.holeOutside,
    ]);
    // Touching from inside is allowed.
    expect(problems(plate().addHole(rectangleLoop(0, 20, 5, 5))), isEmpty);
    final flanged = plate(flanges: [const SheetFlange(edge: 1, length: 30)]);
    // The limit is the radius plus twice the thickness: 7.
    expect(problems(flanged.addHole(circleLoop(87, 30, 5))), isEmpty);
    expect(problems(flanged.addHole(circleLoop(89, 30, 5))), [
      FlatPatternProblem.holeNearBend,
    ]);
    expect(problems(flanged.addHole(circleLoop(30, 11, 5), parent: [0])), [
      FlatPatternProblem.holeNearBend,
    ]);
  });

  test('impossible parts say why', () {
    void fails(SheetFlange f, String why) =>
        expect(plate(flanges: [f]).flatPattern, failsWith(why));
    fails(const SheetFlange(edge: 4, length: 20), 'no free edge 4');
    fails(const SheetFlange(edge: 0, length: 5), 'more than 5.00');
    fails(const SheetFlange(edge: 0, length: 20, angle: 0), '180');
    fails(const SheetFlange(edge: 0, length: 20, angle: 4), '180');
    fails(const SheetFlange(edge: 0, length: 20, radius: -1), 'negative');
    fails(const SheetFlange(edge: 0, length: 20, allowance: 0), 'flat length');
    fails(
      const SheetFlange(edge: 0, length: 20, jog: 10, startInset: -1),
      'wider',
    );
    fails(const SheetFlange(edge: 0, length: 20, kFactor: 1.5), 'K-factor');
    fails(
      const SheetFlange(edge: 0, length: 20, radius: 1.5, radiusOutside: true),
      'less than the thickness',
    );
    fails(const SheetFlange(edge: 0, length: 20, startExtension: -1), 'extend');
    fails(
      const SheetFlange(edge: 0, length: 20, startInset: 60, endInset: 40),
      'No room',
    );
    // As deep as the edge beside it is long.
    const deep = BendRelief(depth: 60);
    fails(
      const SheetFlange(edge: 0, length: 20, startInset: 1, relief: deep),
      'strip',
    );
    fails(
      const SheetFlange(edge: 0, length: 20, endInset: 1, relief: deep),
      'strip',
    );
    fails(
      const SheetFlange(edge: 0, length: 90, startMiter: 0.6, endMiter: 0.6),
      'miters',
    );
    fails(
      const SheetFlange(
        edge: 0,
        length: 20,
        startInset: 20,
        relief: BendRelief(width: 0),
      ),
      'relief needs',
    );
    fails(
      const SheetFlange(
        edge: 0,
        length: 20,
        startInset: 20,
        relief: BendRelief(depth: 70),
      ),
      'no material',
    );
    expect(
      plate(
        flanges: [
          const SheetFlange(edge: 0, length: 20),
          const SheetFlange(edge: 0, length: 20, startInset: 50),
        ],
      ).mesh,
      failsWith('overlap'),
    );
    expect(
      plate()
          .addFlange(const SheetFlange(edge: 0, length: 20))
          .addFlange(const SheetFlange(edge: 0, length: 20), parent: [0])
          .mesh,
      failsWith('no free edge 0'),
    );

    SheetMetalPart sheet(Loop outline, double thickness) =>
        SheetMetalPart(outline: outline, thickness: thickness);
    expect(() => sheet(rectangleLoop(0, 0, 10, 10), 0), failsWith('thickness'));
    expect(() => sheet(rectangleLoop(0, 0, 10, 0), 1), failsWith('no area'));
    expect(
      () => sheet([
        const CadPolylineVertex(0, 0),
        const CadPolylineVertex(10, 10),
        const CadPolylineVertex(10, 0),
        const CadPolylineVertex(0, 5),
      ], 1),
      failsWith('crosses itself'),
    );
  });

  test('the outline of any piece', () {
    final p = plate(
      flanges: [
        const SheetFlange(edge: 3, length: 30),
        const SheetFlange(
          edge: 1,
          length: 30,
          measure: FlangeLength.tangent,
          startMiter: math.pi / 4,
          flanges: [
            SheetFlange(edge: 2, length: 9, measure: FlangeLength.tangent),
          ],
        ),
      ],
    );
    expect(p.outlineAt(const []), p.outline);
    final w = p.outline[2].y - p.outline[1].y;
    List<(double, double)> at(List<int> path) => [
      for (final v in p.outlineAt(path)) (v.x, v.y),
    ];
    // The start of the parent's edge is the far end of X.
    final [a, b, c, d] = at([1]);
    expect([a, b, d], [(0.0, 0.0), (w, 0.0), (0.0, 30.0)]);
    expect(c.$1, closeTo(w - 30, 1e-9));
    expect(at([1, 0]).map((v) => v.$2), [0, 0, 9, 9]);
  });

  test('the flat pattern as a drawing', () {
    final flat = plate(
      flanges: [
        const SheetFlange(edge: 1, length: 30),
        const SheetFlange(edge: 3, length: 30, down: true),
      ],
    ).addHole(circleLoop(50, 30, 10)).flatPattern();
    final all = flat.entities();
    expect(all.map((e) => e.props.layer), [
      'OUTLINE',
      'HOLES',
      'BEND_UP',
      'BEND_DOWN',
    ]);
    expect(
      FlatPattern.layers.map((l) => l.name),
      containsAll(all.map((e) => e.props.layer)),
    );
    // Closed shapes to edit.
    expect((all.first as CadPolyline).closed, isTrue);
    final hole = all[1] as CadCircle;
    expect((hole.center - const CadVec3(50, 30)).length, lessThan(1e-9));
    expect(hole.radius, closeTo(10, 1e-9));
    expect(FlatPattern.dashed().pattern, [6, -3]);
    expect(
      FlatPattern.dashed(1 / 25.4).pattern.first,
      closeTo(6 / 25.4, 1e-12),
    );
  });

  test('a loop as lines and arcs', () {
    const props = CadEntityProps(layer: 'X');
    final slot = [
      const CadPolylineVertex(0, 0),
      const CadPolylineVertex(10, 0, bulge: 1),
      const CadPolylineVertex(10, 6),
      const CadPolylineVertex(0, 6, bulge: 1),
      const CadPolylineVertex(0, 0),
    ];
    for (final loop in [slot, reverseLoop(slot)]) {
      final made = loopEntities(loop, props);
      expect(made, hasLength(4));
      final arcs = made.whereType<CadArc>().toList()
        ..sort((a, b) => a.center.x.compareTo(b.center.x));
      expect(arcs.map((a) => a.center.x), [0, 10]);
      for (final (a, side) in [(arcs[0], -1), (arcs[1], 1)]) {
        expect(a.center.y, closeTo(3, 1e-9));
        expect(a.radius, closeTo(3, 1e-9));
        // Counter-clockwise round the outer end.
        expect(math.sin(a.startAngle), closeTo(-side, 1e-9));
        expect(math.sin(a.endAngle), closeTo(side, 1e-9));
      }
    }
    // Quarter by quarter is a circle too, but half of one isn't.
    final b = math.tan(math.pi / 8);
    final round = [
      for (final (x, y) in [(5.0, 0.0), (0.0, 5.0), (-5.0, 0.0), (0.0, -5.0)])
        CadPolylineVertex(x, y, bulge: b),
    ];
    final circle = loopEntities(round, props).single as CadCircle;
    expect(circle.radius, closeTo(5, 1e-9));
    expect(circle.props.layer, 'X');
    expect(
      loopEntities(const [
        CadPolylineVertex(5, 0, bulge: 1),
        CadPolylineVertex(-5, 0),
      ], props),
      hasLength(2),
    );
  });

  group('a flange with its own outline', () {
    final shape = [
      const CadPolylineVertex(-4, 0),
      const CadPolylineVertex(60, 0),
      CadPolylineVertex(60, 20, bulge: math.tan(quarter / 4)),
      const CadPolylineVertex(50, 30),
      const CadPolylineVertex(-4, 30),
    ];
    final flange = SheetFlange(edge: 1, length: 0, outline: shape);

    test('has that shape, and flanges on its edges', () {
      final p = plate(flanges: [flange]);
      checkSolid(p);
      final own = loopArea(shape);
      expect(p.flatPattern().area, closeTo(6000 + 60 * ba + own, 1e-6));
      expect(p.outlineAt([0]), hasLength(5));
      final on = p.addFlange(
        const SheetFlange(edge: 3, length: 12),
        parent: [0],
      );
      checkSolid(on);
      expect(on.flatPattern().bends, hasLength(2));
      expect(SheetMetalPart.fromJson(on.toJson()).toJson(), on.toJson());
    });

    test('leaves its corners open', () {
      const plain = SheetFlange(edge: 2, length: 20);
      expect(plate(flanges: [flange, plain]).corners, isEmpty);
      expect(
        plate(flanges: [flange.copyWith(edge: 1), plain]).corners,
        isEmpty,
      );
    });

    test('is stretched beyond its middle', () {
      final longer = flange.withLength(35);
      expect(longer.outline!.map((v) => v.y), [0, 0, 25, 35, 35]);
      expect(longer.length, 35);
      expect(const SheetFlange(edge: 0, length: 5).withLength(8).length, 8);
    });

    test('is what is beyond a jog', () {
      final p = plate(flanges: [flange.copyWith(jog: 12)]);
      checkSolid(p);
      expect(p.outlineAt([0]), hasLength(5));
    });

    test('has to run along its bend', () {
      for (final bad in [
        rectangleLoop(0, 0, 50, 20),
        rectangleLoop(0, 1, 60, 20),
        rectangleLoop(2, 0, 60, 20),
      ]) {
        expect(
          () => plate(flanges: [flange.copyWith(outline: bad)]).mesh(),
          failsWith('60.00 wide'),
        );
      }
    });
  });

  group('the end of a bend', () {
    SheetMetalPart box(BendEnd? end, {double length = 20}) => plate(
      flanges: [
        for (var i = 0; i < 4; i++)
          SheetFlange(edge: i, length: length, bendStart: end, bendEnd: end),
      ],
    );

    void closed(SheetMetalPart p) {
      for (final fold in [0.0, 0.5, 1.0]) {
        expect(p.mesh(fold: fold).isClosed, isTrue);
      }
      expect(SheetMetalPart.fromJson(p.toJson()).toJson(), p.toJson());
    }

    // The flat walls: 20 less the bend's 5.
    double walls(double past) => 2 * (100 + 60 + 4 * past) * 15;

    test('can widen evenly', () {
      final p = box(const BendEnd(flare: 3));
      closed(p);
      expect(p.corners, isEmpty);
      // Walls that just touch at the corners.
      expect(size(p.mesh()), (110, 70, 20));
      expect(
        p.flatPattern().area,
        closeTo(6000 + (320 + 8 * 1.5) * ba + walls(3), 1e-6),
      );
      // Flat, a bend's end is one straight cut.
      expect(p.flatPattern().outline, hasLength(4 * 5));
    });

    test('can be cut by a plane', () {
      final p = box(const BendEnd(miter: 1));
      closed(p);
      final flat = p.flatPattern(tolerance: 1e-4);
      // The mean of the sine over a quarter turn is 2 / pi.
      expect(
        flat.area,
        closeTo(6000 + (320 + 8 * 3 * 2 / math.pi) * ba + walls(3), 0.01),
      );
      expect(flat.outline.length, greaterThan(4 * 5));
    });

    test('can stick out from the start', () {
      final p = plate(
        flanges: [
          const SheetFlange(
            edge: 1,
            length: 20,
            startInset: 5,
            endInset: 10,
            relief: BendRelief.none,
            bendStart: BendEnd(overhang: 2),
            bendEnd: BendEnd(overhang: 4),
          ),
        ],
      );
      closed(p);
      checkSolid(
        p.copyWith(
          flanges: [
            for (final f in p.flanges)
              f.copyWith(
                startInset: 3,
                endInset: 6,
                bendStart: const BendEnd(),
                bendEnd: const BendEnd(),
              ),
          ],
        ),
      );
      expect(p.flatPattern().area, closeTo(6000 + 51 * (ba + 15), 1e-6));
    });

    test('is refused where it can\'t be', () {
      expect(
        box(const BendEnd(overhang: -1)).mesh,
        failsWith('inside its own edge'),
      );
      expect(box(const BendEnd(flare: -40)).mesh, failsWith('to nothing'));
    });

    test('has no effect on a jog', () {
      final p = plate(
        flanges: [
          const SheetFlange(
            edge: 1,
            length: 20,
            jog: 12,
            bendStart: BendEnd(flare: 3),
          ),
        ],
      );
      checkSolid(p);
    });
  });

  test('a flange wider than its bend, which starts a hair inside it', () {
    final outline = [
      for (final (x, y) in <(double, double)>[
        (0.0002, 0),
        (100.0002, 0),
        (103, 0),
        (103, 20),
        (-3, 20),
        (-3, 0),
      ])
        CadPolylineVertex(x, y),
    ];
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      radius: 3,
      flanges: [
        SheetFlange(edge: 0, length: 20, angle: math.pi / 2, outline: outline),
      ],
    );
    final mesh = part.mesh(tolerance: 1e-4);
    expect(mesh.isClosed, isTrue);
    final bend = 100 * math.pi / 4 * (5 * 5 - 3 * 3);
    expect(
      mesh.volume,
      closeTo(100 * 60 * 2 + loopArea(outline) * 2 + bend, 0.1),
    );
  });
}
