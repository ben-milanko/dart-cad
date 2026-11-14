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
