import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_pdf/cad_pdf.dart';
import 'package:pdf_document/pdf_document.dart';
import 'package:test/test.dart';

import 'support.dart';

CadFontReader reader(Uint8List file) =>
    (offset, length) => Uint8List.sublistView(
      file,
      offset.clamp(0, file.length),
      (offset + length).clamp(0, file.length),
    );

/// [boxFont] with a name table and, given [style], an OS/2 one.
Uint8List named(
  List<int> runes,
  List<(int platform, int encoding, int id, String text)> names, {
  int? style,
  int embedding = 0,
}) {
  final strings = <int>[];
  final records = <int>[];
  for (final (platform, encoding, id, text) in names) {
    final bytes = platform == 1
        ? latin1.encode(text)
        : [
            for (final c in text.codeUnits) ...[c >> 8, c & 0xFF],
          ];
    records.addAll([platform, encoding, 0, id, bytes.length, strings.length]);
    strings.addAll(bytes);
  }
  Uint8List words(List<int> w) => Uint8List.fromList([
    for (final v in w) ...[v >> 8 & 0xFF, v & 0xFF],
  ]);
  return boxFont(
    runes,
    extra: {
      'name': Uint8List.fromList([
        ...words([0, names.length, 6 + names.length * 12, ...records]),
        ...strings,
      ]),
      if (style != null)
        'OS/2': words([
          for (var i = 0; i < 39; i++)
            switch (i) {
              4 => embedding,
              31 => style,
              _ => 0,
            },
        ]),
    },
  );
}

/// A collection of [fonts], whose table offsets count from its start.
Uint8List collection(List<Uint8List> fonts) {
  final head = 12 + fonts.length * 4;
  final out = BytesBuilder();
  final h = ByteData(head)
    ..setUint32(0, 0x74746366)
    ..setUint32(4, 0x00010000)
    ..setUint32(8, fonts.length);
  var at = head;
  for (final (i, f) in fonts.indexed) {
    h.setUint32(12 + i * 4, at);
    at += f.length;
  }
  out.add(h.buffer.asUint8List());
  at = head;
  for (final f in fonts) {
    final copy = Uint8List.fromList(f);
    final d = ByteData.sublistView(copy);
    for (var i = 0; i < d.getUint16(4); i++) {
      final r = 12 + i * 16 + 8;
      d.setUint32(r, d.getUint32(r) + at);
    }
    out.add(copy);
    at += f.length;
  }
  return out.takeBytes();
}

