// CadTextLayout with the test font, whose glyphs are 1 em (100) squares.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:dart_cad_viewer/src/cad_painter.dart';
import 'package:dart_cad_viewer/src/cad_text_layout.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

CadTextRun _run(
  String mtext, {
  String font = '',
  double wrapWidth = 0,
  CadTextAnchorX anchorX = CadTextAnchorX.left,
}) => CadTextRun(
  'T',
  0,
  text: plainMText(mtext),
  x: 0,
  y: 0,
  height: 70,
  font: font,
  anchorX: anchorX,
  anchorY: CadTextAnchorY.top,
  wrapWidth: wrapWidth,
  paragraphs: parseMText(mtext, resolveColor: (c) => c.rgb ?? 0),
);

CadTextLayout _layout(CadTextRun run) {
  final l = CadTextLayout(
    run,
    maxWidth: run.wrapWidth > 0 ? run.wrapWidth : double.infinity,
    resolveColor: (c) => Color(0xFF000000 | c),
  );
  addTearDown(l.dispose);
  return l;
}

/// Draws [run] at one pixel per unit and returns the pixels' colours.
Future<Color Function(int x, int y)> _draw(CadTextRun run) async {
  const w = 1000, h = 400;
  final picture = CadPictureRecorder(
    displayList: CadDisplayList([run], layers: const ['T']),
    origin: Offset.zero,
    isLayerVisible: (_) => true,
    foreground: const Color(0xFFFFFFFF),
  ).record();
  final image = await picture.toImage(w, h);
  final ByteData data = (await image.toByteData(
    format: ui.ImageByteFormat.rawRgba,
  ))!;
  return (x, y) {
    final i = (y * w + x) * 4;
    return Color.fromARGB(
      data.getUint8(i + 3),
      data.getUint8(i),
      data.getUint8(i + 1),
      data.getUint8(i + 2),
    );
  };
}

const _clear = Color(0x00000000);

