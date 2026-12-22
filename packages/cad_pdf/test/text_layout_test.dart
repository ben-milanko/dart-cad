import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_pdf/src/fonts.dart';
import 'package:cad_pdf/src/text_layout.dart';
import 'package:test/test.dart';

import 'support.dart';

const em = 1 / cadCapHeight;

CadTextRun run(
  String text, {
  double wrap = 0,
  double widthFactor = 1,
  CadTextAnchorX x = CadTextAnchorX.left,
  CadTextAnchorY y = CadTextAnchorY.baseline,
  String font = '',
  List<CadTextParagraph>? paragraphs,
}) => CadTextRun(
  '0',
  0,
  text: text,
  x: 0,
  y: 0,
  height: 10,
  wrapWidth: wrap,
  widthFactor: widthFactor,
  anchorX: x,
  anchorY: y,
  font: font,
  paragraphs: paragraphs,
);

CadTextRun mtext(String code, {double wrap = 0, CadTextAnchorX? x}) {
  final p = parseMText(code, height: 10, resolveColor: (c) => c.rgb ?? 0);
  return run(
    p.map((p) => p.plain).join('\n'),
    wrap: wrap,
    x: x ?? CadTextAnchorX.left,
    y: CadTextAnchorY.top,
    paragraphs: p,
  );
}

/// The layout's words by baseline, top line first.
List<String> lines(TextLayout l) {
  final out = <double, List<PlacedText>>{};
  for (final t in l.texts) {
    (out[(t.y * 1000).roundToDouble()] ??= []).add(t);
  }
  final keys = out.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final k in keys) out[k]!.map((t) => t.text).join(' ')];
}

double helvetica(String s) => [
  for (final r in s.runes)
    BuiltInFace.standard('x', helveticaFont).advance(r)! * em,
].fold(0, (a, b) => a + b);

