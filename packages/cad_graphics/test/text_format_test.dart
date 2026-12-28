// MTEXT and TEXT formatting, font names, and how the builder carries them.
import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

/// Colours come back as `index` or `0x1RRGGBB`, ByLayer -10, ByBlock -20.
int _color(CadColor c) => switch (c) {
  CadIndexColor(:final index) => index,
  CadTrueColor(:final rgb) => 0x1000000 | rgb,
  CadByLayer() => -10,
  CadByBlock() => -20,
};

List<CadTextPiece> _pieces(String s, {double height = 1, double width = 1}) =>
    parseMText(
      s,
      height: height,
      widthFactor: width,
      resolveColor: _color,
    ).single.pieces;

CadTextFormat _format(String s, {double height = 1, double width = 1}) =>
    _pieces(s, height: height, width: width).last.format;

CadParagraphFormat _paragraph(String s) => parseMText(s).last.format;

CadTextStack _stack(String s) => _pieces(s).single as CadTextStack;

CadTextRun _build(CadEntity e, {CadTextStyle? style}) =>
    CadDisplayListBuilder(
          CadDrawing(
            format: CadFormat.values.first,
            modelSpace: [e],
            layers: {'L': CadLayer('L', color: const CadIndexColor(3))},
            textStyles: {'S': ?style},
          ),
        ).buildModel().primitives.single
        as CadTextRun;

CadMText _mtext(String s, {double height = 2, double width = 0}) => CadMText(
  const CadEntityProps(layer: 'L'),
  text: s,
  position: CadVec3.zero,
  height: height,
  width: width,
  style: 'S',
);

