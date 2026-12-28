import 'dart:typed_data';

import 'package:cad_dgn/src/cfb.dart';
import 'package:test/test.dart';

import 'dgn_builders.dart';

final _big = Uint8List.fromList([for (var i = 0; i < 9000; i++) i & 0xFF]);
final _small = Uint8List.fromList([for (var i = 0; i < 100; i++) i]);

Uint8List _file() => buildCfb({'big': _big, 'small': _small});

void _expectWhole(Uint8List bytes) {
  final f = CfbFile.open(bytes);
  expect(f.read(f.entry('big')!), _big);
  expect(f.read(f.entry('small')!), _small);
}

void main() {
  test('damaged sector sizes are worked out from the version', () {
    for (final shift in [0, 10, 40, 0xFFFF]) {
      final bytes = _file();
      ByteData.sublistView(bytes).setUint16(0x1E, shift, Endian.little);
      _expectWhole(bytes);
    }
    // Mini sectors are 64 bytes whatever the header says.
    _expectWhole(buildCfb({'big': _big, 'small': _small}, miniSectorShift: 40));
  });

  test('damaged sector counts', () {
    for (final at in [0x2C, 0x48]) {
      for (final count in [0, 0xFFFFFFFF]) {
        final bytes = _file();
        ByteData.sublistView(bytes).setUint32(at, count, Endian.little);
        _expectWhole(bytes);
      }
    }
  });

  test('a sector chain that loops ends at the size of the file', () {
    final bytes = _file();
    final start = CfbFile.open(bytes).entry('big')!.start;
    // The FAT is sector 0; make the stream's first sector follow itself.
    ByteData.sublistView(bytes)
        .setUint32(512 + start * 4, start, Endian.little);
    final f = CfbFile.open(bytes);
    expect(f.read(f.entry('big')!).length, lessThanOrEqualTo(_big.length));
  });

  test('no damaged header byte escapes as another error', () {
    final bytes = _file();
    for (var at = 8; at < 0x60; at++) {
      for (final v in const [0, 1, 0x7F, 0xFF]) {
        final bad = Uint8List.fromList(bytes)..[at] = v;
        try {
          final f = CfbFile.open(bad);
          f.streams.forEach(f.read);
        } on CfbFormatException {
          // Refusing the file is fine.
        } catch (e) {
          fail('byte $at set to $v: $e');
        }
      }
    }
  });
}
