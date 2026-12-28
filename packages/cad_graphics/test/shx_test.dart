// SHX fonts, compiled by shx_builder.dart. The same files were compared
// with ezdxf and @mlightcad/shx-parser when this was written.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'shx_builder.dart';

/// Glyph [data] draws in a font whose capitals are 1 unit high.
ShxGlyph _draw(List<int> data, [Map<int, List<int>> others = const {}]) =>
    ShxFont.parse(ShxBuilder.shapes({65: data, ...others}, above: 1))!
        .glyph(65)!;

Matcher _near(List<num> xy) => pairwiseCompare<num, num>(
  xy,
  (a, b) => (a - b).abs() < 1e-3,
  'is within 0.001 of',
);

List<double> _end(ShxGlyph g) =>
    Float64List.sublistView(g.strokes.last, g.strokes.last.length - 2);

CadDrawing _drawing(
  CadTextStyle style,
  Map<String, Uint8List> fonts, {
  List<CadEntity>? entities,
  CadCodePage? codePage,
}) => CadDrawing(
  textStyles: {style.name: style},
  modelSpace: entities,
  codePage: codePage,
)..fonts = fonts;

CadStrokeFace? _face(
  Map<String, Uint8List> fonts, {
  String font = '',
  String bigFont = '',
  CadCodePage? codePage,
}) => CadStrokeFonts.of(
  // What is read from a map of fonts is kept with it.
  _drawing(const CadTextStyle('S'), {...fonts}, codePage: codePage),
).face(font, bigFont);

