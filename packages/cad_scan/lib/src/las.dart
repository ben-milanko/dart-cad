import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'reader.dart';
import 'sink.dart';

/// Where the colour is in each kind of point record, 0 for those without.
const _colorAt = [0, 0, 20, 28, 0, 28, 0, 30, 30, 0, 30];

/// Reads LAS 1.0 to 1.4, not compressed.
CadScan readLas(Uint8List bytes, int most) {
  final d = ByteData.sublistView(bytes);
  const little = Endian.little;
  if (bytes.length < 227 || d.getUint32(0, Endian.big) != 0x4C415346) {
    throw const ScanException(ScanProblem.unknown, 'Not a LAS file');
  }
  final start = d.getUint32(96, little);
  final kind = d.getUint8(104);
  // LAZ marks its points this way.
  if (kind & 0xC0 != 0) {
    throw const ScanException(
      ScanProblem.compressed,
      'Compressed points (LAZ) are not supported',
    );
  }
  final size = d.getUint16(105, little);
  if (size < 20 || kind >= _colorAt.length) {
    throw ScanException(ScanProblem.unknown, 'LAS point format $kind');
  }
  var count = d.getUint32(107, little);
  if (count == 0 && d.getUint8(25) >= 4 && bytes.length >= 255) {
    count = d.getUint32(247, little) + d.getUint32(251, little) * 0x100000000;
  }
  count = math.min(count, math.max(0, bytes.length - start) ~/ size);

  final sx = d.getFloat64(131, little), sy = d.getFloat64(139, little);
  final sz = d.getFloat64(147, little), ox = d.getFloat64(155, little);
  final oy = d.getFloat64(163, little), oz = d.getFloat64(171, little);

  final at = _colorAt[kind];
  final colored = at > 0 && size >= at + 6;
  // Colours should use all 16 bits, but many files only use 8. Without any,
  // how bright each point came back gives shades of grey.
  final step = math.max(1, count ~/ 20000);
  var highest = 0;
  final bright = <int>[];
  for (var i = 0; i < count; i += step) {
    final p = start + i * size;
    if (colored) {
      for (var k = 0; k < 6; k += 2) {
        highest = math.max(highest, d.getUint16(p + at + k, little));
      }
    }
    bright.add(d.getUint16(p + 12, little));
  }
  bright.sort();
  final low = bright.isEmpty ? 0 : bright[bright.length ~/ 50];
  final high = bright.isEmpty
      ? 0
      : bright[bright.length - 1 - bright.length ~/ 50];
  final shift = highest > 255 ? 8 : 0;

  final sink = ScanSink(most: most, expect: count);
  if (highest > 0) {
    final atR = at, atG = at + 2, atB = at + 4;
    for (var i = 0, p = start; i < count; i++, p += size) {
      final color =
          ((d.getUint16(p + atR, little) >> shift) & 0xFF) << 16 |
          ((d.getUint16(p + atG, little) >> shift) & 0xFF) << 8 |
          ((d.getUint16(p + atB, little) >> shift) & 0xFF);
      sink.point(
        d.getInt32(p, little) * sx + ox,
        d.getInt32(p + 4, little) * sy + oy,
        d.getInt32(p + 8, little) * sz + oz,
        color,
      );
    }
  } else if (high > low) {
    final invRange = 215.0 / (high - low);
    for (var i = 0, p = start; i < count; i++, p += size) {
      final raw = d.getUint16(p + 12, little);
      final shade = raw <= low
          ? 40
          : (raw >= high ? 255 : (40.0 + (raw - low) * invRange).round());
      sink.point(
        d.getInt32(p, little) * sx + ox,
        d.getInt32(p + 4, little) * sy + oy,
        d.getInt32(p + 8, little) * sz + oz,
        shade * 0x010101,
      );
    }
  } else {
    for (var i = 0, p = start; i < count; i++, p += size) {
      sink.point(
        d.getInt32(p, little) * sx + ox,
        d.getInt32(p + 4, little) * sy + oy,
        d.getInt32(p + 8, little) * sz + oz,
      );
    }
  }
  return sink.build();
}
