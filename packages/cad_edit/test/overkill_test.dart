import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps(layer: '0');
Matcher near(double v) => closeTo(v, 1e-6);

CadLine line(
  double x0,
  double y0,
  double x1,
  double y1, [
  CadEntityProps p = p0,
]) => CadLine(p, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

CadArc arc(double from, double to, {double r = 10}) => CadArc(
  p0,
  center: const CadVec3(5, 5),
  radius: r,
  startAngle: from * math.pi / 180,
  endAngle: to * math.pi / 180,
);

/// One of each kind that is compared.
List<CadEntity> kinds() => [
  line(0, 0, 10, 3),
  const CadPoint(p0, position: CadVec3(1, 2)),
  const CadCircle(p0, center: CadVec3(1, 2), radius: 3),
  arc(20, 50),
  const CadEllipse(
    p0,
    center: CadVec3(1, 2),
    majorAxis: CadVec3(4, 0),
    ratio: .5,
  ),
  const CadPolyline(
    p0,
    vertices: [CadPolylineVertex(0, 0, bulge: 1), CadPolylineVertex(9, 0)],
  ),
  const CadSpline(
    p0,
    degree: 3,
    fitPoints: [CadVec3(0, 0), CadVec3(5, 5), CadVec3(9, 0)],
    startTangent: CadVec3(1, 0),
  ),
  const CadSolid(
    p0,
    corners: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(0, 1), CadVec3(1, 1)],
  ),
  const CadText(p0, text: 'A', position: CadVec3(3, 3), height: 2),
  const CadMText(p0, text: 'A', position: CadVec3(3, 3), height: 2),
  const CadInsert(p0, block: 'B', position: CadVec3(3, 3)),
];

void main() {
  test('finds a copy of each kind, and keeps the first', () {
    final first = kinds(), second = kinds();
    final r = overkill([...first, ...second]);
    expect(r.remove, unorderedEquals(second.map(same)));
    expect(r.duplicates, second.length);
    expect(r.merged, 0);
    expect(r.replace, isEmpty);
  });

  test('leaves what differs', () {
    const attribute = CadInsert(
      p0,
      block: 'B',
      position: CadVec3(3, 3),
      attributes: [CadText(p0, text: '1', position: CadVec3.zero, height: 1)],
    );
    const definition = CadAttributeDefinition(
      p0,
      tag: 'T',
      text: '',
      position: CadVec3(3, 3),
      height: 1,
    );
    final r = overkill([
      line(0, 0, 10, 0),
      line(0, 0, 10, 0, const CadEntityProps(layer: 'A')),
      line(0, 0, 10, 0, const CadEntityProps(color: CadIndexColor(1))),
      line(
        0,
        0,
        10,
        0,
        const CadEntityProps(linetype: CadLinetypeRef.named('X')),
      ),
      line(0, 0.001, 10, 0.001),
      const CadText(p0, text: 'A', position: CadVec3(3, 3), height: 2),
      const CadText(p0, text: 'B', position: CadVec3(3, 3), height: 2),
      attribute,
      attribute,
      definition,
      definition,
    ]);
    expect(r.remove, isEmpty);
    expect(r.replace, isEmpty);
  });

  test('finds copies within the tolerance, across the edges of cells', () {
    const t = 1e-6;
    for (final x in [0.0, 1024 * t, -3 * 1024 * t]) {
      final a = CadPoint(p0, position: CadVec3(x - t / 4, x));
      final b = CadPoint(p0, position: CadVec3(x + t / 4, x));
      expect(overkill([a, b]).remove, [same(b)]);
    }
  });

  test('lines the other way round, inside, overlapping and end to end', () {
    final a = line(0, 0, 10, 10);
    expect(overkill([a, line(10, 10, 0, 0)]).duplicates, 1);
    final inside = overkill([line(2, 2, 5, 5), a]);
    expect(inside.remove.single, isNot(same(a)));
    expect(inside.duplicates, 1);
    expect(inside.replace, isEmpty);

    final back = line(4, 4, -5, -5);
    final r = overkill([back, a, line(12, 12, 10, 10), line(20, 20, 30, 30)]);
    expect(r.merged, 2);
    expect(r.remove, [same(a), isA<CadLine>()]);
    // In the place of the first, and its way round.
    final made = r.replace[back]! as CadLine;
    expect(made.start.x, near(12));
    expect(made.start.y, near(12));
    expect(made.end.x, near(-5));
  });

  test('parallel, crossing and sloping lines stay', () {
    final r = overkill([
      line(0, 0, 10, 0),
      line(0, 1, 10, 1),
      line(5, -5, 5, 5),
      const CadLine(p0, start: CadVec3(0, 0), end: CadVec3(10, 0, 5)),
      const CadLine(p0, start: CadVec3(0, 0, 1), end: CadVec3(10, 0, 1)),
      line(3, 3, 3, 3),
    ]);
    expect(r.remove, isEmpty);
    expect(r.replace, isEmpty);
  });

  test('every direction, far from the origin', () {
    for (var deg = 0; deg < 360; deg += 7) {
      final a = deg * math.pi / 180;
      final at = CadVec3(512345.678, 6234567.891);
      final u = CadVec3(math.cos(a), math.sin(a));
      final r = overkill([
        CadLine(p0, start: at, end: at + u * 700),
        CadLine(p0, start: at + u * 900, end: at + u * 650),
        CadLine(p0, start: at + u * 899, end: at + u * 901),
        // So that the whole is larger than the line.
        line(0, 0, 1, 0),
      ]);
      expect(r.merged, 2, reason: '$deg');
      final made = r.replace.values.single as CadLine;
      expect((made.end - made.start).length, closeTo(901, 1e-4));
    }
  });

  test('arcs of a circle', () {
    // Over the start of the circle.
    final first = arc(300, 20);
    final r = overkill([first, arc(10, 90), arc(200, 300)]);
    expect(r.merged, 2);
    final made = r.replace[first]! as CadArc;
    expect(made.startAngle, near(200 * math.pi / 180));
    expect(made.endAngle, near(90 * math.pi / 180));

    expect(overkill([arc(0, 90), arc(20, 40)]).duplicates, 1);
    expect(overkill([arc(0, 90), arc(100, 140)]).remove, isEmpty);
    expect(overkill([arc(0, 90), arc(20, 140, r: 11)]).remove, isEmpty);

    final round = overkill([arc(0, 200), arc(180, 10)]);
    expect(round.replace.values.single, isA<CadCircle>());

    const circle = CadCircle(p0, center: CadVec3(5, 5), radius: 10);
    final hidden = arc(0, 90);
    expect(overkill([hidden, circle]).remove, [same(hidden)]);
  });

  test('ten thousand lines don\'t take long', () {
    final watch = Stopwatch()..start();
    final r = overkill([
      for (var i = 0; i < 5000; i++) ...[
        line(0, i * 1.0, 100, i * 1.0),
        line(50, i * 1.0, 200, i * 1.0),
      ],
    ]);
    expect(r.merged, 5000);
    expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
  });
}
