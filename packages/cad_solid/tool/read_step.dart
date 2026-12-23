// Prints what is read from STEP and SAT files: parts, size, volume, whether
// they are closed, and what was left out.
// Usage: dart run tool/read_step.dart a.step b.sat...
import 'dart:io';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';

void main(List<String> files) {
  for (final f in files) {
    final watch = Stopwatch()..start();
    final bytes = File(f).readAsBytesSync();
    final d = isSat(bytes) ? readSat(bytes) : readStep(bytes);
    final read = watch.elapsedMilliseconds;
    stdout.writeln(
      '$f: ${d.blocks.length} blocks, ${d.modelSpace.length} placed, $read ms',
    );
    for (final b in d.blocks.values) {
      final m = meshOfBlock(b, d.block);
      final (lo, hi) = m.bounds;
      final s = hi - lo;
      String n(double v) => v.toStringAsFixed(3);
      stdout.writeln(
        '  ${b.name}: ${n(s.x)} x ${n(s.y)} x ${n(s.z)}, volume ${n(m.volume)}, '
        'area ${n(m.area)}, ${m.triangleCount} triangles, '
        '${m.isClosed ? 'closed' : 'open'}, '
        '${b.entities.map((e) => e.props.color).toSet().join(' ')}',
      );
    }
    final all = CadBlock('*all', entities: d.modelSpace);
    final (lo, hi) = meshOfBlock(all, d.block).bounds;
    String at(CadVec3 p) =>
        [p.x, p.y, p.z].map((v) => v.toStringAsFixed(3)).join(', ');
    stdout.writeln('  all from ${at(lo)} to ${at(hi)}');
    for (final e in d.diagnostics) {
      stdout.writeln('  $e');
    }
  }
}
