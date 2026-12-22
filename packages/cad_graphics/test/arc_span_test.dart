import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_graphics/src/tessellate.dart' show fineArcSegments;
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadArcSpan _span(
  double cx,
  double cy,
  double r, {
  double t0 = 0,
  double sweep = 2 * math.pi,
  double ratio = 1,
}) => CadArcSpan(
  first: 0,
  count: 72,
  cx: cx,
  cy: cy,
  ux: r,
  uy: 0,
  vx: 0,
  vy: r * ratio,
  t0: t0,
  sweep: sweep,
);

List<CadPrimitive> _build(
  List<CadEntity> es, {
  Map<String, CadBlock> blocks = const {},
  Map<String, CadLinetype> linetypes = const {},
}) => CadDisplayListBuilder(
  CadDrawing(modelSpace: es, blocks: blocks, linetypes: linetypes),
).buildModel().primitives;

void main() {
  group('CadArcSpan', () {
    test('contains, in either direction and over the wrap', () {
      final ccw = _span(0, 0, 1, t0: 6, sweep: 1);
      expect(ccw.contains(6.5), isTrue);
      expect(ccw.contains(0.5), isTrue);
      expect(ccw.contains(2), isFalse);
      final cw = _span(0, 0, 1, t0: 1, sweep: -1.5);
      expect(cw.contains(0), isTrue);
      expect(cw.contains(-0.4), isTrue);
      expect(cw.contains(1.2), isFalse);
      expect(_span(0, 0, 1).contains(99), isTrue);
    });

    test('nearest point of circles, arcs and ellipses', () {
      final c = _span(1e6, 2e6, 1000);
      expect(c.distanceTo(1e6, 2e6 + 990), closeTo(10, 1e-6));
      expect(c.distanceTo(1e6, 2e6), closeTo(1000, 1e-6));
      final a = _span(0, 0, 10, sweep: math.pi / 2);
      expect(a.nearest(-5, -1).$2, closeTo(10, 1e-9));
      expect(a.nearest(5, -20).$1, closeTo(10, 1e-9));
      final e = _span(0, 0, 10, ratio: 0.5);
      expect(e.isCircle, isFalse);
      expect(e.distanceTo(0, 7), closeTo(2, 1e-9));
      // The foot of an off-axis point is square to the curve.
      final t = e.feet(9, 6).first;
      final (x, y) = e.at(t);
      final dot = (9 - x) * -10 * math.sin(t) + (6 - y) * 5 * math.cos(t);
      expect(dot, closeTo(0, 1e-9));
    });

    test('crosses and touches segments', () {
      final c = _span(0, 0, 5);
      expect(c.intersectSegment(-10, 3, 10, 3), hasLength(2));
      expect(c.intersectSegment(0, 3, 10, 3).single.$1, closeTo(4, 1e-12));
      expect(c.intersectSegment(-10, 5, 10, 5).single.$2, closeTo(5, 1e-9));
      expect(c.intersectSegment(-10, 6, 10, 6), isEmpty);
      expect(c.intersectSegment(1, 1, 1, 1), isEmpty);
      final half = _span(0, 0, 5, sweep: math.pi);
      expect(half.intersectSegment(3, -9, 3, 9).single.$2, closeTo(4, 1e-12));
    });

    test('crosses other arcs', () {
      final a = _span(0, 0, 5);
      final hits = a.intersectArc(_span(6, 0, 5));
      expect(hits, hasLength(2));
      expect(hits.first.$1, closeTo(3, 1e-12));
      expect(hits.first.$2.abs(), closeTo(4, 1e-12));
      expect(a.intersectArc(_span(10, 0, 5)).single.$1, closeTo(5, 1e-9));
      expect(a.intersectArc(_span(20, 0, 5)), isEmpty);
      expect(a.intersectArc(_span(0, 0, 5)), isEmpty);
      final top = _span(6, 0, 5, sweep: math.pi);
      expect(a.intersectArc(top).single.$2, closeTo(4, 1e-12));
      // An ellipse, from either side.
      final e = _span(0, 0, 8, ratio: 0.25);
      for (final hs in [a.intersectArc(e), e.intersectArc(a)]) {
        expect(hs, hasLength(4));
        for (final (x, y) in hs) {
          expect(x * x + y * y, closeTo(25, 1e-9));
          expect(x * x / 64 + y * y / 4, closeTo(1, 1e-9));
        }
      }
    });
  });

  test('visitCadPieces takes curves whole and wraps when closed', () {
    final pts = Float64List.fromList([0, 0, 1, 0, 2, 0, 3, 0, 3, 5]);
    final arc = CadArcSpan(
      first: 1,
      count: 2,
      cx: 2,
      cy: 0,
      ux: -1,
      uy: 0,
      vx: 0,
      vy: 1,
      t0: 0,
      sweep: math.pi,
    );
    List<Object> walk(bool closed, List<CadArcSpan>? arcs) {
      final out = <Object>[];
      visitCadPieces(
        pts,
        closed,
        arcs,
        line: (ax, ay, bx, by) => out.add((ax, ay, bx, by)),
        arc: out.add,
      );
      return out;
    }

    expect(walk(true, [arc]), [
      (0.0, 0.0, 1.0, 0.0),
      arc,
      (3.0, 0.0, 3.0, 5.0),
      (3.0, 5.0, 0.0, 0.0),
    ]);
    expect(walk(false, null), hasLength(4));
  });

  test('fineArcSegments follows the radius, within limits', () {
    expect(fineArcSegments(2 * math.pi, 1, 0), 72);
    expect(fineArcSegments(2 * math.pi, 1, 0.1), 72);
    final n = fineArcSegments(2 * math.pi, 1000, 0.01);
    expect(1000 * (1 - math.cos(math.pi / n)), closeTo(0.01, 1e-4));
    expect(fineArcSegments(2 * math.pi, 1e9, 1e-6), 4000);
  });

  group('built strokes carry their curves', () {
    /// Every tessellated point of a curve is on it, where it says.
    void check(CadStroke s, int arcs) {
      expect(s.arcs, hasLength(arcs));
      for (final a in s.arcs!) {
        for (var k = 0; k <= a.count; k++) {
          final (x, y) = a.at(a.t0 + a.sweep * k / a.count);
          expect(s.points[(a.first + k) * 2], closeTo(x, 1e-9));
          expect(s.points[(a.first + k) * 2 + 1], closeTo(y, 1e-9));
        }
      }
    }

    const curves = <CadEntity>[
      CadCircle(_p, center: CadVec3(3, 4), radius: 5),
      CadCircle(
        _p,
        center: CadVec3(3, 4),
        radius: 5,
        normal: CadVec3(0.3, 0.2, 0.8),
      ),
      CadArc(_p, center: CadVec3(1, 2), radius: 7, startAngle: 5, endAngle: 1),
      CadEllipse(
        _p,
        center: CadVec3(1, 2),
        majorAxis: CadVec3(4, 3),
        ratio: 0.4,
        startParam: 1,
        endParam: 4,
      ),
      CadPolyline(
        _p,
        vertices: [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 0, bulge: 1),
          CadPolylineVertex(10, 10, bulge: -0.3),
        ],
        closed: true,
      ),
    ];

    test('directly and in an unevenly scaled block', () {
      final arcs = [1, 1, 1, 1, 2];
      final direct = _build(curves);
      final inBlock = _build(
        const [
          CadInsert(
            _p,
            block: 'B',
            position: CadVec3(100, 50),
            scale: CadVec3(-2, 3, 1),
            rotation: 0.4,
          ),
        ],
        blocks: {'B': CadBlock('B', entities: curves)},
      );
      for (var i = 0; i < curves.length; i++) {
        check(direct[i] as CadStroke, arcs[i]);
        check(inBlock[i] as CadStroke, arcs[i]);
      }
    });

    test('but not when edge-on or straight', () {
      final prims = _build(const [
        CadCircle(
          _p,
          center: CadVec3.zero,
          radius: 5,
          normal: CadVec3(1, 0, 0),
        ),
        CadPolyline(
          _p,
          vertices: [CadPolylineVertex(0, 0), CadPolylineVertex(1, 0)],
        ),
      ]);
      expect(prims.map((p) => (p as CadStroke).arcs), [null, null]);
    });

    test('and bounds reach the edge of the curve', () {
      final b = _build(const [
        CadArc(
          _p,
          center: CadVec3.zero,
          radius: 1000,
          startAngle: 1.5,
          endAngle: 1.7,
        ),
      ]).single.bounds;
      expect(b.maxY, closeTo(1000, 1e-9));
    });
  });

  test('hatch fills carry their curves', () {
    const loop = [
      CadPolylineVertex(0, 0, bulge: 1),
      CadPolylineVertex(2000, 0, bulge: 1),
    ];
    final fill =
        _build(const [
              CadHatch(_p, loops: [loop], solid: true),
            ]).single
            as CadFill;
    expect(fill.arcs!.single, hasLength(2));
    // Pattern lines end on the circle, not on a coarse chord.
    final lines =
        _build(const [
              CadHatch(
                _p,
                loops: [loop],
                patternLines: [
                  CadHatchLine(
                    angle: 0,
                    base: CadVec3.zero,
                    offset: CadVec3(0, 10),
                  ),
                ],
              ),
            ]).single
            as CadSegments;
    for (var i = 0; i < lines.points.length; i += 2) {
      final x = lines.points[i] - 1000, y = lines.points[i + 1];
      expect(math.sqrt(x * x + y * y), closeTo(1000, 0.5));
    }
  });

  test('dashes follow a large curve', () {
    const dashed = CadEntityProps(linetype: CadLinetypeRef.named('D'));
    final prims = _build(
      const [
        CadPolyline(
          dashed,
          vertices: [
            CadPolylineVertex(-1500, 0),
            CadPolylineVertex(-1000, 0, bulge: 1),
            CadPolylineVertex(1000, 0),
            CadPolylineVertex(1500, 0),
          ],
        ),
      ],
      linetypes: const {
        'D': CadLinetype('D', pattern: [60, -40]),
      },
    );
    final xy = (prims.single as CadSegments).points;
    expect(xy.first, -1500);
    var onCurve = 0;
    for (var i = 0; i + 3 < xy.length; i += 4) {
      final x = (xy[i] + xy[i + 2]) / 2, y = (xy[i + 1] + xy[i + 3]) / 2;
      if (y.abs() < 1) continue;
      onCurve++;
      expect(math.sqrt(x * x + y * y), closeTo(1000, 0.05));
    }
    expect(onCurve, greaterThan(30));
  });

  test('a thin wide polyline follows a large curve', () {
    final prims = _build(const [
      CadPolyline(
        _p,
        vertices: [
          CadPolylineVertex(-1000, 0, bulge: 1),
          CadPolylineVertex(1000, 0),
        ],
        constantWidth: 1,
      ),
    ]);
    // One band: out along one edge, back along the other.
    final r = (prims.single as CadFill).rings.single;
    final n = r.length ~/ 2;
    for (var i = 0; i + 1 < n ~/ 2; i++) {
      final corners = [i, i + 1, n - 2 - i, n - 1 - i];
      final x = corners.fold(0.0, (t, k) => t + r[2 * k]) / 4;
      final y = corners.fold(0.0, (t, k) => t + r[2 * k + 1]) / 4;
      expect(math.sqrt(x * x + y * y), closeTo(1000, 0.03));
    }
  });

  test('viewports map the curves', () {
    const vp = CadViewport(
      _p,
      center: CadVec3(100, 100),
      width: 200,
      height: 200,
      viewCenter: CadVec3.zero,
      viewHeight: 400,
    );
    const layout = CadLayout('L', block: '*Paper_Space');
    final d = CadDrawing(
      modelSpace: const [
        CadCircle(_p, center: CadVec3.zero, radius: 100),
        CadHatch(
          _p,
          loops: [
            [CadPolylineVertex(-10, 0, bulge: 1), CadPolylineVertex(10, 0)],
          ],
          solid: true,
        ),
      ],
      blocks: {
        '*Paper_Space': CadBlock('*Paper_Space', entities: const [vp, vp]),
      },
      layouts: const [layout],
    );
    final group =
        CadDisplayListBuilder(d).buildLayout(layout).primitives.first
            as CadClipGroup;
    final circle = group.children.whereType<CadStroke>().single.arcs!.single;
    expect((circle.cx, circle.cy, circle.ux), (100, 100, 50));
    final fill = group.children.whereType<CadFill>().single;
    expect(fill.arcs!.single!.single.ux.abs(), closeTo(5, 1e-9));
  });

  test('tangents from a point', () {
    CadArcSpan arc(double sweep, [double vy = 1]) => CadArcSpan(
      first: 0,
      count: 1,
      cx: 0,
      cy: 0,
      ux: 1,
      uy: 0,
      vx: 0,
      vy: vy,
      t0: 0,
      sweep: sweep,
    );
    final full = arc(2 * math.pi).tangents(2, 0);
    expect(full, hasLength(2));
    expect(full.last, closeTo(math.pi / 3, 1e-12));
    expect(arc(math.pi).tangents(2, 0), hasLength(1));
    expect(arc(2 * math.pi).tangents(0.5, 0), isEmpty);
    // An ellipse: the line touches where the slope matches.
    final e = arc(2 * math.pi, 3);
    final (x, y) = e.at(e.tangents(2, 0).last);
    expect(x * 2, closeTo(1, 1e-12));
    expect(x * x + y * y / 9, closeTo(1, 1e-12));
  });
}
