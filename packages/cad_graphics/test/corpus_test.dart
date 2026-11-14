@TestOn('vm')
library;

import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  const dir = '../../corpus/libredwg-test-data';
  final skip = Directory(dir).existsSync() ? null : 'corpus not present';

  test(
    'builds display lists for every readable corpus drawing',
    skip: skip,
    () {
      final files = Directory(dir)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.dwg'));
      var built = 0;
      for (final f in files) {
        final CadDrawing d;
        try {
          d = readDwg(f.readAsBytesSync());
        } on DwgUnsupportedException {
          continue;
        }
        final b = CadDisplayListBuilder(d);
        final model = b.buildModel();
        for (final l in d.layouts) {
          b.buildLayout(l);
        }
        expect(
          model.bounds.isEmpty && d.modelSpace.isNotEmpty,
          isFalse,
          reason: f.path,
        );
        built++;
      }
      expect(built, greaterThan(100));
    },
  );
}
