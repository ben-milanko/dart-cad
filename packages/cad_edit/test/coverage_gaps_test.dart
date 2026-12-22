// Branches the main cad_edit tests don't reach: rarer entity kinds in
// grips, snaps and picking, mirrored right-aligned text, and the small
// helpers.
import 'dart:typed_data';

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps();

CadPickIndex _index(List<CadEntity> es, {Map<String, CadBlock>? blocks}) =>
    CadPickIndex(
      CadDisplayListBuilder(CadDrawing(modelSpace: es, blocks: blocks))
          .buildModel(),
    );

Float64List _xy(List<double> v) => Float64List.fromList(v);

void main() {
  test('toString and revision', () {
    expect(
      const CadGrip(1, 2, CadGripKind.move, 0).toString(),
      'CadGrip(1.0, 2.0, move, 0)',
    );
    expect(
      const CadOsnapHit(1, 2, CadOsnapMode.center).toString(),
      'CadOsnapHit(1.0, 2.0, center)',
    );
    final s = CadEditSession(CadDrawing());
    expect(s.revision, 0);
    s.change(
      s.entitiesOf(null),
      add: [const CadPoint(p0, position: CadVec3.zero)],
    );
    expect(s.revision, 1);
  });

  test('copyText replaces only what it is given', () {
    const t = CadText(p0, text: 'a', position: CadVec3(1, 2), height: 3);
    final c = copyText(t, text: 'b', height: 4, rotation: 1);
    expect(c.text, 'b');
    expect(c.height, 4);
    expect(c.rotation, 1);
    expect(c.position, t.position);
    expect(copyText(t).text, 'a');
  });

  test('mirroring right-aligned text keeps it readable', () {
    const t = CadText(
      p0,
      text: 'R',
      position: CadVec3(0, 0),
      alignPoint: CadVec3(10, 0),
      height: 2,
      hAlign: CadTextHAlign.right,
    );
    final m = transformEntity(t, CadTransforms.mirror(0, 0, 0, 1)) as CadText;
    expect(m.hAlign, CadTextHAlign.left);
    expect(m.alignPoint, isNull);
    expect(m.position.x, closeTo(-10, 1e-9));
  });

  test('mirroring aligned and centred text', () {
    for (final h in [
      CadTextHAlign.aligned,
      CadTextHAlign.fit,
      CadTextHAlign.center,
      CadTextHAlign.middle,
    ]) {
      final t = CadText(
        p0,
        text: 'A',
        position: CadVec3.zero,
        alignPoint: const CadVec3(10, 0),
        height: 2,
        hAlign: h,
      );
      final m = transformEntity(t, CadTransforms.mirror(0, 0, 0, 1)) as CadText;
      expect(m.hAlign, h);
    }
    final noAlign = transformEntity(
      const CadText(
        p0,
        text: 'A',
        position: CadVec3.zero,
        height: 2,
        hAlign: CadTextHAlign.fit,
      ),
      CadTransforms.mirror(0, 0, 0, 1),
    );
    expect((noAlign as CadText).alignPoint, isNull);
  });

  test('snaps on solids and MTEXT', () {
    final pick = _index([
      const CadSolid(
        p0,
        corners: [
          CadVec3(0, 0),
          CadVec3(10, 0),
          CadVec3(0, 10),
          CadVec3(10, 10),
        ],
      ),
      const CadMText(p0, text: 'M', position: CadVec3(50, 50), height: 2),
    ]);
    final o = CadOsnap(pick);
    expect(o.find(10, 10, 1)!.mode, CadOsnapMode.endpoint);
    expect(o.find(50, 50, 1)!.mode, CadOsnapMode.insertion);
  });

  test('moving an ellipse axis grip of a degenerate ellipse', () {
    const e = CadEllipse(
      p0,
      center: CadVec3.zero,
      majorAxis: CadVec3.zero,
      ratio: 0.5,
    );
    final g = gripsOf(e).firstWhere((g) => g.index == 1);
    final moved = moveGrip(e, g, 5, 0) as CadEllipse;
    expect(moved.ratio, 0.5);
    expect(moved.majorAxis.x, 5);
  });

  test('grips of kinds that only move', () {
    final hatch = CadHatch(
      p0,
      solid: true,
      loops: const [
        [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(1, 0),
          CadPolylineVertex(1, 1),
        ],
      ],
    );
    const vp = CadViewport(
      p0,
      center: CadVec3(5, 5),
      width: 2,
      height: 2,
      viewCenter: CadVec3.zero,
      viewHeight: 1,
    );
    for (final e in <CadEntity>[hatch, vp]) {
      final gs = gripsOf(e);
      if (gs.isEmpty) continue;
      final moved = moveGrip(e, gs.first, gs.first.x + 1, gs.first.y);
      expect(moved, isNot(same(e)));
    }
  });

  test('exploding an insert skips viewports in its block', () {
    final d = CadDrawing(
      blocks: {
        'B': CadBlock(
          'B',
          entities: [
            const CadLine(p0, start: CadVec3.zero, end: CadVec3(1, 0)),
            const CadViewport(
              p0,
              center: CadVec3.zero,
              width: 1,
              height: 1,
              viewCenter: CadVec3.zero,
              viewHeight: 1,
            ),
          ],
        ),
      },
    );
    final parts = explodeEntity(
      const CadInsert(p0, block: 'B', position: CadVec3.zero),
      d,
    )!;
    expect(parts.single, isA<CadLine>());
  });

  test('snaps on arcs with wrapped angles, ellipses, 3D polylines, '
      'bulges, faces and inserts', () {
    final es = <CadEntity>[
      // endAngle < startAngle: the sweep wraps.
      const CadArc(
        p0,
        center: CadVec3(0, 0),
        radius: 10,
        startAngle: 3,
        endAngle: 1,
      ),
      const CadEllipse(
        p0,
        center: CadVec3(50, 0),
        majorAxis: CadVec3(10, 0),
        ratio: 0.5,
      ),
      CadPolyline(
        p0,
        is3d: true,
        vertices: const [
          CadPolylineVertex(100, 0, z: 1),
          CadPolylineVertex(110, 0, z: 2),
        ],
      ),
      CadPolyline(
        p0,
        vertices: const [
          CadPolylineVertex(150, 0, bulge: 1),
          CadPolylineVertex(160, 0),
        ],
      ),
      const CadFace(
        p0,
        corners: [
          CadVec3(200, 0),
          CadVec3(210, 0),
          CadVec3(210, 10),
          CadVec3(200, 10),
        ],
      ),
      const CadInsert(p0, block: 'B', position: CadVec3(300, 0)),
    ];
    final pick = _index(
      es,
      blocks: {
        'B': CadBlock(
          'B',
          entities: [
            const CadLine(p0, start: CadVec3(2, 0), end: CadVec3(5, 0)),
          ],
        ),
      },
    );
    final o = CadOsnap(pick);
    CadOsnapHit? at(double x, double y) => o.find(x, y, 1);
    expect(at(0, 0)!.mode, CadOsnapMode.center);
    expect(at(-10, 0)!.mode, CadOsnapMode.quadrant);
    expect(at(50, 0)!.mode, CadOsnapMode.center);
    expect(at(110, 0)!.mode, CadOsnapMode.endpoint);
    expect(at(155, -5)!.mode, CadOsnapMode.midpoint);
    expect(at(210, 10)!.mode, CadOsnapMode.endpoint);
    expect(o.find(300, 0, 3)!.mode, CadOsnapMode.insertion);
    expect(at(305, 0)!.mode, CadOsnapMode.endpoint);
  });

  test('a picture is fenced by its frame', () {
    final display = CadDisplayList(
      [
        CadRaster(
          'A',
          0,
          file: 'f',
          x: 0,
          y: 0,
          across: (10, 0),
          up: (0, 10),
          outline: _xy([0, 0, 10, 0, 10, 10, 0, 10]),
        ),
        CadStroke('A', 0, _xy([0, 0, 10, 0, 10, 10, 0, 10]), closed: true),
      ],
      layers: const ['A'],
    );
    const e = CadPoint(p0, position: CadVec3.zero);
    for (final p in display.primitives) {
      p.source = e;
    }
    final pick = CadPickIndex(display);
    expect(pick.selectFence([(2, 2), (4, 4)]), isEmpty);
    expect(pick.selectFence([(2, 2), (4, 14)]), [e]);
    expect(pick.selectPolygon([(-1, -1), (30, -1), (-1, 30)]), [e]);
  });

  test('picking and box selection of segments, points and text', () {
    final display = CadDisplayList(
      [
        CadSegments('A', 0, _xy([0, 0, 10, 0, 0, 5, 10, 5])),
        CadStroke('A', 0, _xy([20, 20])),
        CadTextRun('A', 0, text: 'T', x: 40, y: 40, height: 2),
        CadClipGroup('A', _xy([60, 60, 70, 60, 70, 70]), [
          CadStroke('A', 0, _xy([60, 60, 70, 70])),
        ]),
      ],
      layers: const ['A'],
    );
    final es = [
      for (var i = 0; i < 3; i++)
        CadPoint(p0, position: CadVec3(i.toDouble(), 0)),
      // The model seen through a viewport doesn't pick the viewport.
      const CadViewport(
        p0,
        center: CadVec3(65, 65),
        width: 10,
        height: 10,
        viewCenter: CadVec3.zero,
        viewHeight: 10,
      ),
    ];
    for (var i = 0; i < 4; i++) {
      display.primitives[i].source = es[i];
    }
    final pick = CadPickIndex(display);
    expect(pick.pick(5, 4.5, 1), same(es[0]));
    expect(pick.pick(20.5, 20, 1), same(es[1]));
    expect(pick.pick(40.5, 40.5, 1), same(es[2]));
    expect(pick.pick(65, 65, 1), isNull);
    // Crossing boxes touching each.
    expect(pick.select(4, -1, 6, 1, crossing: true), [es[0]]);
    expect(pick.select(19, 19, 21, 21), [es[1]]);
    expect(pick.select(19, 19, 21, 21, crossing: true), [es[1]]);
    expect(pick.select(39, 39, 40.5, 40.5, crossing: true), [es[2]]);
    expect(pick.select(64, 64, 66, 66, crossing: true), isEmpty);
    // Fences and polygons.
    expect(pick.selectFence([(5, 4), (5, 6)]), [es[0]]);
    expect(pick.selectFence([(5, 1), (5, 4)]), isEmpty);
    expect(pick.selectFence([(64, 66), (66, 64)]), isEmpty);
    expect(pick.selectPolygon([(-1, -1), (11, -1), (11, 6), (-1, 6)]), [es[0]]);
    // A notch leaves the second segment out.
    expect(
      pick.selectPolygon([(-1, -1), (11, -1), (11, 9), (5, 2), (-1, 9)]),
      isEmpty,
    );
    expect(
      pick.selectPolygon([(-1, -1), (11, -1), (11, 2), (-1, 6), (-1, -1)]),
      isEmpty,
    );
    expect(pick.selectPolygon([(19, 19), (21, 19), (20, 22)]), [es[1]]);

    // A box touching no segment of the segments.
    expect(pick.select(4, 1, 6, 2, crossing: true), isEmpty);
  });
}
