import 'dart:io';
import 'dart:typed_data';

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

/// Load-time benchmark over the corpus: parse, then build model space and
/// every layout, each timed separately.
///
///     dart run tool/bench.dart [-n RUNS] [-w WARMUP] [--only SUBSTR]
///         [--fingerprint OUT] [--top N] [--csv OUT] [--parse-only]
///         [DIR_OR_FILE...]
///
/// With no paths it uses ../../corpus/{libredwg-test-data, dgn, dgn/v8}.
/// `--fingerprint OUT` runs each file once and writes a per-file summary
/// (entity counts, diagnostics, a hash of every display list) to diff
/// before/after an optimisation.
void main(List<String> args) {
  var runs = 5, warmup = 1, top = 10;
  var parseOnly = false;
  String? only, fingerprint, csv;
  final paths = <String>[];
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '-n':
        runs = int.parse(args[++i]);
      case '-w':
        warmup = int.parse(args[++i]);
      case '--top':
        top = int.parse(args[++i]);
      case '--only':
        only = args[++i];
      case '--fingerprint':
        fingerprint = args[++i];
      case '--parse-only':
        parseOnly = true;
      case '--csv':
        csv = args[++i];
      default:
        paths.add(args[i]);
    }
  }
  final corpus = _findCorpus();
  final groups = <String, List<File>>{};
  if (paths.isEmpty) {
    groups['dwg'] = _list('$corpus/libredwg-test-data', '.dwg', true);
    groups['dgn7'] = _list('$corpus/dgn', '.dgn', false);
    groups['dgn8'] = _list('$corpus/dgn/v8', '.dgn', false);
  } else {
    for (final p in paths) {
      if (FileSystemEntity.isFileSync(p)) {
        (groups['args'] ??= []).add(File(p));
      } else {
        groups[p] = [..._list(p, '.dwg', true), ..._list(p, '.dgn', false)];
      }
    }
  }
  if (only != null) {
    for (final g in groups.values) {
      g.retainWhere((f) => f.path.contains(only!));
    }
  }

  if (fingerprint != null) {
    final out = StringBuffer();
    for (final MapEntry(key: g, value: files) in groups.entries) {
      for (final f in files) {
        out.writeln('== $g ${_name(f)}');
        out.write(_fingerprint(f.readAsBytesSync()));
      }
    }
    File(fingerprint).writeAsStringSync(out.toString());
    print('wrote $fingerprint');
    return;
  }

  final results = <_Result>[];
  final total = Stopwatch()..start();
  for (final MapEntry(key: g, value: files) in groups.entries) {
    for (final f in files) {
      final bytes = f.readAsBytesSync();
      final parse = <int>[], model = <int>[], layouts = <int>[];
      String? error;
      for (var r = 0; r < warmup + runs; r++) {
        final sw = Stopwatch()..start();
        final CadDrawing d;
        try {
          d = _read(bytes);
        } catch (e) {
          error = '$e';
          break;
        }
        final tParse = sw.elapsedMicroseconds;
        if (!parseOnly) CadDisplayListBuilder(d).buildModel();
        final tModel = sw.elapsedMicroseconds;
        for (final l in parseOnly ? const <CadLayout>[] : d.layouts) {
          CadDisplayListBuilder(d).buildLayout(l);
        }
        final tLayouts = sw.elapsedMicroseconds;
        if (r < warmup) continue;
        parse.add(tParse);
        model.add(tModel - tParse);
        layouts.add(tLayouts - tModel);
      }
      final res = _Result(
        g,
        _name(f),
        bytes.length,
        _median(parse),
        _median(model),
        _median(layouts),
        error,
      );
      results.add(res);
      stderr.write('.');
    }
  }
  stderr.writeln();

  String ms(int us) => (us / 1000).toStringAsFixed(1).padLeft(9);
  print(
    '${'group'.padRight(6)} ${'files'.padLeft(5)} ${'MB'.padLeft(7)} '
    '${'parse ms'.padLeft(9)} ${'model ms'.padLeft(9)} '
    '${'layout ms'.padLeft(9)} ${'total ms'.padLeft(9)} ${'MB/s'.padLeft(7)}',
  );
  for (final g in groups.keys) {
    final rs = results.where((r) => r.group == g).toList();
    final mb = rs.fold<int>(0, (s, r) => s + r.size) / 1e6;
    final p = rs.fold<int>(0, (s, r) => s + r.parse);
    final m = rs.fold<int>(0, (s, r) => s + r.model);
    final l = rs.fold<int>(0, (s, r) => s + r.layouts);
    final tot = p + m + l;
    print(
      '${g.padRight(6)} ${'${rs.length}'.padLeft(5)} '
      '${mb.toStringAsFixed(1).padLeft(7)} ${ms(p)} ${ms(m)} ${ms(l)} '
      '${ms(tot)} ${(mb / (tot / 1e6)).toStringAsFixed(1).padLeft(7)}',
    );
  }
  final errors = results.where((r) => r.error != null).length;
  if (errors > 0) print('$errors files threw');
  print('\nslowest $top (sum of medians):');
  results.sort((a, b) => b.total.compareTo(a.total));
  for (final r in results.take(top)) {
    print(
      '${r.group.padRight(6)} ${r.name.padRight(48)} '
      '${(r.size / 1e6).toStringAsFixed(2).padLeft(6)}MB '
      'parse${ms(r.parse)} model${ms(r.model)} layouts${ms(r.layouts)}',
    );
  }
  print(
    '\nwall ${(total.elapsedMilliseconds / 1000).toStringAsFixed(1)}s, '
    'max RSS ${(ProcessInfo.maxRss / 1e6).toStringAsFixed(0)}MB',
  );
  if (csv != null) {
    File(csv).writeAsStringSync(
      [
        'group,file,bytes,parse_us,model_us,layouts_us',
        for (final r in results)
          '${r.group},${r.name},${r.size},${r.parse},${r.model},${r.layouts}',
      ].join('\n'),
    );
  }
}

