import 'dart:typed_data';

import 'package:cad_dwg/src/r2004.dart';
import 'package:cad_dwg/src/r2007.dart';
import 'package:test/test.dart';

void main() {
  test('literal run then overlapping back-reference', () {
    // 0x01: literal length 1 + 3 = 4 bytes "ABCD".
    // 0x50 0x00: copy (5 - 1) = 4 bytes from offset 3 + 1 back, then a
    // literal length read that sees the 0x11 terminator (high nibble set,
    // so zero literals).
    final src = Uint8List.fromList([
      0x01,
      0x41,
      0x42,
      0x43,
      0x44,
      0x5C,
      0x00,
      0x11,
    ]);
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
    expect(r2004HeaderMagic.sublist(0, 8), [
      0x29,
      0x23,
      0xBE,
      0x84,
      0xE1,
      0x6C,
      0xD6,
      0xAE,
    ]);
  });

  test('R2007: leading 0x2x opcode, reversed literals, back-references', () {
    // The start of example_2007.dwg's file header: 0x70 as a u64, then
    // the file size 456000 (0x06F540), per the spec's R21 compressor.
    final src = Uint8List.fromList([
      0x20, 0x00, 0x00, 0x02, // skip 3, literal length 2
      0x00, 0x70, // literal, stored reversed
      0x60, 0x03, // copy 6 bytes from 1 back; then literal of 3
      0x06, 0xF5, 0x40, // literal, reversed
      0x58, 0x00, // copy 5 bytes from 9 back; then read a new opcode
      0x01, // literal length 1 + 8 = 9
      1, 2, 3, 4, 5, 6, 7, 8, 9,
    ]);
    final out = decompressR2007(src, 25);
    expect(out.sublist(0, 16), [
      0x70,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0x40,
      0xF5,
      0x06,
      0,
      0,
      0,
      0,
      0,
    ]);
    // A 9-byte literal copies byte 8 first, then bytes 0..7.
    expect(out.sublist(16), [9, 1, 2, 3, 4, 5, 6, 7, 8]);
  });

  test('R2007 Reed-Solomon de-interleaving', () {
    // Two codewords of k=2 data bytes, interleaved: a0 b0 a1 b1.
    final src = Uint8List.fromList([1, 10, 2, 20]);
    expect(rsData(src, 0, 2, 2), [1, 2, 10, 20]);
    expect(rsData(src, 0, 2, 2, interleaved: false), [1, 10, 2, 20]);
  });
}
