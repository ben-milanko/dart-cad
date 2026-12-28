@TestOn('vm')
library;

import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

/// Real-drawing checks against the git-ignored corpus (LibreDWG's test
/// data, symlinked at corpus/libredwg-test-data). Skipped when absent.
///
/// The expected counts were cross-checked entity-by-entity against
/// LibreDWG's `dwgread -O JSON` output (coordinates, radii, angles and
/// text values all match).
void main() {
  const dir = '../../corpus/libredwg-test-data';
  final present = Directory(dir).existsSync();
  final skip = present ? null : 'corpus not present';

  // The same drawing saved in every release.
  const expectedModel = {
    'CadLine': 8,
    'CadPolyline': 12,
    'CadArc': 2,
    'CadSpline': 2,
    'CadEllipse': 1,
    'CadPoint': 1,
    'CadRay': 2,
    'CadAttributeDefinition': 2,
    'CadMText': 2,
    'CadWipeout': 2,
    'CadDimension': 9,
    'CadTolerance': 1,
    'CadLeader': 1,
    'CadMLine': 1,
    'CadText': 2,
    'CadFace': 3,
    'CadSolid': 1,
    'CadHatch': 1,
  };

  for (final v in ['r14', '2000', '2004', '2007', '2010', '2013', '2018']) {
    test('example_$v.dwg decodes cleanly', skip: skip, () {
      final d = readDwg(File('$dir/example_$v.dwg').readAsBytesSync());
      final counts = <String, int>{};
      for (final e in d.modelSpace) {
        final k = e.runtimeType.toString();
        counts[k] = (counts[k] ?? 0) + 1;
      }
      // Eleven ordinary inserts and tables, one ARC_DIMENSION proxy and,
      // in the last two versions, edges of two regions and a 3D solid.
      expect(counts, {
        ...expectedModel,
        'CadInsert': v == '2013' || v == '2018' ? 15 : 12,
      });
      // R14 upper-cases and underscores names; look them up loosely.
      for (final name in ['0', 'Tavolo 2', 'Tavolo 3', 'Defpoints']) {
        expect(
          d.layer(name) ?? d.layer(name.replaceAll(' ', '_')),
          isNotNull,
          reason: name,
        );
      }
      expect(d.layouts.map((l) => l.name), ['Layout1', 'Layout2']);
      expect(
        d.diagnostics.where((x) => x.level != CadDiagnosticLevel.info),
        isEmpty,
      );
      final text = d.modelSpace.whereType<CadText>().map((t) => t.text);
      expect(text, contains('teksto simpla'));
    });
  }

  test('every R13-R2018 drawing reads without warnings', skip: skip, () {
    final files = Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.dwg'));
    var checked = 0;
    for (final f in files) {
      final bytes = f.readAsBytesSync();
      final tag = String.fromCharCodes(bytes.sublist(0, 6));
      if (!const [
        'AC1012',
        'AC1014',
        'AC1015',
        'AC1018',
        'AC1021',
        'AC1024',
        'AC1027',
        'AC1032',
      ].contains(tag)) {
        continue;
      }
      final d = readDwg(bytes);
      expect(
        d.diagnostics.where((x) => x.level != CadDiagnosticLevel.info),
        isEmpty,
        reason: f.path,
      );
      checked++;
    }
    expect(checked, greaterThan(120));
  });
}
