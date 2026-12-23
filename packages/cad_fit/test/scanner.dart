import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';

/// Scans [part] by computer, from [from] when given: only what can be seen
/// from there is in it. [noise] is the standard deviation of the points,
/// [gaps] how many round patches are missing, and [strays] the share of
/// points that hang in the air. Put away from zero and turned, as scans are.
CadScan scanOf(
  SheetMetalPart part, {
  List<CadVec3>? from,
  double noise = 0.05,
  double spacing = 0.6,
  int gaps = 0,
  double gapSize = 4,
  double strays = 0,
  bool mesh = false,
  Frame3? place,
  int seed = 1,
}) {
  final random = math.Random(seed);
  double normal() {
    final u = 1 - random.nextDouble();
    return math.sqrt(-2 * math.log(u)) *
        math.cos(2 * math.pi * random.nextDouble());
  }

  final m = part.mesh(tolerance: 0.02);
  final coarse = part.mesh(tolerance: 0.3);
  final walls = [
    for (var i = 0; i < coarse.triangleCount; i++) coarse.triangle(i),
  ];
  bool seen(CadVec3 p, CadVec3 n) {
    if (from == null) return true;
    for (final eye in from) {
      final d = eye - p, l = d.length;
      final way = d * (1 / l);
      if (way.dot(n) < 0.15) continue;
      final o = p + n * 0.35 + way * 0.1;
      if (!walls.any((w) => _hits(o, way, w))) return true;
    }
    return false;
  }

  final at = place ?? someplace;
  final holes = <CadVec3>[];
  bool missing(CadVec3 p) => holes.any((h) => (h - p).length < gapSize);
  if (gaps > 0) {
    for (var i = 0; i < gaps; i++) {
      final (a, b, c) = m.triangle(random.nextInt(m.triangleCount));
      holes.add((a + b + c) * (1 / 3));
    }
  }
  final points = <double>[];
  void add(CadVec3 p) {
    final q = at.movePoint(p);
    points.addAll([q.x, q.y, q.z]);
  }

  CadVec3 shaken(CadVec3 p) =>
      p + CadVec3(normal(), normal(), normal()) * noise;
  if (!mesh) {
    for (var i = 0; i < m.triangleCount; i++) {
      final (a, b, c) = m.triangle(i);
      final u = b - a, v = c - a, n = u.cross(v);
      final n1 = n.normalized();
      var want = n.length / 2 / (spacing * spacing);
      while (want > 0) {
        if (want < 1 && random.nextDouble() > want) break;
        want--;
        var r = random.nextDouble(), s = random.nextDouble();
        if (r + s > 1) (r, s) = (1 - r, 1 - s);
        final p = a + u * r + v * s;
        if (!missing(p) && seen(p, n1)) add(shaken(p));
      }
    }
    final count = points.length ~/ 3;
    for (var i = 0; i < count * strays; i++) {
      final k = random.nextInt(count) * 3;
      points.addAll([
        points[k] + normal() * 6,
        points[k + 1] + normal() * 6,
        points[k + 2] + normal() * 6,
      ]);
    }
    return CadScan(points: Float32List.fromList(points));
  }

  // A surface as scanner programs make them: small triangles all over.
  var corners = [for (final p in m.points) p];
  var faces = [
    for (var i = 0; i < m.triangles.length; i += 3)
      (m.triangles[i], m.triangles[i + 1], m.triangles[i + 2]),
  ];
  for (var split = true; split;) {
    split = false;
    final middles = <(int, int), int>{};
    int? middle(int a, int b) {
      final k = a < b ? (a, b) : (b, a);
      if ((corners[a] - corners[b]).length < spacing * 1.5) return null;
      return middles[k] ??= () {
        corners.add((corners[a] + corners[b]) * 0.5);
        return corners.length - 1;
      }();
    }

    final next = <(int, int, int)>[];
    for (final (a, b, c) in faces) {
      final ab = middle(a, b), bc = middle(b, c), ca = middle(c, a);
      final cut = [ab, bc, ca].nonNulls.length;
      if (cut > 0) split = true;
      switch ((ab, bc, ca)) {
        case (null, null, null):
          next.add((a, b, c));
        case (final p?, final q?, final r?):
          next.addAll([(a, p, r), (p, b, q), (r, q, c), (p, q, r)]);
        case (final p?, null, null):
          next.addAll([(a, p, c), (p, b, c)]);
        case (null, final q?, null):
          next.addAll([(a, b, q), (a, q, c)]);
        case (null, null, final r?):
          next.addAll([(a, b, r), (r, b, c)]);
        case (final p?, final q?, null):
          next.addAll([(p, b, q), (a, p, q), (a, q, c)]);
        case (null, final q?, final r?):
          next.addAll([(r, q, c), (a, b, q), (a, q, r)]);
        case (final p?, null, final r?):
          next.addAll([(a, p, r), (p, b, c), (p, c, r)]);
      }
    }
    faces = next;
  }
  final kept = <int>[];
  for (final (a, b, c) in faces) {
    final p = (corners[a] + corners[b] + corners[c]) * (1 / 3);
    final n = (corners[b] - corners[a]).cross(corners[c] - corners[a]);
    if (missing(p) || !seen(p, n.normalized())) continue;
    kept.addAll([a, b, c]);
  }
  for (final p in corners) {
    add(shaken(p));
  }
  return CadScan(
    points: Float32List.fromList(points),
    triangles: Int32List.fromList(kept),
  );
}

