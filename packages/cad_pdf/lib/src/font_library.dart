import 'dart:typed_data';

/// Reads [length] bytes at [offset] of a font file (fewer at its end).
typedef CadFontReader = Uint8List Function(int offset, int length);

/// A font in a font file, as its header describes it.
class CadFontFace {
  const CadFontFace(
    this.families, {
    required this.bold,
    required this.italic,
    this.index,
    this.name = '',
    this.embeddable = true,
  });

  /// The English name of the family, or the first there is.
  final String name;

  /// Whether its licence allows it in a PDF.
  final bool embeddable;

  /// Lower case: a font can have a name for each language.
  final Set<String> families;
  final bool bold, italic;

  /// Place in a collection (.ttc); null when the file is a single font.
  final int? index;
}

/// The fonts in a TrueType or OpenType file or collection. Reads only
/// headers, so that a folder of fonts can be gone through quickly. Empty for
/// anything else.
List<CadFontFace> readFontFaces(CadFontReader read) {
  try {
    final starts = _starts(read);
    return [
      for (final (i, at) in (starts ?? const [0]).indexed)
        ?_face(read, at, starts == null ? null : i),
    ];
  } on RangeError {
    return const []; // Cut short, or not a font.
  }
}

/// The font at [index] of the collection [file], as a file of its own.
Uint8List extractFontFace(Uint8List file, int index) {
  Uint8List read(int offset, int length) =>
      Uint8List.sublistView(file, offset, offset + length);
  final tables = _tables(read, (_starts(read) ?? const [0])[index]);
  final head = 12 + tables.length * 16;
  final size = tables.values.fold(head, (n, t) => n + (t.length + 3 & ~3));
  final out = Uint8List(size);
  final data = ByteData.sublistView(out);
  final version = tables.containsKey('CFF ') ? 0x4F54544F : 0x00010000;
  data
    ..setUint32(0, version)
    ..setUint16(4, tables.length);
  var record = 12, at = head;
  for (final MapEntry(key: tag, value: t) in tables.entries) {
    out.setRange(record, record + 4, tag.codeUnits);
    data
      ..setUint32(record + 4, t.checksum)
      ..setUint32(record + 8, at)
      ..setUint32(record + 12, t.length);
    out.setRange(at, at + t.length, read(t.offset, t.length));
    record += 16;
    at += t.length + 3 & ~3;
  }
  return out;
}

ByteData _data(CadFontReader read, int offset, int length) =>
    ByteData.sublistView(read(offset, length));

/// Where the fonts of a collection start; null for a single font.
List<int>? _starts(CadFontReader read) {
  final head = _data(read, 0, 12);
  if (head.getUint32(0) != 0x74746366) return null; // 'ttcf'
  final n = head.getUint32(8);
  RangeError.checkValueInInterval(n, 0, 256);
  final list = _data(read, 12, n * 4);
  return [for (var i = 0; i < n; i++) list.getUint32(i * 4)];
}

typedef _Table = ({int offset, int length, int checksum});

Map<String, _Table> _tables(CadFontReader read, int at) {
  final head = _data(read, at, 12);
  const kinds = {0x00010000, 0x74727565, 0x4F54544F}; // 1.0, 'true', 'OTTO'
  if (!kinds.contains(head.getUint32(0))) return const {};
  final n = head.getUint16(4);
  final list = _data(read, at + 12, n * 16);
  return {
    for (var i = 0; i < n * 16; i += 16)
      String.fromCharCodes([
        for (var j = 0; j < 4; j++) list.getUint8(i + j),
      ]): (
        checksum: list.getUint32(i + 4),
        offset: list.getUint32(i + 8),
        length: list.getUint32(i + 12),
      ),
  };
}

CadFontFace? _face(CadFontReader read, int at, int? index) {
  final tables = _tables(read, at);
  final name = tables['name'], os2 = tables['OS/2'];
  if (name == null) return null;
  var bold = false, italic = false, embeddable = true;
  if (os2 != null) {
    final d = _data(read, os2.offset, 64);
    // Not for embedding at all, or not in part, or only as bitmaps.
    final allowed = d.getUint16(8);
    embeddable = allowed & 0xF != 2 && allowed & 0x300 == 0;
    final style = d.getUint16(62);
    italic = style & 1 != 0;
    bold = style & 0x20 != 0;
  }
  final (families, shown) = _families(_data(read, name.offset, name.length));
  if (families.isEmpty) return null;
  return CadFontFace(
    families,
    bold: bold,
    italic: italic,
    index: index,
    name: shown,
    embeddable: embeddable,
  );
}

/// Every language's version of name 1, and the one to show. The light and
/// black faces of a big family have names of their own there.
(Set<String>, String) _families(ByteData d) {
  final out = <String>{};
  var shown = '', isEnglish = false;
  final n = d.getUint16(2), strings = d.getUint16(4);
  for (var i = 0; i < n; i++) {
    final r = 6 + i * 12;
    if (d.getUint16(r + 6) != 1) continue;
    final length = d.getUint16(r + 8), at = strings + d.getUint16(r + 10);
    final platform = d.getUint16(r);
    final text = switch (platform) {
      0 || 3 => [for (var j = 0; j + 1 < length; j += 2) d.getUint16(at + j)],
      // Other Macintosh encodings are repeated for Windows.
      1 when d.getUint16(r + 2) == 0 => [
        for (var j = 0; j < length; j++) d.getUint8(at + j),
      ],
      _ => const <int>[],
    };
    if (text.isEmpty) continue;
    final family = String.fromCharCodes(text);
    out.add(family.toLowerCase());
    // Windows' US English, or Macintosh's.
    final language = d.getUint16(r + 4);
    final english =
        platform == 3 && language == 0x409 || platform == 1 && language == 0;
    if (shown.isEmpty || english && !isEnglish) {
      shown = family;
      isEnglish = english;
    }
  }
  return (out, shown);
}

