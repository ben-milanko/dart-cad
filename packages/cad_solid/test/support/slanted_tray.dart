import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

const _props = CadEntityProps();

/// A tray [w] by [d] inside its bends, whose walls are [h] high and meet all
/// the way at the corners: each end is cut at 45 degrees through the sheet.
/// With [bump], there is a pyramid on its floor.
List<CadSurface> slantedTray({
  double w = 100,
  double d = 60,
  double h = 25,
  double t = 2,
  double r = 3,
  bool bump = false,
}) {
  CadSurface face(List<List<CadVec3>> facets) => CadSurface(
    _props,
    points: [for (final f in facets) ...f],
    faces: [
      for (final (i, _) in facets.indexed)
        [for (var k = 0; k < 4; k++) i * 4 + k],
    ],
  );
  final corners = [
    CadVec3.zero,
    CadVec3(w, 0, 0),
    CadVec3(w, d, 0),
    CadVec3(0, d, 0),
  ];
  final up = CadVec3(0, 0, t), peak = CadVec3(w / 2, d / 2, t + 4);
  final out = [
    face([corners.reversed.toList()]),
    if (bump)
      for (final (i, c) in corners.indexed)
        CadSurface(
          _props,
          points: [c + up, corners[(i + 1) % 4] + up, peak],
          faces: const [
            [0, 1, 2],
          ],
        )
    else
      face([
        [for (final c in corners) c + up],
      ]),
  ];
  const steps = 8;
  // Across a wall: out from the edge and up, round the bend and to the top.
  List<(double, double)> profile(double radius) => [
    for (var i = 0; i <= steps; i++)
      (
        radius * math.sin(math.pi / 2 * i / steps),
        t + r - radius * math.cos(math.pi / 2 * i / steps),
      ),
    (radius, h),
  ];
  final inner = profile(r), outer = profile(r + t);
  for (var i = 0; i < 4; i++) {
    final from = corners[(i + 1) % 4], length = (corners[i] - from).length;
    final x = (corners[i] - from).normalized();
    final y = const CadVec3(0, 0, 1).cross(x);
    // On the left or the right end, as far past the edge as it is out.
    CadVec3 at((double, double) p, bool right) =>
        from +
        x * (right ? length + p.$1 : -p.$1) +
        y * p.$1 +
        CadVec3(0, 0, p.$2);
    List<CadVec3> strip(List<(double, double)> side, int k) => [
      at(side[k], true),
      at(side[k], false),
      at(side[k + 1], false),
      at(side[k + 1], true),
    ];
    List<CadVec3> end(int k, bool right) => [
      at(inner[k], right),
      at(outer[k], right),
      at(outer[k + 1], right),
      at(inner[k + 1], right),
    ];
    const all = steps + 1;
    out.addAll([
      face([for (var k = 0; k < steps; k++) strip(outer, k)]),
      face([for (var k = 0; k < steps; k++) strip(inner, k).reversed.toList()]),
      face([strip(outer, steps)]),
      face([strip(inner, steps).reversed.toList()]),
      face([
        [
          at(inner[all], false),
          at(inner[all], true),
          at(outer[all], true),
          at(outer[all], false),
        ],
      ]),
      for (final right in [true, false])
        for (final (k, n) in [(0, steps), (steps, all)])
          face([
            for (var j = k; j < n; j++)
              right ? end(j, true) : end(j, false).reversed.toList(),
          ]),
    ]);
  }
  return out;
}