CadDrawing _read(Uint8List bytes) => switch (sniffCadFormat(bytes)) {
  CadFormat.dgnV7 || CadFormat.dgnV8 => readDgn(bytes),
  _ => readDwg(bytes),
};

class _Result {
  _Result(
    this.group,
    this.name,
    this.size,
    this.parse,
    this.model,
    this.layouts,
    this.error,
  );
  final String group, name;
  final int size, parse, model, layouts;
  final String? error;
  int get total => parse + model + layouts;
}

int _median(List<int> xs) {
  if (xs.isEmpty) return 0;
  final s = [...xs]..sort();
  return s[s.length ~/ 2];
}

String _name(File f) {
  final parts = f.uri.pathSegments;
  return parts.length >= 2
      ? '${parts[parts.length - 2]}/${parts.last}'
      : parts.last;
}

String _findCorpus() {
  var dir = Directory.current;
  for (var i = 0; i < 5; i++) {
    final c = Directory('${dir.path}/corpus');
    if (c.existsSync()) return c.path;
    dir = dir.parent;
  }
  return '/Users/ben/repos/dart-cad/corpus';
}

List<File> _list(String dir, String ext, bool recursive) {
  final d = Directory(dir);
  if (!d.existsSync()) return [];
  return d
      .listSync(recursive: recursive, followLinks: true)
      .whereType<File>()
      .where((f) => f.path.toLowerCase().endsWith(ext))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

/// Per-file summary for checking an optimisation changes nothing.
String _fingerprint(Uint8List bytes) {
  final out = StringBuffer();
  final CadDrawing d;
  try {
    d = _read(bytes);
  } catch (e) {
    return 'throws ${e.runtimeType}: $e\n';
  }
  out.writeln(
    'format ${d.format} ${d.version} units ${d.units} '
    'layers ${d.layers.length} linetypes ${d.linetypes.length} '
    'styles ${d.textStyles.length} blocks ${d.blocks.length} '
    'layouts ${d.layouts.length} initial ${d.initialLayout} '
    'upm ${d.modelUnitsPerMm}',
  );
  final types = <String, int>{};
  void count(List<CadEntity> es) {
    for (final e in es) {
      final t = e.runtimeType.toString();
      types[t] = (types[t] ?? 0) + 1;
    }
  }

  count(d.modelSpace);
  for (final b in d.blocks.values) {
    count(b.entities);
  }
  out.writeln(
    'entities ${(types.keys.toList()..sort()).map((k) => '$k=${types[k]}').join(' ')}',
  );
  final h = _Hash();
  for (final l in d.layers.values) {
    h
      ..str(l.name)
      ..str('${l.color} ${l.linetype} ${l.lineweight} ${l.on} ${l.frozen}');
  }
  for (final l in d.linetypes.values) {
    h
      ..str(l.name)
      ..str('${l.pattern}');
  }
  for (final s in d.textStyles.values) {
    h.str('${s.name} ${s.font} ${s.bigFont} ${s.height} ${s.widthFactor}');
  }
  out.writeln('tables ${h.value}');
  final dh = _Hash();
  for (final x in d.diagnostics) {
    dh.str(x.toString());
  }
  out.writeln('diagnostics ${d.diagnostics.length} ${dh.value}');
  void dl(String name, CadDisplayList list) {
    final h = _Hash();
    void prim(CadPrimitive p) {
      h
        ..str(p.runtimeType.toString())
        ..str(p.layer)
        ..int_(p.color);
      switch (p) {
        case CadStroke s:
          h
            ..f64(s.points)
            ..int_(s.closed ? 1 : 0)
            ..int_(s.lineweight);
        case CadSegments s:
          h
            ..f64(s.points)
            ..int_(s.lineweight);
        case CadFill f:
          for (final r in f.rings) {
            h.f64(r);
          }
        case CadRaster r:
          h
            ..str(r.file)
            ..f64(r.outline);
        case CadClipGroup c:
          h.f64(c.clip);
          c.children.forEach(prim);
        case CadTextRun t:
          h
            ..str(t.text)
            ..str(t.font)
            ..f64(
              Float64List.fromList([
                t.x,
                t.y,
                t.height,
                t.rotation,
                t.widthFactor,
                t.oblique,
                t.wrapWidth,
                t.fitWidth,
              ]),
            )
            ..str('${t.anchorX} ${t.anchorY}');
      }
    }

    list.primitives.forEach(prim);
    h.str(list.layers.join('|'));
    out.writeln('$name prims ${list.primitives.length} ${h.value}');
  }

  dl('model', CadDisplayListBuilder(d).buildModel());
  for (final l in d.layouts) {
    dl('layout ${l.name}', CadDisplayListBuilder(d).buildLayout(l));
  }
  return out.toString();
}

/// 64-bit FNV-1a.
class _Hash {
  int value = 0xcbf29ce484222325;
  void byte(int b) {
    value = (value ^ (b & 0xff)) * 0x100000001b3;
  }

  void int_(int v) {
    for (var i = 0; i < 8; i++) {
      byte(v >> (8 * i));
    }
  }

  void str(String s) {
    for (final c in s.codeUnits) {
      byte(c);
      byte(c >> 8);
    }
    byte(0);
  }

  void f64(Float64List xs) {
    final b = xs.buffer.asUint8List(xs.offsetInBytes, xs.lengthInBytes);
    for (final x in b) {
      byte(x);
    }
    int_(xs.length);
  }
}
