import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps();

/// One of every entity type, some with a -Z extrusion.
List<CadEntity> sampleEntities() => [
  CadLine(p0, start: const CadVec3(0, 0), end: const CadVec3(10, 5)),
  const CadPoint(p0, position: CadVec3(3, 4)),
  const CadCircle(p0, center: CadVec3(5, 5), radius: 2),
  const CadCircle(
    p0,
    center: CadVec3(-5, 5),
    radius: 2,
    normal: CadVec3(0, 0, -1),
  ),
  const CadArc(
    p0,
    center: CadVec3(1, 2),
    radius: 3,
    startAngle: 0.3,
    endAngle: 2.1,
  ),
  const CadArc(
    p0,
    center: CadVec3(1, 2),
    radius: 3,
    startAngle: 0.3,
    endAngle: 2.1,
    normal: CadVec3(0, 0, -1),
  ),
  const CadEllipse(
    p0,
    center: CadVec3(4, -3),
    majorAxis: CadVec3(3, 1),
    ratio: 0.4,
    startParam: 0.5,
    endParam: 4,
  ),
  const CadPolyline(
    p0,
    vertices: [
      CadPolylineVertex(0, 0, bulge: 0.5),
      CadPolylineVertex(4, 0),
      CadPolylineVertex(4, 3, bulge: -0.3),
      CadPolylineVertex(0, 3),
    ],
    closed: true,
  ),
  const CadPolyline(
    p0,
    vertices: [CadPolylineVertex(0, 0, z: 1), CadPolylineVertex(2, 2, z: 2)],
    is3d: true,
  ),
  const CadSolid(
    p0,
    corners: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(0, 1), CadVec3(1, 1)],
  ),
  const CadFace(
    p0,
    corners: [CadVec3(0, 0), CadVec3(2, 0), CadVec3(2, 2), CadVec3(0, 2)],
  ),
  const CadSpline(
    p0,
    degree: 3,
    knots: [0, 0, 0, 0, 1, 1, 1, 1],
    controlPoints: [CadVec3(0, 0), CadVec3(1, 3), CadVec3(3, 3), CadVec3(4, 0)],
  ),
  const CadHatch(
    p0,
    loops: [
      [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(5, 0),
        CadPolylineVertex(5, 5),
        CadPolylineVertex(0, 5),
      ],
    ],
    patternLines: [
      CadHatchLine(angle: 0.785, base: CadVec3.zero, offset: CadVec3(-1, 1)),
    ],
  ),
  const CadHatch(
    p0,
    solid: true,
    loops: [
      [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(5, 0),
        CadPolylineVertex(0, 5),
      ],
    ],
  ),
  const CadInsert(
    p0,
    block: 'B',
    position: CadVec3(10, 10),
    scale: CadVec3(2, 1.5, 1),
    rotation: 0.4,
  ),
  const CadInsert(
    p0,
    block: 'B',
    position: CadVec3(-10, 10),
    rotation: 0.4,
    normal: CadVec3(0, 0, -1),
  ),
];

CadDrawing drawingOf(List<CadEntity> es) => CadDrawing(
  modelSpace: es,
  blocks: {
    'B': CadBlock(
      'B',
      entities: [
        CadLine(p0, start: const CadVec3(0, 0), end: const CadVec3(3, 0)),
        CadLine(p0, start: const CadVec3(3, 0), end: const CadVec3(3, 1)),
        const CadArc(
          p0,
          center: CadVec3(0, 0),
          radius: 1,
          startAngle: 0,
          endAngle: 1.5,
        ),
      ],
    ),
  },
);

/// All drawn points of [e], as (x, y) pairs.
List<(double, double)> drawnPoints(CadEntity e) {
  final list = CadDisplayListBuilder(drawingOf([e])).buildModel();
  final out = <(double, double)>[];
  void take(Float64List pts) {
    for (var i = 0; i + 1 < pts.length; i += 2) {
      out.add((pts[i], pts[i + 1]));
    }
  }

  for (final p in list.primitives) {
    switch (p) {
      case CadStroke(:final points) || CadSegments(:final points):
        take(points);
      case CadFill(:final rings):
        rings.forEach(take);
      case CadTextRun(:final x, :final y):
        out.add((x, y));
      case CadClipGroup():
        break;
    }
  }
  return out;
}

/// Every point of [a] lies within [tol] of some point of [b] and vice
/// versa (tessellations may start at different places).
void expectSameShape(
  List<(double, double)> a,
  List<(double, double)> b, {
  double tol = 0.05,
  String? reason,
}) {
  double nearest((double, double) p, List<(double, double)> qs) {
    // Distance to the polyline through qs (tessellations of the same
    // curve put their vertices at different places along it).
    var best = double.infinity;
    for (var i = 0; i < qs.length; i++) {
      final a = qs[i], b = qs[i + 1 < qs.length ? i + 1 : i];
      final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
      final l2 = dx * dx + dy * dy;
      final t = l2 == 0
          ? 0.0
          : (((p.$1 - a.$1) * dx + (p.$2 - a.$2) * dy) / l2).clamp(0.0, 1.0);
      final d = math.sqrt(
        math.pow(a.$1 + t * dx - p.$1, 2) + math.pow(a.$2 + t * dy - p.$2, 2),
      );
      if (d < best) best = d;
    }
    return best;
  }

  expect(a, isNotEmpty, reason: reason);
  for (final p in a) {
    expect(nearest(p, b), lessThan(tol), reason: '$reason: $p');
  }
  for (final p in b) {
    expect(nearest(p, a), lessThan(tol), reason: '$reason: $p');
  }
}

