import 'dart:typed_data';

import 'package:cad_dwg/src/bit_reader.dart';
import 'package:test/test.dart';

/// Packs a string of '0'/'1' (spaces ignored) into bytes, zero-padded.
Uint8List bits(String s) {
  final b = s.replaceAll(' ', '');
  final out = Uint8List((b.length + 7) ~/ 8);
  for (var i = 0; i < b.length; i++) {
    if (b[i] == '1') out[i >> 3] |= 0x80 >> (i & 7);
  }
  return out;
}

void main() {
  test('BS examples from spec 2.2', () {
    final r = BitReader(bits('0000000001000000011011010000111110'));
    expect([for (var i = 0; i < 5; i++) r.readBS()], [257, 0, 256, 15, 0]);
  });

  test('BL examples from spec 2.3', () {
    final r = BitReader(
      bits('000000000100000001000000000000000010010000111110'),
    );
    expect([for (var i = 0; i < 4; i++) r.readBL()], [257, 0, 15, 0]);
  });

  test('MC examples from spec 2.6', () {
    expect(BitReader(bits('10000010 00100100')).readMC(), 4610);
    expect(
      BitReader(bits('11101001 10010111 11100110 00110101')).readMC(),
      112823273,
    );
    expect(BitReader(bits('10000101 01001011')).readMC(), -1413);
  });

  test('MS example from spec 2.7', () {
    expect(
      BitReader(bits('00110001 11110100 10001101 00000000')).readMS(),
      4650033,
    );
  });

  test('handle example from spec 2.13', () {
    final h = BitReader(bits('0101 0010 00000101 11100111')).readHandle();
    expect(h.code, 5);
    expect(h.value, 0x5E7);
  });

  test('relative handle codes', () {
    expect(const DwgHandleRef(6, 0).absolute(0x10), 0x11);
    expect(const DwgHandleRef(8, 0).absolute(0x10), 0x0F);
    expect(const DwgHandleRef(0xA, 3).absolute(0x10), 0x13);
    expect(const DwgHandleRef(0xC, 3).absolute(0x10), 0x0D);
    expect(const DwgHandleRef(4, 0x42).absolute(0x10), 0x42);
  });

  test('unaligned raw reads', () {
    // One bit of padding, then RS 0x1234 little-endian.
    final r = BitReader(bits('1 00110100 00010010'));
    expect(r.readBit(), isTrue);
    expect(r.readRS(), 0x1234);
  });

  test('DD patches the default', () {
    final def = ByteData(8)..setFloat64(0, 1.5, Endian.little);
    // Code 00 keeps the default.
    expect(BitReader(bits('00')).readDD(1.5), 1.5);
    // Code 01 replaces the low four bytes.
    final expected = ByteData(8)
      ..setFloat64(0, 1.5, Endian.little)
      ..setUint32(0, 0x01020304, Endian.little);
    final r = BitReader(bits('01 00000100 00000011 00000010 00000001'));
    expect(
      r.readDD(def.getFloat64(0, Endian.little)),
      expected.getFloat64(0, Endian.little),
    );
  });

  test('CRC-16 table matches spec entries', () {
    // crctable[1] == 0xC0C1 and crctable[255] == 0x4040 in the spec.
    expect(dwgCrc16(Uint8List.fromList([1]), 0), 0xC0C1);
    expect(dwgCrc16(Uint8List.fromList([255]), 0), 0x4040);
  });
}
