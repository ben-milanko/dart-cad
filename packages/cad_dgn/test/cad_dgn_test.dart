import 'dart:typed_data';

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  test('reports DGN as not yet supported', () {
    final d = readDgn(Uint8List.fromList([0x08, 0x09, 0xFE, 0x02]));
    expect(d.format, CadFormat.dgnV7);
    expect(d.diagnostics.single.level, CadDiagnosticLevel.error);
  });
}
