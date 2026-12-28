/// A drawing font mapped to a font family a viewer can ask the platform for.
class CadFont {
  const CadFont(
    this.family, {
    this.fallback = const [],
    this.bold = false,
    this.italic = false,
    this.condensed = false,
  });

  /// Null is the viewer's default font (stroked SHX fonts, which no
  /// platform has).
  final String? family;

  /// Families that look alike, best first, for when [family] is missing.
  final List<String> fallback;

  /// The font file is itself a bold or italic face.
  final bool bold, italic;

  /// Set for Arial Narrow: without it or a [fallback], Arial at
  /// [condensedWidth] takes the same room.
  final bool condensed;

  /// Arial Narrow's width relative to Arial's.
  static const condensedWidth = 0.82;
}

/// Height of capitals relative to the font size, by which text heights are
/// scaled. It is Arial's, the usual drawing font, and Helvetica's within
/// half a percent; text drawn by it is as wide as in the plots.
const cadCapHeight = 0.716;

const _sans = ['Helvetica', 'Liberation Sans', 'Arimo'];
const _serif = ['Times', 'Liberation Serif', 'Tinos', 'Noto Serif', 'serif'];
const _mono = ['Courier', 'Liberation Mono', 'Cousine', 'monospace'];

const _fallbacks = {
  'arial': _sans,
  'times new roman': _serif,
  'courier new': _mono,
  'arial narrow': ['Liberation Sans Narrow'],
  'calibri': ['Carlito'],
  'cambria': ['Caladea'],
};

/// Font files whose name isn't their family's: family, bold, italic.
const _files = <String, (String, bool, bool)>{
  'arial': ('Arial', false, false),
  'arialbd': ('Arial', true, false),
  'ariali': ('Arial', false, true),
  'arialbi': ('Arial', true, true),
  'ariblk': ('Arial Black', false, false),
  'arialn': ('Arial Narrow', false, false),
  'arialnb': ('Arial Narrow', true, false),
  'arialni': ('Arial Narrow', false, true),
  'arialnbi': ('Arial Narrow', true, true),
  'times': ('Times New Roman', false, false),
  'timesbd': ('Times New Roman', true, false),
  'timesi': ('Times New Roman', false, true),
  'timesbi': ('Times New Roman', true, true),
  'cour': ('Courier New', false, false),
  'courbd': ('Courier New', true, false),
  'couri': ('Courier New', false, true),
  'courbi': ('Courier New', true, true),
  'calibri': ('Calibri', false, false),
  'calibrib': ('Calibri', true, false),
  'calibrii': ('Calibri', false, true),
  'calibriz': ('Calibri', true, true),
  'verdana': ('Verdana', false, false),
  'verdanab': ('Verdana', true, false),
  'verdanai': ('Verdana', false, true),
  'verdanaz': ('Verdana', true, true),
  'tahoma': ('Tahoma', false, false),
  'tahomabd': ('Tahoma', true, false),
  'trebuc': ('Trebuchet MS', false, false),
  'trebucbd': ('Trebuchet MS', true, false),
  'georgia': ('Georgia', false, false),
  'georgiab': ('Georgia', true, false),
  'segoeui': ('Segoe UI', false, false),
  'segoeuib': ('Segoe UI', true, false),
  'gothic': ('Century Gothic', false, false),
  'gothicb': ('Century Gothic', true, false),
  'cambria': ('Cambria', false, false),
  'cambriab': ('Cambria', true, false),
  'consola': ('Consolas', false, false),
  'consolab': ('Consolas', true, false),
  'msgothic': ('MS Gothic', false, false),
  'simsun': ('SimSun', false, false),
  'simhei': ('SimHei', false, false),
  'malgun': ('Malgun Gothic', false, false),
};

/// AutoCAD's stroked fonts with a shape a common family resembles.
const _shx = <String, CadFont>{
  'romanc': CadFont('Times New Roman', fallback: _serif),
  'romant': CadFont('Times New Roman', fallback: _serif),
  'complex': CadFont('Times New Roman', fallback: _serif),
  'italicc': CadFont('Times New Roman', fallback: _serif, italic: true),
  'italict': CadFont('Times New Roman', fallback: _serif, italic: true),
  'italic': CadFont('Times New Roman', fallback: _serif, italic: true),
  'monotxt': CadFont('Courier New', fallback: _mono),
};

/// Stroked fonts often named without their extension.
const _strokedNames = {
  'txt',
  'simplex',
  'romans',
  'romand',
  'isocp',
  'isocp2',
  'isocp3',
  'isoct',
  'isoct2',
  'isoct3',
  'standard',
};

final _separators = RegExp(r'[\\/]');
final _extension = RegExp(r'\.(shx|ttf|ttc|otf)$');

final _face = RegExp(r'^([^|]*[^|\s][^|]*)\|b([01])\|i([01])$');

/// Maps a text style's font file (`arialbd.ttf`, `romans.shx`) or an MTEXT
/// font name (`Arial`) to a family.
CadFont resolveCadFont(String name) {
  // A family with its face, as in MTEXT.
  if (_face.firstMatch(name) case final m?) {
    final family = m[1]!.trim(), key = family.toLowerCase();
    return CadFont(
      family,
      fallback: _fallbacks[key] ?? const [],
      bold: m[2] == '1',
      italic: m[3] == '1',
      condensed: key == 'arial narrow',
    );
  }
  // MTEXT may name a big font too, after a comma.
  var base = name.split(',').first.split(_separators).last.trim();
  // A leading @ is the font turned for vertical writing.
  if (base.startsWith('@')) base = base.substring(1);
  final lower = base.toLowerCase();
  final ext = _extension.firstMatch(lower)?[1];
  final stem = ext == null ? lower : lower.substring(0, lower.length - 4);
  if (stem.isEmpty) return const CadFont(null);
  if (ext == 'shx' || ext == null) {
    if (_shx[stem] case final f?) return f;
    if (ext == 'shx' || _strokedNames.contains(stem)) {
      return const CadFont(null);
    }
  }
  final file = ext == null ? null : _files[stem];
  final family = file?.$1 ?? base.substring(0, stem.length);
  final key = family.toLowerCase();
  return CadFont(
    family,
    fallback: _fallbacks[key] ?? const [],
    bold: file?.$2 ?? false,
    italic: file?.$3 ?? false,
    condensed: key == 'arial narrow',
  );
}
