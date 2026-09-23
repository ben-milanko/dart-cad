import 'dart:io';

import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart';
import 'package:cad_dwg/src/objects.dart';

/// Prints the data bits of an object after the common header.
void main(List<String> args) {
  final bytes = File(args[0]).readAsBytesSync();
  final v = DwgVersion.fromTag(String.fromCharCodes(bytes.sublist(0, 6)))!;
  final f = openDwgContainer(bytes, v);
  final (o, _) = DwgObjectReader(f).open(int.parse(args[1]))!;
  final r = o.data;
  final sb = StringBuffer();
  final n = args.length > 2 ? int.parse(args[2]) : 96;
  for (var i = 0; i < n && r.bitsRemaining > 0; i++) {
    sb.write(r.readBit() ? '1' : '0');
    if (i % 8 == 7) sb.write(' ');
  }
  print('data@${o.data.bitPosition - n} limit ${o.data.bitLimit}: $sb');
}
