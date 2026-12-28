import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cad_dgn/src/cfb.dart';

/// Prints the level table (table 1 entries) with their raw flag words.
void main(List<String> args) {
  final f = CfbFile.open(File(args[0]).readAsBytesSync());
  for (final e in f.streams.where((e) => e.path.startsWith(r'Dgn^Nm/$'))) {
    final raw = f.read(e);
    if (raw.length <= 18) continue;
    final b = const ZLibDecoder().decodeBytes(raw.sublist(16));
    final d = ByteData.sublistView(b);
    var p = 4;
    while (p + 12 <= b.length) {
      final len = d.getUint32(p + 4, Endian.little) * 2 + 4;
      if (p + len > b.length) break;
      final type = d.getUint32(p, Endian.little) & 0xff;
      if (type == 95 && d.getUint32(p + 12, Endian.little) == 1) {
        final attr = d.getUint32(p + 8, Endian.little) * 2;
        final nameLen = d.getUint32(p + attr + 8, Endian.little);
        final name = String.fromCharCodes(
          b
              .sublist(p + attr + 12, p + attr + 12 + nameLen)
              .where((c) => c != 0),
        );
        String h(int at, int n) => [
          for (var i = 0; i < n; i++)
            b[p + at + i].toRadixString(16).padLeft(2, '0'),
        ].join('');
        print(
          '${e.path} id=${d.getUint32(p + 0x20, Endian.little)} f28=${h(0x28, 4)} '
          'x40=${h(0x40, 12)} x58=${h(0x58, 12)} $name',
        );
      }
      p += len;
    }
  }
}
