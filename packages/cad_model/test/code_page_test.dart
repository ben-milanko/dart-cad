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

  test('double-byte pages', () {
    // The second byte of each page's first sample is an ASCII backslash.
    expect(decode('ANSI_932', [0x95, 0x5C, 0x41, 0xB1]), '表A\uFF71');
    expect(decode('ANSI_936', [0xBC, 0xFE, 0xBA, 0xC5, 0x80]), '件号€');
    expect(decode('ANSI_936', [0x81, 0x5C]), '乗');
    expect(decode('ANSI_949', [0xB5, 0xB5, 0xB8, 0xE9]), '도면');
    expect(decode('ANSI_949', [0x81, 0x41, 0xC8, 0xFE]), '갂힝');
    expect(decode('ANSI_950', [0xB9, 0xCF, 0xA5, 0x5C]), '圖功');
  });

  test('broken pairs keep the ASCII after them', () {
    expect(decode('ANSI_936', [0xBC, 0x0A, 0x41]), '\uFFFD\nA');
    expect(decode('ANSI_936', [0xFF, 0xFF, 0x41]), '\uFFFDA');
    expect(decode('ANSI_936', [0x41, 0xBC]), 'A\uFFFD');
  });

  test('multi-byte escapes', () {
    String x(String s) => CadCodePage.expandMultibyteEscapes(s);
    expect(x(r'\M+5BCFE\M+5BAC5 7'), '件号 7');
    expect(x(r'\M+1955C \m+2b9cf \M+3B5B5'), '表 圖 도');
    // Johab, an undefined pair, and things that aren't escapes.
    for (final s in [r'\M+48861', r'\M+5FFFF', r'\M+6BCFE', r'\M+5BC', 'M+']) {
      expect(x(s), s);
    }
  });

  test('encoding is decoding backwards', () {
    int? code(String page, String s) =>
        CadCodePage.named(page)!.encode(s.runes.single);
    expect(code('ANSI_1251', 'Ж'), 0xC6);
    expect(code('ANSI_1251', 'A'), 0x41);
    expect(code('ANSI_1251', 'é'), isNull);
    expect(code('ANSI_932', '表'), 0x955C);
    expect(code('ANSI_932', '\uFF71'), 0xB1);
    expect(code('ANSI_936', '件'), 0xBCFE);
    expect(code('ANSI_936', 'é'), 0xA8A6);
  });

  test('names', () {
    expect(CadCodePage.named('Ansi_1251')!.name, 'Windows-1251');
    expect(CadCodePage.named('ascii'), same(CadCodePage.windows1252));
    expect(CadCodePage.named('ANSI_1361'), isNull);
    expect(CadCodePage.named('gb2312')!.name, 'Windows-936');
    expect(CadCodePage.named('ksc5601')!.name, 'Windows-949');
    expect(CadCodePage.named('big5')!.name, 'Windows-950');
    expect(CadCodePage.named('dos932')!.name, 'Windows-932');
    expect(CadCodePage.named('big5')!.isDoubleByte, isTrue);
    expect(CadCodePage.windows1252.isDoubleByte, isFalse);
    expect(CadCodePage.named(''), isNull);
  });
}
