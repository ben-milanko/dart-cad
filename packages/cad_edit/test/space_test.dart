import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'entity_ops_test.dart' show drawingOf, p0, sampleEntities;

/// Points along everything [e] shows, in space, and the size of its texts.
(List<CadVec3>, List<double>) drawn(CadEntity e) {
  final s = CadScene.of(drawingOf([e]));
  CadVec3 at(List<double> l, int k) =>
      s.origin + CadVec3(l[k * 3], l[k * 3 + 1], l[k * 3 + 2]);
  return (
    [
      for (var k = 0; k < s.lines.length ~/ 3; k++) at(s.lines, k),
      for (var k = 0; k < s.corners.length ~/ 3; k++) at(s.corners, k),
    ],
    [
      for (final i in s.items)
        if (i.primitive case final CadTextRun t) t.height,
    ],
  );
}

double _toLine(CadVec3 p, CadVec3 a, CadVec3 b) {
  final d = b - a, l = d.dot(d);
  final t = l == 0 ? 0.0 : ((p - a).dot(d) / l).clamp(0.0, 1.0);
  return (p - a - d * t).length;
}

/// How far the points of [a] are from the lines of [b] at most.
double apart(CadEntity a, CadEntity b, CadMatrix m) {
  final s = CadScene.of(drawingOf([b]));
  final (ps, _) = drawn(a);
  final to = <(CadVec3, CadVec3)>[];
  CadVec3 at(List<double> l, int k) =>
      s.origin + CadVec3(l[k * 3], l[k * 3 + 1], l[k * 3 + 2]);
  for (var k = 0; k + 1 < s.lines.length ~/ 3; k += 2) {
    to.add((at(s.lines, k), at(s.lines, k + 1)));
  }
  for (var k = 0; k < s.corners.length ~/ 3; k++) {
    to.add((at(s.corners, k), at(s.corners, k)));
  }
  var worst = 0.0;
  for (final p in ps) {
    final q = m.map(p);
    var best = double.infinity;
    for (final (u, v) in to) {
      best = math.min(best, _toLine(q, u, v));
    }
    worst = math.max(worst, best);
  }
  return worst;
}

void main() {
  const at = CadVec3(3, -2, 5);
  final motions = <String, CadMatrix>{
    'turned about X': CadTransforms.turn(at, const CadVec3(1, 0), 0.7),
    'turned about Y': CadTransforms.turn(at, const CadVec3(0, 1), -1.9),
    'turned over': CadTransforms.turn(at, const CadVec3(1, 0), math.pi),
    'turned about a slope': CadTransforms.turn(
      at,
      const CadVec3(1, -2, 0.5),
      2.2,
    ),
    'mirrored in XY': CadTransforms.reflect(at, CadVec3.unitZ),
    'mirrored in YZ': CadTransforms.reflect(at, const CadVec3(1, 0)),
    'mirrored in a slope': CadTransforms.reflect(at, const CadVec3(1, 2, -1)),
    'scaled and turned':
        CadTransforms.resize(at, 2.5) *
        CadTransforms.turn(at, const CadVec3(0, 1), 1),
    'raised': CadMatrix.translation(0, 0, 12),
  };
  for (final MapEntry(key: name, value: m) in motions.entries) {
    test('every object is where it should be, $name', () {
      for (final e in sampleEntities()) {
        // The lines of a pattern are clipped anew.
        if (e is CadHatch && !e.solid) continue;
        final out = transformEntity(e, m);
        final tolerance = 0.03 * m.spatialScale;
        expect(apart(e, out, m), lessThan(tolerance), reason: '$e there');
        expect(
          apart(out, e, m.inverted()),
          lessThan(0.03),
          reason: '$e and nothing else',
        );
      }
    });

    test('a scale and a normal keep the shape of a block, $name', () {
      const e = CadInsert(
        p0,
        block: 'B',
        position: CadVec3(1, 2, 3),
        rotation: 0.4,
        scale: CadVec3(2, 1.5, 3),
        normal: CadVec3(0.3, -0.5, 0.2),
      );
      expect(apart(e, transformEntity(e, m), m), lessThan(0.1));
    });
  }

  test('turning is anticlockwise seen from the tip of the axis', () {
    final m = CadTransforms.turn(CadVec3.zero, CadVec3.unitZ, math.pi / 2);
    final p = m.map(const CadVec3(1, 0, 4));
    expect((p - const CadVec3(0, 1, 4)).length, lessThan(1e-12));
  });

  group('text', () {
    const text = CadText(p0, text: 'AB', position: CadVec3(1, 2), height: 3);
    const note = CadMText(p0, text: 'AB', position: CadVec3(1, 2), height: 3);

    test('stands up with what it is written on', () {
      final m = CadTransforms.turn(
        CadVec3.zero,
        const CadVec3(1, 0),
        math.pi / 2,
      );
      final t = transformEntity(text, m) as CadText;
      expect((t.normal - const CadVec3(0, -1)).length, lessThan(1e-9));
      final p = CadMatrix.ocs(t.normal).map(t.position);
      expect((p - const CadVec3(1, 0, 2)).length, lessThan(1e-9));
      final n = transformEntity(note, m) as CadMText;
      expect((n.normal - const CadVec3(0, -1)).length, lessThan(1e-9));
      expect((n.position - const CadVec3(1, 0, 2)).length, lessThan(1e-9));
      expect((n.xAxis - const CadVec3(1, 0)).length, lessThan(1e-9));
      expect(n.height, closeTo(3, 1e-9));
    });

    test('mirrored up or down still reads from above', () {
      final m = CadTransforms.reflect(const CadVec3(0, 0, 5), CadVec3.unitZ);
      final t = transformEntity(text, m) as CadText;
      expect(t.normal.isUnitZ, isTrue);
      expect(t.rotation, closeTo(0, 1e-9));
      expect(t.position.z, closeTo(10, 1e-9));
      final n = transformEntity(note, m) as CadMText;
      expect(n.normal.z, closeTo(1, 1e-9));
      expect(n.xAxis.x, closeTo(1, 1e-9));
      expect(n.position.z, closeTo(10, 1e-9));
    });

    test('mirrored sideways still reads', () {
      final m = CadTransforms.reflect(CadVec3.zero, const CadVec3(1, 0));
      final t = transformEntity(text, m) as CadText;
      expect(t.hAlign, CadTextHAlign.right);
      expect(math.cos(t.rotation), closeTo(1, 1e-9));
      final n = transformEntity(note, m) as CadMText;
      expect(n.xAxis.x, closeTo(1, 1e-9));
      expect(n.attachment, 3);
    });
  });
}
