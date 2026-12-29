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
  final sink = ScanSink(expect: count ~/ 2 + 3, expectTriangles: count)
    ..surface();
  final index = PointIndex(count * 3);
  for (var t = 0, at = 96; t < count; t++, at += 50) {
    var x = data.getFloat32(at, Endian.little);
    var y = data.getFloat32(at + 4, Endian.little);
    var z = data.getFloat32(at + 8, Endian.little);
    var prev = index.length;
    final c0 = index.addIndex(x, y, z);
    if (c0 == prev) sink.point(x, y, z);

    x = data.getFloat32(at + 12, Endian.little);
    y = data.getFloat32(at + 16, Endian.little);
    z = data.getFloat32(at + 20, Endian.little);
    prev = index.length;
    final c1 = index.addIndex(x, y, z);
    if (c1 == prev) sink.point(x, y, z);

    x = data.getFloat32(at + 24, Endian.little);
    y = data.getFloat32(at + 28, Endian.little);
    z = data.getFloat32(at + 32, Endian.little);
    prev = index.length;
    final c2 = index.addIndex(x, y, z);
    if (c2 == prev) sink.point(x, y, z);

    sink.triangle(c0, c1, c2);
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
          final prev = index.length;
          final i = index.addIndex(x, y, z);
          if (i == prev) sink.point(x, y, z);
          corners[k++] = i;
          if (k == 3) sink.triangle(corners[0], corners[1], corners[2]);
        }
      }
    }
    t.line();
  }
  return sink.build();
}
