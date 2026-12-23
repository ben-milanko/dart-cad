import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'sink.dart';
import 'tokens.dart';

/// Reads STL, text or binary.
CadScan readStl(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final fits = bytes.length >= 84 ? (bytes.length - 84) ~/ 50 : 0;
  final says = bytes.length >= 84 ? data.getUint32(80, Endian.little) : 0;
  // Binary files may begin with "solid" too, so go by the length first.
  final isText = _startsSolid(bytes) && says != fits;
  if (isText) return _text(bytes);
  final count = math.min(says == 0 ? fits : says, fits);
  final sink = ScanSink(expect: count ~/ 2 + 3)..surface();
  final index = PointIndex(count * 3);
  final corners = Int32List(3);
  for (var t = 0; t < count; t++) {
    var at = 84 + t * 50 + 12;
    for (var k = 0; k < 3; k++, at += 12) {
      final x = data.getFloat32(at, Endian.little);
      final y = data.getFloat32(at + 4, Endian.little);
      final z = data.getFloat32(at + 8, Endian.little);
      final (i, isNew) = index.add(x, y, z);
      if (isNew) sink.point(x, y, z);
      corners[k] = i;
    }
    sink.triangle(corners[0], corners[1], corners[2]);
  }
  return sink.build();
}

bool _startsSolid(Uint8List bytes) {
  final t = Tokens(bytes, 0, math.min(bytes.length, 256));
  while (!t.isDone && !t.next()) {
    t.line();
  }
  return !t.isDone && t.matches('solid');
}

CadScan _text(Uint8List bytes) {
  final t = Tokens(bytes);
  final sink = ScanSink()..surface();
  // A corner takes at least "vertex 0 0 0" and the end of the line.
  final index = PointIndex(bytes.length ~/ 13 + 1);
  final corners = Int32List(3);
  var k = 0;
  while (!t.isDone) {
    if (t.next()) {
      if (t.matches('facet')) {
        k = 0;
      } else if (t.matches('vertex')) {
        final x = t.next() ? t.number : double.nan;
        final y = t.next() ? t.number : double.nan;
        final z = t.next() ? t.number : double.nan;
        if (k < 3 && (x + y + z).isFinite) {
          final (i, isNew) = index.add(x, y, z);
          if (isNew) sink.point(x, y, z);
          corners[k++] = i;
          if (k == 3) sink.triangle(corners[0], corners[1], corners[2]);
        }
      }
    }
    t.line();
  }
  return sink.build();
}
