import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  String? decode(String page, List<int> bytes) =>
      CadCodePage.named(page)?.decode(Uint8List.fromList(bytes));

  test('one sample per script', () {
    expect(decode('ANSI_1250', [0xA3, 0xF3, 0x9F]), 'Łóź');
    expect(decode('ANSI_1251', [0xCF, 0xEB, 0xE0, 0xED]), 'План');
    expect(decode('ANSI_1252', [0x41, 0x80, 0x9F, 0xFF]), 'A€Ÿÿ');
    expect(decode('ANSI_1253', [0xD3, 0xF7]), 'Σχ');
    expect(decode('ANSI_1254', [0xDD, 0xFE]), 'İş');
    expect(decode('ANSI_1255', [0xF9, 0xEC]), '\u05E9\u05DC');
    expect(decode('ANSI_1256', [0xC8, 0xC7]), '\u0628\u0627');
    expect(decode('ANSI_1257', [0xE0, 0xF0]), 'ąš');
    expect(decode('ANSI_1258', [0xD0, 0xFE]), 'Đ₫');
    expect(decode('ANSI_874', [0xA1, 0xD2]), '\u0E01\u0E32');
    expect(decode('iso8859-5', [0xBF, 0xDB]), 'Пл');
    expect(decode('dos437', [0xF8, 0xE1]), '°ß');
    expect(decode('dos850', [0xF8, 0x9D]), '°Ø');
    expect(decode('dos866', [0x8F, 0xAB]), 'Пл');
    expect(decode('mac-roman', [0x8E, 0xA1]), 'é°');
  });

  test('every page is ASCII below 0x80 and maps every byte', () {
    final all = Uint8List.fromList(List.generate(256, (i) => i));
    for (final n
        in [
          '874', for (var i = 1250; i <= 1258; i++) '$i', //
        ].map((n) => 'ansi_$n').followedBy([
          for (var i = 1; i <= 9; i++) 'iso8859-$i',
          for (final i in [437, 850, 852, 855, 857, 860, 861]) 'dos$i',
          for (final i in [863, 864, 865, 866, 869]) 'dos$i',
          'mac-roman',
        ])) {
      final s = decode(n, all)!;
      expect(s.length, 256, reason: n);
      expect(s.codeUnits.take(128), all.take(128), reason: n);
    }
  });

  test('names', () {
    expect(CadCodePage.named('Ansi_1251')!.name, 'Windows-1251');
    expect(CadCodePage.named('ascii'), same(CadCodePage.windows1252));
    expect(CadCodePage.named('ANSI_932'), isNull);
    expect(CadCodePage.named(''), isNull);
  });
}