void main() {
  final transforms = {
    'move': CadTransforms.move(7, -3),
    'rotate': CadTransforms.rotate(2, 1, 0.9),
    'scale': CadTransforms.scale(1, 1, 2.5),
    'mirror-y': CadTransforms.mirror(0, 0, 0, 1),
    'mirror-diagonal': CadTransforms.mirror(1, 1, 4, 3),
  };

  for (final MapEntry(key: name, value: m) in transforms.entries) {
    group(name, () {
      for (final e in sampleEntities()) {
        test(entityTypeName(e) + (e is CadCircle ? '' : ''), () {
          final before = [
            for (final (x, y) in drawnPoints(e)) m.map(CadVec3(x, y)),
          ];
          final after = drawnPoints(transformEntity(e, m));
          // Hatch patterns are re-generated from the transformed lines; the
          // segment ends sit on the boundary, so compare loosely.
          final tol = e is CadHatch && !e.solid ? 1.5 : 0.05;
          expectSameShape(
            [for (final p in before) (p.x, p.y)],
            after,
            tol: tol,
            reason: '${entityTypeName(e)} $name',
          );
        });
      }
    });
  }

  group('text', () {
    const t = CadText(
      p0,
      text: 'ABC',
      position: CadVec3(10, 0),
      height: 2,
      rotation: 0,
    );

    test('move and rotate carry position and rotation', () {
      final r = transformEntity(
        t,
        CadTransforms.rotate(0, 0, math.pi / 2),
      ) as CadText;
      expect(r.position.x, closeTo(0, 1e-9));
      expect(r.position.y, closeTo(10, 1e-9));
      expect(r.rotation, closeTo(math.pi / 2, 1e-9));
      final s = transformEntity(t, CadTransforms.scale(0, 0, 3)) as CadText;
      expect(s.height, 6);
    });

    test('mirroring across a vertical line keeps it readable', () {
      final r = transformEntity(t, CadTransforms.mirror(0, 0, 0, 1)) as CadText;
      expect(r.rotation, closeTo(0, 1e-9));
      expect(r.hAlign, CadTextHAlign.right);
      expect(r.alignPoint!.x, closeTo(-10, 1e-9));
    });

    test('mirroring across a horizontal line keeps direction', () {
      final r = transformEntity(t, CadTransforms.mirror(0, 0, 1, 0)) as CadText;
      expect(r.rotation, closeTo(0, 1e-9));
      expect(r.hAlign, CadTextHAlign.left);
      expect(r.position.y, closeTo(0, 1e-9));
    });

    test('right-aligned text mirrors to left-aligned', () {
      const rt = CadText(
        p0,
        text: 'X',
        position: CadVec3(0, 0),
        alignPoint: CadVec3(5, 0),
        height: 1,
        hAlign: CadTextHAlign.right,
      );
      final r =
          transformEntity(rt, CadTransforms.mirror(0, 0, 0, 1)) as CadText;
      expect(r.hAlign, CadTextHAlign.left);
      expect(r.position.x, closeTo(-5, 1e-9));
    });

    test('MText mirrors readable with attachment swapped', () {
      const mt = CadMText(
        p0,
        text: 'hi',
        position: CadVec3(4, 0),
        height: 1,
        attachment: 1,
      );
      final r =
          transformEntity(mt, CadTransforms.mirror(0, 0, 0, 1)) as CadMText;
      expect(r.xAxis.x, closeTo(1, 1e-9));
      expect(r.attachment, 3);
      expect(r.position.x, -4);
      final s = transformEntity(mt, CadTransforms.scale(0, 0, 2)) as CadMText;
      expect(s.height, 2);
    });
  });

  test('withProps keeps geometry for every type', () {
    final p = p0.copyWith(layer: 'NEW', color: const CadIndexColor(1));
    for (final e in [
      ...sampleEntities(),
      const CadText(p0, text: 't', position: CadVec3.zero, height: 1),
      const CadMText(p0, text: 't', position: CadVec3.zero, height: 1),
      const CadViewport(
        p0,
        center: CadVec3.zero,
        width: 1,
        height: 1,
        viewCenter: CadVec3.zero,
        viewHeight: 1,
      ),
    ]) {
      final n = withProps(e, p);
      expect(n.runtimeType, e.runtimeType);
      expect(n.props.layer, 'NEW');
      expect(n.props.color, const CadIndexColor(1));
      if (e is! CadViewport && e is! CadText && e is! CadMText) {
        expectSameShape(drawnPoints(e), drawnPoints(n), reason: '$e');
      }
    }
  });

  test('viewport moves and scales', () {
    const vp = CadViewport(
      p0,
      center: CadVec3(1, 1),
      width: 4,
      height: 2,
      viewCenter: CadVec3.zero,
      viewHeight: 10,
    );
    final m = transformEntity(vp, CadTransforms.scale(0, 0, 2)) as CadViewport;
    expect(m.center, const CadVec3(2, 2));
    expect(m.width, 8);
    expect(m.viewHeight, 10);
  });

  test('type names', () {
    expect(
      entityTypeName(
        const CadInsert(p0, block: '*D12', position: CadVec3.zero),
      ),
      'Dimension',
    );
    expect(
      {for (final e in sampleEntities()) entityTypeName(e)},
      containsAll([
        'Line',
        'Arc',
        'Polyline',
        '3D Polyline',
        'Block Reference',
      ]),
    );
  });
}
