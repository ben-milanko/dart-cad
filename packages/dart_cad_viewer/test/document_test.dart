// Format detection and opening in cad_document.dart.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _dxf() => encodeDxf(
  CadDrawing(
    units: CadUnits.millimeters,
    modelSpace: [
      const CadLine(
        CadEntityProps(layer: 'A'),
        start: CadVec3(0, 0),
        end: CadVec3(10, 0),
      ),
    ],
  ),
);

/// The smallest V7 design file: a TCB (type 9) and the end marker.
Uint8List _v7() {
  final b = Uint8List(1538);
  b[0] = 0x08; // level 8
  b[1] = 0x09; // type 9
  const words = 1536 ~/ 2 - 2;
  b[2] = words & 0xFF;
  b[3] = words >> 8;
  b[1536] = 0xFF;
  b[1537] = 0xFF;
  return b;
}

/// A drawing that shows [file] through an xref.
Uint8List _host(String file) => encodeDxf(
  CadDrawing(
    modelSpace: [
      const CadInsert(CadEntityProps(), block: 'SITE', position: CadVec3.zero),
    ],
    blocks: {'SITE': CadBlock('SITE', isXref: true, xrefPath: file)},
  ),
);

/// Top level, so that it can move to another isolate.
Uint8List? _loadSite(String name) => name == 'site.dxf' ? _dxf() : null;

/// The corpus sits at the repository root (git-ignored); from a git
/// worktree under .claude/worktrees it is five levels up.
final _corpus = [
  Directory('../../corpus'),
  Directory('../../../../../corpus'),
].firstWhere((d) => d.existsSync(), orElse: () => Directory('../../corpus'));

void main() {
  test('DXF bytes parse and open off-thread', () async {
    final d = parseCadDrawing(_dxf());
    expect(d.format, CadFormat.dxf);
    expect(d.modelSpace.whereType<CadLine>(), hasLength(1));
    final o = await openCadDrawing(_dxf());
    expect(o.modelSpace.whereType<CadLine>(), hasLength(1));
  });

  test('unknown bytes are a CadOpenException', () {
    expect(
      () => parseCadDrawing(Uint8List.fromList(utf8.encode('hello'))),
      throwsA(
        isA<CadOpenException>().having(
          (e) => e.toString(),
          'message',
          contains('Not a DWG'),
        ),
      ),
    );
  });

  test('an unsupported DWG version is a CadOpenException', () {
    final bytes = Uint8List(4096)..setAll(0, ascii.encode('AC1009'));
    expect(
      () => parseCadDrawing(bytes),
      throwsA(
        isA<CadOpenException>().having(
          (e) => e.message,
          'message',
          contains('AC1009'),
        ),
      ),
    );
  });

  test('a DGN V7 file opens and references nothing', () {
    final d = parseCadDrawing(_v7());
    expect(d.format, CadFormat.dgnV7);
    expect(cadReferencedFiles(_v7()), isEmpty);
    expect(cadReferencedFiles(_dxf()), isEmpty);
  });

  group('xrefs', () {
    List<CadEntity> site(CadDrawing d) => d.block('SITE')!.entities;

    test('are listed by file name', () {
      expect(cadReferencedFiles(_host(r'..\refs\site.dxf')), ['site.dxf']);
      final old = Uint8List(4096)..setAll(0, ascii.encode('AC1009'));
      expect(cadReferencedFiles(old), isEmpty);
    });

    test('load from the files supplied, whatever the case', () {
      final d = parseCadDrawing(
        _host(r'..\refs\Site.DXF'),
        references: {'SITE.dxf': _dxf()},
      );
      expect(site(d).single, isA<CadLine>());
      expect(d.layer('SITE|A'), isNotNull);
    });

    test('load through a callback off-thread', () async {
      final d = await openCadDrawing(
        _host('site.dxf'),
        loadReference: _loadSite,
      );
      expect(site(d).single, isA<CadLine>());
    });

    test('leave the drawing open when missing, broken or itself', () {
      final missing = parseCadDrawing(_host('site.dxf'));
      expect(
        missing.diagnostics.map((d) => d.message),
        contains('referenced files not supplied: site.dxf'),
      );
      final broken = parseCadDrawing(
        _host('site.dxf'),
        loadReference: (_) => utf8.encode('hello'),
      );
      expect(
        broken.diagnostics.map((d) => d.message),
        contains(contains('site.dxf not drawn: Not a DWG')),
      );
      final self = parseCadDrawing(
        _host('site.dxf'),
        loadReference: (_) => _host('site.dxf'),
      );
      expect(site(self), isEmpty);
      expect(
        self.diagnostics.map((d) => d.message),
        contains(contains('it is this drawing itself')),
      );
    });

    test('are not written when the drawing is saved', () {
      final d = parseCadDrawing(
        _host(r'..\site.dxf'),
        loadReference: _loadSite,
      );
      expect(encodeDxf(d), encodeDxf(parseCadDrawing(_host(r'..\site.dxf'))));
    });
  });

  test('real DWG and DGN files from the corpus', () {
    final dwg = File('${_corpus.path}/libredwg-test-data/example_2000.dwg');
    final dgn = File('${_corpus.path}/dgn/smalltest.dgn');
    if (!dwg.existsSync() || !dgn.existsSync()) {
      markTestSkipped('corpus not present');
      return;
    }
    final a = parseCadDrawing(dwg.readAsBytesSync());
    expect(a.format, CadFormat.dwg);
    expect(a.modelSpace, isNotEmpty);
    final b = parseCadDrawing(dgn.readAsBytesSync());
    expect(b.format, CadFormat.dgnV7);
  });
}
