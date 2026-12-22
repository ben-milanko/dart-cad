import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

typedef Point = (double, double);

/// Where [mesh] crosses the plane at height [z], as closed outlines.
List<List<Point>> slice(TriMesh mesh, double z) {
  final next = <(int, int), (Point, (int, int))>{};
  (int, int) key(Point p) => ((p.$1 * 1e5).round(), (p.$2 * 1e5).round());
  for (var i = 0; i < mesh.triangleCount; i++) {
    final (a, b, c) = mesh.triangle(i);
    Point? from, to;
    for (final (p, q) in [(a, b), (b, c), (c, a)]) {
      if ((p.z > z) == (q.z > z)) continue;
      final t = (z - p.z) / (q.z - p.z);
      final at = (p.x + (q.x - p.x) * t, p.y + (q.y - p.y) * t);
      p.z > z ? from = at : to = at;
    }
    if (from == null || to == null || key(from) == key(to)) continue;
    next[key(from)] = (from, key(to));
  }
  final out = <List<Point>>[];
  while (next.isNotEmpty) {
    final loop = <Point>[];
    for (var e = next.remove(next.keys.first); e != null;) {
      loop.add(e.$1);
      e = next.remove(e.$2);
    }
    out.add(loop);
  }
  return out;
}

double distance(List<Point> a, List<Point> b) {
  double one(Point p, Point q, Point r) {
    final (dx, dy) = (r.$1 - q.$1, r.$2 - q.$2);
    final l = dx * dx + dy * dy;
    final t = l == 0
        ? 0.0
        : (((p.$1 - q.$1) * dx + (p.$2 - q.$2) * dy) / l).clamp(0.0, 1.0);
    final (ex, ey) = (p.$1 - q.$1 - dx * t, p.$2 - q.$2 - dy * t);
    return math.sqrt(ex * ex + ey * ey);
  }

  var d = double.infinity;
  for (final (u, v) in [(a, b), (b, a)]) {
    for (final p in u) {
      for (var i = 0; i < v.length; i++) {
        d = math.min(d, one(p, v[i], v[(i + 1) % v.length]));
      }
    }
  }
  return d;
}

Loop loopOf(List<Point> l) => [
  for (final p in l) CadPolylineVertex(p.$1, p.$2),
];

/// A plate whose edges 0 and 1 meet at a corner that turns by [turn].
SheetMetalPart corner({
  double turn = math.pi / 2,
  double first = math.pi / 2,
  double second = math.pi / 2,
  bool down = false,
  FlangePosition position = FlangePosition.bendOutside,
  CornerJoint joint = const CornerJoint(),
}) => SheetMetalPart(
  outline: [
    const CadPolylineVertex(-100, 0),
    const CadPolylineVertex(0, 0),
    CadPolylineVertex(80 * math.cos(turn), 80 * math.sin(turn)),
    CadPolylineVertex(-100 + 80 * math.cos(turn), 80 * math.sin(turn)),
  ],
  thickness: 2,
  radius: 3,
  flanges: [
    SheetFlange(
      edge: 0,
      length: 25,
      angle: first,
      down: down,
      position: position,
      endCorner: joint,
    ),
    SheetFlange(
      edge: 1,
      length: 30,
      angle: second,
      down: down,
      position: position,
    ),
  ],
);

double rad(double degrees) => degrees * math.pi / 180;

