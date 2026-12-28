import 'dart:io';

import 'package:cad_scan/cad_scan.dart';

/// Says what is in scan files, and how long they take to read.
void main(List<String> args) {
  for (final path in args) {
    final format = scanFormatOf(path);
    if (format == null) {
      stdout.writeln('$path: not a scan');
      continue;
    }
    final bytes = File(path).readAsBytesSync();
    final clock = Stopwatch()..start();
    try {
      final s = readScan(bytes, format);
      final (lo, hi) = s.box;
      stdout.writeln(
        '$path: ${s.pointCount} points, ${s.triangleCount} triangles, '
        '${s.colors == null ? 'no colours' : 'coloured'}, '
        '${lo + s.origin} to ${hi + s.origin}, ${s.cells.length} cells, '
        '1 in ${s.thinnedBy}, ${clock.elapsedMilliseconds} ms',
      );
    } on ScanException catch (e) {
      stdout.writeln('$path: $e');
    }
  }
}
