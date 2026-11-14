import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cad_dgn/src/cfb.dart';

/// Lists dimension elements (type 33): header bytes and the point
/// records ("ff ff 90 00" markers) found in them.
void main(List<String> args) {
  final f = CfbFile.open(File(args[0]).readAsBytesSync());
  for (final e in f.streams.where((e) => e.path.contains('Dgn^G/'))) {
    final raw = f.read(e);
    if (raw.length <= 18 || raw[16] != 0x78) continue;
    final b = const ZLibDecoder().decodeBytes(raw.sublist(16));
    final d = ByteData.sublistView(b);
    var p = 4;
    while (p + 12 <= b.length) {
      final len = d.getUint32(p + 4, Endian.little) * 2 + 4;
      if (len < 12 || p + len > b.length) break;
      if (d.getUint32(p, Endian.little) & 0xff == 33) {
        String h(int at, int n) => [
          for (var i = 0; i < n; i++)
            b[p + at + i].toRadixString(16).padLeft(2, '0'),
        ].join('');
        final pts = <String>[];
        for (var at = 0x100; at + 32 <= len; at += 4) {
          if (d.getUint32(p + at, Endian.little) == 0x0090ffff) {
            pts.add(
              '@${at.toRadixString(16)}(${(d.getFloat64(p + at + 8, Endian.little) / 1000).toStringAsFixed(2)},${(d.getFloat64(p + at + 16, Endian.little) / 1000).toStringAsFixed(2)})',
            );
          }
        }
        print(
          '${e.path} id=${d.getUint32(p + 16, Endian.little)} len=$len props=${h(40, 2)} 68:${h(0x68, 8)} 78:${h(0x78, 16)} 88:${h(0x88, 16)} pt0=(${(d.getFloat64(p + 0x130, Endian.little) / 1000).toStringAsFixed(2)},${(d.getFloat64(p + 0x138, Endian.little) / 1000).toStringAsFixed(2)}) ${pts.join(' ')}',
        );
      }
      p += len;
    }
  }
}