void main() {
  test('names in every language, and the style', () {
    final faces = readFontFaces(
      reader(
        named(
          [65],
          [
            (3, 1, 1, 'SimSun'),
            (3, 1, 1, '宋体'),
            (1, 0, 1, 'Old Mac'),
            (1, 1, 1, 'garbled'),
            (3, 1, 4, 'SimSun Bold'),
          ],
          style: 0x21,
        ),
      ),
    );
    expect(faces.single.families, {'simsun', '宋体', 'old mac'});
    expect(faces.single.bold, isTrue);
    expect(faces.single.italic, isTrue);
    expect(faces.single.index, isNull);
    expect(faces.single.name, 'Old Mac'); // its first in English
  });

  test('the English name is shown, wherever it stands', () {
    final faces = readFontFaces(
      reader(named([65], [(3, 1, 1, ''), (1, 0, 1, 'Mac'), (3, 1, 1, 'Win')])),
    );
    expect(faces.single.name, 'Mac');
  });

  test('fonts that may not be embedded are known and left out', () {
    const name = [(3, 1, 1, 'X')];
    for (final (embedding, may) in [
      (2, false), // restricted
      (0x100, false), // whole only
      (0x200, false), // bitmaps only
      (8, true), // editable
    ]) {
      final faces = readFontFaces(
        reader(named([65], name, style: 0, embedding: embedding)),
      );
      expect(faces.single.embeddable, may, reason: '$embedding');
      final font = CadFontLibrary({
        'x.ttf': faces,
      }, (_) => Uint8List(1)).find('X', bold: false, italic: false);
      expect(font, may ? isNotNull : isNull, reason: '$embedding');
    }
  });

  test('a font is found by the name of its file too', () {
    final library = CadFontLibrary({
      r'C:\Fonts\GOTHIC.TTF': readFontFaces(
        reader(named([65], [(3, 1, 1, 'Century Gothic')])),
      ),
      'noextension': readFontFaces(reader(named([65], [(3, 1, 1, 'Y')]))),
    }, (_) => Uint8List(1));
    for (final name in ['gothic', 'Century Gothic', 'NoExtension']) {
      expect(library.find(name, bold: false, italic: false), isNotNull);
    }
  });

  test('what is not a font has no faces', () {
    List<CadFontFace> faces(List<int> bytes) =>
        readFontFaces(reader(Uint8List.fromList(bytes)));
    expect(faces([]), isEmpty);
    expect(faces(List.filled(400, 7)), isEmpty);
    expect(faces(boxFont([65])), isEmpty); // no name
    expect(faces(named([65], [(3, 1, 4, 'X')])), isEmpty); // no family
    final whole = named([65], [(3, 1, 1, 'X')]);
    expect(faces(whole.sublist(0, 100)), isEmpty);
  });

  test('a font comes out of a collection whole', () {
    final a = named([65], [(3, 1, 1, 'A')]);
    final b = named([66], [(3, 1, 1, 'B')]);
    final file = collection([a, b]);
    final faces = readFontFaces(reader(file));
    expect(
      [for (final f in faces) (f.families.single, f.index)],
      [('a', 0), ('b', 1)],
    );
    final font = PdfEmbeddedFont.parse(extractFontFace(file, 1));
    expect(font.glyphForRune(65), 0);
    expect(font.glyphForRune(66), isNot(0));
    expect(font.advanceForGlyph(1), 1000);
  });

  test('a collection keeps its kind of outlines', () {
    final otf = named([65], [(3, 1, 1, 'A')]);
    // As in an OpenType font with PostScript outlines.
    final d = ByteData.sublistView(otf)..setUint32(0, 0x4F54544F);
    for (var r = 12; r < 12 + d.getUint16(4) * 16; r += 16) {
      if (latin1.decode(otf.sublist(r, r + 4)) == 'glyf') {
        otf.setRange(r, r + 4, latin1.encode('CFF '));
      }
    }
    final out = extractFontFace(collection([otf]), 0);
    expect(latin1.decode(out.sublist(0, 4)), 'OTTO');
  });

  group('library', () {
    CadFontFace face(
      String family, {
      bool bold = false,
      bool italic = false,
      int? index,
    }) => CadFontFace(
      {family.toLowerCase()},
      bold: bold,
      italic: italic,
      index: index,
    );

    test('finds the nearest style, and loads a file once', () {
      final loaded = <String>[];
      final files = {
        for (final n in ['r', 'b', 'i']) n: Uint8List(1),
      };
      final library = CadFontLibrary(
        {
          'r': [face('Arial')],
          'b': [face('Arial', bold: true)],
          'i': [face('Times', italic: true)],
          'gone': [face('Gone')],
          'cut': [face('Cut', index: 3)],
        },
        (file) {
          loaded.add(file);
          return file == 'cut' ? Uint8List(20) : files[file];
        },
      );
      Uint8List? find(String f, {bool bold = false, bool italic = false}) =>
          library.find(f, bold: bold, italic: italic);
      expect(find('ARIAL'), same(files['r']));
      expect(find('Arial', bold: true), same(files['b']));
      expect(find('Arial', bold: true, italic: true), same(files['b']));
      expect(find('Arial', italic: true), same(files['r']));
      expect(find('Times'), same(files['i']));
      expect(find('Gone'), isNull);
      expect(find('Cut'), isNull);
      expect(find('Nowhere'), isNull);
      expect(loaded, ['r', 'b', 'i', 'gone', 'cut']);
    });

    test('offers the fonts of the script and language first', () {
      const names = [
        'Arial',
        'SimSun',
        'MingLiU',
        'MS Gothic',
        'Gulim',
        'Tahoma',
      ];
      final files = {for (final n in names) n: Uint8List(1)};
      String first(String character, [String language = '']) {
        final font = CadFontLibrary(
          {
            for (final n in names) n: [face(n)],
          },
          (f) => files[f],
          language: language,
        ).fontsFor(character.runes.single).first;
        return names.firstWhere((n) => identical(files[n], font));
      }

      expect(first('Ł'), 'Arial');
      expect(first('ひ'), 'MS Gothic');
      expect(first('도'), 'Gulim');
      expect(first('ท'), 'Tahoma');
      expect(first('図'), 'SimSun');
      expect(first('図', 'ja'), 'MS Gothic');
      expect(first('図', 'ko-KR'), 'Gulim');
      expect(first('図', 'zh-Hant'), 'MingLiU');
      expect(first('図', 'zh'), 'SimSun');
    });
  });
}
