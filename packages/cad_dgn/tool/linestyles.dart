import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cad_dgn/src/cfb.dart';

/// Lists the line style name table (table 7) and counts element styles.
void main(List<String> args) {
  final f = CfbFile.open(File(args[0]).readAsBytesSync());
  final used = <int, int>{};
  for (final e in f.streams) {
    final raw = f.read(e);
    if (raw.length <= 18 || raw[16] != 0x78) continue;
    final b = const ZLibDecoder().decodeBytes(raw.sublist(16));
    final d = ByteData.sublistView(b);
    var p = 4;
    while (p + 12 <= b.length) {
      final len = d.getUint32(p + 4, Endian.little) * 2 + 4;
      if (len < 12 || p + len > b.length) break;
      final type = d.getUint32(p, Endian.little) & 0xff;
      final level = d.getUint32(p + 12, Endian.little);
      if (type == 95 && level == 7) {
        final id = d.getInt32(p + 0x5c, Endian.little);
        final units = <int>[];
        for (var i = 0x60; i + 1 < len; i += 2) {
          final u = d.getUint16(p + i, Endian.little);
          if (u == 0) break;
          units.add(u);
        }
        String h(int at, int n) => [
              for (var i = 0; i < n; i++)
                b[p + at + i].toRadixString(16).padLeft(2, '0')
            ].join('');
        print(
            '${e.path} style $id "${String.fromCharCodes(units)}" 20:${h(0x20, 16)} 30:${h(0x30, 16)} 40:${h(0x40, 16)} 50:${h(0x50, 12)}');
      }
      if (e.path.contains('Dgn^G') && type < 90 && len > 56) {
        final s = d.getInt32(p + 44, Endian.little);
        if (s < 0 && s != -1 || s > 7 && s != 0x7fffffff) {
          used[s] = (used[s] ?? 0) + 1;
        }
      }
      p += len;
    }
  }
  print('used custom styles: $used');
}
