// Prints what is read from a drawing made here.
//
//     dart run tool/strokes.dart
import 'dart:math' as math;

import 'package:cad_trace/cad_trace.dart';

import '../test/support/ink.dart';

void main() {
  for (final pen in [3.0, 5.0, 9.0]) {
    final ink = Ink(1600, 1200)
      ..line(200, 200, 1200, 200, pen: pen)
      ..line(1200, 200, 1200, 800, pen: pen)
      ..line(1200, 800, 300, 800, pen: pen)
      ..arc(300, 700, 100, from: math.pi / 2, to: math.pi, pen: pen)
      ..line(200, 700, 200, 200, pen: pen)
      // Down the middle, past both sides, and a line that ends on it.
      ..line(700, 100, 700, 900, pen: pen)
      ..line(700, 500, 1200, 500, pen: pen)
      ..arc(450, 450, 120, pen: pen)
      ..line(300, 450, 600, 450, pen: pen)
      ..arc(950, 350, 60, pen: pen)
      ..line(800, 600, 1000, 700, pen: pen)
      // Letters.
      ..line(1300, 1000, 1310, 1020, pen: pen / 2)
      ..line(1310, 1020, 1320, 1000, pen: pen / 2);
    final clock = Stopwatch()..start();
    final t = traceStrokes(ink.take());
    print(
      'pen $pen: ${t.width.toStringAsFixed(1)} wide, threshold '
      '${t.threshold.toStringAsFixed(2)}, turned ${t.angle}, '
      '${t.marks.length} marks, ${clock.elapsedMilliseconds} ms',
    );
    String n(double v) => v.toStringAsFixed(1);
    for (final s in t.strokes) {
      print(switch (s) {
        Stroke(circle: (:final center, :final radius)?) =>
          '  circle ${n(center.x)},${n(center.y)} r ${n(radius)}',
        Stroke(bulge: 0) =>
          '  line ${n(s.from.x)},${n(s.from.y)} ${n(s.to.x)},${n(s.to.y)}',
        _ =>
          '  arc ${n(s.from.x)},${n(s.from.y)} ${n(s.to.x)},${n(s.to.y)} '
              'bulge ${s.bulge.toStringAsFixed(3)}',
      });
    }
  }
}
