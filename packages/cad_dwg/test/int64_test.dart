import 'dart:typed_data';

import 'package:cad_dwg/src/int64.dart';
import 'package:test/test.dart';

void main() {
  test('64-bit integers read from halves', () {
    final d = ByteData(24)
      ..setInt32(0, 5, Endian.little)
      ..setInt32(4, 2, Endian.little)
      ..setUint32(8, 0xFFFFFFFE, Endian.little)
      ..setUint32(12, 0xFFFFFFFF, Endian.little)
      ..setUint32(16, 0xFFFFFFFF, Endian.little);
    expect(d.int64At(0), 2 * 0x100000000 + 5);
    expect(d.int64At(8), -2);
    expect(d.int64At(16), 0xFFFFFFFF);
  });
}