void main() {
  const closed = [
    CornerStyle.meet,
    CornerStyle.firstOver,
    CornerStyle.secondOver,
  ];

  test('a square corner, by hand', () {
    // Both inside faces are 3, the bend radius, out from the plate.
    List<double> widths(CornerStyle style, double gap) {
      final part = corner(
        joint: CornerJoint(style: style, gap: gap),
      );
      return [
        for (final i in [0, 1])
          part.outlineAt([i])[1].x - part.outlineAt([i])[0].x,
      ];
    }

    void check(List<double> got, double a, double b) {
      expect(got[0], closeTo(a, 1e-9));
      expect(got[1], closeTo(b, 1e-9));
    }

    check(widths(CornerStyle.open, 1), 100, 80);
    check(widths(CornerStyle.meet, 0), 103, 83);
    check(widths(CornerStyle.firstOver, 0.5), 105, 82.5);
    check(widths(CornerStyle.secondOver, 0.5), 102.5, 85);
  });

  test('closed flanges are the gap apart at every angle', () {
    for (final style in closed) {
      for (final turn in [60.0, 90.0, 125.0]) {
        for (final (a, b) in [(90.0, 90.0), (60.0, 60.0), (110.0, 75.0)]) {
          for (final down in [false, true]) {
            final part = corner(
              turn: rad(turn),
              first: rad(a),
              second: rad(b),
              down: down,
              joint: CornerJoint(style: style, gap: 0.4),
            );
            final why = '$style turn $turn flanges $a $b down $down';
            final mesh = part.mesh(tolerance: 1e-3);
            expect(mesh.isClosed, isTrue, reason: why);
            for (final h in [9.0, 14.0, 19.0]) {
              final cut = slice(mesh, down ? 2 - h - 0.01 : h + 0.01);
              expect(cut, hasLength(2), reason: why);
              // On a wide corner the covered flange's nearest point is just
              // past the end of the other, so a little further off.
              final far = turn < 90 && style != CornerStyle.meet
                  ? 0.4 / math.sin(rad(turn))
                  : 0.4;
              expect(
                distance(cut[0], cut[1]),
                inInclusiveRange(0.399, far + 1e-3),
                reason: why,
              );
              expect(
                loopsCross(loopOf(cut[0]), loopOf(cut[1])),
                isFalse,
                reason: why,
              );
            }
          }
        }
      }
    }
  });

  test('positions that move the edge in close the same way', () {
    for (final position in FlangePosition.values) {
      final part = corner(
        position: position,
        joint: const CornerJoint(style: CornerStyle.firstOver, gap: 0.2),
      );
      final cut = slice(part.mesh(tolerance: 1e-3), 12.3);
      expect(distance(cut[0], cut[1]), closeTo(0.2, 1e-6));
    }
  });

  test('a tray closed at all four corners, flat and folded', () {
    var part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 1,
      flanges: [for (var i = 0; i < 4; i++) SheetFlange(edge: i, length: 20)],
    );
    expect(part.corners.map((c) => '${c.first} ${c.second}'), [
      '[0] [1]',
      '[1] [2]',
      '[2] [3]',
      '[3] [0]',
    ]);
    final open = part.flatPattern().area;
    for (final c in part.corners) {
      part = part.joinCorner(
        c.first,
        const CornerJoint(style: CornerStyle.firstOver, gap: 0.1),
      );
    }
    final flat = part.flatPattern();
    expect(flat.problems, isEmpty);
    // Each flat side is 18 high; at each corner one flange gains 2 of width
    // and the other 0.9.
    expect(flat.area - open, closeTo(4 * 18 * 2.9, 1e-6));
    expect(part.mesh().isClosed, isTrue);
    expect(part.mesh(fold: 0.5).isClosed, isTrue);
    final unfolded = part.mesh(fold: 0);
    expect(unfolded.isClosed, isTrue);
    expect(unfolded.volume, closeTo(flat.area, 1e-2));

    final back = SheetMetalPart.fromJson(part.toJson());
    expect(back.flatPattern().area, closeTo(flat.area, 1e-9));
    expect(back.corners.first.joint.gap, 0.1);
  });

  test('corners on a flange, with its own bend beside them', () {
    var part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 1,
      flanges: [
        const SheetFlange(
          edge: 1,
          length: 40,
          flanges: [
            SheetFlange(edge: 1, length: 10),
            SheetFlange(edge: 2, length: 10),
            SheetFlange(edge: 3, length: 10),
          ],
        ),
      ],
    );
    expect(part.corners.map((c) => '${c.first} ${c.second}'), [
      '[0, 0] [0, 1]',
      '[0, 1] [0, 2]',
    ]);
    for (final c in part.corners) {
      part = part.joinCorner(
        c.first,
        const CornerJoint(style: CornerStyle.meet),
      );
    }
    expect(part.mesh().isClosed, isTrue);
    expect(part.flatPattern().problems, isEmpty);
  });

  test('corners that can\'t be closed', () {
    const joint = CornerJoint(style: CornerStyle.meet);
    bool has(SheetFlange a, SheetFlange b, {Loop? outline}) => SheetMetalPart(
      outline: outline ?? rectangleLoop(0, 0, 100, 60),
      thickness: 1,
      flanges: [
        a.copyWith(endCorner: joint),
        b,
      ],
    ).corners.isNotEmpty;
    const a = SheetFlange(edge: 0, length: 10);
    const b = SheetFlange(edge: 1, length: 10);
    expect(has(a, b), isTrue);
    expect(has(a, b.copyWith(down: true)), isFalse);
    expect(has(a, b.copyWith(angle: math.pi)), isFalse);
    expect(has(a, b.copyWith(startInset: 5)), isFalse);
    expect(has(a.copyWith(endInset: 5), b), isFalse);
    // An inside corner, where the flanges run into each other instead.
    final notch = [
      for (final (x, y) in [
        (0.0, 40.0),
        (40.0, 40.0),
        (40.0, 0.0),
        (100.0, 0.0),
        (100.0, 100.0),
        (0.0, 100.0),
      ])
        CadPolylineVertex(x, y),
    ];
    expect(has(a, b, outline: notch), isFalse);

    expect(
      () =>
          corner(joint: const CornerJoint(style: CornerStyle.meet, gap: -1))
              .mesh(),
      throwsA(isA<SheetMetalException>()),
    );
    expect(
      () => corner(
        joint: const CornerJoint(style: CornerStyle.firstOver, gap: 200),
      ).mesh(),
      throwsA(isA<SheetMetalException>()),
    );
  });
}
