import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps(layer: '0');
Matcher near(double v) => closeTo(v, 1e-9);

void main() {
  group('ellipseFrom', () {
    test('keeps the given axis when it is the longer', () {
      final e = ellipseFrom(p0, const CadVec3(1, 2), const CadVec3(5, 2), 1)!;
      expect(e.center, const CadVec3(1, 2));
      expect(e.majorAxis, const CadVec3(4, 0));
      expect(e.ratio, near(0.25));
    });

    test('turns the major axis when the other is longer', () {
      final e = ellipseFrom(p0, CadVec3.zero, const CadVec3(2, 0), 8)!;
      expect(e.majorAxis.x, near(0));
      expect(e.majorAxis.y, near(8));
      expect(e.ratio, near(0.25));
    });

    test('needs two axes', () {
      expect(ellipseFrom(p0, CadVec3.zero, CadVec3.zero, 1), isNull);
      expect(ellipseFrom(p0, CadVec3.zero, const CadVec3(1, 0), 0), isNull);
    });
  });

  group('polygons', () {
    test('inscribed: corners on the circle, one at the point', () {
      final p = polygonAround(p0, 6, 10, 10, 15, 10);
      expect(p.closed, isTrue);
      expect(p.vertices, hasLength(6));
      expect(p.vertices.first.x, near(15));
      for (final v in p.vertices) {
        expect(
          math.sqrt(math.pow(v.x - 10, 2) + math.pow(v.y - 10, 2)),
          near(5),
        );
      }
    });

    test('circumscribed: the point is the middle of a side', () {
      final p = polygonAround(p0, 4, 0, 0, 5, 0, circumscribed: true);
      expect(p.vertices[0].x, near(5));
      expect(p.vertices[0].y, near(5));
      expect(p.vertices[3].x, near(5));
      expect(p.vertices[3].y, near(-5));
    });

    test('on an edge, to its left', () {
      final p = polygonOnEdge(p0, 4, 1, 1, 4, 1);
      final want = [(1, 1), (4, 1), (4, 4), (1, 4)];
      for (var i = 0; i < 4; i++) {
        expect(p.vertices[i].x, near(want[i].$1.toDouble()));
        expect(p.vertices[i].y, near(want[i].$2.toDouble()));
      }
    });
  });

  test('escaped MTEXT reads as typed', () {
    const typed = 'C:\\Projects\\{A}\nsecond';
    expect(escapeMText(typed), r'C:\\Projects\\\{A\}\Psecond');
    expect(plainMText(escapeMText(typed)), typed);
  });
}
