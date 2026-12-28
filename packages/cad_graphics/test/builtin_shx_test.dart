import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

CadStrokeFace _face(String font) =>
    CadStrokeFonts.of(CadDrawing()).face(font, '')!;

/// Left, bottom, right and top of [rune].
(double, double, double, double) _box(CadStrokeFace face, int rune) {
  var (l, b, r, t) = (1e9, 1e9, -1e9, -1e9);
  for (final s in face.glyph(rune)!.strokes) {
    for (var i = 0; i < s.length; i += 2) {
      l = math.min(l, s[i]);
      r = math.max(r, s[i]);
      b = math.min(b, s[i + 1]);
      t = math.max(t, s[i + 1]);
    }
  }
  return (l, b, r, t);
}

CadTextRun _run(String text, String font) =>
    CadDisplayListBuilder(
          CadDrawing(
            textStyles: {'S': CadTextStyle('S', font: font)},
            modelSpace: [
              CadText(
                const CadEntityProps(),
                text: text,
                position: CadVec3.zero,
                height: 1,
                style: 'S',
              ),
            ],
          ),
        ).buildModel().primitives.single
        as CadTextRun;

void main() {
  const names = [
    'txt', 'simplex', 'romans', 'monotxt', 'isocp', 'isocp2', 'isocp3', //
    'isoct', 'isoct2', 'isoct3', 'romand', 'complex', 'romanc', 'romant',
    'italic', 'italicc', 'italict', 'scripts', 'scriptc', 'gothice',
    'gothicg', 'gothici',
  ];

  test('every font has the characters of a drawing', () {
    for (final name in names) {
      final face = _face('$name.shx');
      for (final r in [
        for (var c = 0x20; c < 0x7F; c++) c,
        ...'°±×÷²³¹¼½¾≤≥≠µΩ∆Ωßφ⌀∅'.runes,
        ...'ÀÉÎÕÜÅÇŁŐŠŽĘØĐáèîñöåçłőšžęøđíïĳ'.replaceAll('ĳ', '').runes,
      ]) {
        final g = face.glyph(r);
        expect(g, isNotNull, reason: '$name ${String.fromCharCode(r)}');
        expect(g!.advance, inInclusiveRange(0.2, 1.9), reason: '$name $r');
        expect(g.strokes.every((s) => s.length >= 4), isTrue);
      }
    }
  });

  test('capitals are one text height tall and stand on the baseline', () {
    for (final name in names.where((n) => !n.startsWith('goth'))) {
      final (l, b, r, t) = _box(_face('$name.shx'), 0x48);
      expect(b, closeTo(0, 1e-9), reason: name);
      expect(t, closeTo(1, 1e-9), reason: name);
      expect(r - l, inInclusiveRange(0.5, 1.3), reason: name);
    }
  });

  test('marks sit above their letter, and i loses its dot', () {
    final face = _face('romans.shx');
    expect(_box(face, 'É'.runes.single).$4, greaterThan(1.2));
    expect(_box(face, 'é'.runes.single).$4, inInclusiveRange(0.9, 1.1));
    expect(face.glyph(0xED)!.strokes, hasLength(2));
    expect(_box(face, 'ç'.runes.single).$2, lessThan(-0.2));
  });

  test('widths', () {
    final mono = _face('monotxt');
    for (final r in 'iMW1.'.runes) {
      expect(mono.glyph(r)!.advance, 1);
      final (l, _, right, _) = _box(mono, r);
      expect(l, greaterThanOrEqualTo(0));
      expect(right, lessThanOrEqualTo(1));
    }
    expect(
      _face('isocp').widthOf('WIDTH'),
      closeTo(_face('simplex').widthOf('WIDTH') * 0.85, 1e-9),
    );
    expect(_face('romans').widthOf('H'), closeTo(22 / 21, 1e-9));
  });

  test('text without its SHX font is drawn in ours', () {
    expect(_run('Panel 12', 'romans.shx').hasStrokes, isTrue);
    expect(_run('Panel 12', 'custom.shx').hasStrokes, isTrue);
    expect(_run('Panel 12', 'arial.ttf').hasStrokes, isFalse);
    // Letters ours lack: then all of it is in an ordinary font.
    expect(_run('Щит 12', 'romans.shx').hasStrokes, isFalse);
    final some = _run(r'x', 'romans.shx');
    expect(some.strokeFace(const CadTextFormat(font: 'Arial')), isNull);
  });
}
