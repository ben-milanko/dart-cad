import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'sink.dart';
import 'tokens.dart';

/// Reads the points and faces of an OBJ, and the colours that many programs
/// put after the coordinates. Leaves out pictures laid over it.
CadScan readObj(Uint8List bytes, int most) {
  final sink = ScanSink(most: most);
  if (_hasFaces(bytes)) sink.surface();
  final t = Tokens(bytes);
  while (!t.isDone) {
    if (t.next()) {
      if (t.matches('v')) {
        final n = <double>[];
        while (n.length < 7 && t.next()) {
          n.add(t.number);
        }
        // Kept even when broken, as the faces count them.
        while (n.length < 3) {
          n.add(double.nan);
        }
        sink.point(
          n[0],
          n[1],
          n[2],
          n.length >= 6
              ? _color(n[n.length - 3], n[n.length - 2], n[n.length - 1])
              : -1,
        );
      } else if (t.matches('f')) {
        int? corner() {
          if (!t.next()) return null;
          final i = t.index;
          // From 1, or back from the last one so far.
          return i == null || i == 0
              ? -1
              : i > 0
              ? i - 1
              : sink.length + i;
        }

        final first = corner();
        var before = corner();
        while (first != null && before != null) {
          final next = corner();
          if (next == null) break;
          sink.triangle(first, before, next);
          before = next;
        }
      }
    }
    t.line();
  }
  return sink.build();
}

bool _hasFaces(Uint8List b) {
  for (var i = 1; i + 1 < b.length; i++) {
    if (b[i] == 0x66 && b[i - 1] == 0x0A && (b[i + 1] | 0x29) == 0x29) {
      return true;
    }
  }
  return false;
}

/// From shares of 1, as nearly every program writes them, or of 255.
int _color(double r, double g, double b) {
  if (!(r + g + b).isFinite) return -1;
  final k = r > 1 || g > 1 || b > 1 ? 1.0 : 255.0;
  int part(double v) => (v * k).round().clamp(0, 255);
  return part(r) << 16 | part(g) << 8 | part(b);
}