void main() {
  late PdfFontSet fonts;
  setUp(() => fonts = PdfFontSet());
  TextLayout layout(CadTextRun r) => TextLayout(r, fonts);

  test('anchors of a single line', () {
    final w = helvetica('AB');
    PlacedText at(CadTextAnchorX x, CadTextAnchorY y) =>
        layout(run('AB', x: x, y: y)).texts.single;
    final base = at(CadTextAnchorX.left, CadTextAnchorY.baseline);
    expect((base.x, base.y, base.size), (0, 0, em));
    expect(at(CadTextAnchorX.center, CadTextAnchorY.bottom).x, -w / 2);
    expect(at(CadTextAnchorX.right, CadTextAnchorY.bottom).x, -w);
    expect(at(CadTextAnchorX.left, CadTextAnchorY.bottom).y, 0);
    // Capitals are 1 high.
    expect(
      at(CadTextAnchorX.left, CadTextAnchorY.middle).y,
      closeTo(-0.5, 1e-9),
    );
    expect(at(CadTextAnchorX.left, CadTextAnchorY.top).y, closeTo(-1, 1e-9));
  });

  test('a block of lines hangs from, straddles or stands on its anchor', () {
    List<double> ys(CadTextAnchorY y) => [
      for (final t in layout(run('a\n\nb', y: y)).texts) t.y,
    ];
    const line = em * 1.25;
    expect(ys(CadTextAnchorY.top), [
      closeTo(-1, 1e-9),
      closeTo(-1 - 2 * line, 1e-9),
    ]);
    expect(ys(CadTextAnchorY.bottom).last, closeTo(em * 0.25, 1e-9));
    expect(ys(CadTextAnchorY.middle).first, closeTo(1.5 * line - em, 1e-9));
  });

  test('wraps at spaces, and leaves a long word sticking out', () {
    final wrap = helvetica('aaa bbb') * 10 + 0.01;
    expect(lines(layout(run('aaa bbb ccc', wrap: wrap))), ['aaa bbb', 'ccc']);
    expect(lines(layout(run('i mmmmmmmmmmmm i', wrap: wrap))), [
      'i',
      'mmmmmmmmmmmm',
      'i',
    ]);
    // A box made to fit its text can be a hair too narrow.
    expect(lines(layout(run('aaa bbb', wrap: wrap * 0.9995))), ['aaa bbb']);
    expect(lines(layout(run('aaa bbb', wrap: wrap * 0.99))), ['aaa', 'bbb']);
    // The run's own width factor makes room for more.
    expect(lines(layout(run('aaa bbb ccc', wrap: wrap, widthFactor: 0.5))), [
      'aaa bbb ccc',
    ]);
  });

  test('Chinese wraps between characters, but not before a full stop', () {
    // Without a font they show as question marks, 0.556 em wide.
    final wrap = 0.556 * em * 3 * 10 + 0.01;
    expect(lines(layout(run('図面番号。i', wrap: wrap))), ['? ? ?', '?? i']);
    expect(fonts.missing, '図面番号。'.runes.toSet());
  });

  test('characters come from the first font that has them', () {
    final l = layout(run('Aα⌀\u00A0B\u0001'));
    expect(l.texts.map((t) => (t.face.name, t.text)), [
      ('S0', 'A'),
      ('Sy', 'α'),
      ('S0', '⌀ B'),
    ]);
    expect(fonts.missing, isEmpty);
    expect(fonts.used, hasLength(2));
  });

  test('alignment of each paragraph', () {
    final wrap = 100.0, w = helvetica('ab');
    double x(String code, [CadTextAnchorX? a]) =>
        layout(mtext('${code}ab', wrap: wrap, x: a)).texts.first.x;
    expect(x(r'\pql;'), 0);
    expect(x(r'\pqc;'), closeTo((10 - w) / 2, 0.4));
    expect(x(r'\pqr;'), closeTo(10 - w, 0.4));
    expect(x('', CadTextAnchorX.right), closeTo(-w, 1e-9));
    expect(x('', CadTextAnchorX.center), closeTo(-w / 2, 0.4));
  });

  test('a word wider than the box sticks out evenly', () {
    final w = helvetica('mmmm');
    double x(CadTextAnchorX a) =>
        layout(mtext('mmmm', wrap: 10, x: a)).texts.single.x;
    expect(x(CadTextAnchorX.left), 0);
    expect(x(CadTextAnchorX.center), closeTo(-w / 2, 1e-9));
    expect(x(CadTextAnchorX.right), closeTo(-w, 1e-9));
  });

  test('justified lines fill the width, except the last', () {
    final l = layout(mtext(r'\pqj;aa bb cc dd', wrap: 60));
    final first = l.texts.where((t) => t.y == l.texts.first.y).toList();
    final end = first.last;
    expect(first.length, greaterThan(1));
    expect(first.length, lessThan(4));
    expect(end.x + helvetica(end.text), closeTo(6, 1e-9));
    expect(l.texts.last.x, lessThan(6 - helvetica('dd')));
  });

  test('hanging indents and tab stops', () {
    final l = layout(mtext(r'\pi-3,l3;1.^Iaa bb cc dd ee', wrap: 90));
    final item = l.texts.firstWhere((t) => t.text == 'aa');
    expect(item.x, closeTo(3, 1e-9));
    final wrapped = l.texts.firstWhere((t) => t.y < item.y);
    expect(wrapped.x, closeTo(item.x, 1e-9));
    final stops = layout(
      run(
        'a\tb\tc',
        paragraphs: const [
          CadTextParagraph([
            CadTextSpan('a\tb\tc'),
          ], CadParagraphFormat(tabs: [2.5])),
        ],
      ),
    );
    expect(stops.texts.map((t) => t.x), [0, 2.5, 4]);
  });

  test('character formatting', () {
    final l = layout(
      mtext(r'{\C1;r}{\H2x;b}{\W2;w}{\Q45;s}{\T2;tt}{\fArial|b1|i1;x}'),
    );
    final [r, b, w, s, t, x] = l.texts;
    expect(r.color, 0xFF0000);
    expect(b.size, closeTo(2 * em, 1e-9));
    expect(b.x, closeTo(helvetica('r'), 1e-9));
    expect(w.scaleX, 2);
    expect(s.x - w.x, closeTo(2 * helvetica('w'), 1e-9));
    expect(s.slant, closeTo(math.tan(math.pi / 4), 1e-9));
    expect(t.spacing, closeTo(0.6 * em, 1e-9));
    expect(x.x - t.x, closeTo(helvetica('tt') + 1.2 * em, 1e-9));
    expect((x.face as BuiltInFace).baseFont, 'Helvetica-BoldOblique');
  });

  test('underlines run on through spaces, but not past the end', () {
    final l = layout(mtext(r'\La b \l\Oc\o\Kd\k'));
    final [under, over, strike] = l.rules;
    expect(under.x0, 0);
    expect(under.x1, closeTo(helvetica('a b '), 1e-9));
    expect(under.y0, lessThan(l.texts.first.y));
    expect(over.y0, greaterThan(l.texts.first.y + 1));
    expect(strike.y0, greaterThan(l.texts.first.y));
    final trailing = layout(mtext(r'\La  ')).rules.single;
    expect(trailing.x1, closeTo(helvetica('a'), 1e-9));
  });

  test('stacks', () {
    TextLayout stack(String s) => layout(mtext('x$s'));
    final [x, one, two] = stack(r'\S1/22;').texts;
    expect(two.y, x.y);
    expect(one.y, greaterThan(two.y + 1));
    // Centred over the wider half.
    expect(
      one.x - two.x,
      closeTo((helvetica('22') - helvetica('1')) / 2, 1e-9),
    );
    expect(stack(r'\S1/22;').rules.single.y0, inExclusiveRange(two.y, one.y));
    final [_, up, down] = stack(r'\S+0.1^-0.22;').texts;
    expect(up.x, down.x);
    expect(stack(r'\S+0.1^-0.22;').rules, isEmpty);
    final slanted = stack(r'\S1#2;');
    expect(slanted.rules.single.x1, greaterThan(slanted.rules.single.x0));
    expect(slanted.texts.last.x, greaterThan(slanted.texts[1].x + 0.5));
    // \A1; centres the stack on the line, \A2; hangs it from the top.
    double lower(String s) {
      final t = stack(s).texts;
      return t.last.y - t.first.y;
    }

    expect(lower(r'\A1;\S1/2;'), closeTo(-0.75, 1e-9));
    expect(lower(r'\A2;\S1/2;'), closeTo(-1.5, 1e-9));
  });
}
