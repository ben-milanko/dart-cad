import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_dxf/src/dxf_tags.dart';

/// Builds DXF tags from a compact listing: one `code value` pair per line
/// (blank lines and lines starting with `#` are ignored).
List<DxfTag> tagsOf(String listing) {
  final tags = <DxfTag>[];
  for (final raw in const LineSplitter().convert(listing)) {
    final line = raw.trimLeft();
    if (line.isEmpty || line.startsWith('#')) continue;
    final sp = line.indexOf(' ');
    final code = int.parse(sp < 0 ? line : line.substring(0, sp));
    tags.add(DxfTag(code, sp < 0 ? '' : line.substring(sp + 1)));
  }
  return tags;
}

/// The listing as ASCII DXF text.
String dxfText(String listing) {
  final b = StringBuffer();
  for (final t in tagsOf(listing)) {
    b
      ..write('${t.code}'.padLeft(3))
      ..write('\r\n')
      ..write(t.value)
      ..write('\r\n');
  }
  return b.toString();
}

/// The listing as UTF-8 ASCII DXF bytes.
Uint8List dxf(String listing) =>
    Uint8List.fromList(utf8.encode(dxfText(listing)));

/// A whole file with one ENTITIES section around [entities].
Uint8List entitiesDxf(String entities, {String header = ''}) => dxf('''
0 SECTION
2 HEADER
$header
0 ENDSEC
0 SECTION
2 ENTITIES
$entities
0 ENDSEC
0 EOF
''');
