import 'dart:typed_data';

import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart';
import 'package:cad_dwg/src/header_vars.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';
import 'support/header_writer.dart';

/// A whole file of version [v] with these header variables.
Uint8List _file(DwgVersion v, Uint8List vars, {int maint = 0}) {
  final b = DwgBuild(v)..standardTables();
  if (!v.isR2004Plus) return b.toR15Bytes(headerVars: vars);
  final (data, map) = b.objectData();
  final parts = {
    'AcDb:Header': b.headerSectionR18(maint, vars),
    'AcDb:Classes': b.classSectionR18(maint),
    'AcDb:Handles': objectMapBytes(map),
    'AcDb:AcDbObjects': data,
  };
  return v == DwgVersion.r2007
      ? r2007Container([
          for (final e in parts.entries) R21SectionSpec(e.key, e.value),
        ])
      : r2004Container(v, [
          for (final e in parts.entries) SectionSpec(e.key, e.value),
        ], maint: maint);
}

void main() {
  for (final v in DwgVersion.all) {
    test('$v: linetype scale and units reach the drawing', () {
      final d = readDwg(
        _file(v, headerVarBytes(v, ltScale: 12.5, insUnits: 6)),
      );
      expect(d.linetypeScale, 12.5);
      expect(d.units, v.isR13R14 ? CadUnits.unitless : CadUnits.meters);
      expect(d.diagnostics, isEmpty);
    });
  }

  for (final v in DwgVersion.all.where((v) => v.isR2010Plus)) {
    test('$v without a size in bits, as the spec has it', () {
      final h = readHeaderVars(
        headerVarBytes(v, ltScale: 3, insUnits: 4, sizeWord: false),
        v,
      );
      expect((h.ltScale, h.insUnits, h.problem), (3, 4, null));
    });
  }

  test('units the model does not have are reported', () {
    const v = DwgVersion.r2000;
    final d = readDwg(_file(v, headerVarBytes(v, ltScale: 2, insUnits: 8)));
    expect(d.units, CadUnits.unitless);
    expect(d.linetypeScale, 2);
    expect(d.diagnostics.single.message, startsWith('INSUNITS 8 has no'));
  });

  group('values that cannot be right are not used', () {
    const v = DwgVersion.r2004;

    test('an unknown first variable', () {
      final d = readDwg(_file(v, Uint8List(64)));
      expect(d.linetypeScale, 1);
      expect(d.units, CadUnits.unitless);
      expect(d.diagnostics.single.level, CadDiagnosticLevel.warning);
      expect(d.diagnostics.single.message, contains('no known first variable'));
    });

    test('linetype scale', () {
      for (final bad in [0.0, -1.0, 1e300, double.nan]) {
        final h = readHeaderVars(headerVarBytes(v, ltScale: bad), v);
        expect(h.ltScale, 1);
        expect(h.insUnits, isNull);
        expect(h.problem, contains('LTSCALE'));
      }
    });

    test('units, or the variables around them', () {
      for (final bytes in [
        headerVarBytes(v, ltScale: 7, insUnits: 25),
        headerVarBytes(v, ltScale: 7, flags: 0x10000),
        headerVarBytes(v, ltScale: 7, plotStyleType: 4),
      ]) {
        final h = readHeaderVars(bytes, v);
        // The linetype scale comes first and stands.
        expect(h.ltScale, 7);
        expect(h.insUnits, isNull);
        expect(h.problem, contains('INSUNITS'));
      }
    });

    test('a truncated section, at any length', () {
      for (final v in DwgVersion.all) {
        final whole = headerVarBytes(v, ltScale: 7, insUnits: 6);
        for (var n = 0; n < whole.length; n += 9) {
          final h = readHeaderVars(Uint8List.sublistView(whole, 0, n), v);
          expect(h.ltScale, anyOf(1, 7));
          expect(h.insUnits, anyOf(isNull, 6));
        }
      }
    });
  });

  group('layout plot scale', () {
    double? perMm(
      DwgVersion v,
      int units,
      double paper,
      double drawn, {
      double width = 297,
    }) {
      final b = DwgBuild(v)..standardTables();
      b.layout(
        H.layoutObj,
        'Sheet',
        1,
        H.paper,
        paperUnits: units,
        paper: paper,
        drawn: drawn,
        width: width,
      );
      return DwgDrawingBuilder(b.toFile()).build().layouts.single.unitsPerMm;
    }

    for (final v in DwgVersion.all) {
      test('$v', () {
        expect(perMm(v, 1, 1, 1), 1);
        expect(perMm(v, 1, 1, 50), 50);
        expect(perMm(v, 0, 1, 1), closeTo(1 / 25.4, 1e-12));
        expect(perMm(v, 0, 1, 1, width: 0), isNull, reason: 'never set up');
        expect(perMm(v, 2, 1, 1), isNull, reason: 'pixels');
        expect(perMm(v, 1, 0, 1), isNull);
        expect(perMm(v, 1, 1, 0), isNull);
        expect(perMm(v, 1, 0, 0), isNull);
      });
    }
  });

  group('page setup', () {
    for (final v in DwgVersion.all) {
      test('$v', () {
        final b = DwgBuild(v)..standardTables();
        b.layout(
          H.layoutObj,
          'Sheet',
          1,
          H.paper,
          flags: 4 | 16,
          rotation: 1,
          plotType: 4,
          standardScale: 0,
          offset: const CadVec3(7, 8),
          window: (const CadVec3(-1, -2), const CadVec3(30, 40)),
        );
        final page = DwgDrawingBuilder(b.toFile()).build().layouts.single.page!;
        // The fixture's paper is 297 by 210 with margins 0, 1, 2 and 3.
        expect((page.width, page.height), (210, 297));
        expect((page.left, page.bottom, page.right, page.top), (1, 2, 3, 0));
        expect((page.offsetX, page.offsetY), (7, 8));
        expect((page.centered, page.scaleToFit), (true, true));
        expect(page.area, CadPlotArea.window);
        expect('${page.window}', 'CadBounds(-1.0, -2.0, 30.0, 40.0)');
      });
    }
  });
}
