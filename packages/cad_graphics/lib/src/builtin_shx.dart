import 'dart:math' as math;
import 'dart:typed_data';

import 'hershey.dart' as hershey;
import 'shx.dart';

/// A stroked font of our own to stand in for the SHX font [file] (a
/// lower-case file name), of which CAD programs come with a set that may not
/// be passed on. They were drawn after the Hershey fonts, and so are these.
/// Any other name gets the plainest of them.
ShxFont builtInShxFont(String file) {
  final name = file.endsWith('.shx')
      ? file.substring(0, file.length - 4)
      : file;
  final kind = _kinds[name] ?? _plain;
  return _fonts[kind] ??= _build(kind);
}

/// Whether [file] is one that [builtInShxFont] has a likeness of.
bool hasBuiltInShxFont(String file) =>
    file.endsWith('.shx') &&
    _kinds.containsKey(file.substring(0, file.length - 4));

/// The files that have a likeness here.
List<String> get builtInShxFonts => [for (final k in _kinds.keys) '$k.shx'];

/// The letters, how wide they are drawn, and whether all take the same room.
typedef _Kind = ({String data, double width, bool mono});

const _Kind _plain = (data: hershey.simplex, width: 1, mono: false);
// The letters of ISO 3098 are narrower.
const _Kind _iso = (data: hershey.simplex, width: 0.85, mono: false);
const _Kind _complex = (data: hershey.complex, width: 1, mono: false);
const _Kind _italic = (data: hershey.italicComplex, width: 1, mono: false);

const _kinds = <String, _Kind>{
  'txt': _plain,
  'simplex': _plain,
  'romans': _plain,
  'monotxt': (data: hershey.simplex, width: 1, mono: true),
  'isocp': _iso,
  'isocp2': _iso,
  'isocp3': _iso,
  'isoct': _iso,
  'isoct2': _iso,
  'isoct3': _iso,
  'romand': (data: hershey.duplex, width: 1, mono: false),
  'complex': _complex,
  'romanc': _complex,
  'romant': (data: hershey.triplex, width: 1, mono: false),
  'italic': _italic,
  'italicc': _italic,
  'italict': (data: hershey.italicTriplex, width: 1, mono: false),
  'scripts': (data: hershey.scriptSimplex, width: 1, mono: false),
  'scriptc': (data: hershey.scriptComplex, width: 1, mono: false),
  'gothice': (data: hershey.gothicEnglish, width: 1, mono: false),
  'gothicg': (data: hershey.gothicGerman, width: 1, mono: false),
  'gothici': (data: hershey.gothicItalian, width: 1, mono: false),
};

final _fonts = <_Kind, ShxFont>{};

/// Lines as (x, y) with Y up from the baseline, where capitals are [_cap]
/// high, and how far the next character is.
typedef _Drawn = ({List<List<(double, double)>> lines, double advance});

const _cap = 21.0;

/// Top of the small letters without a stem.
const _small = 14.0;

ShxFont _build(_Kind kind) {
  final glyphs = <int, _Drawn>{0x20: (lines: const [], advance: 16)};
  _read(hershey.greek, [
    for (final first in [0x391, 0x3B1])
      for (var i = 0; i < 25; i++)
        if (i != 17) first + i, // The final sigma, and no capital of it.
  ], glyphs);
  _read(kind.data, [for (var c = 0x21; c < 0x7F; c++) c], glyphs);
  _addSigns(glyphs);
  _addAccents(glyphs);
  return ShxFont.ofGlyphs({
    for (final MapEntry(key: rune, value: g) in glyphs.entries)
      rune: _finish(g, kind),
  });
}

void _read(String data, List<int> runes, Map<int, _Drawn> out) {
  for (final (i, record) in data.split('\n').indexed) {
    double at(int j) => record.codeUnitAt(j) - 0x52;
    final left = at(0);
    final lines = <List<(double, double)>>[];
    var line = <(double, double)>[];
    for (var j = 2; j < record.length; j += 2) {
      if (record[j] == ' ') {
        lines.add(line);
        line = [];
        j++;
      }
      line.add((at(j) - left, 9 - at(j + 1)));
    }
    if (line.isNotEmpty) lines.add(line);
    out[runes[i]] = (lines: lines, advance: at(1) - left);
  }
}

