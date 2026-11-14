import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_model/cad_model.dart';

/// Reads every .dwg under the given directories and summarises failures.
void main(List<String> args) {
  final files = [
    for (final d in args)
      ...Directory(d)
          .listSync(recursive: true, followLinks: true)
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.dwg')),
  ]..sort((a, b) => a.path.compareTo(b.path));
  var ok = 0, partial = 0, failed = 0;
  final byVersion = <String, List<int>>{};
  final failures = <String, int>{};
  final sw = Stopwatch()..start();
  for (final f in files) {
    final bytes = f.readAsBytesSync();
    final tag = bytes.length >= 6
        ? String.fromCharCodes(bytes.sublist(0, 6))
        : '?';
    final counts = byVersion.putIfAbsent(tag, () => [0, 0, 0]);
    final t0 = sw.elapsedMilliseconds;
    try {
      final d = readDwg(bytes);
      final bad = d.diagnostics
          .where((x) => x.level == CadDiagnosticLevel.warning)
          .toList();
      if (bad.isEmpty) {
        ok++;
        counts[0]++;
      } else {
        partial++;
        counts[1]++;
        for (final x in bad) {
          for (final part
              in x.message
                  .replaceFirst('objects that failed to decode: ', '')
                  .split(', ')) {
            final name = part.split(' x').first;
            failures[name] = (failures[name] ?? 0) + 1;
          }
        }
        if (args.contains('-v')) print('PARTIAL ${f.path}: ${bad.join('; ')}');
      }
    } catch (e) {
      failed++;
      counts[2]++;
      final msg = e.toString();
      failures[msg.length > 80 ? msg.substring(0, 80) : msg] =
          (failures[msg.length > 80 ? msg.substring(0, 80) : msg] ?? 0) + 1;
    }
    final dt = sw.elapsedMilliseconds - t0;
    if (dt > 2000) print('SLOW ${dt}ms ${f.path}');
  }
  print(
    '${files.length} files: $ok clean, $partial partial, $failed failed '
    'in ${sw.elapsedMilliseconds}ms',
  );
  byVersion.forEach(
    (k, v) => print('  $k clean ${v[0]} partial ${v[1]} failed ${v[2]}'),
  );
  final top = failures.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  for (final e in top.take(25)) {
    print('  ${e.value}x ${e.key}');
  }
}
