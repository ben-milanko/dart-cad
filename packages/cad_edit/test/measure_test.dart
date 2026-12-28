import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps(layer: '0');

List<CadPolylineVertex> _square(double x, double y, double side) => [
  CadPolylineVertex(x, y),
  CadPolylineVertex(x + side, y),
  CadPolylineVertex(x + side, y + side),
  CadPolylineVertex(x, y + side),
];

List<CadPolylineVertex> _circle(double x, double y, double r) => [
  CadPolylineVertex(x - r, y, bulge: 1),
  CadPolylineVertex(x + r, y, bulge: 1),
];

void _expect(CadArea? a, double area, double perimeter, [double eps = 1e-9]) {
  expect(a, isNotNull);
  expect(a!.area, closeTo(area, eps));
  expect(a.perimeter, closeTo(perimeter, eps));
}

void main() {
  test('polygonArea joins the last point to the first, either way round', () {
    const pts = [(0.0, 0.0), (4.0, 0.0), (4.0, 3.0)];
    _expect(polygonArea(pts), 6, 12);
    _expect(polygonArea(pts.reversed.toList()), 6, 12);
    _expect(polygonArea(const []), 0, 0);
  });

  test('circles and ellipses', () {
    _expect(
      areaOf(const CadCircle(_p, center: CadVec3(5, 5), radius: 2)),
      4 * math.pi,
      4 * math.pi,
    );
    _expect(
      areaOf(
        const CadEllipse(
          _p,
          center: CadVec3.zero,
          majorAxis: CadVec3(0, 5),
          ratio: 0.6,
        ),
      ),
      15 * math.pi,
      25.526998863398124,
    );
    expect(
      areaOf(
        const CadEllipse(
          _p,
          center: CadVec3.zero,
          majorAxis: CadVec3(5, 0),
          ratio: 0.6,
          endParam: 3,
        ),
      ),
      isNull,
    );
  });

  group('polylines', () {
    test('arcs count, bulging out or in', () {
      _expect(
        areaOf(CadPolyline(_p, vertices: _circle(0, 0, 3), closed: true)),
        9 * math.pi,
        6 * math.pi,
      );
      for (final (bulge, sign) in [(1.0, 1), (-1.0, -1)]) {
        final vs = _square(0, 0, 2);
        vs[1] = CadPolylineVertex(2, 0, bulge: bulge);
        _expect(
          areaOf(CadPolyline(_p, vertices: vs, closed: true)),
          4 + sign * math.pi / 2,
          6 + math.pi,
        );
      }
    });

    test('keep their digits far from the origin', () {
      _expect(
        areaOf(CadPolyline(_p, vertices: _square(6e6, 5e6, 1), closed: true)),
        1,
        4,
      );
    });

    test('ends that meet close it without the flag', () {
      final vs = _square(0, 0, 2);
      _expect(areaOf(CadPolyline(_p, vertices: [...vs, vs.first])), 4, 8);
      expect(areaOf(CadPolyline(_p, vertices: vs)), isNull);
      expect(areaOf(CadPolyline(_p, vertices: vs.sublist(0, 1))), isNull);
      expect(
        areaOf(CadPolyline(_p, vertices: vs.sublist(0, 2), closed: true)),
        isNull,
      );
      expect(polylineLength(CadPolyline(_p, vertices: vs)), 6);
      expect(polylineLength(CadPolyline(_p, vertices: vs, closed: true)), 8);
    });

    test('in space, when flat', () {
      CadPolyline poly(double z, {bool closed = true}) => CadPolyline(
        _p,
        is3d: true,
        closed: closed,
        vertices: [
          const CadPolylineVertex(0, 0),
          const CadPolylineVertex(3, 0, z: 4),
          CadPolylineVertex(3, 2, z: z),
          const CadPolylineVertex(0, 2),
          if (!closed) const CadPolylineVertex(0, 0),
        ],
      );
      _expect(areaOf(poly(4)), 10, 14);
      _expect(areaOf(poly(4, closed: false)), 10, 14);
      expect(areaOf(poly(0)), isNull);
      const line = [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(1, 0),
        CadPolylineVertex(2, 0),
      ];
      for (final vs in [line, line.sublist(0, 2)]) {
        expect(
          areaOf(CadPolyline(_p, is3d: true, closed: true, vertices: vs)),
          isNull,
        );
      }
      expect(areaOf(const CadPolyline(_p, is3d: true, vertices: line)), isNull);
    });
  });

  test('hatches leave islands out, and count an island in one', () {
    _expect(
      areaOf(
        CadHatch(
          _p,
          loops: [
            _square(0, 0, 10),
            _circle(5, 5, 3),
            _square(4, 4, 2),
            const [CadPolylineVertex(0, 0)],
          ],
        ),
      ),
      100 - 9 * math.pi + 4,
      40 + 6 * math.pi + 8,
    );
    // An island that touches the edge at a corner.
    _expect(
      areaOf(
        CadHatch(
          _p,
          loops: [
            _square(0, 0, 10),
            const [
              CadPolylineVertex(0, 0),
              CadPolylineVertex(4, 2),
              CadPolylineVertex(2, 4),
            ],
          ],
        ),
      ),
      94,
      40 + 2 * math.sqrt(20) + math.sqrt(8),
    );
    expect(areaOf(const CadHatch(_p, loops: [])), isNull);
  });

  test('solids, faces and splines', () {
    const zigzag = [CadVec3(0, 0), CadVec3(2, 0), CadVec3(0, 2), CadVec3(2, 2)];
    _expect(areaOf(const CadSolid(_p, corners: zigzag)), 4, 8);
    _expect(
      areaOf(
        const CadFace(
          _p,
          corners: [
            CadVec3(0, 0),
            CadVec3(2, 0),
            CadVec3(2, 0, 2),
            CadVec3(0, 0, 2),
          ],
        ),
      ),
      4,
      8,
    );
    CadSpline spline(CadVec3 last) => CadSpline(
      _p,
      degree: 1,
      knots: const [0, 0, 1, 2, 3, 3],
      controlPoints: [
        const CadVec3(0, 0),
        const CadVec3(3, 0),
        const CadVec3(3, 4),
        last,
      ],
    );
    // Sampled, so its corners are cut a little.
    _expect(areaOf(spline(CadVec3.zero)), 6, 12, 0.3);
    expect(areaOf(spline(const CadVec3(0, 1))), isNull);
  });

  test('open and other objects have none', () {
    expect(
      areaOf(const CadLine(_p, start: CadVec3.zero, end: CadVec3(1, 1))),
      isNull,
    );
    expect(
      areaOf(const CadCircle(_p, center: CadVec3.zero, radius: 0)),
      isNull,
    );
  });
}
