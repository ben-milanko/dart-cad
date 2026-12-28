import 'dart:io';

import 'package:cad_dgn/src/cfb.dart';

void main(List<String> args) {
  final f = CfbFile.open(File(args[0]).readAsBytesSync());
  for (final e in f.entries) {
    if (e.path.isEmpty) continue;
    print('${e.type == 2 ? 'S' : 'D'} ${e.path} ${e.size}');
  }
  if (args.length > 1) {
    final e = f.entry(args[1])!;
    final d = f.read(e);
    for (var i = 0; i < d.length && i < 512; i += 16) {
      final row = d.sublist(i, (i + 16).clamp(0, d.length));
      print(
        '${i.toRadixString(16).padLeft(4, '0')}: ${row.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}',
      );
    }
  }
}
