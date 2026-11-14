import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';

/// Converts every DXF in DIR (e.g. writer_sweep.dart's output) to DWG
/// with LibreDWG's `dxf2dwg` (black box) and compares cad_dwg's reading
/// of the result with this package's reading of the DXF: model space
/// entity counts per type, layer names and layout names.
///
///     dart run tool/dxf2dwg_check.dart DIR
Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('usage: dxf2dwg_check.dart DXF_DIR');
    exit(64);
  }
  final files =
      Directory(args[0])
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.dxf'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  var converted = 0, agree = 0;
  for (final f in files) {
    final dwg = File('${f.path}.dwg');
    if (dwg.existsSync()) dwg.deleteSync();
    final proc = await Process.start('dxf2dwg', ['-y', '-o', dwg.path, f.path]);
    proc.stdout.drain<void>();
    proc.stderr.drain<void>();
    await proc.exitCode.timeout(
      const Duration(seconds: 60),
      onTimeout: () {
        proc.kill();
        return -1;
      },
    );
    if (!dwg.existsSync()) {
      stdout.writeln('${f.path}: dxf2dwg wrote nothing');
      continue;
    }
    CadDrawing back;
    try {
      back = readDwg(dwg.readAsBytesSync());
    } catch (e) {
      stdout.writeln('${f.path}: cad_dwg cannot read the result: $e');
      continue;
    }
    converted++;
    final d = readDxf(f.readAsBytesSync());
    final problems = <String>[];
    final a = _counts(d.modelSpace), b = _counts(back.modelSpace);
    for (final k in {...a.keys, ...b.keys}) {
      if (a[k] != b[k]) problems.add('$k ${a[k] ?? 0}->${b[k] ?? 0}');
    }
    final la = d.layers.keys.toSet(), lb = back.layers.keys.toSet();
    if (!lb.containsAll(la)) problems.add('layers ${la.difference(lb)}');
    final na = d.layouts.map((l) => l.name).join('|');
    final nb = back.layouts.map((l) => l.name).join('|');
    if (na != nb) problems.add('layouts $na -> $nb');
    if (problems.isEmpty) {
      agree++;
    } else {
      stdout.writeln('${f.path}: ${problems.join('; ')}');
    }
  }
  stdout.writeln('DXFs: ${files.length}, converted: $converted, agree: $agree');
}

Map<String, int> _counts(List<CadEntity> es) {
  final m = <String, int>{};
  for (final e in es) {
    m.update(e.runtimeType.toString(), (v) => v + 1, ifAbsent: () => 1);
  }
  return m;
}
