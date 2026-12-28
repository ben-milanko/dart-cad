import 'dart:typed_data';

import 'package:cad_dwg/src/bit_reader.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';

/// Every BitReader read, written by the test-side BitWriter at an odd bit
/// offset so the unaligned paths run too.
void main() {
  BitReader reader(void Function(BitWriter w) write) {
    final w = BitWriter()..bit(true);
    write(w);
    return BitReader(w.toBytes())..readBit();
  }

  test('fixed-width values', () {
    final r = reader(
      (w) => w
        ..bits(0x5, 3)
        ..bb(2)
        ..rc(0xAB)
        ..rs(-2)
        ..rl(-123456)
        ..rd(3.25)
        ..bytes([1, 2, 3]),
    );
    expect(r.readBits(3), 5);
    expect(r.readBB(), 2);
    expect(r.readRC(), 0xAB);
    expect(r.readRS(), -2);
    expect(r.readRL(), -123456);
    expect(r.readRD(), 3.25);
    expect(r.readBytes(3), [1, 2, 3]);
  });

  test('aligned readBytes is a view', () {
    final src = Uint8List.fromList([1, 2, 3, 4]);
    final r = BitReader(src, bitPosition: 8);
    final v = r.readBytes(2);
    expect(v, [2, 3]);
    expect(v.offsetInBytes, 1);
    r.alignToByte();
    expect(r.bitPosition, 24);
    r.readBit();
    r.alignToByte();
    expect(r.bitPosition, 32);
    expect(r.bitsRemaining, 0);
  });

  test('bit-coded integers', () {
    final values = [0, 1, 200, 256, 257, 30000, -5];
    final r = reader((w) {
      values.forEach(w.bs);
      for (final v in [0, 7, 255, 256, 1 << 20, -1]) {
        w.bl(v);
      }
      for (final v in [0, 1, 0x1234, 0x123456789A]) {
        w.bll(v);
      }
    });
    expect(
      [for (final _ in values) r.readBS()],
      [0, 1, 200, 256, 257, 30000, -5],
    );
    expect(
      [for (var i = 0; i < 6; i++) r.readBL()],
      [0, 7, 255, 256, 1 << 20, -1],
    );
    expect(
      [for (var i = 0; i < 4; i++) r.readBLL()],
      [0, 1, 0x1234, 0x123456789A],
    );
  });

  test('3B', () {
    final r = BitReader(Uint8List.fromList([0x58])); // 0 | 10 | 110
    expect(r.read3B(), 0);
    expect(r.read3B(), 2);
    expect(r.read3B(), 6);
    expect(BitReader(Uint8List.fromList([0xE0])).read3B(), 7);
  });

  test('invalid BL and BD codes throw', () {
    expect(
      () => BitReader(Uint8List.fromList([0xC0])).readBL(),
      throwsA(isA<DwgFormatException>()),
    );
    expect(
      () => BitReader(Uint8List.fromList([0xC0])).readBD(),
      throwsA(
        isA<DwgFormatException>().having(
          (e) => e.toString(),
          'text',
          contains('invalid BD code 3'),
        ),
      ),
    );
    expect(
      () => BitReader(Uint8List(1)).readRS(),
      throwsA(isA<DwgFormatException>()),
    );
  });

  test('doubles: BD, DD, BT, vectors', () {
    final r = reader((w) {
      w
        ..bd(0)
        ..bd(1)
        ..bd(-2.5)
        ..dd(4, 4)
        ..dd(5, 4)
        ..dd1(1.5000001)
        ..dd2(1.515625)
        ..bt(0)
        ..bt(3)
        ..rd2(const CadVec3(1, 2))
        ..rd3(const CadVec3(1, 2, 3))
        ..bd2(const CadVec3(4, 5))
        ..bd3(const CadVec3(6, 7, 8))
        ..be(CadVec3.unitZ)
        ..be(const CadVec3(0, 1, 0));
    });
    expect(r.readBD(), 0);
    expect(r.readBD(), 1);
    expect(r.readBD(), -2.5);
    expect(r.readDD(4), 4);
    expect(r.readDD(4), 5);
    expect(r.readDD(1.5), 1.5000001);
    expect(r.readDD(1.5), 1.515625);
    expect(r.readBT(), 0);
    expect(r.readBT(), 3);
    expect(r.read2RD(), const CadVec3(1, 2));
    expect(r.read3RD(), const CadVec3(1, 2, 3));
    expect(r.read2BD(), const CadVec3(4, 5));
    expect(r.read3BD(), const CadVec3(6, 7, 8));
    expect(r.readBE(), CadVec3.unitZ);
    expect(r.readBE(), const CadVec3(0, 1, 0));
  });

  test('modular chars and shorts', () {
    final r = reader((w) {
      for (final v in [0, 63, 64, 1000, -1000, 112823273]) {
        w.mc(v);
      }
      for (final v in [0, 127, 128, 1 << 40]) {
        w.umc(v);
      }
      for (final v in [5, 0x7FFF, 0x8000, 4650033]) {
        w.ms(v);
      }
    });
    expect(
      [for (var i = 0; i < 6; i++) r.readMC()],
      [0, 63, 64, 1000, -1000, 112823273],
    );
    expect([for (var i = 0; i < 4; i++) r.readUMC()], [0, 127, 128, 1 << 40]);
    expect(
      [for (var i = 0; i < 4; i++) r.readMS()],
      [5, 0x7FFF, 0x8000, 4650033],
    );
  });

  test('overlong MC, UMC and MS stop at their maximum length', () {
    final ff = Uint8List.fromList(List.filled(12, 0xFF));
    expect(BitReader(ff).readMC(), isPositive);
    expect(BitReader(ff).readUMC(), isNonZero);
    final r = BitReader(ff);
    expect(r.readMS(), isPositive);
    expect(r.bitPosition, 32);
  });

  test('handles', () {
    final r = reader(
      (w) => w
        ..handle(5, 0)
        ..handle(3, 0x1234567),
    );
    final a = r.readHandle();
    expect((a.code, a.value), (5, 0));
    final b = r.readHandle();
    expect((b.code, b.value), (3, 0x1234567));
    expect(DwgHandleRef.nil.absolute(9), 0);
  });

  test('text: T, TU, escapes and padding', () {
    final r = reader(
      (w) => w
        ..t('')
        ..t('café')
        ..bs(4)
        ..bytes([0x41, 0x42, 0, 0])
        ..t(r'x\U+00B0y')
        ..tu('')
        ..tu('中文')
        ..bs(3)
        ..rs(0x41)
        ..rs(0)
        ..rs(0x42)
        ..tu(r'\u+2205'),
    );
    expect(r.readT(), '');
    expect(r.readT(), 'café');
    expect(r.readT(), 'AB');
    expect(r.readT(), 'x°y');
    expect(r.readTU(), '');
    expect(r.readTU(), '中文');
    expect(r.readTU(), 'A');
    expect(r.readTU(), '∅');
  });

  test('colour index and string helpers', () {
    final r = reader((w) => w.bs(7));
    expect(r.readColorIndex(), 7);
    expect(decodeAnsi(Uint8List.fromList([0, 0]), CadCodePage.windows1252), '');
    expect(expandUnicodeEscapes(r'a\b'), r'a\b');
    expect(expandUnicodeEscapes('plain'), 'plain');
  });

  test('CRC-16 over a range', () {
    final data = Uint8List.fromList([9, 1, 255, 9]);
    expect(dwgCrc16(data, 0, 1, 3), dwgCrc16(Uint8List.fromList([1, 255]), 0));
    expect(dwgCrc16(Uint8List(0), 0xC0C1), 0xC0C1);
  });

  test('exception text', () {
    expect(DwgFormatException('boom').toString(), 'DwgFormatException: boom');
  });
}
