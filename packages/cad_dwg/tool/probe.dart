import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_model/cad_model.dart';

void main(List<String> args) {
  for (final path in args) {
    final sw = Stopwatch()..start();
    try {
      final d = readDwg(File(path).readAsBytesSync());
      final counts = <String, int>{};
      void count(Iterable<CadEntity> es) {
        for (final e in es) {
          final k = e.runtimeType.toString();
          counts[k] = (counts[k] ?? 0) + 1;
        }
      }

      count(d.modelSpace);
      print('$path ${d.version} ${sw.elapsedMilliseconds}ms');
      print(
        '  layers ${d.layers.length} ltypes ${d.linetypes.length} '
        'styles ${d.textStyles.length} blocks ${d.blocks.length} '
        'layouts ${d.layouts.map((l) => l.name).toList()}',
      );
      print('  model: $counts');
      for (final x in d.diagnostics) {
        print('  $x');
      }
    } catch (e) {
      print('$path FAILED: $e');
    }
  }
}
