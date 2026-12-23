import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _p = CadEntityProps(layer: 'L');

void main() {
  final area = ClipArea.circle(const CadVec3(10, 0), 5);
  List<T> clip<T extends CadEntity>(CadEntity e) =>
      area.clip([e]).cast<T>().toList();
  CadLine line(double x0, double y0, double x1, double y1) =>
      CadLine(_p, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

  test('lines', () {
    final across = clip<CadLine>(line(-100, 3, 100, 3)).single;
    expect(across.start.x, closeTo(6, 1e-9));
    expect(across.end.x, closeTo(14, 1e-9));
    expect(across.props.layer, 'L');
    final inside = line(9, 0, 11, 1);
    final same = clip<CadLine>(inside).single;
    expect((same.start, same.end), (inside.start, inside.end));
    expect(clip<CadLine>(line(9, 0, 99, 0)).single.end.x, closeTo(15, 1e-9));
    expect(clip<CadLine>(line(0, 6, 20, 6)), isEmpty);
    expect(clip<CadLine>(line(0, 0, 4, 0)), isEmpty);
  });

  test('circles and arcs', () {
    CadCircle circle(double x, double r) =>
        CadCircle(_p, center: CadVec3(x, 0), radius: r);
    expect(clip<CadCircle>(circle(10, 4)), hasLength(1));
    expect(clip<CadEntity>(circle(10, 6)), isEmpty);
    // One arc though the circle starts in the middle of it.
    final arc = clip<CadArc>(circle(7, 5)).single;
    final a = math.acos(1.5 / 5);
    expect(arc.startAngle, closeTo(2 * math.pi - a, 1e-6));
    expect(arc.endAngle, closeTo(a, 1e-6));
    final part = CadArc(
      _p,
      center: const CadVec3(7, 0),
      radius: 5,
      startAngle: 0,
      endAngle: math.pi,
    );
    expect(clip<CadArc>(part).single.startAngle, closeTo(0, 1e-9));
    expect(clip<CadArc>(part).single.endAngle, closeTo(a, 1e-6));
  });

  test('ellipses and lines of many steps', () {
    // Goes out at both ends.
    final two = clip<CadEllipse>(
      const CadEllipse(
        _p,
        center: CadVec3(10, 0),
        majorAxis: CadVec3(8, 0),
        ratio: 0.5,
      ),
    );
    expect(two, hasLength(2));
    for (final e in two) {
      expect(e.endParam - e.startParam, lessThan(math.pi));
    }
    CadPolyline path(List<(double, double)> at, {bool closed = false}) =>
        CadPolyline(
          _p,
          closed: closed,
          vertices: [for (final (x, y) in at) CadPolylineVertex(x, y)],
        );
    final once = clip<CadPolyline>(path([(0, 0), (10, 0), (10, 9)])).single;
    expect(once.vertices, hasLength(3));
    expect(once.vertices.first.x, closeTo(5, 1e-9));
    expect(once.vertices.last.y, closeTo(5, 1e-9));
    final apart = path([(0, 3), (20, 3), (20, -3), (0, -3)], closed: true);
    expect(clip<CadPolyline>(apart), hasLength(2));
  });

  test('hatches, and what it knows nothing of', () {
    CadHatch hatch(List<List<CadPolylineVertex>> loops) =>
        CadHatch(_p, loops: loops, pattern: 'ANSI31');
    double filled(CadHatch h) =>
        h.loops.map((l) => loopArea(l).abs()).reduce((a, b) => a - b);
    final half = clip<CadHatch>(
      hatch([rectangleLoop(10, -50, 80, 100), circleLoop(10, 0, 2)]),
    ).single;
    expect(half.pattern, 'ANSI31');
    // Half of what is in the circle, less half of the hole.
    expect(half.loops, hasLength(2));
    expect(loopArea(half.loops.first).abs(), closeTo(math.pi * 25 / 2, 0.05));
    expect(filled(half), closeTo(math.pi * (25 / 2 - 4), 0.05));
    expect(clip<CadHatch>(hatch([rectangleLoop(50, 0, 60, 9)])), isEmpty);
    const point = CadPoint(_p, position: CadVec3(99, 0));
    expect(clip<CadPoint>(point), [same(point)]);
  });

  test('a detail of a view, and its circle on that', () {
    final piece = ModelPiece(
      PartSource.solids([
        SolidFeature(
          kind: SolidKind.extrusion,
          sizes: const {SolidSize.height: 10},
          outline: rectangleLoop(0, 0, 100, 60),
          holes: [circleLoop(90, 50, 3)],
        ),
      ]).mesh()!,
    );
    final top = ViewDirection.top.frame;
    final detail = ModelView(
      look: Frame3(const CadVec3(95, 55), top.x, top.y, top.z),
      label: 'B',
      detail: 12,
      scaleNote: '2:1',
      textHeight: 2,
    );
    final read = ModelView.fromJson(detail.toJson());
    expect(read.detail, 12);
    // One that is far off makes no difference.
    final far = piece.moved(Frame3(const CadVec3(500, 0), top.x, top.y, top.z));
    final drawn = read.draw([piece, far]);
    // Two sides, the hole and the circle round it.
    expect(drawn.whereType<CadLine>(), hasLength(2));
    expect(drawn.whereType<CadCircle>(), hasLength(2));
    expect(drawn.whereType<CadText>().single.text, 'B (2:1)');
    final [circle as CadCircle, letter as CadText] = read
        .copyWith(scaleNote: '5:1')
        .mark(ModelView(look: top));
    expect((circle.center - const CadVec3(95, 55)).length, lessThan(1e-9));
    expect(circle.radius, 12);
    expect(letter.text, 'B');
    expect(
      () => ModelView.fromJson({...detail.toJson(), 'detail': -1}),
      throwsFormatException,
    );
  });
}