void main() {
  group('shapes', () {
    test('vectors, pen and scale', () {
      final g = _draw([0x24, 0x11, 2, 0x20, 1, 3, 2, 0x20, 4, 4, 0x1C]);
      expect(g.strokes, hasLength(2));
      expect(g.strokes[0], _near([0, 0, 0, 2, 1, 2.5]));
      expect(g.strokes[1], _near([3, 2.5, 4, 2.5, 4, 0.5]));
      expect(g.advance, 4);
    });

    test('moves, and going back to a saved point', () {
      final g = _draw([5, 8, 3, -2, 6, 9, 1, 1, -4, 5, 0, 0, 6]);
      expect(g.strokes[0], _near([0, 0, 3, -2]));
      expect(g.strokes[1], _near([0, 0, 1, 1, -3, 6]));
    });

    test('octant arcs', () {
      // A quarter turn up from the right, then a circle back.
      expect(_end(_draw([10, 2, 0x02])), _near([-2, 2]));
      expect(_end(_draw([10, 2, 0x82])), _near([-2, -2]));
      final circle = _draw([10, 2, 0x20]);
      expect(_end(circle), _near([0, 0]));
      expect(circle.strokes.single.length, greaterThan(48));
    });

    test('fractional arcs', () {
      // Autodesk's example: 55 to 95 degrees with a radius of 3.
      List<double> between(double from, double to) => [
        3 * (math.cos(to) - math.cos(from)),
        3 * (math.sin(to) - math.sin(from)),
      ];
      const degree = 45 / 256 * math.pi / 180;
      expect(
        _end(_draw([11, 56, 28, 0, 3, 0x12])),
        _near(between((256 + 56) * degree, (512 + 28) * degree)),
      );
      expect(
        _end(_draw([11, 56, 28, 0, 3, 0x92])),
        _near(between((256 - 56) * degree, -28 * degree)),
      );
      // No end offset is the end of the last octant.
      expect(
        _end(_draw([11, 0, 0, 0, 3, 0x02])),
        _near(between(0, math.pi / 2)),
      );
      expect(_end(_draw([11, 0, 0, 1, 0, 0x02])), _near([-256, 256]));
    });

    test('bulges', () {
      final half = _draw([12, 0, 4, 127]);
      final s = half.strokes.single;
      expect(_end(half), _near([0, 4]));
      expect(s[s.length ~/ 4 * 2], closeTo(2, 0.02)); // To the right.
      final chain = _draw([13, 0, 4, -127, 4, 0, 0, 0, 0]);
      expect(chain.strokes.single.reduce(math.min), closeTo(-2, 0.01));
      expect(_end(chain), _near([4, 4]));
    });

    test('commands for vertical text are left out', () {
      final g = _draw([
        14, 8, 9, 9, 14, 0x44, 14, 7, 66, 14, 9, 1, 1, 0, 0, 14, 10, 1, 1, //
        14, 11, 0, 0, 0, 1, 1, 14, 12, 1, 1, 1, 14, 13, 1, 1, 1, 0, 0, 14, 3,
        2, 14, 5, 14, 6, 14, 2, 14, 1, 15, 0x10,
      ]);
      expect(g.strokes.single, _near([0, 0, 1, 0]));
    });

    test('other characters as parts', () {
      final g = _draw(
        [0x14, 7, 66, 0x10],
        {
          66: [2, 0x20, 1],
        },
      );
      expect(g.strokes.last, _near([2, 1, 3, 1]));
      // One that isn't there, and one that calls itself.
      expect(_draw([7, 99, 0x10]).advance, 1);
      expect(_draw([7, 65, 7, 65, 0x10]).advance.isFinite, isTrue);
    });

    test('capitals are 1 high', () {
      final font = ShxFont.parse(boxFont)!;
      expect(font.glyph(0x41)!.strokes.single, hasLength(10));
      expect(font.glyph(0x41)!.strokes.single[3], 1);
      expect(font.glyph(0x41)!.advance, 1);
      expect(font.glyph(0x80), isNull);
      expect(font.glyph(0), isNull);
    });
  });

  test('not fonts, and damaged ones', () {
    expect(ShxFont.parse(Uint8List(0)), isNull);
    expect(ShxFont.parse(Uint8List.fromList([0x1A])), isNull);
    Uint8List named(String s) =>
        Uint8List.fromList([...s.codeUnits, 13, 10, 0x1A]);
    expect(ShxFont.parse(named('AutoCAD-86 other 1.0')), isNull);
    expect(ShxFont.parse(named('AutoCAD-86 shapes 1.0')), isNull);
    for (final bytes in [
      boxFont,
      ShxBuilder.unifont({
        65: [0x64],
        66: [0x64],
      }),
      ShxBuilder.bigFont({
        0x8140: [0x64],
        0x8141: [0x64],
      }),
    ]) {
      for (var n = 0; n < bytes.length; n++) {
        ShxFont.parse(Uint8List.sublistView(bytes, 0, n))?.glyph(65);
      }
    }
    // Shapes for linetypes have no description of the font.
    expect(
      ShxFont.parse(
        ShxBuilder.shapes({
          65: [0x64],
        }, above: 0),
      ),
      isNull,
    );
    expect(ShxFont.parse(ShxBuilder.unifont({}, above: 0)), isNull);
    expect(ShxFont.parse(ShxBuilder.bigFont({}, above: 0)), isNull);
  });

  test('Unicode fonts', () {
    final bytes = ShxBuilder.unifont({
      65: [0x64],
      0x416: [0x64, 7, 0, 65],
      0x417: [7, 65, 0],
    });
    final font = ShxFont.parse(bytes)!;
    expect(font.isUnicode, isTrue);
    expect(font.glyph(0x416)!.strokes.single.last, 2);
    // The other byte order.
    expect(font.glyph(0x417)!.strokes.single.last, 1);
  });

  group('big fonts', () {
    test('however characters are named', () {
      final data = {
        0x8140: [0x84, 2, 0x80],
      };
      for (final name in <List<int>>[
        [],
        [0x81, 0x40],
      ]) {
        final f = ShxFont.parse(ShxBuilder.bigFont(data, nameOf: (_) => name))!;
        expect(f.isBigFont, isTrue);
        expect(f.glyph(0x8140)!.strokes.single.last, 1);
        expect(f.glyph(0x8140)!.advance, 1);
      }
    });

    test('names without an end, and no names', () {
      for (final name in <List<int>>[
        [],
        [0x81, 0x40],
      ]) {
        final f = ShxFont.parse(
          ShxBuilder.bigFont(
            {
              0x8140: [1, 0x84, 2, 0x80],
            },
            nameOf: (_) => name,
            endNames: false,
          ),
        )!;
        expect(f.glyph(0x8140)!.strokes.single.last, 1);
        expect(f.glyph(0x8140)!.advance, 1);
      }
    });

    test('characters put together from parts', () {
      final f = ShxFont.parse(
        ShxBuilder.bigFont(
          {
            1: [8, 16, 0],
            2: [2, 8, 18, 0],
            0x8140: [7, 0, 0, 1, 4, 8, 8, 16, 2, 8, 18, 0],
            0x8141: [7, 0, 0, 1, 0, 0, 16, 16, 7, 0, 0, 2, 0, 0, 16, 16],
            0x8142: [7, 0, 0, 1, 0, 0, 16, 16],
          },
          above: 16,
          width: 16,
        ),
      )!;
      final g = f.glyph(0x8140)!;
      expect(g.strokes.single, _near([0.25, 0.5, 0.75, 0.5]));
      expect(g.advance, 18 / 16);
      // A part can be the move to the next character, or it is missing.
      expect(f.glyph(0x8141)!.advance, 18 / 16);
      expect(f.glyph(0x8142)!.advance, 1);
    });

    test('parts in an ordinary big font take one size', () {
      final f = ShxFont.parse(
        ShxBuilder.bigFont({
          1: [0x80],
          0x8140: [7, 0, 0, 1, 2, 2, 4],
        }),
      )!;
      expect(f.glyph(0x8140)!.strokes.single, _near([0.25, 0.25, 0.75, 0.25]));
    });
  });

  group('faces', () {
    test('special characters', () {
      final face = _face({'a.shx': boxFont}, font: 'a.shx')!;
      expect(face.glyph(0xB0)!.advance, 0.5);
      expect(face.glyph(0xB1), isNull);
      // Plain ones stand in: a no-break space, a dash, a quote.
      expect(face.glyph(0xA0)!.strokes, isEmpty);
      expect(face.glyph(0x2013), same(face.glyph(0x2D)));
      expect(face.glyph(0x416), isNull);
      final unicode = _face({
        'a.shx': ShxBuilder.unifont({
          0xB0: [0x10],
          0x2205: [0x20],
          128: [0x30],
        }),
      }, font: 'a')!;
      expect(unicode.glyph(0xB0)!.advance, closeTo(1 / 6, 1e-9));
      expect(unicode.glyph(0x2300)!.advance, closeTo(2 / 6, 1e-9));
      expect(unicode.glyph(0xB1)!.advance, closeTo(3 / 6, 1e-9));
    });

    test("letters are numbered by the drawing's code page", () {
      final fonts = {
        'a.shx': ShxBuilder.shapes({
          0xC6: [0x60],
        }),
      };
      final cyrillic = CadCodePage.named('ansi1251');
      final face = _face(fonts, font: 'a.shx', codePage: cyrillic)!;
      expect(face.glyph(0x416)!.advance, 1); // Ж
      expect(_face(fonts, font: 'a.shx')!.glyph(0xC6)!.advance, 1); // Æ
    });

    test('big fonts by name or by code page', () {
      // 件 in the Chinese page, 表 in the Japanese one.
      final big = ShxBuilder.bigFont({
        0xBCFE: [0x80],
        0x955C: [0x80],
      });
      final fonts = {'gbcbig.shx': big, 'other.shx': big, 'a.shx': boxFont};
      final chinese = _face(fonts, font: 'a.shx', bigFont: 'gbcbig.shx')!;
      expect(chinese.glyph(0x4EF6), isNotNull);
      expect(chinese.glyph(0x41), isNotNull);
      expect(chinese.glyph(0x416), isNull);
      final other = _face(fonts, bigFont: 'other')!;
      expect(other.glyph(0x8868), isNotNull);
      expect(other.glyph(0x41), isNull);
      final page = CadCodePage.named('gb2312');
      expect(
        _face(fonts, bigFont: 'other', codePage: page)!.glyph(0x4EF6),
        isNotNull,
      );
      // Named the wrong way round, and by an MTEXT code.
      expect(
        _face(fonts, font: 'gbcbig', bigFont: 'a')!.glyph(0x41),
        isNotNull,
      );
      expect(_face(fonts, font: 'a,gbcbig')!.glyph(0x4EF6), isNotNull);
    });

    test('names', () {
      final fonts = {'romans.shx': boxFont, 'bad.shx': Uint8List(4)};
      for (final name in ['romans', r'C:\Fonts\ROMANS.SHX', '@romans.shx']) {
        expect(_face(fonts, font: name), isNotNull, reason: name);
      }
      expect(_face(fonts, font: 'romans')!.isStandIn, isFalse);
      for (final name in ['', 'romans.ttf', 'Arial', 'missing']) {
        expect(_face(fonts, font: name), isNull, reason: name);
      }
      for (final name in ['bad.shx', 'missing.shx', 'txt', 'ISOCP']) {
        expect(_face(fonts, font: name)!.isStandIn, isTrue, reason: name);
      }
      expect(resolveCadFont('romans,extfont').family, isNull);
    });

    test('pieces', () {
      final face = _face({'a.shx': boxFont}, font: 'a')!;
      final pieces = face.split('AЖ\u0001Б I');
      expect([for (final p in pieces) p.text], ['A', 'ЖБ', ' I']);
      expect([for (final p in pieces) p.isStroked], [true, false, true]);
      expect(pieces.last.width(2), closeTo(2 * (1 + 1 / 3), 1e-9));
      final lines = <Float64List>[];
      pieces.last.draw(lines.add, tracking: 2);
      expect(lines.single, _near([2, 0, 2, 1]));
      expect(face.widthOf('AIЖ'), closeTo(1 + 1 / 3 + 0.7, 1e-9));
    });
  });

  test('files a drawing asks for', () {
    final d = CadDrawing(
      textStyles: {
        for (final (i, (font, big)) in [
          ('romans.shx', 'GBCBIG.shx'),
          (r'fonts\txt', ''),
          ('arial.ttf', 'x.shx'),
        ].indexed)
          '$i': CadTextStyle('$i', font: font, bigFont: big),
      },
      modelSpace: [
        for (final text in [
          r'{\Fsimplex.shx,extfont|c0;a} {\fArial|b1;b} {\fisocp.shx|c0;c}',
          'plain',
          r'\Pplain',
          r'\Farial.ttf;d',
        ])
          CadMText(
            const CadEntityProps(),
            text: text,
            position: CadVec3.zero,
            height: 1,
            style: '1',
          ),
        const CadInsert(
          CadEntityProps(),
          block: 'B',
          position: CadVec3.zero,
          attributes: [
            CadAttribute(
              CadEntityProps(),
              tag: 'T',
              text: 'a',
              position: CadVec3.zero,
              height: 1,
              style: '0',
            ),
          ],
        ),
      ],
    );
    expect(shxFontFiles(d, inUse: true), {
      'simplex.shx',
      'isocp.shx',
      'romans.shx',
      'gbcbig.shx',
    });
    expect(shxFontFiles(d), {
      'romans.shx',
      'gbcbig.shx',
      'txt.shx',
      'simplex.shx',
      'extfont.shx',
      'isocp.shx',
    });
  });

  test('text in a drawing knows its fonts, size and lineweight', () {
    const props = CadEntityProps(lineweight: 50);
    final d = _drawing(
      const CadTextStyle('S', font: 'a.shx', bigFont: 'b.shx'),
      {'a.shx': boxFont},
      entities: const [
        CadText(
          props,
          text: 'AAIII',
          position: CadVec3.zero,
          height: 3,
          style: 'S',
        ),
        CadMText(
          props,
          text: r'AA{\S12/1;}I\PA',
          position: CadVec3.zero,
          height: 3,
          style: 'S',
        ),
      ],
    );
    final [a, b] = CadDisplayListBuilder(d)
        .buildModel()
        .primitives
        .cast<CadTextRun>();
    for (final t in [a, b, a.limitedTo(5)]) {
      expect(t.strokeFonts, same(CadStrokeFonts.of(d)));
      expect((t.bigFont, t.lineweight), ('b.shx', 50));
      expect(t.strokeFace(CadTextFormat.plain), isNotNull);
    }
    expect(a.bounds.maxX, closeTo(9, 1e-9));
    expect(b.bounds.maxX, closeTo((2 + 2 + 1 / 3) * 3, 1e-9));
  });
}
