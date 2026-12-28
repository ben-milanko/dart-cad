// Text in SHX fonts: drawn as lines, with hidden text to search.
import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:test/test.dart';

import '../../cad_graphics/test/shx_builder.dart';
import 'support.dart' hide boxFont;

String _export(CadEntity e) {
  final d = sheet(
    [e],
    textStyles: {'S': const CadTextStyle('S', font: 'a.shx')},
  )..fonts = {'a.shx': boxFont};
  final result = exportCadPdf(d);
  expect(result.missingCharacters, isEmpty);
  return contentOf(result);
}

CadText _text(String s, {double oblique = 0}) => CadText(
  const CadEntityProps(lineweight: 50),
  text: s,
  position: const CadVec3(10, 20),
  height: 6,
  style: 'S',
  oblique: oblique,
);

void main() {
  test('characters are lines as thick as the entity says', () {
    final c = _export(_text('I'));
    expect(c, contains('10 20 m\n10 26 l\nS'));
    expect(c, contains('${(0.5 * 72 / 25.4).toStringAsFixed(3)} w'));
    // The character itself is there but not shown.
    expect(c, contains('3 Tr'));
    expect(c, contains('0 Tr'));
  });

  test('characters the font lacks are ordinary text', () {
    final c = _export(_text('IΩ'));
    expect('3 Tr'.allMatches(c), hasLength(1));
    expect('BT'.allMatches(c), hasLength(2));
  });

  test('a mark with no width and an unknown character have no text', () {
    // No other font has the character to hide behind the lines.
    final d =
        sheet(
            [_text('\u4E00')],
            textStyles: {'S': const CadTextStyle('S', font: 'a.shx')},
          )
          ..fonts = {
            'a.shx': ShxBuilder.unifont({
              0x4E00: [0x64, 0x60],
              0x41: [0x64],
            }),
          };
    final result = exportCadPdf(d);
    expect(result.missingCharacters, isEmpty);
    expect(contentOf(result), isNot(contains('BT')));
    expect(contentOf(result), contains('10 20 m\n10 26 l\n16 26 l\nS'));
  });

  test('stacked text', () {
    final c = _export(
      const CadMText(
        CadEntityProps(),
        text: r'I\S1/2; I',
        position: CadVec3(10, 90),
        height: 6,
        style: 'S',
      ),
    );
    expect('3 Tr'.allMatches(c), hasLength(4));
  });
}
