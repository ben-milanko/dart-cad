import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';

/// Reads every DWG under DIR with cad_dwg, writes it as DXF into OUT and
/// reads that back, reporting drawings whose entity counts, layers or
/// layouts change. The DXFs are left in OUT for external checks
/// (`ezdxf` audit, `dxf2dwg`).
///
///     dart run tool/writer_sweep.dart ../../corpus/libredwg-test-data OUT
void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln('usage: writer_sweep.dart CORPUS_DIR OUT_DIR');
    exit(64);
  }
  final dir = Directory(args[0]);
  final out = Directory(args[1])..createSync(recursive: true);
  var read = 0, same = 0;
  for (final f
      in dir
          .listSync(recursive: true, followLinks: true)
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.dwg'))) {
    final rel = f.path.substring(dir.path.length + 1);
    CadDrawing d;
    try {
      d = readDwg(f.readAsBytesSync());
    } catch (_) {
      continue;
    }
    read++;
    final bytes = encodeDxf(d);
    File('${out.path}/${rel.replaceAll('/', '__')}.dxf')
        .writeAsBytesSync(bytes);
    final back = readDxf(bytes);
    final problems = <String>[];
    final a = _counts(d), b = _counts(back);
    for (final k in {...a.keys, ...b.keys}) {
      if (a[k] != b[k]) problems.add('$k ${a[k] ?? 0}->${b[k] ?? 0}');
    }
    final la = d.layers.keys.toSet(), lb = back.layers.keys.toSet();
    if (!lb.containsAll(la)) problems.add('layers lost ${la.difference(lb)}');
    final na = d.layouts.map((l) => l.name).toList();
    final nb = back.layouts.map((l) => l.name).toList();
    if (na.isNotEmpty && na.join('|') != nb.join('|')) {
      problems.add('layouts $na -> $nb');
    }
    for (final x in back.diagnostics) {
      problems.add('diagnostic: $x');
    }
    if (problems.isEmpty) {
      same++;
    } else {
      stdout.writeln('$rel: ${problems.join('; ')}');
    }
  }
  stdout.writeln('DWGs read: $read, written and read back unchanged: $same');
}

/// Entity counts per type across model space and every block, skipping
/// paper space blocks no layout uses (the writer can't keep those).
Map<String, int> _counts(CadDrawing d) {
  final m = <String, int>{};
  void add(Iterable<CadEntity> es) {
    for (final e in es) {
      m.update(e.runtimeType.toString(), (v) => v + 1, ifAbsent: () => 1);
    }
  }

  final layoutBlocks = {for (final l in d.layouts) l.block.toUpperCase()};
  add(d.modelSpace);
  for (final b in d.blocks.values) {
    final u = b.name.toUpperCase();
    if (u.startsWith('*PAPER_SPACE') &&
        !layoutBlocks.contains(u) &&
        !(d.layouts.isEmpty && u == '*PAPER_SPACE')) {
      continue;
    }
    add(b.entities);
  }
  return m;
}
