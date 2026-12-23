import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

List<PartEdge> _edges(SheetMetalPart part) =>
    drawnEdges(PartSource.sheetMetal(part).block('P')!)!;

SheetMetalPart _plate(
  double long,
  double wide, {
  double hole = 6,
  double at = 30,
  int holes = 1,
  List<SheetFlange> flanges = const [],
}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, long, wide),
  thickness: 2,
  radius: 3,
  holes: [for (var i = 0; i < holes; i++) circleLoop(at + 25 * i, 20, hole)],
  flanges: flanges,
);

Matcher _near(double x, double y, double z) => isA<CadVec3>().having(
  (p) => (p - CadVec3(x, y, z)).length,
  'distance from ($x, $y, $z)',
  lessThan(1e-6),
);

void main() {
  test('points stay on the edges of a part whose sizes change', () {
    final was = _edges(_plate(100, 60));
    final now = _edges(_plate(150, 50, hole: 8, at: 40));
    CadVec3? to(double x, double y, double z) =>
        EdgeFollower(was, now).follow(CadVec3(x, y, z));
    final top = was.expand((e) => e.points).map((p) => p.z).reduce(math.max);
    // Corners, the middle of a side, and one third of it.
    expect(to(0, 0, top), _near(0, 0, top));
    expect(to(100, 60, top), _near(150, 50, top));
    expect(to(50, 60, top), _near(75, 50, top));
    expect(to(100, 20, top), _near(150, 50 / 3, top));
    // The centre of the hole, and its right and top.
    expect(to(30, 20, top), _near(40, 20, top));
    expect(to(36, 20, top), _near(48, 20, top));
    expect(to(30, 26, top), _near(40, 28, top));
    // In the middle of the plate there is nothing.
    expect(to(50, 40, top), isNull);
  });

  test('with other edges, points stay where there still is one', () {
    final was = _edges(_plate(100, 60));
    final top = was.expand((e) => e.points).map((p) => p.z).reduce(math.max);
    final corner = CadVec3(100, 60, top), hole = CadVec3(30, 20, top);
    final more = EdgeFollower(was, _edges(_plate(100, 60, holes: 2)));
    expect(more.follow(corner), corner);
    expect(more.follow(hole), _near(30, 20, top));
    // A corner is still told by its edges, but which hole is this?
    final other = EdgeFollower(was, _edges(_plate(120, 60, at: 40, holes: 2)));
    expect(other.follow(corner), _near(120, 60, top));
    expect(other.follow(hole), isNull);
    final none = EdgeFollower(was, _edges(_plate(100, 60, holes: 0)));
    expect(none.follow(hole), isNull);
    expect(none.follow(CadVec3(36, 20, top)), isNull);
  });

  test('holes in a row keep their places in it', () {
    SheetMetalPart row(List<double> at) => SheetMetalPart(
      outline: rectangleLoop(0, 0, 200, 60),
      thickness: 2,
      radius: 3,
      holes: [for (final x in at) circleLoop(x, 20, 6)],
    );
    List<double?> to(List<double> a, List<double> b) {
      final f = EdgeFollower(_edges(row(a)), _edges(row(b)));
      return [
        for (final x in a)
          switch (f.follow(CadVec3(x, 20, 2)) ?? f.follow(CadVec3(x, 20))) {
            final p? => p.x.roundToDouble(),
            null => null,
          },
      ];
    }

    expect(to([30, 55, 80], [30, 60, 90]), [30, 60, 90]);
    expect(to([30, 55, 80], [30, 80]), [30, null, 80]);
    expect(to([30, 80], [30, 55, 80]), [30, 80]);
    // One was moved past the other, or both were moved on.
    expect(to([30, 50], [50, 80]), [null, null]);
  });

  test('a bent part keeps its corners', () {
    SheetMetalPart part(double long, double wall) =>
        _plate(long, 60, flanges: [SheetFlange(edge: 0, length: wall)]);
    final was = _edges(part(100, 30)), now = _edges(part(140, 45));
    double far(List<PartEdge> e, double Function(CadVec3) f) =>
        e.expand((e) => e.points).map(f).reduce(math.max);
    final corners = [
      for (final e in was)
        for (final p in e.points)
          if ((p.x - 100).abs() < 1e-9) p,
    ];
    expect(corners, isNotEmpty);
    for (final p in corners) {
      expect(EdgeFollower(was, now).follow(p)?.x, closeTo(140, 1e-6));
    }
    final high = corners.reduce((a, b) => a.z.abs() > b.z.abs() ? a : b);
    expect(
      EdgeFollower(was, now).follow(high)!.z.abs() - high.z.abs(),
      closeTo(15, 1e-6),
    );
    expect(far(now, (p) => p.x), closeTo(140, 1e-6));
  });

  test('the edges of a part of another program', () {
    CadPolylineVertex v(double x, double y, double z) =>
        CadPolylineVertex(x, y, z: z);
    CadBlock block(double long, {bool solid = true}) => CadBlock(
      'N',
      entities: [
        const CadLine(_p, start: CadVec3.zero, end: CadVec3(0, 10, 0)),
        CadPolyline(
          _p,
          is3d: true,
          vertices: [v(0, 0, 0), v(long, 0, 0), v(long, 10, 0), v(0, 10, 0)],
        ),
        // Rounded gently, by hand.
        CadPolyline(
          _p,
          is3d: true,
          vertices: [v(0, 0, 5), v(10, 1, 5), v(20, 3, 5), v(long, 7, 5)],
        ),
        const CadPoint(_p, position: CadVec3.zero),
      ],
      readSurfaces: solid ? () => const [] : null,
    );
    expect(drawnEdges(block(40, solid: false)), isNull);
    final was = drawnEdges(block(40))!, now = drawnEdges(block(60))!;
    expect(was.whereType<StraightEdge>(), hasLength(4));
    expect(was.whereType<FreeEdge>(), hasLength(1));
    expect(
      EdgeFollower(was, now).follow(const CadVec3(40, 10)),
      const CadVec3(60, 10),
    );
    // Along a free curve only where it still runs.
    expect(
      EdgeFollower(was, now).follow(const CadVec3(5, 0.5, 5)),
      const CadVec3(5, 0.5, 5),
    );
    expect(EdgeFollower(was, now).follow(const CadVec3(30, 5, 5)), isNull);
  });

  test('points of true circles and arcs stay on them', () {
    // Seen from below, where X is the other way.
    CadBlock block(double r) => CadBlock(
      'N',
      entities: [
        CadCircle(
          _p,
          center: const CadVec3(-20, 10, -5),
          radius: r,
          normal: const CadVec3(0, 0, -1),
        ),
        const CadCircle(_p, center: CadVec3.zero, radius: 0),
        CadLine(_p, start: CadVec3.zero, end: CadVec3(50 - r, 0)),
        CadArc(
          _p,
          center: CadVec3(50 - r, r),
          radius: r,
          startAngle: -math.pi / 2,
          endAngle: 0,
        ),
        CadLine(_p, start: CadVec3(50, r), end: const CadVec3(50, 40)),
      ],
      readSurfaces: () => const [],
    );
    final was = drawnEdges(block(4))!;
    expect(was.whereType<RoundEdge>().map((e) => e.full), [true, false]);
    final f = EdgeFollower(was, drawnEdges(block(6))!);
    expect(f.follow(const CadVec3(20, 10, 5)), _near(20, 10, 5));
    expect(f.follow(const CadVec3(24, 10, 5)), _near(26, 10, 5));
    expect(f.follow(const CadVec3(46, 4)), _near(44, 6, 0));
    expect(f.follow(const CadVec3(46, 0)), _near(44, 0, 0));
    expect(f.follow(const CadVec3(50, 4)), _near(50, 6, 0));
  });
}
