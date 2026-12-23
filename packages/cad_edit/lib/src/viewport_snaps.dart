import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'osnap.dart';
import 'viewport.dart';

/// Points of 3D parts to snap to on a sheet, where its viewports show them:
/// ends and middles of their edges, whichever side they are seen from and
/// also in styles that draw no edges.
class CadViewportSnaps {
  /// [scene] is model space.
  CadViewportSnaps(CadScene scene, Iterable<CadViewport> viewports) {
    final parts = [
      for (final i in scene.items)
        if (i.ofPart && i.lines.$1 < i.lines.$2) i,
    ];
    if (parts.isEmpty) return;
    final l = scene.lines, o = scene.origin;
    for (final v in viewports) {
      final frozen = {for (final f in v.frozenLayers) f.toUpperCase()};
      for (final item in parts) {
        if (!item.primitive.isShown((l) => !frozen.contains(l.toUpperCase()))) {
          continue;
        }
        final (from, to) = item.lines;
        for (var k = from * 6; k < to * 6; k += 6) {
          final a = CadVec3(l[k], l[k + 1], l[k + 2]) + o;
          final b = CadVec3(l[k + 3], l[k + 4], l[k + 5]) + o;
          _add(v, a, CadOsnapMode.endpoint, item);
          _add(v, b, CadOsnapMode.endpoint, item);
          // The middle of a piece of a curve is nothing.
          if (to - from == 1) {
            _add(v, (a + b) * 0.5, CadOsnapMode.midpoint, item);
          }
        }
      }
    }
  }

  final _points = <(double, double, CadOsnapMode, CadSceneItem)>[];

  void _add(CadViewport v, CadVec3 p, CadOsnapMode mode, CadSceneItem item) {
    final at = v.toSheet(p);
    if (viewportHolds(v, at.x, at.y)) _points.add((at.x, at.y, mode, item));
  }

  /// The one nearest to (x, y) on the sheet, within [radius].
  CadOsnapHit? find(
    double x,
    double y,
    double radius, {
    Set<CadOsnapMode> modes = CadOsnapMode.defaults,
    bool Function(String layer)? include,
  }) {
    (double, double, CadOsnapMode, CadSceneItem)? best;
    var nearest = radius * radius;
    for (final p in _points) {
      final dx = p.$1 - x, dy = p.$2 - y, d = dx * dx + dy * dy;
      if (d > nearest || best != null && d == nearest) continue;
      if (!modes.contains(p.$3)) continue;
      if (include != null && !p.$4.primitive.isShown(include)) continue;
      (best, nearest) = (p, d);
    }
    return best == null ? null : CadOsnapHit(best.$1, best.$2, best.$3, null);
  }
}
