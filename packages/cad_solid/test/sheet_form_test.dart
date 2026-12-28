import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;

SheetMetalPart plate({List<Loop> holes = const []}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  radius: 1,
  holes: holes,
);

Matcher refuses(String words) => throwsA(
  isA<SheetMetalException>().having((e) => '$e', 'message', contains(words)),
);

SheetMetalPart roundTrip(SheetMetalPart p) =>
    SheetMetalPart.fromJson(jsonDecode(jsonEncode(p.toJson())));

/// The lowest and highest Z of [m] where X and Y are in the box.
(double, double) heights(
  TriMesh m,
  double x0,
  double y0,
  double x1,
  double y1,
) {
  final z = [
    for (final p in m.points)
      if (p.x > x0 && p.x < x1 && p.y > y0 && p.y < y1) p.z,
  ];
  return (z.reduce(math.min), z.reduce(math.max));
}

void main() {
  group('jog', () {
    const jog = SheetFlange(
      edge: 1, // the right side
      length: 20,
      jog: 12,
      position: FlangePosition.materialInside,
    );

    test('keeps the size and is parallel, a height away', () {
      final p = plate().addJog(jog);
      final m = p.mesh(tolerance: 1e-4);
      expect(m.isClosed, isTrue);
      final (lo, hi) = m.bounds;
      expect((lo.x, lo.y, lo.z), (0, 0, 0));
      expect(hi.x, closeTo(100, 1e-6));
      expect(hi.y, closeTo(60, 1e-6));
      expect(hi.z, closeTo(14, 1e-6));
      final (a, b) = heights(m, 85, -1, 101, 61);
      expect(a, closeTo(12, 1e-6));
      expect(b, closeTo(14, 1e-6));
      // Base 76, two quarter bends, 8 of wall, 20 beyond.
      const section = 76 * 2 + 2 * (pi / 4 * (9 - 1)) + 8 * 2 + 20 * 2;
      expect(m.volume, closeTo(section * 60, 0.1));

      final flat = p.flatPattern();
      expect(flat.problems, isEmpty);
      final bend = p.rule.allowance(angle: pi / 2, radius: 1, thickness: 2);
      expect(flat.area, closeTo((76 + 8 + 20 + 2 * bend) * 60, 1e-6));
      expect(flat.bends.map((b) => b.path), [
        [0],
        [0],
      ]);
      expect(flat.bends.map((b) => b.down), [false, true]);
      expect(p.mesh(fold: 0).volume, closeTo(flat.area * 2, 1e-6));
      expect(p.mesh(fold: 0.4).isClosed, isTrue);
      expect(roundTrip(p).mesh().volume, closeTo(p.mesh().volume, 1e-9));
    });

    test('sloped, downwards, added on and part of an edge', () {
      final p = plate().addJog(
        jog.copyWith(
          angle: pi / 4,
          down: true,
          position: FlangePosition.bendOutside,
          startInset: 10,
          endInset: 15,
        ),
      );
      final m = p.mesh(tolerance: 1e-3);
      expect(m.isClosed, isTrue);
      expect(m.bounds.$1.z, closeTo(-12, 1e-6));
      final o = OffsetBend(height: 12, angle: pi / 4, radius: 1, thickness: 2);
      expect(m.bounds.$2.x, closeTo(100 + o.run + 20, 1e-6));
      expect(p.flatPattern().problems, isEmpty);
      final inside = plate().addJog(jog.copyWith(startInset: 10, endInset: 15));
      expect(inside.mesh().isClosed, isTrue);
      expect(inside.mesh().bounds.$2.x, closeTo(100, 1e-6));
      expect(inside.flatPattern().problems, isEmpty);
    });

    test('the piece beyond takes flanges, holes and jogs', () {
      var p = plate().addJog(jog);
      expect(HoleBounds.of(p.outlineAt([0])), (60, 20));
      final free = p.edges().where((e) => e.path.length == 1).toList();
      expect(free.map((e) => e.edge), [1, 2, 3]);
      final far = free[1];
      expect(far.start.x, closeTo(100, 1e-6));
      expect(far.start.z, closeTo(13, 1e-6));
      expect(p.edges(fold: 0).any((e) => e.used), isTrue);
      p = p
          .addFlange(const SheetFlange(edge: 2, length: 15), parent: [0])
          .addHole(circleLoop(30, 8, 3), parent: [0])
          .addJog(jog.copyWith(edge: 3, length: 8, jog: 5), parent: [0]);
      final m = p.mesh();
      expect(m.isClosed, isTrue);
      expect(m.bounds.$2.z, closeTo(12 + 15, 1e-6));
      final flat = p.flatPattern();
      expect(flat.holes, hasLength(1));
      expect(flat.bends.map((b) => b.path.join('.')).toList()..sort(), [
        '0',
        '0',
        '0.0',
        '0.1',
        '0.1',
      ]);
      expect(
        p.updateFlange([0], (f) => f.copyWith(unbent: true)).mesh().bounds.$2.z,
        closeTo(15, 1e-6),
      );
      // Not closed up like two plain flanges.
      final two = plate()
          .addFlange(const SheetFlange(edge: 0, length: 20))
          .addJog(jog);
      expect(two.corners, isEmpty);
      expect(two.mesh().isClosed, isTrue);
    });

    test('takes the holes and forms it lifts with it', () {
      final p = plate(holes: [circleLoop(90, 20, 2), circleLoop(30, 20, 5)])
          .addForm(
            SheetStamp(outline: circleLoop(90, 40, 5), depth: 3, angle: pi / 3),
          )
          .addForm(
            const SheetLouvre(x: 40, y: 45, length: 30, width: 10, depth: 5),
          )
          .addJog(jog);
      expect(p.holes, hasLength(1));
      expect(p.forms.single, isA<SheetLouvre>());
      final far = p.flanges.single;
      expect(far.holes, hasLength(1));
      expect(far.forms, hasLength(1));
      final m = p.mesh();
      expect(m.isClosed, isTrue);
      expect(heights(m, 87.9, 17.9, 92.1, 22.1).$1, closeTo(12, 1e-6));
      expect(heights(m, 84, 34, 96, 46).$2, closeTo(17, 1e-6));
      expect(p.flatPattern().problems, isEmpty);

      // On a flange, a louvre turns with the piece that carries it.
      final q = plate()
          .addFlange(const SheetFlange(edge: 1, length: 60))
          .addHole(circleLoop(10, 40, 2), parent: [0])
          .addForm(
            const SheetLouvre(x: 30, y: 45, length: 20, width: 8, depth: 5),
            parent: [0],
          )
          .addJog(jog.copyWith(edge: 2), parent: [0]);
      final f = q.flangeAt([0]);
      expect(f.holes, isEmpty);
      expect(f.forms, isEmpty);
      final beyond = q.flangeAt([0, 0]);
      expect(beyond.holes, hasLength(1));
      // Edge 2 runs back, so both have X the same way.
      expect((beyond.forms.single as SheetLouvre).rotation, closeTo(0, 1e-9));

      // From the right side of the base it is a quarter turn, with the cut
      // still on the same side.
      const vent = SheetLouvre(x: 90, y: 30, length: 14, width: 8, depth: 5);
      final side = plate().addForm(vent).addJog(jog);
      final turned = side.flanges.single.forms.single as SheetLouvre;
      expect(turned.rotation.abs(), closeTo(pi / 2, 1e-9));
      final raised = [
        for (final v in side.mesh().points)
          if (v.z > 18.9) v.y,
      ];
      expect(raised.reduce(math.min), closeTo(26, 1e-6));
      expect(raised.reduce(math.max), lessThan(32));
      expect(q.mesh().isClosed, isTrue);
    });

    test('a hole it cuts through is pointed out', () {
      final p = plate(holes: [circleLoop(78, 30, 3)]).addJog(jog);
      expect(
        p.flatPattern().problems,
        contains(FlatPatternProblem.holeOutside),
      );
    });

    test('says why it can\'t be made', () {
      expect(() => plate().addJog(jog.copyWith(jog: 4)), refuses('4.00'));
      expect(() => plate().addJog(jog.copyWith(length: 0)), refuses('beyond'));
      expect(() => plate().addJog(jog.copyWith(angle: pi)), refuses('slopes'));
      expect(
        () => plate().addJog(jog.copyWith(angle: 3, jog: 90, length: 1)),
        refuses('folds back'),
      );
    });
  });

  group('stamp', () {
    /// Volume of what a round one of [r] is made of, straight walls.
    double round(double r, double depth, {required bool open}) {
      const sector = pi / 4 * (9 - 1);
      const middle = 4 / (3 * pi) * (27 - 1) / (9 - 1);
      final wall = depth - (open ? 3 : 4);
      var v = 2 * pi * (r - middle) * sector + 2 * pi * (r - 2) * 2 * wall;
      if (!open) {
        v += 2 * pi * (r - 4 + middle) * sector + pi * math.pow(r - 4, 2) * 2;
      }
      return v;
    }

    test('has the volume of its bends, wall and bottom', () {
      for (final open in [false, true]) {
        for (final down in [false, true]) {
          final p = plate().addForm(
            SheetStamp(
              outline: circleLoop(40, 30, 15),
              depth: 9,
              open: open,
              down: down,
            ),
          );
          final m = p.mesh(tolerance: 1e-4);
          expect(m.isClosed, isTrue);
          expect(
            m.volume,
            closeTo((6000 - 225 * pi) * 2 + round(15, 9, open: open), 0.5),
          );
          final (lo, hi) = m.bounds;
          final top = open ? 9.0 : 11.0;
          expect(hi.z, closeTo(down ? 2 : top, 1e-6));
          expect(lo.z, closeTo(down ? 2 - top : 0, 1e-6));
          expect(p.flatPattern().problems, isEmpty);
          expect(p.flatPattern().area, closeTo(6000, 1e-9));
          expect(p.flatPattern().forms.single.down, down);
          expect(roundTrip(p).mesh().volume, closeTo(p.mesh().volume, 1e-9));
        }
      }
    });

    test('any outline, either way round, with rounded corners', () {
      const ell = [
        CadPolylineVertex(20, 10),
        CadPolylineVertex(60, 10),
        CadPolylineVertex(60, 30),
        CadPolylineVertex(40, 30),
        CadPolylineVertex(40, 50, bulge: 1),
        CadPolylineVertex(20, 50),
      ];
      for (final loop in [ell, reverseLoop(ell)]) {
        final s = SheetStamp(
          outline: loop,
          depth: 5,
          angle: pi / 3,
          radius: 0.5,
          cornerRadius: 5,
        );
        // Five corners lose r^2 (1 - pi/4), the inside one gains it. The
        // two where the arc starts are smooth.
        expect(loopArea(s.footprint).abs(), greaterThan(1200));
        expect(s.footprint.where((v) => v.bulge != 0).length, 5);
        final p = plate().addForm(s);
        expect(p.mesh().isClosed, isTrue);
        expect(p.mesh().bounds.$2.z, closeTo(7, 1e-6));
        expect(p.flatPattern().problems, isEmpty);
      }
      final sharp = plate().addForm(
        SheetStamp(outline: rectangleLoop(20, 20, 30, 20), depth: 6),
      );
      expect(sharp.mesh().isClosed, isTrue);
      expect(sharp.flatPattern().entities().last.props.layer, 'FORMS');
    });

    test('says why it can\'t be made', () {
      void no(SheetStamp s, String words) =>
          expect(() => plate().addForm(s).mesh(), refuses(words));
      final ok = SheetStamp(outline: rectangleLoop(20, 20, 30, 20), depth: 6);
      no(ok.copyWith(depth: 4), '4.00');
      no(ok.copyWith(depth: 3, open: true), '3.00');
      no(ok.copyWith(angle: 2), '90 degrees at most');
      no(ok.copyWith(angle: 0), 'slopes');
      no(ok.copyWith(cornerRadius: 11), 'too large');
      no(ok.copyWith(cornerRadius: -1), 'negative');
      no(ok.copyWith(cornerRadius: 1), 'no room for the walls');
      no(ok.copyWith(outline: rectangleLoop(20, 20, 30, 7)), 'no room');
      no(ok.copyWith(outline: const []), 'an area');
      no(
        ok.copyWith(
          outline: const [
            CadPolylineVertex(10, 10),
            CadPolylineVertex(40, 40),
            CadPolylineVertex(40, 10),
            CadPolylineVertex(10, 30),
          ],
        ),
        'crosses itself',
      );
      no(
        ok.copyWith(
          outline: const [
            CadPolylineVertex(10, 10),
            CadPolylineVertex(80, 10),
            CadPolylineVertex(10, 11),
          ],
        ),
        'too sharp',
      );
      // Two wide ends joined by a neck narrower than the walls.
      no(
        ok.copyWith(
          outline: const [
            CadPolylineVertex(10, 10),
            CadPolylineVertex(40, 10),
            CadPolylineVertex(40, 27),
            CadPolylineVertex(60, 27),
            CadPolylineVertex(60, 10),
            CadPolylineVertex(90, 10),
            CadPolylineVertex(90, 50),
            CadPolylineVertex(60, 50),
            CadPolylineVertex(60, 32),
            CadPolylineVertex(40, 32),
            CadPolylineVertex(40, 50),
            CadPolylineVertex(10, 50),
          ],
        ),
        'run into each other',
      );
    });

    test('is warned about where it has no room', () {
      const room = FlatPatternProblem.formNoRoom;
      final s = SheetStamp(outline: circleLoop(40, 30, 10), depth: 6);
      final p = plate().addForm(s);
      expect(p.flatPattern().problems, isEmpty);
      for (final bad in [
        p.addForm(s.copyWith(outline: circleLoop(55, 30, 8))),
        p.addForm(s.copyWith(outline: circleLoop(40, 30, 20))),
        p.addForm(s.copyWith(outline: circleLoop(40, 30, 7))),
        p.addHole(circleLoop(40, 30, 2)),
        p.addForm(s.copyWith(outline: circleLoop(98, 30, 8))),
        plate()
            .addFlange(const SheetFlange(edge: 0, length: 30))
            .addForm(s.copyWith(outline: circleLoop(40, 11, 8))),
      ]) {
        expect(bad.flatPattern().problems, contains(room));
      }
    });
  });

  group('bead', () {
    SheetBead straight(
      double length, {
      double depth = 3,
      double width = 14,
      BeadSection section = BeadSection.round,
      double angle = pi / 3,
      bool down = false,
    }) => SheetBead.straight(
      x: 50,
      y: 30,
      length: length,
      width: width,
      rotation: 0.2,
      section: section,
      depth: depth,
      angle: angle,
      radius: 0.5,
      down: down,
    );

    test('keeps the thickness all along', () {
      for (final section in BeadSection.values) {
        for (final down in [false, true]) {
          final parts = [
            for (final length in [40.0, 60.0])
              plate().addForm(straight(length, section: section, down: down)),
          ];
          final [a, b] = [for (final p in parts) p.mesh(tolerance: 1e-4)];
          expect(a.isClosed && b.isClosed, isTrue);
          final (lo, hi) = b.bounds;
          expect(hi.z, closeTo(down ? 2 : 5, 1e-6));
          expect(lo.z, closeTo(down ? -3 : 0, 1e-6));
          // 20 more of the cross-section, less the flat sheet it was: as
          // much longer as the middle of the sheet is.
          final s = (parts.first.forms.single as SheetBead).across(
            thickness: 2,
            radius: 0.5,
          );
          final flat = section == BeadSection.flat ? 14 - 2 * s.run : 0;
          final long = 2 * (s.angle * (0.5 + s.crown + 2) + s.wall) + flat;
          expect(b.volume - a.volume, closeTo(20 * 2 * (long - 14), 0.02));
          final pattern = parts.first.flatPattern();
          expect(pattern.problems, isEmpty);
          expect(pattern.area, closeTo(6000, 1e-9));
          expect(pattern.forms.single.outline, hasLength(4));
          expect(
            roundTrip(parts.first).mesh().volume,
            closeTo(parts.first.mesh().volume, 1e-9),
          );
        }
      }
    });

    test('knows how long it is, and stays that long', () {
      const bent = SheetBead(
        path: [
          CadPolylineVertex(20, 20),
          CadPolylineVertex(60, 20, bulge: 1),
          CadPolylineVertex(60, 40, bulge: 9),
        ],
        width: 6,
        depth: 2,
      );
      expect(bent.length, closeTo(46 + 10 * pi, 1e-9));
      expect(bent.place(x: 5, width: 8).path, same(bent.path));
      expect(bent.place(x: 5, width: 8).width, 8);
      final s = straight(40).place(width: 10, y: 20);
      expect(s.length, closeTo(40, 1e-9));
      expect(s.width, 10);
      expect(s.straight!.y, closeTo(20, 1e-9));
      expect(s.place(length: 50).length, closeTo(50, 1e-9));
      final other = plate().addForm(straight(40)).mirrored;
      expect(other.forms.single.down, isTrue);
    });

    test('knows when it is straight', () {
      final s = straight(40).straight!;
      expect((s.x, s.y), (50, 30));
      expect(s.length, closeTo(40, 1e-9));
      expect(s.rotation, closeTo(0.2, 1e-9));
      expect(
        straight(40)
            .copyWith(
              path: const [
                CadPolylineVertex(0, 0, bulge: 0.2),
                CadPolylineVertex(9, 0),
              ],
            )
            .straight,
        isNull,
      );
    });

    test('goes round corners and arcs', () {
      const path = [
        CadPolylineVertex(15, 15),
        CadPolylineVertex(60, 15),
        CadPolylineVertex(60, 40, bulge: 1),
        CadPolylineVertex(30, 40),
      ];
      for (final section in BeadSection.values) {
        for (final corner in [0.0, 10.0]) {
          final p = plate().addForm(
            SheetBead(
              path: path,
              width: 10,
              section: section,
              depth: 2.5,
              angle: 1,
              radius: 0.5,
              cornerRadius: corner,
            ),
          );
          expect(p.mesh().isClosed, isTrue);
          expect(p.mesh().bounds.$2.z, closeTo(4.5, 1e-6));
          expect(p.flatPattern().problems, isEmpty);
          expect(
            p.forms.single.footprint.where((v) => v.bulge != 0),
            hasLength(corner == 0 ? 4 : 6),
          );
        }
      }
    });

    test('goes along with its piece', () {
      final p = plate()
          .addFlange(const SheetFlange(edge: 0, length: 40))
          .addForm(
            SheetBead.straight(x: 50, y: 20, length: 40, width: 12, depth: 3),
            parent: [0],
          );
      expect(p.mesh().isClosed, isTrue);
      expect(p.flatPattern().problems, isEmpty);
      final moved = p.flanges.single.forms.single.moved(
        (v) => CadPolylineVertex(v.x + 1, v.y, bulge: v.bulge),
        0,
      );
      expect((moved as SheetBead).straight!.x, closeTo(51, 1e-9));
    });

    test('says why it can\'t be made', () {
      void no(SheetBead s, String words) =>
          expect(() => plate().addForm(s).mesh(), refuses(words));
      no(straight(40, width: 0), 'needs a width');
      no(straight(14), 'longer than it is wide');
      no(straight(40, depth: 0), 'needs a depth');
      no(straight(40, depth: 8), 'too narrow or too deep');
      no(straight(40, depth: 2, width: 4), 'too narrow or too deep');
      const flat = BeadSection.flat, v = BeadSection.v;
      no(straight(40, section: flat, depth: 10), 'too narrow or too deep');
      no(straight(40, section: flat, angle: 2), '90 degrees at most');
      no(straight(40, section: v, depth: 20, width: 5), 'too narrow');
      no(straight(40, section: v, depth: 3, width: 1), 'too narrow');
      SheetBead path(Loop path, {double corner = 0}) =>
          straight(40).copyWith(path: path, cornerRadius: corner);
      const p = CadPolylineVertex.new;
      no(
        path([p(20, 20), p(50, 20), p(50, 50)], corner: 5),
        'more than half its width',
      );
      no(path([p(20, 20), p(50, 20), p(50, 50)], corner: 40), 'too large');
      no(
        path([p(20, 20), p(50, 20, bulge: 0.5), p(50, 50)]).copyWith(width: 8),
        'run on smoothly',
      );
      no(path([p(20, 20), p(60, 20), p(20, 20.1)]), 'too sharp');
      no(path([p(20, 20), p(50, 20), p(50, 25)]), 'no room to turn');
      no(
        path([p(15, 15), p(80, 15), p(80, 45), p(40, 45), p(40, 10)]),
        'runs into itself',
      );
    });
  });

  group('louvre', () {
    const louvre = SheetLouvre(
      x: 50,
      y: 30,
      length: 40,
      width: 12,
      depth: 6,
      cornerRadius: 5,
    );

    test('opens on its cut side', () {
      for (final down in [false, true]) {
        final p = plate().addForm(louvre.copyWith(down: down));
        final m = p.mesh(tolerance: 1e-3);
        expect(m.isClosed, isTrue);
        expect(m.volume, greaterThan(12000));
        final (lo, hi) = m.bounds;
        expect(hi.z, closeTo(down ? 2 : 8, 1e-6));
        expect(lo.z, closeTo(down ? -6 : 0, 1e-6));
        // Its raised edge is right above the cut.
        final raised = [
          for (final q in m.points)
            if (down ? q.z < -5.9 : q.z > 7.9) q.y,
        ];
        expect(raised.reduce(math.min), closeTo(24, 1e-6));
        expect(raised.reduce(math.max), lessThan(33));
        expect(p.flatPattern().problems, isEmpty);
        expect(roundTrip(p).mesh().volume, closeTo(p.mesh().volume, 1e-9));
      }
    });

    test('is half of a stamp twice as wide', () {
      final half = plate().addForm(louvre).mesh(tolerance: 1e-3);
      final whole = plate()
          .addForm(
            SheetStamp(
              outline: rectangleLoop(30, 18, 40, 24),
              depth: 6,
              cornerRadius: 5,
            ),
          )
          .mesh(tolerance: 1e-3);
      expect(whole.volume - 12000, closeTo(2 * (half.volume - 12000), 1e-3));
    });

    test('turns, and lies on flanges', () {
      final p = plate()
          .addFlange(const SheetFlange(edge: 0, length: 40))
          .addForm(louvre.copyWith(y: 18, x: 45), parent: [0])
          .addForm(louvre.copyWith(rotation: pi / 2, x: 80));
      expect(p.mesh().isClosed, isTrue);
      expect(p.flatPattern().forms, hasLength(2));
      expect(p.flatPattern().problems, isEmpty);
      final b = p.forms.single.footprint.map((v) => v.x);
      expect(b.reduce(math.min), closeTo(74, 1e-9));
    });

    test('needs a size', () {
      expect(
        () => plate().addForm(louvre.copyWith(width: 0)).mesh(),
        refuses('length and a width'),
      );
    });
  });

  test('damaged forms are refused', () {
    for (final f in [
      {'form': 'dent'},
      {'form': 'stamp'},
      7,
    ]) {
      final json = plate().toJson()..['forms'] = [f];
      expect(() => SheetMetalPart.fromJson(json), throwsFormatException);
    }
  });
}

/// The overall size of a straight loop.
extension HoleBounds on Loop {
  static (double, double) of(Loop l) {
    final x = l.map((v) => v.x), y = l.map((v) => v.y);
    double span(Iterable<double> v) =>
        ((v.reduce(math.max) - v.reduce(math.min)) * 1e6).round() / 1e6;
    return (span(x), span(y));
  }
}