/// The fonts of a device, for `CadPdfOptions.fontLookup` and
/// `CadPdfOptions.fontsFor`.
class CadFontLibrary {
  /// [files] has what [readFontFaces] found in each file, and [load] reads
  /// one. [language] is a tag such as `ja` or `zh-Hant`: Chinese characters
  /// look different in each country.
  CadFontLibrary(
    Map<String, List<CadFontFace>> files,
    this._load, {
    String language = '',
  }) : _han = switch (language.replaceAll('_', '-').toLowerCase()) {
         final l when l.startsWith('ja') => [_japanese, _chinese, _korean],
         final l when l.startsWith('ko') => [_korean, _chinese, _japanese],
         final l when l.startsWith('zh-hant') => [
           _traditional,
           _chinese,
           _japanese,
         ],
         _ => [_chinese, _japanese, _korean],
       } {
    for (final MapEntry(key: file, value: faces) in files.entries) {
      for (final face in faces) {
        if (!face.embeddable) continue;
        // Some text styles name a file, and not the family in it.
        final name = file.split(RegExp(r'[\\/]')).last.toLowerCase();
        final dot = name.lastIndexOf('.');
        (_files[dot < 0 ? name : name.substring(0, dot)] ??= []).add((
          file,
          face,
        ));
        for (final family in face.families) {
          (_families[family] ??= []).add((file, face));
        }
      }
    }
  }

  final Uint8List? Function(String file) _load;
  final List<List<String>> _han;
  final _families = <String, List<(String, CadFontFace)>>{};
  final _files = <String, List<(String, CadFontFace)>>{};
  final _loaded = <(String, int?), Uint8List?>{};

  /// The face of [family] nearest to what is asked for. It can also be the
  /// name of a font's file, without the extension.
  Uint8List? find(String family, {required bool bold, required bool italic}) {
    final key = family.toLowerCase();
    final faces = _families[key] ?? _files[key];
    if (faces == null) return null;
    int misses(CadFontFace f) =>
        (f.bold == bold ? 0 : 2) + (f.italic == italic ? 0 : 1);
    final (file, face) = faces.reduce(
      (a, b) => misses(b.$2) < misses(a.$2) ? b : a,
    );
    return _loaded.putIfAbsent((file, face.index), () {
      try {
        final bytes = _load(file);
        final index = face.index;
        if (bytes == null || index == null) return bytes;
        return extractFontFace(bytes, index);
      } on RangeError {
        return null; // Cut short.
      }
    });
  }

  /// Fonts likely to have [rune], best first, each loaded when it is asked
  /// for.
  Iterable<Uint8List> fontsFor(int rune) sync* {
    for (final family in {..._likely(rune), ..._common, ..._chinese}) {
      final font = find(family, bold: false, italic: false);
      if (font != null) yield font;
    }
  }

  Iterable<String> _likely(int r) {
    bool within(int from, int to) => r >= from && r <= to;
    if (within(0x3040, 0x30FF) || within(0xFF66, 0xFF9D)) return _japanese;
    if (within(0x1100, 0x11FF) ||
        within(0x3130, 0x318F) ||
        within(0xAC00, 0xD7AF)) {
      return _korean;
    }
    if (within(0x2E80, 0x9FFF) ||
        within(0xF900, 0xFAFF) ||
        within(0xFF00, 0xFFEF) ||
        within(0x20000, 0x3FFFF)) {
      return _han.expand((f) => f);
    }
    if (within(0x0E00, 0x0E7F)) return _thai;
    return const [];
  }

  // Windows, Apple, then Linux and Android.
  static const _common = [
    'Arial', 'Segoe UI', 'Helvetica Neue', 'Liberation Sans', 'Roboto', //
    'Noto Sans', 'DejaVu Sans', 'Segoe UI Symbol', 'Apple Symbols',
    'Noto Sans Symbols', 'Noto Sans Symbols2', 'Arial Unicode MS', 'FreeSans',
  ];
  static const _chinese = [
    'Microsoft YaHei', 'SimSun', 'SimHei', 'PingFang SC', 'Hiragino Sans GB', //
    'Heiti SC', 'STHeiti', 'Songti SC', 'Noto Sans CJK SC', 'Noto Sans SC',
    'Source Han Sans SC', 'WenQuanYi Micro Hei', 'WenQuanYi Zen Hei',
    'Droid Sans Fallback', 'Arial Unicode MS',
  ];
  static const _traditional = [
    'Microsoft JhengHei', 'MingLiU', 'PMingLiU', 'PingFang TC', 'Heiti TC', //
    'Noto Sans CJK TC', 'Noto Sans TC',
  ];
  static const _japanese = [
    'Yu Gothic', 'Meiryo', 'MS Gothic', 'Hiragino Sans', //
    'Hiragino Sans W3', 'Hiragino Kaku Gothic ProN', 'Noto Sans CJK JP',
    'Noto Sans JP', 'IPAGothic', 'IPAexGothic', 'TakaoGothic', 'VL Gothic',
    'Arial Unicode MS',
  ];
  static const _korean = [
    'Malgun Gothic', 'Gulim', 'Apple SD Gothic Neo', 'AppleGothic', //
    'Noto Sans CJK KR', 'Noto Sans KR', 'NanumGothic', 'Arial Unicode MS',
  ];
  static const _thai = [
    'Leelawadee UI', 'Tahoma', 'Thonburi', 'Noto Sans Thai', 'Loma', //
    'Garuda',
  ];
}
