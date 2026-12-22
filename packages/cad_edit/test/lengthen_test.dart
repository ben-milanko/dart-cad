import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();
Matcher near(double v, [double by = 1e-9]) => closeTo(v, by);

CadLine _line(double x0, double y0, double x1, double y1) =>
    CadLine(_p, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

const _arc = CadArc(
  _p,
  center: CadVec3(0, 0),
  radius: 10,
  startAngle: 0,
  endAngle: math.pi / 2,
);

/// A line, then a half circle turning right.
const _hook = CadPolyline(
  _p,
  vertices: [
    CadPolylineVertex(0, 0),
    CadPolylineVertex(10, 0, bulge: -1),
    CadPolylineVertex(10, -10),
  ],
);

const _half = CadEllipse(
  _p,
  center: CadVec3.zero,
  majorAxis: CadVec3(10, 0),
  ratio: 0.5,
  startParam: 0,
  endParam: math.pi,
);

void main() {
  group('divide and measure', () {
    test('a line, from the end picked', () {
      final l = _line(0, 0, 10, 0);
      expect(divideEntity(l, 4)!.map((p) => p.at.x), [2.5, 5, 7.5]);
      expect(measureEntity(l, 4, (1, 0))!.map((p) => p.at.x), [4, 8]);
      expect(measureEntity(l, 4, (9, 0))!.map((p) => p.at.x), [6, 2]);
      // Nothing on the end itself.
      expect(measureEntity(l, 5, (0, 0)), hasLength(1));
      expect(divideEntity(l, 1), isNull);
      expect(measureEntity(l, 0, (0, 0)), isNull);
    });

    test('closed objects include their start', () {
      const c = CadCircle(_p, center: CadVec3(5, 0, 2), radius: 5);
      final p = divideEntity(c, 4)!;
      expect(p, hasLength(4));
      expect((p[0].at.x, p[0].at.y, p[0].at.z), (10, 0, 2));
      expect(p[1].at.y, near(5));
      expect(measureEntity(c, 5 * math.pi, (0, 0)), hasLength(2));
      final square = polygonAround(_p, 4, 0, 0, 1, 1);
      expect(divideEntity(square, 8), hasLength(8));
    });

    test('tell which way the object runs', () {
      final up = _line(0, 0, 5, 5);
      expect(divideEntity(up, 2)!.single.angle, near(math.pi / 4));
      // Measured from the other end it runs the other way.
      final back = measureEntity(up, 3, (5, 5))!.first.angle;
      expect(back, near(-3 * math.pi / 4));
      const c = CadCircle(_p, center: CadVec3(5, 0), radius: 5);
      final angles = [for (final m in divideEntity(c, 4)!) m.angle];
      expect(angles[0], near(math.pi / 2, 1e-6));
      expect(angles[1].abs(), near(math.pi, 1e-6));
      expect(angles[2], near(-math.pi / 2, 1e-6));
    });

    test('arcs both ways in a polyline', () {
      final length = 10 + 5 * math.pi;
      expect(pathOf(_hook)!.length, near(length));
      final p = pathOf(_hook)!.at(10 + 2.5 * math.pi);
      expect(p.x, near(15));
      expect(p.y, near(-5));
    });

    test('ellipses, splines and 3D polylines', () {
      final e = divideEntity(_half, 2)!.single;
      expect(e.at.x, near(0, 1e-6));
      expect(e.at.y, near(5, 1e-6));
      const s = CadSpline(
        _p,
        degree: 3,
        fitPoints: [CadVec3(0, 0), CadVec3(10, 0)],
      );
      expect(divideEntity(s, 2)!.single.at.x, near(5, 1e-6));
      const d3 = CadPolyline(
        _p,
        is3d: true,
        vertices: [CadPolylineVertex(0, 0), CadPolylineVertex(3, 0, z: 4)],
      );
      expect(pathOf(d3)!.length, near(5));
      expect(divideEntity(d3, 2)!.single.at.z, near(2));
    });

    test('what has no length has no path', () {
      expect(pathOf(const CadPoint(_p, position: CadVec3.zero)), isNull);
      expect(pathOf(_line(1, 1, 1, 1)), isNull);
      expect(pathOf(const CadPolyline(_p, vertices: [])), isNull);
    });
  });

  group('lengthen', () {
    test('a line at either end', () {
      final l = _line(0, 0, 10, 0);
      expect((lengthenEntity(l, (9, 1), 15)! as CadLine).end.x, 15);
      expect((lengthenEntity(l, (1, 1), 15)! as CadLine).start.x, -5);
      expect((lengthenEntity(l, (1, 1), 4)! as CadLine).start.x, 6);
      expect(lengthenEntity(l, (1, 1), 0), isNull);
    });

    test('an arc round its circle, short of all of it', () {
      final a = lengthenEntity(_arc, (0, 10), 10 * math.pi)! as CadArc;
      expect(a.endAngle, near(math.pi));
      final b = lengthenEntity(_arc, (10, 0), 10 * math.pi)! as CadArc;
      expect(b.startAngle, near(3 * math.pi / 2));
      expect(b.endAngle, _arc.endAngle);
      expect(lengthenEntity(_arc, (10, 0), 20 * math.pi), isNull);
    });

    test('an elliptical arc', () {
      final now = lengthToChange(_half)!;
      for (final pick in [(-10.0, 0.0), (10.0, 0.0)]) {
        for (final f in [0.5, 1.5]) {
          final e = lengthenEntity(_half, pick, now * f)! as CadEllipse;
          expect(lengthToChange(e), near(now * f, 1e-4));
          pick.$1 < 0
              ? expect(e.startParam, _half.startParam)
              : expect(e.endParam, _half.endParam);
        }
      }
      expect(lengthenEntity(_half, (10, 0), now * 2), isNull);
    });

    test('a polyline: shorter across segments, longer as it ends', () {
      final cut = lengthenEntity(_hook, (10, -10), 4)! as CadPolyline;
      expect(cut.vertices, hasLength(2));
      expect(cut.vertices.last.x, near(4));
      final long =
          lengthenEntity(_hook, (10, -10), 10 + 7.5 * math.pi)! as CadPolyline;
      expect(long.vertices.last.x, near(5));
      expect(long.vertices.last.y, near(-5));
      expect(4 * math.atan(long.vertices[1].bulge), near(-1.5 * math.pi));
      final back =
          lengthenEntity(_hook, (0, 0), 15 + 5 * math.pi)! as CadPolyline;
      expect(back.vertices.first.x, near(-5));
      final bit = lengthenEntity(_hook, (0, 0), 2.5 * math.pi)! as CadPolyline;
      expect(bit.vertices.first.x, near(15));
      expect(lengthenEntity(_hook, (10, -10), 50), isNull);
    });

    test('closed and other objects have no end to move', () {
      expect(
        lengthToChange(const CadCircle(_p, center: CadVec3.zero, radius: 1)),
        isNull,
      );
      expect(lengthToChange(polygonAround(_p, 3, 0, 0, 1, 0)), isNull);
      expect(
        lengthenEntity(const CadPoint(_p, position: CadVec3.zero), (0, 0), 1),
        isNull,
      );
    });

    test('to beside a point', () {
      final l = _line(0, 0, 10, 0);
      expect(lengthReaching(l, (9, 0), (15, 3)), near(15));
      expect(lengthReaching(l, (1, 0), (-2, 3)), near(12));
      expect(lengthReaching(l, (9, 0), (-1, 0)), isNull);
      expect(lengthReaching(_arc, (0, 10), (-5, 0)), near(10 * math.pi));
      expect(lengthReaching(_arc, (10, 0), (0, -5)), near(10 * math.pi));
      expect(
        lengthReaching(_hook, (10, -10), (5, -5)),
        near(10 + 7.5 * math.pi),
      );
      expect(
        lengthReaching(_half, (-10, 0), (0, 9)),
        near(lengthToChange(_half)! / 2, 1e-5),
      );
      expect(
        lengthReaching(_half, (10, 0), (0, 9)),
        near(lengthToChange(_half)! / 2, 1e-5),
      );
      expect(
        lengthReaching(polygonAround(_p, 3, 0, 0, 1, 0), (0, 0), (1, 1)),
        isNull,
      );
    });
  });

  test('alignment moves, turns, scales and turns over', () {
    CadVec3 at(CadMatrix m, double x, double y) => m.map(CadVec3(x, y));
    void goes(CadMatrix m, double x, double y, double tx, double ty) {
      expect(at(m, x, y).x, near(tx));
      expect(at(m, x, y).y, near(ty));
    }

    goes(alignment([(1, 1)], [(3, 4)])!, 0, 0, 2, 3);
    final turn = alignment([(0, 0), (1, 0)], [(5, 5), (5, 9)])!;
    goes(turn, 1, 0, 5, 6);
    goes(turn, 0, 1, 4, 5);
    final scaled = alignment([(0, 0), (1, 0)], [(5, 5), (5, 9)], scale: true)!;
    goes(scaled, 1, 0, 5, 9);
    final over = alignment(
      [(0, 0), (1, 0), (0, 1)],
      [(0, 0), (1, 0), (3, -1)],
    )!;
    goes(over, 0, 1, 0, -1);
    final same = alignment([(0, 0), (1, 0), (0, 1)], [(0, 0), (1, 0), (3, 1)])!;
    goes(same, 0, 1, 0, 1);
    expect(alignment([(0, 0), (0, 0)], [(0, 0), (1, 0)]), isNull);
  });
}
