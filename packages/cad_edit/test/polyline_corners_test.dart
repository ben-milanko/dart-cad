// Rounding and cutting every corner of a polyline.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

CadPolyline _poly(
  List<CadPolylineVertex> v, {
  bool closed = false,
  double width = 0,
}) => CadPolyline(
  const CadEntityProps(),
  vertices: v,
  closed: closed,
  constantWidth: width,
);

CadPolyline _square({double width = 0}) => _poly(
  const [
    CadPolylineVertex(0, 0),
    CadPolylineVertex(10, 0),
    CadPolylineVertex(10, 10),
    CadPolylineVertex(0, 10),
  ],
  closed: true,
  width: width,
);

Matcher _at(double x, double y) => predicate<CadPolylineVertex>(
  (v) => (v.x - x).abs() < 1e-9 && (v.y - y).abs() < 1e-9,
  'at $x,$y',
);

void main() {
  test('every corner of a rectangle is rounded', () {
    final r = filletPolyline(_square(), 2)!;
    expect((r.cut, r.left), (4, 0));
    expect(r.polyline.closed, isTrue);
    expect(r.polyline.vertices, [
      _at(0, 2),
      _at(2, 0),
      _at(8, 0),
      _at(10, 2),
      _at(10, 8),
      _at(8, 10),
      _at(2, 10),
      _at(0, 8),
    ]);
    expect(areaOf(r.polyline)!.area, closeTo(100 - 16 + 4 * math.pi, 1e-9));
  });

  test('segments that are used up leave no empty ones', () {
    final r = filletPolyline(_square(), 5)!;
    expect(r.cut, 4);
    expect(r.polyline.vertices, hasLength(4));
    expect(areaOf(r.polyline)!.area, closeTo(25 * math.pi, 1e-9));
  });

  test('a corner without room stays, and right turns bulge the other way', () {
    final r = filletPolyline(
      _poly(const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(10, 0),
        CadPolylineVertex(10, 1),
        CadPolylineVertex(20, 1),
      ]),
      0.8,
    )!;
    expect((r.cut, r.left), (1, 1));
    expect(r.polyline.vertices, [
      _at(0, 0),
      _at(9.2, 0),
      _at(10, 0.8),
      _at(10, 1),
      _at(20, 1),
    ]);
    final right = filletPolyline(
      _poly(const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(10, 0),
        CadPolylineVertex(10, -10),
      ]),
      1,
    )!;
    expect(right.polyline.vertices[1].bulge, closeTo(-0.41421356, 1e-8));
  });

  test('arcs, straight joints, repeated points and spikes are left', () {
    final r = filletPolyline(
      _poly(const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(10, 0),
        CadPolylineVertex(20, 0),
        CadPolylineVertex(20, 0),
        CadPolylineVertex(20, 10, bulge: 1),
        CadPolylineVertex(20, 20),
        CadPolylineVertex(30, 20),
        CadPolylineVertex(25, 20),
      ]),
      1,
    )!;
    // Only the spike counts as a corner, and it can't be rounded.
    expect((r.cut, r.left), (0, 1));
    expect(r.polyline.vertices, hasLength(8));
    expect(
      filletPolyline(
        _poly(const [CadPolylineVertex(0, 0), CadPolylineVertex(9, 0)]),
        1,
      ),
      isNull,
    );
    expect(filletPolyline(_square(), 0)!.left, 4);
    expect(
      filletPolyline(
        const CadPolyline(CadEntityProps(), vertices: [], is3d: true),
        1,
      ),
      isNull,
    );
  });

  test('tapering widths carry on through the cut', () {
    final r = chamferPolyline(
      _poly(const [
        CadPolylineVertex(0, 0, startWidth: 1, endWidth: 3),
        CadPolylineVertex(10, 0, startWidth: 3, endWidth: 1),
        CadPolylineVertex(10, 10),
      ]),
      5,
      2.5,
    )!;
    final v = r.polyline.vertices;
    expect(v, [_at(0, 0), _at(5, 0), _at(10, 2.5), _at(10, 10)]);
    expect((v[0].startWidth, v[0].endWidth), (1, 2));
    expect((v[1].startWidth, v[1].endWidth), (2, 2.5));
    expect((v[2].startWidth, v[2].endWidth), (2.5, 1));
  });

  test('one rounded corner keeps the width', () {
    final p = _poly(const [
      CadPolylineVertex(0, 0, startWidth: 1, endWidth: 1),
      CadPolylineVertex(10, 0, startWidth: 1, endWidth: 1),
      CadPolylineVertex(10, 10),
    ]);
    final made =
        filletEntities(p, (5, 0), p, (10, 5), 2)!.replace[p]! as CadPolyline;
    expect(made.vertices[1].bulge, isNot(0));
    expect(made.vertices[1].startWidth, 1);
    expect(made.vertices[1].endWidth, 1);
  });

  group('chamfer', () {
    test('goes round the polyline, first distance before each corner', () {
      final r = chamferPolyline(_square(), 1, 2)!;
      expect(r.cut, 4);
      expect(r.polyline.vertices.take(4), [
        _at(0, 1),
        _at(2, 0),
        _at(9, 0),
        _at(10, 2),
      ]);
    });

    test('one corner, by the order of the picks', () {
      final a = chamferPolylineCorner(_square(), (5, 0), (10, 5), 1, 2)!;
      expect(a.vertices, hasLength(5));
      expect(a.vertices[1], _at(9, 0));
      expect(a.vertices[2], _at(10, 2));
      final b = chamferPolylineCorner(_square(), (10, 5), (5, 0), 1, 2)!;
      expect(b.vertices[1], _at(8, 0));
      expect(b.vertices[2], _at(10, 1));
      // Through the start of a closed one, both ways.
      final d = chamferPolylineCorner(_square(), (0, 5), (5, 0), 1, 2)!;
      expect(d.vertices.first, _at(0, 1));
      expect(d.vertices[1], _at(2, 0));
      final e = chamferPolylineCorner(_square(), (5, 0), (0, 5), 1, 2)!;
      expect(e.vertices.first, _at(0, 2));
    });

    test('nothing for sides apart, too short or a single line', () {
      expect(chamferPolylineCorner(_square(), (5, 0), (5, 10), 1, 1), isNull);
      expect(chamferPolylineCorner(_square(), (5, 0), (10, 5), 11, 1), isNull);
      expect(
        chamferPolylineCorner(
          _poly(const [CadPolylineVertex(0, 0), CadPolylineVertex(9, 0)]),
          (1, 0),
          (8, 0),
          1,
          1,
        ),
        isNull,
      );
    });
  });
}
