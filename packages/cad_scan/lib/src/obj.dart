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
  final n = Float64List(7);
  while (!t.isDone) {
    if (t.next() && t.to - t.from == 1) {
      final tag = bytes[t.from] | 0x20;
      if (tag == 0x76) {
        // 'v'
        var count = 0;
        while (count < 7 && t.next()) {
          n[count++] = t.number;
        }
        // Kept even when broken, as the faces count them.
        while (count < 3) {
          n[count++] = double.nan;
        }
        sink.point(
          n[0],
          n[1],
          n[2],
          count >= 6 ? _color(n[count - 3], n[count - 2], n[count - 1]) : -1,
        );
      } else if (tag == 0x66) {
        // 'f'
        if (t.next()) {
          final i0 = t.index;
          final first = i0 == null || i0 == 0
              ? -1
              : (i0 > 0 ? i0 - 1 : sink.length + i0);
          if (t.next()) {
            final i1 = t.index;
            var before = i1 == null || i1 == 0
                ? -1
                : (i1 > 0 ? i1 - 1 : sink.length + i1);
            while (t.next()) {
              final ik = t.index;
              final next = ik == null || ik == 0
                  ? -1
                  : (ik > 0 ? ik - 1 : sink.length + ik);
              sink.triangle(first, before, next);
              before = next;
            }
          }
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
