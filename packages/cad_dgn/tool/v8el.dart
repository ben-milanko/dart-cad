import 'dart:io';
import 'dart:typed_data';

/// Splits a decompressed V8 element stream (from v8dump.dart) and prints
/// each element's header fields and body.
void main(List<String> args) {
  final b = File(args[0]).readAsBytesSync();
  // A second argument `@text` prints only the elements containing text.
  final find = args.length > 1 && args[1].startsWith('@')
      ? args[1].substring(1)
      : null;
  final hits = <int>[];
  if (find != null) {
    final s = String.fromCharCodes(b);
    for (var i = s.indexOf(find); i >= 0; i = s.indexOf(find, i + 1)) {
      hits.add(i);
    }
  }
  final only = args.length > 1 && find == null ? int.parse(args[1]) : null;
  final max = args.length > 2 ? int.parse(args[2]) : 1 << 30;
  final d = ByteData.sublistView(b);
  var p = 4;
  var n = 0;
  while (p + 8 <= b.length && n < max) {
    if (p + (d.getUint32(p + 4, Endian.little) * 2 + 4) > b.length) break;
    final w = d.getUint32(p, Endian.little);
    final words = d.getUint32(p + 4, Endian.little);
    final len = words * 2 + 4;
    final type = w & 0xFF;
    final hit = find == null || hits.any((h) => h >= p && h < p + len);
    if ((only == null || type == only) && hit) {
      n++;
      final attr = d.getUint32(p + 8, Endian.little);
      print(
        '@${p.toRadixString(16)} type=$type flags=${(w >> 8).toRadixString(16)} len=$len attr=${attr * 2 + 4} '
        'level=${d.getUint32(p + 12, Endian.little)} id=${d.getUint32(p + 16, Endian.little)} '
        'gg=${d.getUint32(p + 32, Endian.little)} x24=${d.getUint32(p + 36, Endian.little).toRadixString(16)} '
        'props=${d.getUint16(p + 40, Endian.little).toRadixString(16)} '
        'sym=${d.getInt32(p + 44, Endian.little)}/${d.getInt32(p + 48, Endian.little)}/${d.getInt32(p + 52, Endian.little)}',
      );
      for (
        var i = (type >= 90 || type == 66 || type == 5 || type == 9 ? 32 : 56);
        i < len;
        i += 16
      ) {
        final row = b.sublist(
          p + i,
          (p + i + 16).clamp(0, (p + len).clamp(0, b.length)),
        );
        final hex = row
            .map((x) => x.toRadixString(16).padLeft(2, '0'))
            .join(' ');
        final dbl = <String>[];
        for (var j = 0; j + 8 <= row.length; j += 8) {
          final v = d.getFloat64(p + i + j, Endian.little);
          dbl.add(
            v.abs() > 1e-6 && v.abs() < 1e12 ? v.toStringAsFixed(4) : '.',
          );
        }
        print(
          '  ${i.toRadixString(16).padLeft(3)}: ${hex.padRight(48)} ${dbl.join('  ')}  ${String.fromCharCodes(row.map((c) => c >= 32 && c < 127 ? c : 46))}',
        );
      }
    }
    p += len;
  }
  print('end at $p of ${b.length}');
}
