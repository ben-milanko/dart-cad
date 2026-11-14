import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('sniffs DWG by version tag', () {
    expect(
      sniffCadFormat(Uint8List.fromList('AC1032\x00'.codeUnits)),
      CadFormat.dwg,
    );
  });

  test('sniffs DGN V8 by OLE signature', () {
    final bytes = Uint8List.fromList([
      0xD0,
      0xCF,
      0x11,
      0xE0,
      0xA1,
      0xB1,
      0x1A,
      0xE1,
      0,
      0,
    ]);
    expect(sniffCadFormat(bytes), CadFormat.dgnV8);
  });

  test('sniffs DGN V7 by TCB header', () {
    expect(
      sniffCadFormat(Uint8List.fromList([0x08, 0x09, 0xFE, 0x02])),
      CadFormat.dgnV7,
    );
    expect(
      sniffCadFormat(Uint8List.fromList([0xC8, 0x09, 0xFE, 0x02])),
      CadFormat.dgnV7,
    );
  });

  test('anything else is unknown', () {
    expect(
      sniffCadFormat(Uint8List.fromList('%PDF-1.7'.codeUnits)),
      CadFormat.unknown,
    );
    expect(sniffCadFormat(Uint8List(0)), CadFormat.unknown);
  });
}
