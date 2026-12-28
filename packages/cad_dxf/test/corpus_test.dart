@TestOn('vm')
library;

import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

/// Real-drawing checks against the git-ignored corpus (LibreDWG's test
/// data, symlinked at corpus/libredwg-test-data, or the directory in
/// CAD_CORPUS). Skipped when absent. tool/corpus_compare.dart runs the
/// wider dwg2dxf comparison.
void main() {
  final dir =
      Platform.environment['CAD_CORPUS'] ?? '../../corpus/libredwg-test-data';
  final present = Directory(dir).existsSync();
  final skip = present ? null : 'corpus not present';

  test('every DXF in the corpus reads without throwing', skip: skip, () {
    final files = Directory(dir)
        .listSync(recursive: true, followLinks: true)
        .whereType<File>()
        .where((f) {
          final p = f.path.toLowerCase();
          return p.endsWith('.dxf') || p.endsWith('.dxfb');
        })
        .toList();
    expect(files, isNotEmpty);
    for (final f in files) {
      final d = readDxf(f.readAsBytesSync());
      expect(
        d.diagnostics.where((x) => x.level == CadDiagnosticLevel.error),
        isEmpty,
        reason: f.path,
      );
    }
  });

  // AutoCAD's own DXF and DWG of the same drawing agree with cad_dwg.
  for (final name in [
    'example_2000',
    'example_2004',
    'example_2007',
    'example_2010',
    'example_2013',
    'example_2018',
    'sample_2000',
    'sample_2018',
  ]) {
    test('$name.dxf matches cad_dwg on $name.dwg', skip: skip, () {
      final dwg = readDwg(File('$dir/$name.dwg').readAsBytesSync());
      final dxf = readDxf(File('$dir/$name.dxf').readAsBytesSync());
      // The DWGs also carry an ARC_DIMENSION proxy picture, and in
      // 2013 and 2018 three sets of ACIS edges, each in its own block.
      final pictures = dwg.modelSpace
          .whereType<CadInsert>()
          .where((e) => e.block.startsWith('*U'))
          .toSet();
      final extra = name.startsWith('sample')
          ? 0
          : (name == 'example_2013' || name == 'example_2018' ? 4 : 1);
      expect(pictures, hasLength(extra));
      for (final picture in pictures) {
        expect(dwg.blocks[picture.block]!.entities, isNotEmpty);
      }
      expect(
        _counts(dxf.modelSpace),
        _counts(dwg.modelSpace.where((e) => !pictures.contains(e))),
      );
      expect(dxf.layers.keys.toSet(), dwg.layers.keys.toSet());
      expect(dxf.layouts.map((l) => l.name), dwg.layouts.map((l) => l.name));
      expect(dxf.units, isNot(CadUnits.unitless));
    });
  }

  test('binary and ASCII example_2000 agree', skip: skip, () {
    final a = readDxf(File('$dir/example_2000.dxf').readAsBytesSync());
    final b = readDxf(File('$dir/example_2000.dxfb').readAsBytesSync());
    expect(_counts(b.modelSpace), _counts(a.modelSpace));
    expect(b.blocks.keys, a.blocks.keys);
  });
}

Map<String, int> _counts(Iterable<CadEntity> es) {
  final m = <String, int>{};
  for (final e in es) {
    m.update(e.runtimeType.toString(), (v) => v + 1, ifAbsent: () => 1);
  }
  return m;
}
