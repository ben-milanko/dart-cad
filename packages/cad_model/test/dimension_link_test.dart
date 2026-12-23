import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();
const _down = CadVec3(0, 0, -1);

Matcher _near(double x, double y, [double z = 0]) => predicate<CadVec3?>(
  (p) => p != null && (p - CadVec3(x, y, z)).length < 1e-9,
  'at ($x, $y, $z)',
);

void main() {
  void check(CadEntity e, Map<(double, double), (CadLinkPoint, int)> points) {
    for (final MapEntry(key: (x, y), value: (at, segment)) in points.entries) {
      final l = CadDimensionLink.find(e, CadVec3(x, y));
      expect((l?.at, l?.segment), (at, segment), reason: '($x, $y)');
      expect(l!.point, _near(x, y));
      expect(l.object, same(e));
    }
  }

  const line = CadLine(_p, start: CadVec3.zero, end: CadVec3(10, 0));
  const box = CadPolyline(
    _p,
    closed: true,
    vertices: [
      CadPolylineVertex(0, 0),
      CadPolylineVertex(10, 0, bulge: 1),
      CadPolylineVertex(10, 10),
      CadPolylineVertex(0, 10),
    ],
  );

  test('points of lines, arcs and circles', () {
    check(line, {
      (0, 0): (CadLinkPoint.start, 0),
      (10, 0): (CadLinkPoint.end, 0),
      (5, 0): (CadLinkPoint.middle, 0),
    });
    check(
      const CadArc(
        _p,
        center: CadVec3.zero,
        radius: 5,
        startAngle: math.pi * 1.5,
        endAngle: math.pi / 2,
      ),
      {
        (0, -5): (CadLinkPoint.start, 0),
        (0, 5): (CadLinkPoint.end, 0),
        (5, 0): (CadLinkPoint.middle, 0),
        (0, 0): (CadLinkPoint.center, 0),
      },
    );
    // Seen from below, as mirrored ones are.
    check(
      const CadArc(
        _p,
        center: CadVec3(-20, 0),
        radius: 5,
        startAngle: 0,
        endAngle: math.pi / 2,
        normal: _down,
      ),
      {
        (15, 0): (CadLinkPoint.start, 0),
        (20, 5): (CadLinkPoint.end, 0),
        (20, 0): (CadLinkPoint.center, 0),
      },
    );
    check(const CadCircle(_p, center: CadVec3(5, 5), radius: 5), {
      (5, 5): (CadLinkPoint.center, 0),
      (10, 5): (CadLinkPoint.along, 0),
      (5, 0): (CadLinkPoint.along, 0),
    });
    check(
      const CadEllipse(
        _p,
        center: CadVec3(1, 2),
        majorAxis: CadVec3(4, 0),
        ratio: 0.5,
      ),
      {(1, 2): (CadLinkPoint.center, 0)},
    );
  });

  test('segments of polylines', () {
    check(box, {
      (0, 0): (CadLinkPoint.start, 0),
      (10, 0): (CadLinkPoint.end, 0),
      (10, 10): (CadLinkPoint.end, 1),
      (0, 10): (CadLinkPoint.end, 2),
      (0, 5): (CadLinkPoint.middle, 3),
      (10, 5): (CadLinkPoint.center, 1),
      (15, 5): (CadLinkPoint.middle, 1),
    });
    final deep = CadDimensionLink.find(
      const CadPolyline(
        _p,
        is3d: true,
        vertices: [
          CadPolylineVertex(0, 0, z: 1),
          CadPolylineVertex(4, 0, z: 3),
        ],
      ),
      const CadVec3(2, 0, 2),
    );
    expect(deep!.at, CadLinkPoint.middle);
    expect(deep.point, _near(2, 0, 2));
  });

  test('where a point, text or block is', () {
    for (final e in const <CadEntity>[
      CadPoint(_p, position: CadVec3(1, 2)),
      CadText(_p, text: 'A', position: CadVec3(1, 2), height: 1),
      CadMText(_p, text: 'A', position: CadVec3(1, 2), height: 1),
      CadInsert(_p, block: 'B', position: CadVec3(1, 2)),
    ]) {
      check(e, {(1, 2): (CadLinkPoint.position, 0)});
      expect(CadDimensionLink.find(e, CadVec3.zero, along: true), isNull);
    }
    expect(
      CadDimensionLink.find(const CadHatch(_p, loops: []), CadVec3.zero),
      isNull,
    );
  });

  test('anywhere along, when asked', () {
    const p = CadVec3(3, 0);
    expect(CadDimensionLink.find(line, p), isNull);
    final l = CadDimensionLink.find(line, p, along: true)!;
    expect((l.at, l.param), (CadLinkPoint.along, 0.3));
    expect(l.point, _near(3, 0));
    expect(
      CadDimensionLink.find(line, const CadVec3(12, 0), along: true),
      isNull,
    );
    expect(
      CadDimensionLink.find(
        const CadLine(_p, start: p, end: p),
        CadVec3.zero,
        along: true,
      ),
      isNull,
    );
    const circle = CadCircle(_p, center: CadVec3.zero, radius: 5);
    expect(CadDimensionLink.find(circle, const CadVec3(3, 4)), isNull);
    final c = CadDimensionLink.find(circle, const CadVec3(3, 4), along: true)!;
    final bigger = c.on(
      const CadCircle(_p, center: CadVec3(10, 0), radius: 10),
    )!;
    expect(bigger.point, _near(16, 8));
  });

  test('of a dimension read from a file', () {
    CadDimension at(CadDimensionKind kind, List<CadVec3> points) =>
        CadDimension(_p, kind: kind, points: points);
    final d = at(CadDimensionKind.linear, const [
      CadVec3(0, 20),
      CadVec3(4, 0.001), // rounded
      CadVec3(10, 0),
    ]);
    final on = d.attachedTo(const [box, line])!;
    expect(on.links.first, isNull);
    expect(on.links[1]!.object, same(box));
    expect(on.links[1]!.at, CadLinkPoint.along);
    expect(on.links[1]!.point, _near(4, 0));
    expect(on.links.last, isNull);
    expect(d.attachedTo(const []), isNull);

    const circle = CadCircle(_p, center: CadVec3.zero, radius: 5);
    final r = at(CadDimensionKind.radius, const [
      CadVec3.zero,
      CadVec3(3, 4),
    ]).attachedTo(const [circle])!;
    expect(
      [for (final l in r.links) l!.at],
      [CadLinkPoint.center, CadLinkPoint.along],
    );
    expect(at(CadDimensionKind.radius, const []).attachedTo([circle]), isNull);
  });

  test('on what takes the place of the object', () {
    final end = CadDimensionLink.find(line, const CadVec3(10, 0))!;
    expect(
      end.on(const CadLine(_p, start: CadVec3.zero, end: CadVec3(7, 1)))!.point,
      _near(7, 1),
    );
    // Another kind of object, or other corners: whatever is there.
    final corner = end.on(box)!;
    expect(corner.object, same(box));
    expect(corner.point, _near(10, 0));
    expect(end.on(const CadPoint(_p, position: CadVec3.zero)), isNull);
    expect(
      const CadDimensionLink(line, CadLinkPoint.start, segment: 3).point,
      isNull,
    );
    expect(const CadDimensionLink(line, CadLinkPoint.center).on(box), isNull);
    expect(const CadDimensionLink(line, CadLinkPoint.position).point, isNull);
    const circle = CadCircle(_p, center: CadVec3.zero, radius: 5);
    for (final at in [CadLinkPoint.start, CadLinkPoint.position]) {
      expect(CadDimensionLink(circle, at).point, isNull);
    }
  });

  test('through a viewport the point is on the sheet', () {
    const v = CadViewport(
      _p,
      center: CadVec3(150, 100),
      width: 200,
      height: 100,
      viewCenter: CadVec3(20, 0),
      viewTarget: CadVec3(5, 5),
      viewHeight: 200,
      twist: 0.3,
    );
    const line = CadLine(_p, start: CadVec3(1, 2), end: CadVec3(30, 4));
    const inModel = CadDimensionLink(line, CadLinkPoint.end);
    final link = inModel.through(v);
    expect(link.viewport, same(v));
    final p = link.point!, back = v.toModel(p);
    expect(back, _near(30, 4));
    expect((p - v.toSheet(line.start)).length, closeTo(29.07 / 2, 0.01));
    expect(link.through(null).point, _near(30, 4));
    expect(v.isPlan, isTrue);
  });

  test('through a viewport from any side', () {
    CadViewport from(CadVec3 direction) => CadViewport(
      _p,
      center: const CadVec3(150, 100),
      width: 200,
      height: 100,
      viewCenter: const CadVec3(20, 0),
      viewTarget: const CadVec3(5, 5, 5),
      viewHeight: 200,
      viewDirection: direction,
      twist: 0.3,
    );
    const line = CadLine(_p, start: CadVec3(1, 2, 3), end: CadVec3(30, 4, 50));
    const disc = CadCircle(_p, center: CadVec3(9, 9, 9), radius: 7);
    for (final v in [
      from(CadVec3.unitZ),
      from(const CadVec3(0, -1, 0)),
      from(const CadVec3(2, -1, 1)),
    ]) {
      final (right, up, out) = v.axes;
      expect((right.cross(up) - out).length, lessThan(1e-9));
      final q = v.toSheet(v.viewTarget + right * 10 + up * 4 + out * 99);
      expect(q.x, closeTo(150 + (10 - 20) / 2, 1e-9));
      expect(q.y, closeTo(100 + 4 / 2, 1e-9));
      expect((v.toSheet(v.toModel(q)) - q).length, lessThan(1e-9));

      CadDimensionLink? link(CadEntity e, CadVec3 p) =>
          CadDimensionLink.find(e, v.toSheet(p), along: true, through: v);
      final end = link(line, line.end)!;
      expect(end.at, CadLinkPoint.end);
      expect(end.viewport, same(v));
      final some = line.start + (line.end - line.start) * 0.3;
      expect(link(line, some)!.param, closeTo(0.3, 1e-9));
      if (v.viewDirection.z == 0) continue; // The disc is seen edge on.
      final rim = CadVec3(9 + 7 * math.cos(1), 9 + 7 * math.sin(1), 9);
      expect(link(disc, rim)!.param, closeTo(1, 1e-9));
      expect(link(disc, const CadVec3(9, 16, 9))!.at, CadLinkPoint.along);
    }
    final front = from(const CadVec3(0, -1, 0));
    expect(front.isPictorial, isFalse);
    expect(from(const CadVec3(2, -1, 1)).isPictorial, isTrue);
    expect(
      CadDimensionLink.find(
        disc,
        front.toSheet(const CadVec3(11, 9, 9)),
        along: true,
        through: front,
      ),
      isNull,
    );
  });
}
