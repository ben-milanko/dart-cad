import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadLine _line(double x0, double y0, double x1, double y1) =>
    CadLine(_p, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

CadPickIndex _pick(List<CadEntity> es, [List<CadEntity> block = const []]) =>
    CadPickIndex(
      CadDisplayListBuilder(
        CadDrawing(
          modelSpace: es,
          blocks: {'B': CadBlock('B', entities: block)},
        ),
      ).buildModel(),
    );

/// A tight snap: far less than the 0.95 between a circle of radius 1000
/// and a chord of 5 degrees.
CadOsnapHit? _at(
  CadPickIndex pick,
  double x,
  double y,
  CadOsnapMode mode, {
  (double, double)? from,
}) => CadOsnap(pick).find(x, y, 0.01, modes: {mode}, from: from);

void main() {
  // Halfway between two tessellated points, where chords are furthest off.
  const angle = 2.5 * math.pi / 180;
  final cx = 1000 * math.cos(angle), cy = 1000 * math.sin(angle);
  const circle = CadCircle(_p, center: CadVec3.zero, radius: 1000);

  test('snaps to where a line crosses a large circle', () {
    final pick = _pick([circle, _line(900, cy, 1100, cy)]);
    final h = _at(pick, cx + 0.004, cy + 0.003, CadOsnapMode.intersection)!;
    expect(h.x, closeTo(cx, 1e-9));
    expect(h.y, closeTo(cy, 1e-9));
  });

  test('snaps to where two large curves cross', () {
    for (final other in const <CadEntity>[
      CadCircle(_p, center: CadVec3(1500, 0), radius: 900),
      CadEllipse(
        _p,
        center: CadVec3(1500, 0),
        majorAxis: CadVec3(900, 0),
        ratio: 0.9,
      ),
    ]) {
      final pick = _pick([circle, other]);
      final arcs = [
        for (final e in [circle, other])
          (pick.primitivesOf(e).single as CadStroke).arcs!.single,
      ];
      final (x, y) = arcs[0].intersectArc(arcs[1]).first;
      final h = _at(pick, x, y + 0.004, CadOsnapMode.intersection)!;
      expect(math.sqrt(h.x * h.x + h.y * h.y), closeTo(1000, 1e-8));
      expect(arcs[1].distanceTo(h.x, h.y), closeTo(0, 1e-8));
    }
  });

  test('nearest and perpendicular are on the curve', () {
    final pick = _pick([circle]);
    final n = _at(pick, cx + 0.005, cy, CadOsnapMode.nearest)!;
    expect(math.sqrt(n.x * n.x + n.y * n.y), closeTo(1000, 1e-9));
    final f = _at(
      pick,
      cx,
      cy + 0.003,
      CadOsnapMode.perpendicular,
      from: (cx * 0.5, cy * 0.5),
    )!;
    expect(f.x, closeTo(cx, 1e-9));
    expect(f.y, closeTo(cy, 1e-9));
  });

  test('polyline bulges snap like arcs, their straight runs like lines', () {
    final pick = _pick(const [
      CadPolyline(
        _p,
        vertices: [
          CadPolylineVertex(-2000, 0),
          CadPolylineVertex(-1000, 0, bulge: 1),
          CadPolylineVertex(1000, 0),
        ],
      ),
    ]);
    final n = _at(pick, cx, -cy, CadOsnapMode.nearest)!;
    expect(math.sqrt(n.x * n.x + n.y * n.y), closeTo(1000, 1e-9));
    expect(_at(pick, -1500, 0.004, CadOsnapMode.nearest)!.y, 0);
  });

  test('arcs in blocks snap to their ends and middle', () {
    const ins = CadInsert(_p, block: 'B', position: CadVec3(5000, 0));
    final pick = _pick(
      const [ins],
      const [
        CadArc(
          _p,
          center: CadVec3.zero,
          radius: 1000,
          startAngle: 0,
          endAngle: 0.2,
        ),
        CadCircle(_p, center: CadVec3(0, 3000), radius: 10),
      ],
    );
    double x(double a) => 5000 + 1000 * math.cos(a);
    double y(double a) => 1000 * math.sin(a);
    expect(_at(pick, x(0), y(0), CadOsnapMode.endpoint), isNotNull);
    expect(_at(pick, x(0.2), y(0.2), CadOsnapMode.endpoint), isNotNull);
    expect(_at(pick, x(0.1), y(0.1), CadOsnapMode.midpoint), isNotNull);
    // Not the points the arc was split at.
    final step = 0.2 / 3;
    expect(_at(pick, x(step), y(step), CadOsnapMode.endpoint), isNull);
  });

  test('large curves are picked where they are drawn', () {
    final pick = _pick([
      circle,
      const CadPolyline(
        _p,
        vertices: [
          CadPolylineVertex(3000, 0),
          CadPolylineVertex(4000, 0, bulge: 1),
          CadPolylineVertex(6000, 0),
        ],
      ),
    ]);
    expect(pick.pick(cx, cy, 0.01), same(circle));
    expect(pick.pick(cx - 0.9, cy, 0.01), isNull);
    expect(pick.pick(3500, 0, 0.01), isA<CadPolyline>());
    expect(pick.pick(5000 + cx, -cy, 0.01), isA<CadPolyline>());
    List<CadEntity> crossing(double x, double y, double r) =>
        pick.select(x - r, y - r, x + r, y + r, crossing: true);
    expect(crossing(cx, cy, 0.01), [circle]);
    expect(crossing(cx - 0.9, cy, 0.01), isEmpty);
    expect(crossing(1000, 0, 0.5), [circle]);
    expect(crossing(3500, 0, 0.01).single, isA<CadPolyline>());
    expect(crossing(5000 + cx, -cy, 0.01).single, isA<CadPolyline>());
  });

  test('tangent touches a curve, from a point outside it', () {
    final pick = _pick([circle, _line(900, 0, 900, 100)]);
    const t = CadOsnapMode.tangent;
    final x = 1000 * math.cos(math.pi / 3), y = 1000 * math.sin(math.pi / 3);
    final h = _at(pick, x, y, t, from: (2000, 0))!;
    expect(h.x, closeTo(x, 1e-9));
    expect(h.y, closeTo(y, 1e-9));
    expect(h.mode, t);
    expect(_at(pick, x, y, t), isNull);
    expect(_at(pick, x, y, t, from: (0, 10)), isNull);
    expect(_at(pick, 900, 50, t, from: (2000, 0)), isNull);
  });

  test('a snap asked for by name is found from anywhere on the object', () {
    const dot = CadPoint(_p, position: CadVec3(50, 0.005));
    final pick = _pick([circle, _line(0, 0, 100, 0), dot]);
    CadOsnapHit? find(double x, double y, CadOsnapMode m) =>
        CadOsnap(pick)
            .find(x, y, 0.01, modes: {m}, from: (30, 500), anywhere: true);
    final end = find(70, 0, CadOsnapMode.endpoint)!;
    expect((end.x, end.y), (100, 0));
    final center = find(cx, cy, CadOsnapMode.center)!;
    expect((center.x, center.y), (0, 0));
    final foot = find(80, 0, CadOsnapMode.perpendicular)!;
    expect((foot.x, foot.y), (30, 0));
    // Only of what is under the pointer.
    expect(find(500, 500, CadOsnapMode.center), isNull);
    expect(find(50, 0, CadOsnapMode.node)!.y, 0.005);
    expect(find(50, 0.012, CadOsnapMode.node), isNotNull);
    expect(find(50, 0.02, CadOsnapMode.node), isNull);
  });

  test('snaps to batched 2D part face edges inside a block', () {
    const p = CadEntityProps();
    final drawing = CadDrawing(
      blocks: {
        'PART': CadBlock(
          'PART',
          entities: [
            CadFace(
              p,
              corners: const [
                CadVec3(0, 0),
                CadVec3(10, 0),
                CadVec3(10, 10),
                CadVec3(0, 10),
              ],
            ),
          ],
        ),
      },
      modelSpace: [
        const CadInsert(p, block: 'PART', position: CadVec3(0, 0)),
        const CadLine(p, start: CadVec3(5, -5), end: CadVec3(5, 5)),
      ],
    );
    final dl = CadDisplayListBuilder(drawing).buildModel();
    expect(dl.primitives.whereType<CadSegments>().any((s) => s.ofPart), isTrue);
    final osnap = CadOsnap(CadPickIndex(dl));
    final ep = osnap.find(0.1, 0.1, 1, modes: const {CadOsnapMode.endpoint});
    expect((ep!.x, ep.y), (0, 0));
    final mp = osnap.find(10, 5.1, 1, modes: const {CadOsnapMode.midpoint});
    expect((mp!.x, mp.y), (10, 5));
    final hit = osnap.find(
      5.1,
      0.1,
      1,
      modes: const {CadOsnapMode.intersection},
    );
    expect(hit!.x, closeTo(5, 1e-9));
    expect(hit.y, closeTo(0, 1e-9));
  });
}