ShxGlyph _finish(_Drawn g, _Kind kind) {
  // The same room for all: a capital's height.
  final squeeze = kind.mono ? math.min(1, _cap / g.advance) : kind.width;
  final shift = kind.mono ? (_cap - g.advance * squeeze) / 2 : 0;
  return ShxGlyph([
    for (final line in g.lines)
      Float64List.fromList([
        for (final (x, y) in line) ...[(x * squeeze + shift) / _cap, y / _cap],
      ]),
  ], kind.mono ? 1 : g.advance * squeeze / _cap);
}

List<(double, double)> _circle(double x, double y, double r) => [
  for (var i = 0; i <= 16; i++)
    (x + r * math.cos(i * math.pi / 8), y + r * math.sin(i * math.pi / 8)),
];

/// Signs that drawings use and the Hershey fonts lack.
void _addSigns(Map<int, _Drawn> g) {
  void add(int rune, double advance, List<List<(double, double)>> lines) =>
      g[rune] = (lines: lines, advance: advance);

  /// [rune] in a smaller size, [x] and [y] from the origin.
  List<List<(double, double)>> tiny(int rune, double x, double y) => [
    for (final line in g[rune]!.lines)
      [for (final (px, py) in line) (x + px * 0.55, y + py * 0.55)],
  ];
  const zero = 0x30;
  add(0xB0, 14, [_circle(7, 17.5, 3.5)]);
  add(0xB1, 26, [
    [(13, 18), (13, 4)],
    [(6, 11), (20, 11)],
    [(6, 0), (20, 0)],
  ]);
  add(0x2300, 24, [
    _circle(12, 10.5, 8.5),
    [(4, 0), (20, 21)],
  ]);
  add(0xD7, 22, [
    [(5, 3), (17, 15)],
    [(5, 15), (17, 3)],
  ]);
  add(0xF7, 26, [
    [(4, 9), (22, 9)],
    _circle(13, 15, 1),
    _circle(13, 3, 1),
  ]);
  add(0x2264, 24, [
    [(20, 20), (4, 12), (20, 4)],
    [(4, 0), (20, 0)],
  ]);
  add(0x2265, 24, [
    [(4, 20), (20, 12), (4, 4)],
    [(4, 0), (20, 0)],
  ]);
  add(0x2260, 26, [
    [(4, 12), (22, 12)],
    [(4, 6), (22, 6)],
    [(8, 1), (18, 17)],
  ]);
  add(0xDF, 19, [
    [
      (4, 0), (4, 17), (5, 20), (7, 21), (9, 21), (11, 20), (12, 18), //
      (12, 16), (11, 14), (8, 12), (11, 10), (13, 7), (13, 4), (12, 1),
      (9, 0), (7, 0),
    ],
  ]);
  for (final (rune, digit) in const [(0xB9, 1), (0xB2, 2), (0xB3, 3)]) {
    add(rune, 12, tiny(zero + digit, 0, 10));
  }
  for (final (rune, over, under) in const [
    (0xBC, 1, 4),
    (0xBD, 1, 2),
    (0xBE, 3, 4),
  ]) {
    add(rune, 28, [
      ...tiny(zero + over, 0, 10),
      [(7, 0), (21, 21)],
      ...tiny(zero + under, 16, 0),
    ]);
  }
  // The micro, ohm and increment signs are Greek letters.
  g[0xB5] = g[0x3BC]!;
  g[0x2126] = g[0x3A9]!;
  g[0x2206] = g[0x394]!;
}

/// Marks above a letter, from the middle of its top.
const _marks = <String, List<List<(double, double)>>>{
  '`': [
    [(-3, 7), (2, 3)],
  ],
  '´': [
    [(3, 7), (-2, 3)],
  ],
  '^': [
    [(-4, 3), (0, 7), (4, 3)],
  ],
  'ˇ': [
    [(-4, 7), (0, 3), (4, 7)],
  ],
  '~': [
    [(-5, 3), (-4, 5), (-2, 6), (2, 4), (4, 5), (5, 7)],
  ],
  '¨': [
    [(-4, 4), (-4, 6)],
    [(4, 4), (4, 6)],
  ],
  '˙': [
    [(0, 4), (0, 6)],
  ],
  '¯': [
    [(-4, 5), (4, 5)],
  ],
  '˘': [
    [(-4, 7), (-3, 5), (-1, 4), (1, 4), (3, 5), (4, 7)],
  ],
  '˝': [
    [(-1, 7), (-4, 3)],
    [(5, 7), (2, 3)],
  ],
  '°': [
    [
      (0, 2), (2, 3), (3, 5), (2, 7), (0, 8), (-2, 7), (-3, 5), (-2, 3), //
      (0, 2),
    ],
  ],
};

