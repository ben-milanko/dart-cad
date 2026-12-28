import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';

/// Compares this reader against cad_dwg on the same drawings:
///
/// * every DWG under DIR converted with LibreDWG's `dwg2dxf` (black box),
/// * every DXF under DIR that sits next to a DWG of the same name.
///
/// For each pair it compares entity counts per model type (model space
/// and all blocks) and layer names.
///
///     dart run tool/corpus_compare.dart ../../corpus/libredwg-test-data OUT
Future<void> main(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln('usage: corpus_compare.dart CORPUS_DIR SCRATCH_DIR');
    exit(64);
  }
  final dir = Directory(args[0]);
  final scratch = Directory(args[1])..createSync(recursive: true);
  final dwgs =
      dir
          .listSync(recursive: true, followLinks: true)
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.dwg'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  var pairs = 0, typesAgree = 0, layersAgree = 0, converted = 0;
  var dxfErrors = 0;
  final mismatches = <String>[];

  void compare(String label, CadDrawing dwg, CadDrawing dxf) {
    pairs++;
    final a = _counts(dwg), b = _counts(dxf);
    final la = dwg.layers.keys.map((k) => k.toUpperCase()).toSet();
    final lb = dxf.layers.keys.map((k) => k.toUpperCase()).toSet();
    final typesOk = _same(a, b);
    final layersOk = la.length == lb.length && la.containsAll(lb);
    if (typesOk) typesAgree++;
    if (layersOk) layersAgree++;
    if (!typesOk || !layersOk) {
      final diff = <String>[];
      for (final k in {...a.keys, ...b.keys}) {
        if (a[k] != b[k]) diff.add('$k dwg=${a[k] ?? 0} dxf=${b[k] ?? 0}');
      }
      if (!layersOk) {
        diff.add(
          'layers only dwg=${la.difference(lb)} only dxf=${lb.difference(la)}',
        );
      }
      mismatches.add('$label: ${diff.join('; ')}');
    }
  }

  for (final f in dwgs) {
    final rel = f.path.substring(dir.path.length + 1);
    CadDrawing dwg;
    try {
      dwg = readDwg(f.readAsBytesSync());
    } catch (e) {
      continue; // Not a DWG cad_dwg reads (R12 and older).
    }
    final out = File('${scratch.path}/${rel.replaceAll('/', '__')}.dxf');
    if (!out.existsSync()) {
      final proc = await Process.start('dwg2dxf', [
        '-y',
        '-o',
        out.path,
        f.path,
      ]);
      proc.stdout.drain<void>();
      proc.stderr.drain<void>();
      await proc.exitCode.timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          proc.kill();
          return -1;
        },
      );
    }
    if (!out.existsSync()) continue;
    converted++;
    final dxf = readDxf(out.readAsBytesSync());
    if (dxf.diagnostics.any((d) => d.level == CadDiagnosticLevel.error)) {
      dxfErrors++;
    }
    compare('dwg2dxf $rel', dwg, dxf);

    final sibling = File('${f.path.substring(0, f.path.length - 4)}.dxf');
    if (sibling.existsSync()) {
      compare(
        'native ${sibling.path.substring(dir.path.length + 1)}',
        dwg,
        readDxf(sibling.readAsBytesSync()),
      );
    }
  }
  stdout
    ..writeln('DWGs: ${dwgs.length}, converted by dwg2dxf: $converted')
    ..writeln('pairs compared: $pairs')
    ..writeln('entity counts agree: $typesAgree / $pairs')
    ..writeln('layer names agree:   $layersAgree / $pairs')
    ..writeln('DXFs with error diagnostics: $dxfErrors');
  for (final m in mismatches) {
    stdout.writeln('  $m');
  }
}

Map<String, int> _counts(CadDrawing d) {
  final m = <String, int>{};
  void add(Iterable<CadEntity> es) {
    for (final e in es) {
      final k = e.runtimeType.toString();
      m[k] = (m[k] ?? 0) + 1;
    }
  }

  add(d.modelSpace);
  for (final b in d.blocks.values) {
    add(b.entities);
  }
  return m;
}

bool _same(Map<String, int> a, Map<String, int> b) {
  for (final k in {...a.keys, ...b.keys}) {
    if ((a[k] ?? 0) != (b[k] ?? 0)) return false;
  }
  return true;
}