/// Where scans are unless told otherwise.
final someplace =
    Frame3(
      const CadVec3(310, -75, 42),
      Frame3.world.x,
      Frame3.world.y,
      Frame3.world.z,
    ).moveFrame(
      turnAbout(
        CadVec3.zero,
        CadVec3.unitZ,
        0.6,
      ).moveFrame(turnAbout(CadVec3.zero, const CadVec3(1, 0.4), 0.9)),
    );

bool _hits(CadVec3 o, CadVec3 d, (CadVec3, CadVec3, CadVec3) w) {
  final (a, b, c) = w;
  final u = b - a, v = c - a;
  final p = d.cross(v);
  final det = u.dot(p);
  if (det.abs() < 1e-12) return false;
  final s = o - a;
  final x = s.dot(p) / det;
  if (x < 0 || x > 1) return false;
  final q = s.cross(u);
  final y = d.dot(q) / det;
  if (y < 0 || x + y > 1) return false;
  return v.dot(q) / det > 0;
}

/// A bracket: a plate with holes and a slot, one side up, a narrower one
/// down.
SheetMetalPart bracket({double thickness = 2, double radius = 2}) =>
    SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: thickness,
      radius: radius,
      rule: const KFactorRule(0.4),
      holes: [
        circleLoop(20, 20, 5),
        circleLoop(80, 20, 3.25),
        [
          const CadPolylineVertex(40, 35),
          const CadPolylineVertex(60, 35, bulge: 1),
          const CadPolylineVertex(60, 43, bulge: 0),
          const CadPolylineVertex(40, 43, bulge: 1),
        ],
      ],
      flanges: [
        SheetFlange(
          edge: 1,
          length: 40,
          relief: BendRelief.none,
          holes: [circleLoop(30, 20, 4.5)],
        ),
        const SheetFlange(
          edge: 0,
          length: 25,
          down: true,
          startInset: 20,
          endInset: 30,
          relief: BendRelief(width: 3, depth: 4),
        ),
      ],
    );

/// A tray with four sides and round corners at the top of one.
SheetMetalPart tray() => SheetMetalPart(
  outline: rectangleLoop(0, 0, 150, 90),
  thickness: 1.5,
  radius: 1.5,
  rule: const KFactorRule(0.4),
  holes: [rectangleLoop(50, 30, 40, 25)],
  flanges: const [
    SheetFlange(edge: 0, length: 30, relief: BendRelief.none),
    SheetFlange(edge: 1, length: 30, relief: BendRelief.none, cornerRadius: 8),
    SheetFlange(edge: 2, length: 30, relief: BendRelief.none),
    SheetFlange(edge: 3, length: 30, relief: BendRelief.none),
  ],
);

/// Bent at 45 degrees and back again.
SheetMetalPart offset() => SheetMetalPart(
  outline: rectangleLoop(0, 0, 70, 50),
  thickness: 3,
  radius: 4,
  rule: const KFactorRule(0.4),
  flanges: [
    SheetFlange(
      edge: 1,
      length: 40,
      angle: math.pi / 4,
      relief: BendRelief.none,
      flanges: [
        SheetFlange(
          edge: 2,
          length: 35,
          angle: math.pi / 4,
          down: true,
          relief: BendRelief.none,
          holes: [circleLoop(25, 15, 6)],
        ),
      ],
    ),
  ],
);

/// Where a scanner stands to see one side of the base and not the other.
const fromAbove = [
  CadVec3(-300, -200, 500),
  CadVec3(400, -150, 450),
  CadVec3(50, 500, 500),
];
const allRound = [
  ...fromAbove,
  CadVec3(-250, 300, -450),
  CadVec3(350, 350, -400),
  CadVec3(60, -500, -350),
];