/// Marks from the middle of the baseline.
const _below = <String, List<(double, double)>>{
  '¸': [(0, 0), (0, -2), (2, -3), (2, -5), (0, -6), (-3, -6)],
  '˛': [(1, 0), (-1, -3), (-1, -5), (1, -6), (3, -5)],
};

/// Pairs of a letter and the same with the mark.
const _accented = {
  '`': 'AÀEÈIÌOÒUÙaàeèiìoòuù',
  '´': 'AÁEÉIÍOÓUÚYÝaáeéiíoóuúyýCĆcćLĹlĺNŃnńRŔrŕSŚsśZŹzź',
  '^': 'AÂEÊIÎOÔUÛaâeêiîoôuûCĈcĉGĜgĝHĤhĥJĴjĵSŜsŝWŴwŵYŶyŷ',
  'ˇ': 'CČcčDĎdďEĚeěNŇnňRŘrřSŠsšTŤtťZŽzž',
  '~': 'AÃNÑOÕaãnñoõIĨiĩUŨuũ',
  '¨': 'AÄEËIÏOÖUÜYŸaäeëiïoöuüyÿ',
  '˙': 'EĖeėIİZŻzżCĊcċGĠgġ',
  '¯': 'AĀaāEĒeēIĪiīOŌoōUŪuū',
  '˘': 'AĂaăEĔeĕGĞgğIĬiĭOŎoŏUŬuŭ',
  '˝': 'OŐoőUŰuű',
  '°': 'AÅaåUŮuů',
  '¸': 'CÇcçSŞsşTŢtţSȘsșTȚtț',
  '˛': 'AĄaąEĘeęIĮiįUŲuų',
};

void _addAccents(Map<int, _Drawn> g) {
  for (final MapEntry(key: mark, value: pairs) in _accented.entries) {
    final runes = pairs.runes.toList();
    for (var i = 0; i < runes.length; i += 2) {
      final base = runes[i];
      final below = _below[mark];
      var lines = g[base]!.lines;
      if (below == null && (base == 0x69 || base == 0x6A)) {
        // Without the dot of the i.
        lines = [
          for (final line in lines)
            if (line.any((p) => p.$2 < _small + 2)) line,
        ];
      }
      var left = double.infinity, right = -left, top = 0.0;
      for (final (x, y) in lines.expand((l) => l)) {
        left = math.min(left, x);
        right = math.max(right, x);
        top = math.max(top, y);
      }
      final middle = (left + right) / 2;
      top = top > _small + 2 ? _cap : _small;
      g[runes[i + 1]] = (
        lines: [
          ...lines,
          if (below != null)
            [for (final (x, y) in below) (middle + x, y)]
          else
            for (final line in _marks[mark]!)
              [for (final (x, y) in line) (middle + x, top + y)],
        ],
        advance: g[base]!.advance,
      );
    }
  }
  void strike(int base, int rune, List<(double, double)> line) {
    final b = g[base]!;
    g[rune] = (lines: [...b.lines, line], advance: b.advance);
  }

  double width(String letter) => g[letter.codeUnitAt(0)]!.advance;
  strike(0x4F, 0xD8, [(3, -1), (width('O') - 3, 22)]);
  strike(0x6F, 0xF8, [(2, -1), (width('o') - 2, 15)]);
  strike(0x4C, 0x141, [(1, 7), (11, 13)]);
  strike(0x6C, 0x142, [(0, 8), (width('l'), 13)]);
  strike(0x44, 0x110, [(1, 11), (10, 11)]);
  g[0xD0] = g[0x110]!;
  strike(0x64, 0x111, [(width('d') - 11, 17), (width('d') - 1, 17)]);
}