void main() {
  group('MTEXT characters', () {
    test('formatting is scoped to its group', () {
      expect(_pieces(r'a{\C1;b{\Lc}d}e'), [
        const CadTextSpan('a'),
        const CadTextSpan('b', CadTextFormat(color: 1)),
        const CadTextSpan('c', CadTextFormat(color: 1, underline: true)),
        const CadTextSpan('d', CadTextFormat(color: 1)),
        const CadTextSpan('e'),
      ]);
      expect(_pieces('a}b'), [const CadTextSpan('ab')]);
    });

    test('colours', () {
      expect(_format(r'\C1;x').color, 1);
      expect(_format(r'\C0;x').color, -20);
      expect(_format(r'\C256;x').color, -10);
      expect(_format(r'\C999;x').color, isNull);
      expect(_format(r'\c255;x').color, 0x1FF0000); // stored as BGR
      expect(_format(r'\c16711680;x').color, 0x10000FF);
      expect(plainMText(r'\C-1;x'), '-1;x');
      expect(plainMText('\\C${'9' * 30};x'), 'x');
      expect(parseMText(r'\C1;x').single.isPlain, isTrue); // no resolver
    });

    test('fonts', () {
      final f = _format(r'\fArial|b1|i1|c0|p34;x');
      expect((f.font, f.bold, f.italic), ('Arial', true, true));
      expect(_format(r'\Fromans.shx;x').font, 'romans.shx');
      expect(_format(r'\fArial;\f|b1;x').font, 'Arial');
    });

    test('sizes, widths, tracking and slant', () {
      expect(_format(r'\H5;x', height: 2.5).heightScale, 2);
      expect(_format(r'\H.5x;\H.5x;x').heightScale, 0.25);
      expect(_format(r'\H-1;\H0x;x').heightScale, 1);
      expect(_format(r'\H1;x', height: 0).heightScale, 1);
      expect(_format(r'\W0.8;x', width: 0.8).widthFactor, 1);
      expect(_format(r'\W0.8x;x', width: 0.8).widthFactor, 0.8);
      expect(_format(r'\W-1;x').widthFactor, 1);
      expect(_format(r'\T2;\T1.5x;\T-1;x').tracking, 3);
      expect(_format(r'\Q30;x').oblique, closeTo(math.pi / 6, 1e-9));
      expect(_format(r'\Q90;x').oblique, 0);
      expect(plainMText(r'\Hx'), 'x');
    });

    test('lines on and off', () {
      final f = _format(r'\L\O\Kx');
      expect((f.underline, f.overline, f.strike), (true, true, true));
      expect(_format(r'\L\O\K\l\o\kx'), CadTextFormat.plain);
    });

    test('caret codes', () {
      expect(plainMText('a^Ib^Jc^Md^ e^f^'), 'a\tb\ncd^e^f^');
      expect(plainMText('a\nb'), 'a\nb');
    });
  });

  group('stacks', () {
    test('kinds', () {
      expect(_stack(r'\S1/2;'), const CadTextStack('1', '2'));
      expect(
        _stack(r'\S1#2;'),
        const CadTextStack('1', '2', kind: CadStackKind.diagonal),
      );
      expect(
        _stack(r'\S+0.1^ -0.2;'),
        const CadTextStack('+0.1', '-0.2', kind: CadStackKind.tolerance),
      );
      expect(_stack(r'\S1/2/3;').lower, '2/3');
      expect(_stack(r'\S%%c1\/2\;3;').upper, '⌀1/2;3');
    });

    test('superscripts and subscripts have one half', () {
      expect(plainMText(r'm\S2^ ;'), 'm2');
      expect(plainMText(r'H\S^ 2;O'), 'H2O');
    });

    test('alignment', () {
      expect(_stack(r'\A1;\S1/2;').align, CadStackAlign.center);
      expect(_stack(r'\A2;\S1/2;').align, CadStackAlign.top);
      expect(_stack(r'\A7;\S1/2;').align, CadStackAlign.bottom);
      expect(plainMText(r'\AX'), 'X');
      final after = _pieces(r'{\A1;}\S1/2;').single as CadTextStack;
      expect(after.align, CadStackAlign.bottom);
    });
  });

  group('paragraphs', () {
    test('indents, alignment and tabs', () {
      expect(
        _paragraph(r'\pxi-3,l4,r1,qc,t4,c8,r12,16;x'),
        const CadParagraphFormat(
          firstLine: -3,
          left: 4,
          right: 1,
          align: CadParagraphAlign.center,
          tabs: [4, 8, 12, 16],
        ),
      );
      for (final (code, align) in [
        ('l', CadParagraphAlign.left),
        ('r', CadParagraphAlign.right),
        ('j', CadParagraphAlign.justify),
        ('d', CadParagraphAlign.justify),
        ('*', null),
      ]) {
        expect(_paragraph('\\pxq$code;x').align, align);
      }
    });

    test('settings carry on until changed', () {
      expect(_paragraph(r'\pl2;a\Pb').left, 2);
      expect(_paragraph(r'\pl2,t3;a\P\pl*,t*,,z1;b'), CadParagraphFormat.plain);
    });
  });

  test('values compare by content', () {
    final a = parseMText(r'{\C1;a}\S1/2;', resolveColor: _color);
    final b = parseMText(r'{\C1;a}\S1/2;', resolveColor: _color);
    expect(a, b);
    expect(a.single.hashCode, b.single.hashCode);
    expect(a.single == parseMText('a').single, isFalse);
    expect(parseMText('ab').single == parseMText('ac').single, isFalse);
  });

  test('TEXT toggles become spans', () {
    expect(parseText('a%%ub%%u%%oc%%o%%kd'), [
      const CadTextSpan('a'),
      const CadTextSpan('b', CadTextFormat(underline: true)),
      const CadTextSpan('c', CadTextFormat(overline: true)),
      const CadTextSpan('d', CadTextFormat(strike: true)),
    ]);
  });

  group('font names', () {
    test('files map to families and faces', () {
      final f = resolveCadFont(r'C:\Windows\Fonts\ARIALBI.TTF');
      expect((f.family, f.bold, f.italic), ('Arial', true, true));
      expect(f.fallback, contains('Liberation Sans'));
      expect(resolveCadFont('arialn.ttf').condensed, isTrue);
      expect(resolveCadFont('Isocpeur.ttf').family, 'Isocpeur');
      expect(resolveCadFont('@SimSun').family, 'SimSun');
      expect(resolveCadFont('Gothic').family, 'Gothic'); // a name, not a file
    });

    test('a family can say which face it is', () {
      final f = resolveCadFont('Arial Narrow|b1|i0');
      expect((f.family, f.bold, f.italic), ('Arial Narrow', true, false));
      expect(f.condensed, isTrue);
      expect(f.fallback, isNotEmpty);
      // Not a file, whatever it is called.
      expect(resolveCadFont('Simplex|b0|i1').family, 'Simplex');
      expect(resolveCadFont('Simplex|b0|i1').italic, isTrue);
    });

    test('outline fonts of a drawing', () {
      CadMText text(String t) => CadMText(
        const CadEntityProps(),
        text: t,
        position: CadVec3.zero,
        height: 1,
      );
      final d = CadDrawing(
        textStyles: {
          'A': const CadTextStyle('A', font: 'romans.shx'),
          'B': const CadTextStyle('B', font: 'txt'),
          'C': const CadTextStyle('C', font: 'arialbd.ttf'),
          'D': const CadTextStyle('D', font: 'x.ttf', typeface: 'Corbel'),
          'E': const CadTextStyle('E'),
          'F': const CadTextStyle('F', font: 'own.shx'),
        },
        modelSpace: [text(r'{\fTahoma|b0|i0;a}\Fgdt.shx;b'), text('plain')],
        blocks: {
          'B': CadBlock('B', entities: [text(r'\fVerdana;c')]),
        },
      );
      expect(outlineFontsOf(d), {'Arial', 'Corbel', 'Tahoma', 'Verdana'});
    });

    test('stroked fonts use the default or a lookalike', () {
      for (final n in ['', 'txt', 'romans.shx', 'custom.shx', 'Simplex']) {
        expect(resolveCadFont(n).family, isNull, reason: n);
      }
      expect(resolveCadFont('romanc.shx').family, 'Times New Roman');
      expect(resolveCadFont('italict').italic, isTrue);
    });
  });

  group('builder', () {
    test('plain MTEXT carries no paragraphs', () {
      expect(_build(_mtext(r'\A1;12.5\Px')).paragraphs, isNull);
    });

    test('MTEXT formatting is resolved against the drawing', () {
      final t = _build(
        _mtext(r'{\H4;\W0.4;\C256;a}\Pb'),
        style: const CadTextStyle('S', widthFactor: 0.8, oblique: 0.1),
      );
      expect(t.text, 'a\nb');
      expect(t.widthFactor, 0.8);
      expect(t.paragraphs, hasLength(2));
      final f = t.paragraphs!.first.pieces.single.format;
      expect(f.color, const CadIndexColor(3).rgb);
      expect((f.heightScale, f.widthFactor, f.oblique), (2, 0.5, 0.1));
      final bad = _build(
        _mtext('x'),
        style: const CadTextStyle('S', widthFactor: -1),
      );
      expect(bad.widthFactor, 1);
    });

    test('underlined TEXT carries its line', () {
      final t = _build(
        const CadText(
          CadEntityProps(layer: 'L'),
          text: '%%uTITLE',
          position: CadVec3.zero,
          height: 1,
        ),
      );
      expect(t.text, 'TITLE');
      expect(t.paragraphs!.single.pieces.single.format.underline, isTrue);
    });

    test('the biggest size and glyph width are known', () {
      expect(_build(_mtext('a')).maxScale, (1, 1));
      expect(_build(_mtext(r'\H2x;a\W3;b')).maxScale, (2, 6));
    });

    test('bounds follow the formatted size', () {
      final plain = _build(_mtext('abcd')).bounds;
      final big = _build(_mtext(r'\H2x;abcd')).bounds;
      expect(big.width, closeTo(plain.width * 2, 1e-9));
      expect(big.height, closeTo(plain.height * 2, 1e-9));
      final stack = _build(_mtext(r'\S12/3;')).bounds;
      expect(stack.width, closeTo(plain.width / 2, 1e-9));
      expect(stack.height, greaterThan(plain.height));
      final diagonal = _build(_mtext(r'\S12#3;\P')).bounds;
      expect(diagonal.width, closeTo(plain.width, 1e-9));
    });

    test('formatting survives a viewport', () {
      final drawing = CadDrawing(
        format: CadFormat.values.first,
        modelSpace: [_mtext(r'{\C1;a}b')],
        blocks: {
          'PS': CadBlock(
            'PS',
            entities: [
              for (var i = 0; i < 2; i++)
                const CadViewport(
                  CadEntityProps(),
                  center: CadVec3(50, 50),
                  width: 100,
                  height: 100,
                  viewCenter: CadVec3.zero,
                  viewHeight: 50,
                ),
            ],
          ),
        },
      );
      final list = CadDisplayListBuilder(drawing)
          .buildLayout(const CadLayout('Sheet', block: 'PS'));
      final clip = list.primitives.first as CadClipGroup;
      final t = clip.children.single as CadTextRun;
      expect(t.height, 4);
      expect(t.paragraphs!.single.pieces.first.format.color, 0xFF0000);
    });
  });
}
