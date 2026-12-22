import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadViewport _view(CadEntity? shape, {CadVec3 direction = CadVec3.unitZ}) =>
    CadViewport(
      const CadEntityProps(layer: 'VP'),
      center: const CadVec3(50, 50),
      width: 20,
      height: 20,
      viewCenter: CadVec3.zero,
      viewHeight: 20,
      viewDirection: direction,
      boundary: shape,
    );

const _box = [40.0, 40.0, 60.0, 40.0, 60.0, 60.0, 40.0, 60.0];

CadPolyline _poly(List<CadPolylineVertex> vs, {bool closed = true}) =>
    CadPolyline(_p, vertices: vs, closed: closed);

/// Area of the polygon of interleaved x, y.
double _area(List<double> r) {
  var twice = 0.0;
  for (var i = 0; i < r.length; i += 2) {
    final j = (i + 2) % r.length;
    twice += r[i] * r[j + 1] - r[j] * r[i + 1];
  }
  return twice.abs() / 2;
}

void main() {
  test('a viewport without a shape is a rectangle', () {
    expect(viewportOutline(_view(null)), _box);
  });

  test('shapes that enclose nothing leave it a rectangle', () {
    for (final shape in [
      const CadPoint(_p, position: CadVec3(1, 1)),
      _poly(const [CadPolylineVertex(1, 1)]),
      _poly(const [CadPolylineVertex(1, 1), CadPolylineVertex(9, 9)]),
      _poly(const [
        CadPolylineVertex(1, 1),
        CadPolylineVertex(double.nan, 9),
        CadPolylineVertex(4, 2),
      ]),
      const CadCircle(_p, center: CadVec3.zero, radius: 0),
      // On its side.
      const CadCircle(
        _p,
        center: CadVec3.zero,
        radius: 5,
        normal: CadVec3(1, 0),
      ),
    ]) {
      expect(viewportOutline(_view(shape)), _box);
    }
  });

  test('circles, ellipses, polylines and splines are followed closely', () {
    double area(CadEntity e) => _area(viewportOutline(_view(e)));
    const at = CadVec3(50, 50);
    expect(
      area(const CadCircle(_p, center: at, radius: 10)),
      closeTo(math.pi * 100, 0.05),
    );
    const ellipse = CadEllipse(
      _p,
      center: at,
      majorAxis: CadVec3(10, 0),
      ratio: 0.5,
    );
    expect(area(ellipse), closeTo(math.pi * 50, 0.05));
    // Half of one is cut straight across.
    expect(
      area(
        const CadEllipse(
          _p,
          center: at,
          majorAxis: CadVec3(10, 0),
          ratio: 0.5,
          startParam: 0,
          endParam: math.pi,
        ),
      ),
      closeTo(math.pi * 25, 0.05),
    );
    // Two half circles, closed by a flag or by coming back to the start.
    expect(
      area(
        _poly(const [
          CadPolylineVertex(40, 50, bulge: 1),
          CadPolylineVertex(60, 50, bulge: 1),
        ]),
      ),
      closeTo(math.pi * 100, 0.05),
    );
    expect(
      area(
        _poly(const [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(4, 0),
          CadPolylineVertex(0, 3),
          CadPolylineVertex(0, 0),
        ], closed: false),
      ),
      6,
    );
    expect(
      area(
        const CadSpline(
          _p,
          degree: 1,
          knots: [0, 0, 1, 2, 3, 3],
          controlPoints: [
            CadVec3(0, 0),
            CadVec3(4, 0),
            CadVec3(0, 3),
            CadVec3(0, 0),
          ],
        ),
      ),
      closeTo(6, 0.2),
    );
  });

  test('the model is cut to the shape, which is drawn as the border', () {
    const shape = CadCircle(
      CadEntityProps(layer: 'Cut'),
      center: CadVec3(50, 50),
      radius: 10,
    );
    // Seen from above, and from below.
    for (final direction in [CadVec3.unitZ, const CadVec3(0, 0, -1)]) {
      final view = _view(shape, direction: direction);
      final drawing = CadDrawing(
        modelSpace: const [
          CadLine(_p, start: CadVec3(-50, 0), end: CadVec3(50, 0)),
        ],
        blocks: {
          '*Paper_Space': CadBlock(
            '*Paper_Space',
            entities: [_view(null), view],
          ),
        },
        layouts: const [CadLayout('Sheet', block: '*Paper_Space')],
      );
      final list = CadDisplayListBuilder(drawing)
          .buildLayout(drawing.layouts.single);
      final [group, border] = list.primitives;
      expect((group as CadClipGroup).clip, same(viewportOutline(view)));
      expect(border, isA<CadStroke>().having((b) => b.layer, 'layer', 'Cut'));
      expect([group.source, border.source], everyElement(same(view)));
    }
  });
}
