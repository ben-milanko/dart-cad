import 'dart:typed_data';

import 'package:cad_dwg/src/r2004.dart';
import 'package:test/test.dart';

void main() {
  test('literal run then overlapping back-reference', () {
    // 0x01: literal length 1 + 3 = 4 bytes "ABCD".
    // 0x50 0x00: copy (5 - 1) = 4 bytes from offset 3 + 1 back, then a
    // literal length read that sees the 0x11 terminator (high nibble set,
    // so zero literals).
    final src =
        Uint8List.fromList([0x01, 0x41, 0x42, 0x43, 0x44, 0x5C, 0x00, 0x11]);
    final out = Uint8List(8);
    final n = decompressR2004(src, out);
    expect(n, 8);
    expect(String.fromCharCodes(out), 'ABCDABCD');
  });

  test('extended literal length', () {
    // 0x00 0x02: 0x0F + 2 + 3 = 20 literal bytes.
    final payload = List<int>.generate(20, (i) => i + 1);
    final src = Uint8List.fromList([0x00, 0x02, ...payload, 0x11]);
    final out = Uint8List(20);
    expect(decompressR2004(src, out), 20);
    expect(out, payload);
  });

  test('header magic matches the spec sequence', () {
    expect(r2004HeaderMagic.sublist(0, 8),
        [0x29, 0x23, 0xBE, 0x84, 0xE1, 0x6C, 0xD6, 0xAE]);
  });
}
