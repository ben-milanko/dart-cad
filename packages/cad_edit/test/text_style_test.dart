import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();
const _arial = CadFontChoice('arialbd.ttf', typeface: 'Arial', bold: true);

void main() {
  test('a font goes into a style', () {
    const old = CadTextStyle(
      'S',
      font: 'txt.shx',
      bigFont: 'big.shx',
      height: 2,
    );
    final s = _arial.applyTo(old);
    expect(
      (s.name, s.font, s.typeface, s.bold),
      ('S', 'arialbd.ttf', 'Arial', true),
    );
    expect((s.bigFont, s.height), ('', 2));
    final shx = const CadFontChoice('romans.shx').applyTo(old);
    expect(
      (shx.font, shx.typeface, shx.bigFont),
      ('romans.shx', '', 'big.shx'),
    );
  });

  test('styles are found in any case', () {
    final d = CadDrawing(textStyles: {'Notes': const CadTextStyle('Notes')});
    expect(textStyleNamed(d, 'Notes')?.name, 'Notes');
    expect(textStyleNamed(d, 'NOTES')?.name, 'Notes');
    expect(textStyleNamed(d, 'Other'), isNull);
  });

  test('a style in a font is one there is, or a new one', () {
    const like = CadTextStyle('Standard', font: 'txt.shx', widthFactor: 0.8);
    final d = CadDrawing(textStyles: {'Standard': like});
    String name(CadFontChoice f) => textStyleInFont(d, f, like: like).name;
    expect(name(const CadFontChoice('TXT.shx')), 'Standard');
    expect(name(_arial), 'Arial Bold');
    expect(name(const CadFontChoice('romans.shx')), 'romans');
    expect(
      name(const CadFontChoice('a.ttf', typeface: '|', italic: true)),
      'Italic',
    );
    expect(name(const CadFontChoice('a.ttf', typeface: '|')), 'Style');
    // Of another width: not the same, and its name is taken.
    d.textStyles['Arial Bold'] = _arial.applyTo(
      const CadTextStyle('Arial Bold'),
    );
    final second = textStyleInFont(d, _arial, like: like);
    expect((second.name, second.widthFactor), ('Arial Bold 2', 0.8));
    d.textStyles[second.name] = second;
    expect(name(_arial), 'Arial Bold 2');
  });

  test('text takes a style with its width and slant', () {
    const style = CadTextStyle('S', widthFactor: 0.7, oblique: 0.2);
    final t = withTextStyle(
      const CadText(_p, text: 'a', position: CadVec3.zero, height: 1),
      style,
    ) as CadText;
    expect((t.style, t.widthFactor, t.oblique), ('S', 0.7, 0.2));
    const m = CadMText(
      _p,
      text: r'{\fArial|b1;a}\\fine;',
      position: CadVec3.zero,
      height: 1,
      width: 9,
    );
    final kept = withTextStyle(m, style) as CadMText;
    expect((kept.style, kept.text, kept.width), ('S', m.text, 9));
    final plain = withTextStyle(m, style, plain: true) as CadMText;
    expect(plain.text, r'{a}\\fine;');
    const p = CadPoint(_p, position: CadVec3.zero);
    expect(withTextStyle(p, style), same(p));
  });

  test('a paragraph with some fields replaced', () {
    const m = CadMText(_p, text: 'a', position: CadVec3(1, 2), height: 3);
    final n = copyMText(m, text: 'b', height: 4, width: 5, style: 'S');
    expect((n.text, n.height, n.width, n.style), ('b', 4, 5, 'S'));
    expect(n.position, m.position);
    expect(copyMText(m).text, 'a');
  });

  test('styles are set as one step that can be undone', () {
    final d = CadDrawing(textStyles: {'Notes': const CadTextStyle('Notes')});
    final s = CadEditSession(d)..setTextStyles(const []);
    expect(s.canUndo, isFalse);
    s.setTextStyles(const [
      CadTextStyle('NOTES', font: 'a.ttf'),
      CadTextStyle('New'),
    ]);
    expect(d.textStyles.keys, ['Notes', 'New']);
    expect(d.textStyles['Notes']!.font, 'a.ttf');
    expect(d.textStyles['Notes']!.name, 'Notes');
    s.undo();
    expect(d.textStyles.keys, ['Notes']);
    expect(d.textStyles['Notes']!.font, '');
    s.redo();
    expect(d.textStyles, hasLength(2));
  });
}
