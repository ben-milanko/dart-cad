import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

SheetMetalPart _part(RuledShell s, {double t = 2, double r = 2}) =>
    SheetMetalPart(outline: s.bottom, thickness: t, radius: r, shell: s);

/// The corners of the folded part, where the outlines were drawn.
List<CadVec3> _points(SheetMetalPart p) => [
  for (final v in p.mesh().points) p.shellFrame!.movePoint(v),
];

double _least(Iterable<double> v) => v.reduce(math.min);
double _most(Iterable<double> v) => v.reduce(math.max);

Matcher _refuses(String why) => throwsA(
  isA<SheetMetalException>().having((e) => e.message, 'message', contains(why)),
);

void main() {
  final square = rectangleLoop(-100, -100, 200, 200);
  final round = circleLoop(0, 0, 60);

  /// Checks that the sheet has its drawn side on the outlines at both ends.
  /// Corners that several bends run to are [round] by a little.
  void stands(RuledShell s, {int? bends, double round = 0.01}) {
    final p = _part(s);
    final mesh = p.mesh(), flat = p.flatPattern();
    expect(mesh.isClosed, isTrue);
    expect(flat.problems, isEmpty);
    if (bends != null) expect(flat.bends, hasLength(bends));
    // Bending with the neutral line near the middle keeps the volume.
    final blank = loopArea(flat.outline) * p.thickness;
    expect(mesh.volume / blank, closeTo(1, 0.01));
    final points = _points(p);
    for (final (loop, z) in [(s.bottom, 0.0), (s.top, s.height)]) {
      final drawn = CadBounds();
      for (final v in flattenLoop(loop, tolerance: 1e-4)) {
        drawn.add(v.x, v.y);
      }
      final there = points.where((v) => (v.z - z).abs() < 1e-6);
      double off(double Function(CadVec3) of, double to) =>
          _least(there.map((v) => (of(v) - to).abs()));
      expect(off((v) => v.x, drawn.minX), lessThan(round));
      expect(off((v) => v.x, drawn.maxX), lessThan(round));
      expect(off((v) => v.y, drawn.minY), lessThan(round));
      expect(off((v) => v.y, drawn.maxY), lessThan(round));
      final beyond = s.outside ? 0.01 : p.thickness + 0.01;
      expect(_most(there.map((v) => v.x)), lessThan(drawn.maxX + beyond));
      expect(_least(there.map((v) => v.y)), greaterThan(drawn.minY - beyond));
    }
  }

  test('from a square to a round', () {
    for (final outside in [false, true]) {
      stands(
        RuledShell(bottom: square, top: round, height: 150, outside: outside),
        bends: 16,
      );
    }
    // Finer bends, and the outlines the other way up and round.
    stands(
      RuledShell(
        bottom: round,
        top: reverseLoop(square),
        height: 150,
        step: math.pi / 16,
      ),
      bends: 32,
    );
  });

  test('between other outlines', () {
    stands(
      RuledShell(
        bottom: square,
        top: rectangleLoop(-20, -40, 100, 80),
        height: 150,
      ),
      bends: 4,
    );
    stands(
      RuledShell(bottom: round, top: circleLoop(20, 5, 40), height: 90),
      bends: 16,
    );
    const d = 100 * math.sqrt1_2;
    stands(
      const RuledShell(
        bottom: [
          CadPolylineVertex(-100, -100),
          CadPolylineVertex(100, -100),
          CadPolylineVertex(100, 100),
          CadPolylineVertex(-100, 100),
        ],
        top: [
          CadPolylineVertex(d, 0),
          CadPolylineVertex(0, d),
          CadPolylineVertex(-d, 0),
          CadPolylineVertex(0, -d),
        ],
        height: 150,
      ),
      bends: 8,
      round: 1.8,
    );
    // Half round, half square.
    stands(
      const RuledShell(
        bottom: [
          CadPolylineVertex(0, -50),
          CadPolylineVertex(80, -50, bulge: 1),
          CadPolylineVertex(80, 50),
          CadPolylineVertex(0, 50),
        ],
        top: [
          CadPolylineVertex(10, -30),
          CadPolylineVertex(60, -30, bulge: 1),
          CadPolylineVertex(60, 30),
          CadPolylineVertex(10, 30),
        ],
        height: 60,
      ),
      bends: 10,
    );
  });

  test('an arc in pieces is one arc', () {
    // A slot that starts halfway round one of its ends.
    const slot = [
      CadPolylineVertex(-50, 0, bulge: math.sqrt2 - 1),
      CadPolylineVertex(-20, -30),
      CadPolylineVertex(20, -30, bulge: 1),
      CadPolylineVertex(20, 30),
      CadPolylineVertex(-20, 30, bulge: math.sqrt2 - 1),
    ];
    stands(const RuledShell(bottom: slot, top: slot, height: 70), bends: 16);
  });

  test('a straight tube has the length of its outline', () {
    final p = _part(RuledShell(bottom: round, top: round, height: 80, gap: 3));
    final flat = CadBounds();
    for (final v in p.outline) {
      flat.add(v.x, v.y);
    }
    // Sixteen faces that touch the round, and each bend shorter than the
    // corner it takes the place of.
    const turn = math.pi / 8;
    final sharp = 32 * 60 * math.tan(turn / 2);
    final saved = 4 * math.tan(turn / 2) - turn * (2 + 0.44 * 2);
    final k = (p.rule as KFactorRule).k;
    expect(k, closeTo(0.44, 0.1));
    final exact = 4 * math.tan(turn / 2) - turn * (2 + k * 2);
    expect(saved, closeTo(exact, 0.1));
    expect(flat.width, closeTo(sharp - 16 * exact - 3, 1e-6));
    expect(flat.height, closeTo(80, 1e-9));
  });

  test('open ones', () {
    const corner = [
      CadPolylineVertex(0, 0),
      CadPolylineVertex(100, 0),
      CadPolylineVertex(100, 80),
    ];
    const rounded = [
      CadPolylineVertex(0, 0),
      CadPolylineVertex(60, 0, bulge: math.sqrt2 - 1),
      CadPolylineVertex(100, 40),
      CadPolylineVertex(100, 80),
    ];
    for (final top in [
      rounded,
      // The other way along.
      [
        const CadPolylineVertex(100, 80),
        const CadPolylineVertex(100, 40, bulge: 1 - math.sqrt2),
        const CadPolylineVertex(60, 0),
        const CadPolylineVertex(0, 0),
      ],
    ]) {
      stands(
        RuledShell(bottom: corner, top: top, height: 150, closed: false),
        bends: 4,
      );
    }
    // Two straight lines, whichever way they were drawn, make a plate.
    final plate = _part(
      const RuledShell(
        bottom: [CadPolylineVertex(0, 0), CadPolylineVertex(100, 0)],
        top: [
          CadPolylineVertex(80, 30),
          CadPolylineVertex(20, 30),
          CadPolylineVertex(20, 30),
        ],
        height: 40,
        closed: false,
      ),
    );
    expect(plate.flatPattern().bends, isEmpty);
    expect(loopArea(plate.outline), closeTo(80 * 50, 1e-6));
    expect(
      () => _part(
        const RuledShell(
          bottom: corner,
          top: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(100, 20),
            CadPolylineVertex(100, 80),
          ],
          height: 150,
          closed: false,
        ),
      ),
      _refuses('same directions'),
    );
  });

  test('the seam goes where it is asked for', () {
    double facing(double? seam) {
      final p = _part(
        RuledShell(bottom: square, top: round, height: 150, gap: 5, seam: seam),
      );
      // The middle of the short sides of the blank, folded.
      final edges = p.edges().where((e) => !e.used);
      final ends = [
        for (final e in edges)
          if (p.shellFrame!.movePoint((e.start + e.end) * 0.5) case final m
              when m.z > 50 && m.z < 100)
            m,
      ];
      expect(ends, hasLength(2));
      expect((ends[0] - ends[1]).length, closeTo(5, 0.6));
      final m = (ends[0] + ends[1]) * 0.5;
      return math.atan2(m.y, m.x);
    }

    expect(facing(math.pi / 2), closeTo(math.pi / 2, 0.03));
    expect(facing(math.pi / 4), closeTo(math.pi / 4, 0.03));
    // The middle of any side of the square.
    expect(math.cos(4 * facing(null)), closeTo(1, 0.01));
  });

  test('what can\'t be bent is refused', () {
    RuledShell shell({
      Loop? bottom,
      Loop? top,
      double height = 100,
      double step = 0.3,
      double gap = 1,
    }) => RuledShell(
      bottom: bottom ?? square,
      top: top ?? round,
      height: height,
      step: step,
      gap: gap,
    );
    expect(() => _part(shell(height: 0)), _refuses('height'));
    expect(() => _part(shell(step: 0)), _refuses('at most 90'));
    expect(() => _part(shell(gap: -1)), _refuses('negative'));
    expect(
      () => _part(shell(top: const [CadPolylineVertex(0, 0)])),
      _refuses('no length'),
    );
    expect(
      () => _part(
        shell(
          top: const [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(50, 0),
            CadPolylineVertex(50, 50),
            CadPolylineVertex(40, 10),
          ],
        ),
      ),
      _refuses('one way'),
    );
    expect(
      () => _part(
        shell(
          top: [
            SplineVertex(
              BSpline.conic(
                CadVec3.zero,
                const CadVec3(10, 10),
                const CadVec3(20, 0),
                1,
              ),
            ),
            const CadPolylineVertex(20, 0),
          ],
        ),
      ),
      _refuses('free curves'),
    );
    // A round smaller than its bends, and corners that run out of side.
    expect(() => _part(shell(top: circleLoop(0, 0, 1))), _refuses('fit'));
    expect(
      () => _part(shell(bottom: rectangleLoop(0, 0, 4, 4)), r: 10),
      _refuses('fit'),
    );
    expect(() => _part(shell(gap: 60)), _refuses('fit'));
  });

  test('is saved, and mirrored', () {
    final s = RuledShell(
      bottom: square,
      top: circleLoop(20, 0, 60),
      height: 150,
      seam: 1,
      outside: true,
    );
    final p = _part(s);
    final again = SheetMetalPart.fromJson(jsonDecode(jsonEncode(p.toJson())));
    expect(jsonEncode(again.toJson()), jsonEncode(p.toJson()));
    expect(again.flatPattern().bends, hasLength(16));

    final other = p.mirrored;
    expect(jsonEncode(other.mirrored.toJson()), jsonEncode(p.toJson()));
    expect(other.mesh().volume, closeTo(p.mesh().volume, 1e-3));
    final x = _points(p).map((v) => v.x), y = _points(other).map((v) => -v.x);
    expect(_least(y), closeTo(_least(x), 1e-6));
    expect(_most(y), closeTo(_most(x), 1e-6));
    final saved = SheetMetalPart.fromJson(other.toJson());
    expect(saved.shell!.turned, isTrue);
  });

  test('takes flanges, holes and thickness like other parts', () {
    final p = _part(
      RuledShell(bottom: square, top: round, height: 150, seam: 0),
    );
    // The straight run along one side of the square, away from the seam.
    final edge = p.edges().where((e) => !e.used).firstWhere((e) {
      final a = p.shellFrame!.movePoint(e.start);
      final b = p.shellFrame!.movePoint(e.end);
      return a.z.abs() < 3 && b.z.abs() < 3 && (b - a).length > 150;
    });
    final loop = p.outline;
    final a = loop[edge.edge], b = loop[(edge.edge + 1) % loop.length];
    final whole = CadVec3(b.x - a.x, b.y - a.y).length;
    final more = p
        .addFlange(
          SheetFlange(
            edge: edge.edge,
            length: 20,
            startInset: edge.from,
            endInset: whole - edge.from - (edge.end - edge.start).length,
          ),
        )
        .addHole(circleLoop(-100, 75, 5))
        .copyWith(thickness: 3);
    expect(more.mesh().isClosed, isTrue);
    final flat = more.flatPattern();
    expect(flat.bends, hasLength(17));
    expect(flat.holes, hasLength(1));
    expect(more.shell, same(p.shell));
    expect(() => more.withSketch(more.sketchAt(const [])), _refuses('blank'));
  });

  test('its sizes change in the history, and it stays where it stands', () {
    final history = SheetHistory.of(
      _part(RuledShell(bottom: square, top: round, height: 150)),
    );
    expect(history.steps, hasLength(1));
    final id = history.steps.first.id;
    final sizes = sizesOf(history.steps.first.shape);
    expect(sizes['height']!.value, 150);
    expect(sizes['bendStep']!.value, closeTo(22.5, 1e-9));
    expect(sizes['gap']!.value, 1);
    // The first side of the square.
    expect(sizes['seam']!.value, -90);

    final source = PartSource.sheetHistory(history);
    double low(PartSource s) => _least(s.mesh()!.points.map((v) => v.z));
    double high(PartSource s) => _most(s.mesh()!.points.map((v) => v.z));
    expect(low(source), closeTo(0, 1e-6));
    expect(high(source), closeTo(151, 0.1));
    var next = history;
    for (final (name, v) in [
      ('height', 90.0),
      ('bendStep', 15.0),
      ('gap', 2.0),
      ('seam', 90.0),
    ]) {
      next = next.reshape(id, sizesOf(next.step(id).shape)[name]!.apply(v));
    }
    final shell = next.build().part.shell!;
    expect(shell.seam, closeTo(math.pi / 2, 1e-9));
    final moved = source.withHistory(next);
    expect(low(moved), closeTo(0, 1e-6));
    expect(high(moved), closeTo(91.2, 0.3));
    expect(source.withHistory(history).frame, same(source.frame));
    final back = PartSource.decode(moved.encode())!;
    expect(high(back), closeTo(high(moved), 1e-6));

    // A bend of it is picked as the base, and lit up with all its faces.
    final build = history.build(), part = build.part;
    final lit = build.outline(history.steps.first);
    expect(lit, hasLength(2 * 17));
    final (low3, high3) = part.mesh().bounds;
    for (final p in lit.expand((l) => l)) {
      expect(p.z, inInclusiveRange(low3.z - 1e-6, high3.z + 1e-6));
      expect(p.x, inInclusiveRange(low3.x - 1e-6, high3.x + 1e-6));
    }
    for (final e in part.edges().take(3)) {
      expect(build.stepAt((e.start + e.end) * 0.5), id);
    }
  });

  test('is an exact solid', () {
    final p = _part(RuledShell(bottom: square, top: round, height: 150));
    final solid = solidOfSheetMetal(p);
    expect(meshSolid(solid).volume, closeTo(p.mesh().volume, 30));
  });
}
