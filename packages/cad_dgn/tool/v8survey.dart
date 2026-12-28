import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cad_dgn/src/cfb.dart';

/// Tallies element types, line styles and reference attachment string
/// linkages across V8 files, per stream kind (G graphics, C control, N
/// non-model).
void main(List<String> args) {
  final types = <String, int>{};
  final styles = <int, int>{};
  final refStrings = <String, int>{};
  for (final path in args) {
    final f = CfbFile.open(File(path).readAsBytesSync());
    for (final e in f.streams) {
      final kind = e.path.contains('Dgn^G/')
          ? 'G'
          : e.path.contains('Dgn^C/')
          ? 'C'
          : e.path.startsWith(r'Dgn^Nm/')
          ? 'N'
          : null;
      if (kind == null) continue;
      final raw = f.read(e);
      if (raw.length <= 18 || raw[16] != 0x78) continue;
      final b = const ZLibDecoder().decodeBytes(raw.sublist(16));
      final d = ByteData.sublistView(b);
      var p = 4;
      while (p + 12 <= b.length) {
        final len = d.getUint32(p + 4, Endian.little) * 2 + 4;
        if (len < 12 || p + len > b.length) break;
        final type = d.getUint32(p, Endian.little) & 0xff;
        types['$kind$type'] = (types['$kind$type'] ?? 0) + 1;
        if (kind == 'G' && type < 90 && len > 56) {
          final s = d.getInt32(p + 44, Endian.little);
          styles[s] = (styles[s] ?? 0) + 1;
        }
        if (type == 100) {
          var at = d.getUint32(p + 8, Endian.little) * 2;
          while (at + 4 <= len) {
            final h = d.getUint16(p + at, Endian.little);
            if (h == 0) break;
            final words = h & 0x1000 != 0 ? (h & 0xff) + 1 : 4;
            final id = d.getUint16(p + at + 2, Endian.little);
            if (id == 0x56d2) {
              final sub = d.getUint32(p + at + 4, Endian.little);
              final n = d.getUint32(p + at + 8, Endian.little);
              final str = String.fromCharCodes(
                b
                    .sublist(p + at + 12, (p + at + 12 + n).clamp(0, p + len))
                    .where((c) => c >= 32 && c < 127),
              );
              final key = 'sub=$sub "$str"';
              refStrings[key] = (refStrings[key] ?? 0) + 1;
            }
            at += words * 2;
          }
        }
        p += len;
      }
    }
  }
  final t = types.entries.toList()..sort((a, b) => b.value - a.value);
  print(t.map((e) => '${e.key}:${e.value}').join(' '));
  final s = styles.entries.toList()..sort((a, b) => b.value - a.value);
  print('styles: ${s.map((e) => '${e.key}:${e.value}').join(' ')}');
  for (final r in refStrings.entries) {
    print('ref ${r.key} x${r.value}');
  }
}
