// The typeface of text styles, which AutoCAD keeps in extended data.
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'snippet.dart';

void main() {
  test('a typeface comes back, with its face', () {
    const styles = [
      CadTextStyle(
        'Title',
        font: 'corbelb.ttf',
        typeface: 'Corbel Ä',
        bold: true,
      ),
      CadTextStyle('Note', font: 'x.ttf', typeface: 'X', italic: true),
      CadTextStyle('Plain', font: 'arial.ttf'),
      CadTextStyle('Lines', font: 'romans.shx'),
    ];
    final back = readDxf(
      encodeDxf(CadDrawing(textStyles: {for (final s in styles) s.name: s})),
    ).textStyles;
    for (final s in styles) {
      final b = back[s.name]!;
      expect(
        (b.font, b.typeface, b.bold, b.italic),
        (s.font, s.typeface, s.bold, s.italic),
        reason: s.name,
      );
    }
  });

  test('an SHX font has none, whatever is left beside it', () {
    final d = readDxf(
      dxf('''
0 SECTION
2 TABLES
0 TABLE
2 STYLE
0 STYLE
2 S
3 txt.shx
1001 ACAD
1000 Arial
1071 33554432
0 ENDTAB
0 ENDSEC
0 EOF
'''),
    );
    final s = d.textStyles['S']!;
    expect((s.typeface, s.bold), ('', false));
  });
}
