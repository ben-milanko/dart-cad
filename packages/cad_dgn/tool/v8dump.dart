import 'dart:io';

import 'package:cad_dgn/src/cfb.dart';

/// Decompresses every stream of a V8 file into [outDir] for inspection.
void main(List<String> args) {
  final f = CfbFile.open(File(args[0]).readAsBytesSync());
  final out = Directory(args[1])..createSync(recursive: true);
  for (final e in f.streams) {
    final d = f.read(e);
    var z = -1;
    for (var i = 0; i + 1 < d.length && i < 32; i++) {
      if (d[i] == 0x78 &&
          (d[i + 1] == 0x5e ||
              d[i + 1] == 0x9c ||
              d[i + 1] == 0xda ||
              d[i + 1] == 0x01)) {
        z = i;
        break;
      }
    }
    final name = e.path.replaceAll('/', '_');
    List<int> data = d;
    if (z >= 0) {
      try {
        data = zlib.decode(d.sublist(z));
      } catch (_) {}
    }
    File('${out.path}/$name').writeAsBytesSync(data);
    print(
      '${e.path} raw=${d.length} zoff=$z -> ${data.length} hdr=${d.sublist(0, z < 0 ? 0 : z).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}',
    );
  }
}
