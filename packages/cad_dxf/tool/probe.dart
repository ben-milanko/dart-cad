import 'dart:io';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';

/// Prints a summary of each DXF: version, tables, entity counts per
/// block, layouts and diagnostics.
void main(List<String> args) {
  for (final path in args) {
    final sw = Stopwatch()..start();
    final d = readDxf(File(path).readAsBytesSync());
    stdout
      ..writeln(
        '$path ${d.version} ${d.units.name} ${sw.elapsedMilliseconds}ms',
      )
      ..writeln(
        '  layers ${d.layers.length} ltypes ${d.linetypes.length} '
        'styles ${d.textStyles.length} blocks ${d.blocks.length}',
      )
      ..writeln(
        '  layouts ${[for (final l in d.layouts) '${l.name}=${l.block}'
              '(${l.tabOrder}, ${l.unitsPerMm})']} initial ${d.initialLayout}',
      )
      ..writeln('  model: ${_counts(d.modelSpace)}');
    for (final b in d.blocks.values) {
      if (b.entities.isEmpty) continue;
      stdout.writeln('  ${b.name}: ${_counts(b.entities)}');
    }
    for (final m in d.diagnostics) {
      stdout.writeln('  $m');
    }
  }
}

Map<String, int> _counts(List<CadEntity> es) {
  final m = <String, int>{};
  for (final e in es) {
    final k = e.runtimeType.toString();
    m[k] = (m[k] ?? 0) + 1;
  }
  return m;
}
