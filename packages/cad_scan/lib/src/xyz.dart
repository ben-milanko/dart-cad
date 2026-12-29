import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'sink.dart';
import 'tokens.dart';

/// Reads text with a point on each line: x, y and z, then perhaps how bright
/// it is, a colour, or both, then anything. PTS files say how many points
/// follow, which this passes over, and so are headings and remarks.
CadScan readXyz(Uint8List bytes, int most) {
  final sink = ScanSink(most: most);
  final layout = _Layout.of(bytes);
  final at = layout.color;
  final scale = layout.scale;
  final needCols = at > 0 ? at + 3 : 3;
  final t = Tokens(bytes);
  final n = Float64List(7);
  while (!t.isDone) {
    var count = 0;
    while (count < needCols && t.next()) {
      final v = t.number;
      if (v.isNaN) break;
      n[count++] = v;
    }
    if (count >= 3) {
      var color = -1;
      if (at > 0 && count >= at + 3) {
        var r = (n[at] * scale).round();
        if (r < 0) {
          r = 0;
        } else if (r > 255) {
          r = 255;
        }
        var g = (n[at + 1] * scale).round();
        if (g < 0) {
          g = 0;
        } else if (g > 255) {
          g = 255;
        }
        var b = (n[at + 2] * scale).round();
        if (b < 0) {
          b = 0;
        } else if (b > 255) {
          b = 255;
        }
        color = r << 16 | g << 8 | b;
      }
      sink.point(n[0], n[1], n[2], color);
    }
    t.line();
  }
  return sink.build();
}

/// What is in the columns after the third.
class _Layout {
  const _Layout(this.color, this.scale);

  /// The column of red; 0 when there is none.
  final int color;

  /// What makes 255 of the brightest.
  final double scale;

  factory _Layout.of(Uint8List bytes) {
    final t = Tokens(bytes);
    final rows = <List<double>>[];
    while (rows.length < 500 && !t.isDone) {
      final row = <double>[];
      while (row.length < 7 && t.next()) {
        final v = t.number;
        if (v.isNaN) break;
        row.add(v);
      }
      if (row.length >= 3) rows.add(row);
      t.line();
    }
    bool column(int i, bool Function(double v) test) =>
        rows.every((r) => r.length > i && test(r[i]));
    bool isByte(double v) => v >= 0 && v <= 255 && v == v.roundToDouble();
    bool isShare(double v) => v >= 0 && v <= 1;
    // With seven columns brightness comes first. In both places there may be
    // a direction instead, which goes below zero somewhere.
    if (rows.isEmpty) return const _Layout(0, 1);
    for (final at in [4, 3]) {
      if ([at, at + 1, at + 2].every((i) => column(i, isByte))) {
        final dark = rows.every(
          (r) => r[at] <= 1 && r[at + 1] <= 1 && r[at + 2] <= 1,
        );
        return _Layout(at, dark ? 255 : 1);
      }
      if ([at, at + 1, at + 2].every((i) => column(i, isShare))) {
        return _Layout(at, 255);
      }
    }
    return const _Layout(0, 1);
  }
}
