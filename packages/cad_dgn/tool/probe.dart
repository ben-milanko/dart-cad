import 'dart:io';

import 'package:cad_dgn/cad_dgn.dart';

/// Prints a summary of each DGN file: entity counts per space and
/// diagnostics.
void main(List<String> args) {
  for (final path in args) {
    final sw = Stopwatch()..start();
    try {
      final d = readDgn(File(path).readAsBytesSync());
      final counts = <String, int>{};
      for (final e in d.modelSpace) {
        counts['${e.runtimeType}'] = (counts['${e.runtimeType}'] ?? 0) + 1;
      }
      print(
        '${path.split('/').last} ${d.version} ${sw.elapsedMilliseconds}ms '
        'model=${d.modelSpace.length} $counts '
        'layouts=${d.layouts.map((l) => '${l.name}:${d.blocks[l.block]?.entities.length}').join(',')} '
        'blocks=${d.blocks.length} layers=${d.layers.length}',
      );
      for (final m in d.diagnostics) {
        print('  $m');
      }
    } catch (e, st) {
      print('${path.split('/').last} FAILED $e\n$st');
    }
  }
}
