import 'dart:math' as math;
import 'dart:typed_data';

import 'display_list.dart';

/// Whether [name] is an anonymous block holding a drawn dimension.
bool isDimensionBlock(String name) =>
    name.length >= 2 && name[0] == '*' && (name[1] == 'D' || name[1] == 'd');

/// Lines this much steeper than the text (30 degrees) don't lead up to it:
/// extension lines and tick marks.
final _maxSlope = math.tan(math.pi / 6);

/// Limits the texts of a dimension, drawn by [prims] from [start] on, to
/// the break its dimension line leaves for them.
///
/// The program that wrote the file sized that break for its own font. The
/// font drawn here can be wider, and would run into the line. Text with a
/// line on one side only, at the end of a tail, has no such break: programs
/// draw it over the tail when it is too wide.
void fitDimensionText(List<CadPrimitive> prims, int start) {
  for (var i = start; i < prims.length; i++) {
    final t = prims[i];
    if (t is! CadTextRun || t.fitWidth > 0) continue;
    // In space, a text on a tilted plane has other coordinates than lines.
    if (t.spatial?.plane case final p? when p.i < 1 - 1e-9) continue;
    if (_room(t, prims, start) case final room?) {
      // In a break the text was one line; a wider font must not wrap it.
      prims[i] = t.limitedTo(room, oneLine: true);
    }
  }
}

/// Width between the lines on either side of [t], less a margin. Null when
/// there isn't one on both sides, or one runs through it.
double? _room(CadTextRun t, List<CadPrimitive> prims, int start) {
  final c = math.cos(t.rotation), s = math.sin(t.rotation);
  final h = t.height;
  final tall = h * (1 + 1.67 * '\n'.allMatches(t.text).length);
  var (low, high) = switch (t.anchorY) {
    CadTextAnchorY.baseline => (h - tall, h),
    CadTextAnchorY.bottom => (0.0, tall),
    CadTextAnchorY.middle => (-tall / 2, tall / 2),
    CadTextAnchorY.top => (-tall, 0.0),
  };
  // A line that only touches the text's edge is above or below it.
  low += h * 0.1;
  high -= h * 0.1;

  var before = double.infinity, after = double.infinity;
  var through = false;
  void segment(Float64List p, int a, int b) {
    final ax = p[a] - t.x, ay = p[a + 1] - t.y;
    final bx = p[b] - t.x, by = p[b + 1] - t.y;
    // Along and across the text, from its anchor.
    var x0 = ax * c + ay * s, y0 = ay * c - ax * s;
    var x1 = bx * c + by * s, y1 = by * c - bx * s;
    final dx = x1 - x0, dy = y1 - y0;
    if (dx == 0 || dy.abs() > dx.abs() * _maxSlope) return;
    if (math.max(y0, y1) < low || math.min(y0, y1) > high) return;
    // Only the part beside the text matters.
    double at(double y) => x0 + dx * (y - y0) / dy;
    final xa = y0 < low ? at(low) : (y0 > high ? at(high) : x0);
    final xb = y1 < low ? at(low) : (y1 > high ? at(high) : x1);
    x0 = math.min(xa, xb);
    x1 = math.max(xa, xb);
    if (x1 <= 0) {
      before = math.min(before, -x1);
    } else if (x0 >= 0) {
      after = math.min(after, x0);
    } else {
      through = true;
    }
  }

  for (var i = start; i < prims.length && !through; i++) {
    switch (prims[i]) {
      case CadStroke(:final points, :final closed):
        for (var k = 0; k + 3 < points.length; k += 2) {
          segment(points, k, k + 2);
        }
        if (closed && points.length > 4) segment(points, points.length - 2, 0);
      case CadSegments(:final points):
        for (var k = 0; k + 3 < points.length; k += 4) {
          segment(points, k, k + 2);
        }
      default:
    }
  }
  if (through || !before.isFinite || !after.isFinite) return null;
  // Half the usual smallest text offset (DIMGAP) of a quarter text height,
  // so text in a font of the right width is left alone.
  final margin = h * 0.125;
  final room = switch (t.anchorX) {
    CadTextAnchorX.left => after - margin,
    CadTextAnchorX.center => 2 * (math.min(before, after) - margin),
    CadTextAnchorX.right => before - margin,
  };
  return room > 0 ? room : null;
}