void main() {
  setUp(CadPictureRecorder.clearLayoutCache);

  test('sizes and widths add up along the line', () {
    expect(_layout(_run(r'ab{\H2x;c}')).width, 400);
    expect(_layout(_run(r'ab{\W0.5;cd}')).width, 300);
    expect(_layout(_run(r'a{\W0.5; }b')).width, 250);
    expect(_layout(_run(r'a{\T1.5;b}')).width, 230);
  });

  test('a width all the text shares is left to the caller', () {
    final l = _layout(_run(r'{\W0.5;abcd}', wrapWidth: 200));
    expect(l.widthFactor, 0.5);
    expect(l.height, 125); // fits on one line
  });

  test('stacks take the room of their wider half', () {
    final one = _layout(_run('a')).width;
    final fraction = _layout(_run(r'a\S1/23;')).width;
    final diagonal = _layout(_run(r'a\S1#23;')).width;
    expect(fraction, greaterThan(one + 200));
    expect(diagonal, greaterThan(one + 300));
    expect(_layout(_run(r'\A1;a\S1/2;')).height, greaterThan(125));
    expect(_layout(_run(r'\A2;a\S1^ 2;')).height, greaterThan(125));
  });

  test('tabs go to the next stop', () {
    // Default stops are every 4 text heights of 71.6.
    expect(_layout(_run('a^Ib')).width, closeTo(386.4, 1e-3));
    expect(
      _layout(_run(r'\pxt3,9;a^Ib^Ic^Id')).width,
      closeTo(100 + 12 * 71.6, 1e-3),
    );
  });

  test('a missing Arial Narrow is squeezed Arial', () {
    expect(_layout(_run('abc', font: 'arialn.ttf')).widthFactor, 0.82);
    expect(_layout(_run('abc', font: 'arial.ttf')).widthFactor, 1);
  });

  test('blank paragraphs keep their line', () {
    expect(_layout(_run(r'\C1;a\P\Pb')).height, 375);
  });

  test('colours land on their own characters', () async {
    final at = await _draw(_run(r'{\C1;a}{\C5;b}'));
    expect(at(50, 35), const Color(0xFFFF0000));
    expect(at(150, 35), const Color(0xFF0000FF));
    expect(at(250, 35), _clear);
  });

  test('paragraph alignment uses the whole width', () async {
    final at = await _draw(
      _run(r'\C1;\pxqr;a\P\pxqc;b\P\pxqj;c', wrapWidth: 500),
    );
    expect(at(450, 35), const Color(0xFFFF0000));
    expect(at(50, 35), _clear);
    expect(at(250, 160), const Color(0xFFFF0000));
    expect(at(50, 160), _clear);
    expect(at(50, 285), const Color(0xFFFF0000));
  });

  test('a word wider than the box sticks out instead of breaking', () async {
    // Five glyphs of 100 in a box of 300.
    for (final formatted in [true, false]) {
      for (final (anchor, left) in [
        (CadTextAnchorX.left, 500),
        (CadTextAnchorX.center, 250),
        (CadTextAnchorX.right, 0),
      ]) {
        final run = CadTextRun(
          'T',
          0,
          text: 'AAAAA BB',
          x: 500,
          y: 0,
          height: 70,
          anchorX: anchor,
          anchorY: CadTextAnchorY.top,
          wrapWidth: 300,
          paragraphs: formatted
              ? parseMText('AAAAA BB', resolveColor: (c) => 0)
              : null,
        );
        final l = _layout(run);
        expect(l.width, 300);
        expect(l.height, 2 * 125, reason: 'two lines');
        final at = await _draw(run);
        final reason = '$anchor $formatted';
        expect(at(left + 15, 30).a, 1, reason: reason);
        expect(at(left + 485, 30).a, 1, reason: reason);
        if (left > 0) expect(at(left - 5, 30).a, 0, reason: reason);
      }
    }
  });

  test('a line breaks at a space, not after a slash', () {
    for (final paragraphs in [
      null,
      parseMText('A B/C DD', resolveColor: (c) => 0),
      parseMText(r'\W0.99;A \W1;B/C DD', resolveColor: (c) => 0),
    ]) {
      final run = CadTextRun(
        'T',
        0,
        text: 'A B/C DD',
        x: 0,
        y: 0,
        height: 70,
        anchorY: CadTextAnchorY.top,
        wrapWidth: 410,
        paragraphs: paragraphs,
      );
      // Broken after the slash it would fit on two lines.
      expect(_layout(run).height, 3 * 125);
    }
  });

  test('text a hair wider than its box stays on one line', () {
    for (final paragraphs in [
      null,
      parseMText('AA BB', resolveColor: (c) => 0),
    ]) {
      CadTextRun run(double width) => CadTextRun(
        'T',
        0,
        text: 'AA BB',
        x: 0,
        y: 0,
        height: 70,
        anchorY: CadTextAnchorY.top,
        wrapWidth: width,
        paragraphs: paragraphs,
      );
      expect(_layout(run(499.9)).height, 125);
      expect(_layout(run(490)).height, 2 * 125);
    }
  });

  test('a slash and a diameter sign take the room of one letter', () {
    expect(_layout(_run('A/B')).width, 300);
    expect(_layout(_run('%%c5')).width, 200);
  });

  test('list numbers hang left of their wrapped text', () async {
    final at = await _draw(_run(r'\C1;\pxi-4,l4;1^Iab cd', wrapWidth: 500));
    expect(at(50, 35), const Color(0xFFFF0000)); // the number
    expect(at(200, 35), _clear);
    expect(at(330, 35), const Color(0xFFFF0000)); // "ab"
    expect(at(330, 160), const Color(0xFFFF0000)); // "cd", under it
    expect(at(50, 160), _clear);
  });

  test('first-line indents, long labels and labels without a tab', () async {
    var at = await _draw(_run(r'\C1;\pxi2;a'));
    expect(at(70, 35), _clear);
    expect(at(190, 35), const Color(0xFFFF0000));
    at = await _draw(_run(r'\C1;\pxi-2,l2;abc'));
    expect(at(50, 35), const Color(0xFFFF0000));
    // "abc" runs past the 140 indent, so the text goes to the next stop.
    at = await _draw(_run(r'\C1;\pxi-2,l2;{\Labc}^Id'));
    expect(at(410, 35), _clear);
    expect(at(600, 35), const Color(0xFFFF0000));
  });

  test('slanted words and stacks draw', () async {
    final at = await _draw(_run(r'\C1;{\Q45;a}'));
    // The top leans right by its height above the baseline.
    expect(at(10, 5), _clear);
    expect(at(120, 5), const Color(0xFFFF0000));
    for (final s in [r'\C1;\S1/2;', r'\C1;\S1#2;', r'\C1;\S1^2;']) {
      final at = await _draw(_run(s));
      expect(
        [for (var x = 0; x < 300; x += 5) at(x, 30)],
        contains(const Color(0xFFFF0000)),
        reason: s,
      );
    }
  });

  test('formatted layouts are cached by content', () async {
    await _draw(_run(r'{\C1;a}b'));
    await _draw(_run(r'{\C1;a}b'));
    expect(CadPictureRecorder.cachedLayouts, 1);
    await _draw(_run(r'{\C2;a}b'));
    await _draw(_run(r'{\C2;a}\Pb'));
    expect(CadPictureRecorder.cachedLayouts, 3);
    final key = CadTextParagraphsKey(parseMText('a'));
    expect(key == CadTextParagraphsKey(key.paragraphs), isTrue);
    expect(key == Object(), isFalse);
  });
}
