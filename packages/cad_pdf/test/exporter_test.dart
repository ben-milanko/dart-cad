import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:pdf_document/pdf_document.dart';
import 'package:test/test.dart';

import 'support.dart';

CadEntityProps on(
  String layer, {
  CadColor color = CadColor.byLayer,
  int lineweight = CadLineweight.byLayer,
}) => CadEntityProps(layer: layer, color: color, lineweight: lineweight);

/// Content of the only page of [entities] on a 100 point sheet.
String draw(
  List<CadEntity> entities, {
  CadPdfOptions options = const CadPdfOptions(),
  Map<String, CadLayer>? layers,
  List<CadEntity>? model,
}) => contentOf(
  exportCadPdf(
    sheet(entities, layers: layers, model: model),
    options: options,
  ),
);

CadHatch solid(List<(double, double)> ring, {CadColor? color}) => CadHatch(
  CadEntityProps(color: color ?? CadColor.byLayer),
  solid: true,
  loops: [
    [for (final (x, y) in ring) CadPolylineVertex(x, y)],
  ],
);

void main() {
  group('document', () {
    test('page size, title and scale', () {
      final r = exportCadPdf(
        sheet([line(0, 0, 10, 10)], size: 200),
        options: const CadPdfOptions(title: 'Plan – é'),
      );
      final doc = PdfDocument.open(r.bytes);
      expect(doc.pageCount, 1);
      expect(doc.page(0).mediaBox.width, closeTo(200, 1e-3));
      final page = r.pages.single;
      expect(page.layout!.name, 'Sheet');
      expect(page.width, closeTo(200 * 25.4 / 72, 1e-9));
      expect(page.height, page.width);
      expect(page.unitsPerMm, 72 / 25.4);
      expect(r.missingCharacters, isEmpty);
      expect(latin1.decode(r.bytes), contains('/Title'));
    });

    test('a page for each layout with something on it', () {
      final d = CadDrawing(
        modelSpace: [line(0, 0, 1, 1)],
        blocks: {
          'A': CadBlock('A', entities: [line(0, 0, 297, 210)]),
          'B': CadBlock('B'),
          'C': CadBlock('C', entities: [line(0, 0, 210, 297)]),
        },
        layouts: const [
          CadLayout('1', block: 'A', unitsPerMm: 1),
          CadLayout('2', block: 'B', unitsPerMm: 1),
          CadLayout('3', block: 'C', unitsPerMm: 1),
        ],
      );
      final r = exportCadPdf(d);
      expect(r.pages.map((p) => p.layout?.name), ['1', '3']);
      expect(r.pages.map((p) => p.width), [297, 210]);
      expect(PdfDocument.open(r.bytes).pageCount, 2);
      final picked = exportCadPdf(d, sheets: [null, d.layouts.last]);
      expect(picked.pages.map((p) => p.layout?.name), [null, '3']);
    });

    test('leaves hidden objects out, also in viewports', () {
      final gone = line(1, 2, 3, 4), kept = line(5, 6, 7, 8);
      final d = CadDrawing(modelSpace: [gone, kept]);
      final r = exportCadPdf(d, options: CadPdfOptions(hidden: {gone}));
      expect('l\n'.allMatches(contentOf(r)), hasLength(1));
      final all = exportCadPdf(d);
      expect('l\n'.allMatches(contentOf(all)), hasLength(2));
    });

    test('model space, on A3, when no layout has anything on it', () {
      final r = exportCadPdf(CadDrawing(modelSpace: [line(5, 5, 45, 25)]));
      expect(r.pages.single.layout, isNull);
      expect((r.pages.single.width, r.pages.single.height), (420, 297));
      expect(r.pages.single.unitsPerMm, 0.1);
      expect(contentOf(r), contains('28.346 137.48 m\n1162.205 704.409 l'));
    });

    test('model space at a scale, and part of it', () {
      final d = CadDrawing(
        modelSpace: [line(0, 0, 10000, 0), line(0, 0, 0, 5000)],
        blocks: {
          'P': CadBlock('P', entities: [line(0, 0, 100, 100)]),
        },
        layouts: const [CadLayout('1', block: 'P', unitsPerMm: 1)],
      );
      CadPdfPage model(CadPdfOptions options) {
        final r = exportCadPdf(
          d,
          sheets: [null, d.layouts.single],
          options: options,
        );
        // Layouts keep their own.
        expect(r.pages.last.cutOff, isFalse);
        return r.pages.first;
      }

      final fits = model(
        const CadPdfOptions(paper: CadPaper.a4, modelUnitsPerMm: 50),
      );
      expect((fits.unitsPerMm, fits.cutOff), (50, false));
      final cut = model(
        const CadPdfOptions(paper: CadPaper.a4, modelUnitsPerMm: 20),
      );
      expect((cut.unitsPerMm, cut.cutOff), (20, true));
      final area = CadBounds()
        ..add(0, 0)
        ..add(2000, 1000);
      final part = CadPdfOptions(
        paper: CadPaper.a4,
        modelUnitsPerMm: 20,
        modelArea: area,
      );
      expect(model(part).cutOff, isFalse);
      expect(
        contentOf(exportCadPdf(d, sheets: [null], options: part)),
        contains(RegExp(r'283\.465 141\.732 re W n')),
      );
    });

    test('an empty drawing is a blank page', () {
      expect(contentOf(exportCadPdf(CadDrawing())), '1 J 1 j\n');
    });
  });

  group('lines', () {
    test('share a path while colour and width stay the same', () {
      expect(
        draw([line(0, 0, 10.5, 10), line(5, 5, 5, -0.25), line(1, 2, 1, 2)]),
        '1 J 1 j\n'
        '0 0 0 RG\n'
        '0.709 w\n'
        '0 0 m\n10.5 10 l\n'
        '5 5 m\n5 -0.25 l\n'
        // Goes nowhere: a dot.
        '1 2 m\n1 2 l\n'
        'S\n',
      );
    });

    test('lineweights', () {
      String width(int lw, [CadPdfOptions options = const CadPdfOptions()]) {
        final c = draw([
          line(0, 0, 9, 9, on('0', lineweight: lw)),
        ], options: options);
        return RegExp(r'(\S+) w').firstMatch(c)![1]!;
      }

      expect(width(100), '2.835');
      expect(width(CadLineweight.byDefault), '0.709');
      expect(width(0), '0.142');
      const own = CadPdfOptions(defaultLineweight: 50, minLineweight: 20);
      expect(width(CadLineweight.byDefault, own), '1.417');
      expect(width(0, own), '0.567');
    });

    test('closed shapes close, and points too fine to see are left out', () {
      final c = draw([
        const CadPolyline(
          plain,
          vertices: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(0.0001, 0),
            CadPolylineVertex(10, 0),
            CadPolylineVertex(10, 10),
          ],
          closed: true,
        ),
      ]);
      expect(c, contains('0 0 m\n10 0 l\n10 10 l\nh\nS'));
    });

    test('circles, bulges and curved hatches are true curves', () {
      const circle = CadCircle(plain, center: CadVec3(50, 50), radius: 10);
      final c = draw([circle]);
      expect(c, contains('60 50 m\n60 52.652 58.946 55.196 57.071 57.071 c\n'));
      expect(' c\n'.allMatches(c), hasLength(8));
      expect(c, isNot(contains(' l\n')));
      const vertices = [
        CadPolylineVertex(10, 10, bulge: 1),
        CadPolylineVertex(30, 10),
        CadPolylineVertex(30, 40),
      ];
      final p = draw([
        const CadPolyline(plain, vertices: vertices, closed: true),
      ]);
      expect(' c\n'.allMatches(p), hasLength(4));
      expect(p, contains(' 30 10 c\n30 40 l\n10 10 l\nh\nS'));
      final h = draw([
        const CadHatch(plain, solid: true, loops: [vertices]),
      ]);
      expect(' c\n'.allMatches(h), hasLength(4));
      expect(h, contains('h\nf*'));
    });

    test('dashes', () {
      final d = CadDrawing(
        linetypes: {
          'D': const CadLinetype('D', pattern: [4, -2]),
        },
        blocks: {
          'P': CadBlock(
            'P',
            entities: [
              line(
                0,
                0,
                297,
                210,
                const CadEntityProps(linetype: CadLinetypeRef.named('D')),
              ),
            ],
          ),
        },
        layouts: const [CadLayout('1', block: 'P', unitsPerMm: 1)],
      );
      final c = contentOf(exportCadPdf(d));
      // 364 mm at 6 mm a dash, in one path.
      expect(' m\n'.allMatches(c), hasLength(61));
      expect('S\n'.allMatches(c), hasLength(1));
    });

    test('damaged coordinates are skipped', () {
      final c = draw([
        const CadPolyline(
          plain,
          vertices: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(double.nan, 0),
            CadPolylineVertex(10, 0),
          ],
        ),
        line(double.nan, 0, double.nan, 1),
      ]);
      expect(c, contains('0 0 m\n10 0 l\nS'));
      expect(c, isNot(contains('NaN')));
    });

    test('very long paths are split', () {
      final c = draw([
        for (var i = 0; i < 4500; i++) line(0, i / 100, 50, i / 100),
      ]);
      expect('S\n'.allMatches(c), hasLength(2));
    });

    test('what is off the page is left out', () {
      expect(draw([line(200, 200, 300, 300)]), '1 J 1 j\n');
    });
  });

  group('colours', () {
    final entities = [
      line(0, 0, 1, 1, on('0', color: const CadTrueColor(0xFF0000))),
      line(0, 0, 1, 1, on('0', color: const CadTrueColor(0xFFFFFF))),
      line(0, 0, 1, 1, on('0', color: const CadIndexColor(7))),
    ];
    List<String> strokes(CadPdfColors colors) => [
      for (final m in RegExp(
        '(.*) RG',
      ).allMatches(draw(entities, options: CadPdfOptions(colors: colors))))
        m[1]!,
    ];

    test('as drawn, with white-or-black as black', () {
      expect(strokes(CadPdfColors.color), ['1 0 0', '1 1 1', '0 0 0']);
    });

    test('grey, and black', () {
      expect(strokes(CadPdfColors.grayscale), [
        '0.298 0.298 0.298',
        '1 1 1',
        '0 0 0',
      ]);
      expect(strokes(CadPdfColors.monochrome), ['0 0 0', '1 1 1', '0 0 0']);
    });
  });

  test('layers that do not plot, and dimension points, never show', () {
    final entities = [
      line(1, 0, 1, 9, on('On')),
      line(2, 0, 2, 9, on('Off')),
      line(3, 0, 3, 9, on('NoPlot')),
      line(4, 0, 4, 9, on('Defpoints')),
      line(5, 0, 5, 9, on('Unlisted')),
    ];
    const layers = {
      'On': CadLayer('On'),
      'Off': CadLayer('Off', on: false),
      'NoPlot': CadLayer('NoPlot', plottable: false),
    };
    List<String> shown(bool Function(String)? visible) => [
      for (final m in RegExp(r'(\d) 0 m').allMatches(
        draw(
          entities,
          layers: layers,
          options: CadPdfOptions(isLayerVisible: visible),
        ),
      ))
        m[1]!,
    ];
    expect(shown(null), ['1', '5']);
    expect(shown((l) => l != 'On'), ['2', '5']);
  });

  group('fills', () {
    test('quads wind one way in a single path', () {
      final c = draw([
        solid([(0, 0), (10, 0), (10, 10), (0, 10)]),
        solid([(10, 0), (20, 0), (20, 10), (10, 10)]),
        solid([(20, 0), (20, 10), (30, 10), (30, 0)]),
      ]);
      expect('f\n'.allMatches(c), hasLength(1));
      expect(c, contains('0 0 0 rg'));
      expect(c, contains('20 0 m\n30 0 l\n30 10 l\n20 10 l\nh\n'));
    });

    test('objects are as solid as their opacity', () {
      final c = draw([
        const CadLine(
          CadEntityProps(opacity: 51),
          start: CadVec3.zero,
          end: CadVec3(9, 9),
        ),
        line(0, 0, 9, 9),
      ]);
      expect(c.indexOf('/G51 gs'), lessThan(c.indexOf('S\n')));
      expect(c.indexOf('/G255 gs'), greaterThan(c.indexOf('S\n')));
    });

    test('masks are white, whatever the colours', () {
      const square = [
        CadVec3(10, 10),
        CadVec3(20, 10),
        CadVec3(20, 20),
        CadVec3(10, 20),
      ];
      for (final colors in CadPdfColors.values) {
        final s = draw([
          line(0, 15, 30, 15),
          const CadWipeout(plain, boundary: square, frame: false),
        ], options: CadPdfOptions(colors: colors));
        expect(s, contains('1 1 1 rg'));
        expect(s, isNot(contains('/G64 gs')));
        expect(s.indexOf('1 1 1 rg'), greaterThan(s.indexOf('S')));
      }
    });

    test('endless lines cross the page from wherever they start', () {
      const ray = CadRay(
        plain,
        start: CadVec3(-50, 40),
        direction: CadVec3(1, 0),
      );
      final s = draw([line(10, 10, 20, 20), ray]);
      expect(s, contains('-50 40 m'));
      // Alone, there is still a page.
      final alone = exportCadPdf(CadDrawing(modelSpace: [ray]));
      expect(alone.pages, hasLength(1));
    });

    test('holes use the even-odd rule', () {
      List<CadPolylineVertex> square(double a, double b) => [
        CadPolylineVertex(a, a),
        CadPolylineVertex(b, a),
        CadPolylineVertex(b, b),
        CadPolylineVertex(a, b),
      ];
      final c = draw([
        CadHatch(plain, solid: true, loops: [square(0, 30), square(10, 20)]),
      ]);
      expect('h\n'.allMatches(c), hasLength(2));
      expect(c, contains('f*\n'));
    });

    test('hatches too dense to draw are faint, and only they are', () {
      final c = draw([
        const CadHatch(
          plain,
          loops: [
            [
              CadPolylineVertex(0, 0),
              CadPolylineVertex(9, 0),
              CadPolylineVertex(9, 9),
            ],
          ],
        ),
        line(0, 0, 9, 9),
      ]);
      expect(c.indexOf('/G64 gs'), lessThan(c.indexOf('f\n')));
      expect(c.indexOf('/G255 gs'), greaterThan(c.indexOf('f\n')));
    });
  });

  group('viewports', () {
    CadViewport window(double x, {double viewX = 0}) => CadViewport(
      plain,
      center: CadVec3(x, 50),
      width: 20,
      height: 20,
      viewCenter: CadVec3(viewX, 0),
      viewHeight: 200,
    );

    test('clip to their window, and drop what it does not show', () {
      final c = draw(
        [window(20), window(60, viewX: 1000), line(0, 0, 9, 9)],
        model: [line(-50, 0, 50, 0), line(1000, -50, 1000, 50)],
      );
      expect(c, contains('q\n10 40 m\n30 40 l\n30 60 l\n10 60 l\nh\nW n\n'));
      // Each window shows one line: 1:10.
      expect('15 50 m\n25 50 l\nS\nQ\n'.allMatches(c), hasLength(1));
      expect('60 45 m\n60 55 l\nS\nQ\n'.allMatches(c), hasLength(1));
      // Q puts the colour back too, so it is set again after the first.
      expect('0 0 0 RG'.allMatches(c), hasLength(2));
      // The border of the first, which plots with its layer.
      expect(c, contains('10 40 m\n30 40 l\n30 60 l\n10 60 l\n'));
    });
  });

  group('text', () {
    CadText text(
      String s, {
      double rotation = 0,
      double height = 10 * cadCapHeight,
      String style = 'Standard',
      double widthFactor = 1,
      CadTextHAlign hAlign = CadTextHAlign.left,
      CadVec3? alignPoint,
      double x = 10,
    }) => CadText(
      plain,
      text: s,
      position: CadVec3(x, 20),
      height: height,
      rotation: rotation,
      style: style,
      widthFactor: widthFactor,
      hAlign: hAlign,
      alignPoint: alignPoint,
    );

    test('is real text, at its size and place', () {
      final c = draw([text(r'A(1)\')]);
      expect(
        c,
        contains(
          '0 0 0 rg\nBT\n/S0 10 Tf\n1 0 0 1 10 20 Tm\n'
          r'(A\(1\)\\) Tj'
          '\nET\n',
        ),
      );
    });

    test('turned, and stretched', () {
      expect(
        draw([text('A', rotation: 0.5, widthFactor: 2)]),
        contains('1.755165 0.958851 -0.479426 0.877583 10 20 Tm'),
      );
      // AA is 1.334 em; fitted to 26.68 points at 10 points high.
      expect(
        draw([
          text(
            'AA',
            hAlign: CadTextHAlign.fit,
            alignPoint: const CadVec3(36.68, 20),
          ),
        ]),
        contains('2 0 0 1 10 20 Tm'),
      );
    });

    test('underlined and spaced out', () {
      final c = draw([
        const CadMText(
          plain,
          text: r'\L\T2;ab',
          position: CadVec3(10, 50),
          height: 10 * cadCapHeight,
        ),
      ]);
      expect(c, contains('0 J\n10 '));
      expect(c, contains('S 1 J\n'));
      expect(c, contains('6 Tc\n'));
      expect(c, contains('0 Tc\n'));
    });

    test('without a size or a place is skipped', () {
      final c = draw([
        text('A', height: 0),
        text('A', x: double.nan),
        text('A', rotation: double.nan),
      ]);
      expect(c, isNot(contains('BT')));
    });

    test('standard fonts by what the drawing asks for', () {
      final d = sheet(
        [
          for (final (i, s) in ['a', 'b', 'c', 'd'].indexed)
            text('x', style: s, x: 10.0 * i),
        ],
        textStyles: {
          'a': const CadTextStyle('a', font: 'timesbi.ttf'),
          'b': const CadTextStyle('b', font: 'consola.ttf'),
          'c': const CadTextStyle('c', font: 'arialn.ttf'),
          'd': const CadTextStyle('d', font: 'romans.shx'),
        },
      );
      final r = exportCadPdf(d);
      final file = latin1.decode(r.bytes);
      for (final f in ['Times-BoldItalic', 'Courier', 'Helvetica']) {
        expect(file, contains('/BaseFont /$f'));
      }
      // Arial squeezed into Arial Narrow's place.
      expect(contentOf(r), contains('0.82 0 0 1 20 20 Tm'));
    });

    test('characters without a font are reported', () {
      final r = exportCadPdf(sheet([text('Ł😀Ω')]));
      expect(r.missingCharacters, {'Ł', '😀'});
      expect(contentOf(r), contains('(??) Tj'));
      expect(latin1.decode(r.bytes), contains('/BaseFont /Symbol'));
    });

    test('fallback fonts are embedded, and the text stays text', () {
      final font = boxFont('図面'.runes.toList());
      final r = exportCadPdf(
        sheet([text('A図')]),
        options: CadPdfOptions(
          fallbackFonts: [font, Uint8List.fromList(utf8.encode('no font'))],
        ),
      );
      expect(r.missingCharacters, isEmpty);
      final c = contentOf(r);
      expect(c, contains('(A) Tj'));
      expect(c, contains('/E0 10 Tf\n1 0 0 1 16.67 20 Tm\n<0001> Tj'));
      expect(fontsOf(r), {'S0': 'Type1', 'E0': 'Type0'});
    });

    test('other fonts are asked for a character that none has', () {
      final asked = <int>[];
      final wrong = boxFont('x'.runes.toList());
      final right = boxFont('図面'.runes.toList());
      final r = exportCadPdf(
        sheet([text('図A面図Ł')]),
        options: CadPdfOptions(
          fontsFor: (rune) sync* {
            asked.add(rune);
            yield Uint8List(3);
            yield wrong;
            yield right;
          },
        ),
      );
      expect(asked, '図Ł'.runes);
      expect(r.missingCharacters, {'Ł'});
      expect('/E1 '.allMatches(contentOf(r)), hasLength(3));
      expect(fontsOf(r).values, unorderedEquals(['Type1', 'Type0']));
    });

    test('letters that need shaping are never set one by one', () {
      final r = exportCadPdf(
        sheet([text('שלם')]),
        options: CadPdfOptions(fallbackFonts: [boxFont('שלם'.runes.toList())]),
      );
      expect(r.missingCharacters, {'ש', 'ל', 'ם'});
    });

    test('the drawing font is used when it can be found', () {
      final asked = <(String, bool, bool)>[];
      final font = boxFont('A'.runes.toList());
      final d = sheet(
        [text('AB', style: 'S'), text('A', style: 'T')],
        textStyles: {
          'S': const CadTextStyle('S', font: 'arialbd.ttf'),
          'T': const CadTextStyle('T', font: 'ariali.ttf'),
        },
      );
      final r = exportCadPdf(
        d,
        options: CadPdfOptions(
          fontLookup: (family, {required bold, required italic}) {
            asked.add((family, bold, italic));
            return family == 'Liberation Sans' ? font : null;
          },
        ),
      );
      expect(asked.take(3), [
        ('Arial', true, false),
        ('Helvetica', true, false),
        ('Liberation Sans', true, false),
      ]);
      final c = contentOf(r);
      // B isn't in the font; the bold standard one steps in. The other
      // style finds the same file, which goes in once.
      expect(c, contains('(B) Tj'));
      expect('/E0 '.allMatches(c), hasLength(2));
      expect(fontsOf(r).keys, unorderedEquals(['E0', 'S1']));
    });
  });
}
