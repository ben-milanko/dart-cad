/// Character formatting of part of a text run. Sizes, widths and slants are
/// relative to the run's own, so the formatting survives scaling.
class CadTextFormat {
  const CadTextFormat({
    this.color,
    this.heightScale = 1,
    this.widthFactor = 1,
    this.oblique = 0,
    this.tracking = 1,
    this.font,
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.overline = false,
    this.strike = false,
  });

  /// Resolved like `CadPrimitive.color`; null is the run's colour.
  final int? color;

  /// Cap height as a multiple of the run's.
  final double heightScale;

  /// Glyph width, on top of the run's width factor.
  final double widthFactor;

  /// Slant in radians, on top of the run's.
  final double oblique;

  /// Character spacing; 1 is normal.
  final double tracking;

  /// Font file or family name; null is the run's font.
  final String? font;
  final bool bold, italic, underline, overline, strike;

  static const plain = CadTextFormat();

  CadTextFormat copyWith({
    int? color,
    double? heightScale,
    double? widthFactor,
    double? oblique,
    double? tracking,
    String? font,
    bool? bold,
    bool? italic,
    bool? underline,
    bool? overline,
    bool? strike,
  }) => CadTextFormat(
    color: color ?? this.color,
    heightScale: heightScale ?? this.heightScale,
    widthFactor: widthFactor ?? this.widthFactor,
    oblique: oblique ?? this.oblique,
    tracking: tracking ?? this.tracking,
    font: font ?? this.font,
    bold: bold ?? this.bold,
    italic: italic ?? this.italic,
    underline: underline ?? this.underline,
    overline: overline ?? this.overline,
    strike: strike ?? this.strike,
  );

  (
    Object?,
    double,
    double,
    double,
    double,
    Object?,
    bool,
    bool,
    bool,
    bool,
    bool,
  )
  get _key => (
    color,
    heightScale,
    widthFactor,
    oblique,
    tracking,
    font,
    bold,
    italic,
    underline,
    overline,
    strike,
  );

  @override
  bool operator ==(Object other) =>
      other is CadTextFormat && other._key == _key;

  @override
  int get hashCode => _key.hashCode;
}

/// A piece of a paragraph: [CadTextSpan] or [CadTextStack].
sealed class CadTextPiece {
  const CadTextPiece(this.format);

  final CadTextFormat format;

  /// The piece without formatting.
  String get plain;
}

/// Characters sharing one format.
class CadTextSpan extends CadTextPiece {
  const CadTextSpan(this.text, [super.format = CadTextFormat.plain]);

  /// May hold tabs, but no line breaks when it comes from MTEXT.
  final String text;

  @override
  String get plain => text;

  @override
  bool operator ==(Object other) =>
      other is CadTextSpan && other.text == text && other.format == format;

  @override
  int get hashCode => Object.hash(text, format);
}

/// How the halves of a [CadTextStack] are separated.
enum CadStackKind {
  /// One above the other with a line between (`\S1/2;`).
  fraction,

  /// Side by side with a slanted line between (`\S1#2;`).
  diagonal,

  /// One above the other with nothing between (`\S+0.1^-0.2;`).
  tolerance,
}

/// Where a [CadTextStack] sits on its line (`\A0;`, `\A1;`, `\A2;`).
enum CadStackAlign { bottom, center, top }

/// Stacked text: a fraction, a tolerance, or a super- or subscript when one
/// half is empty.
class CadTextStack extends CadTextPiece {
  const CadTextStack(
    this.upper,
    this.lower, {
    this.kind = CadStackKind.fraction,
    this.align = CadStackAlign.bottom,
    CadTextFormat format = CadTextFormat.plain,
  }) : super(format);

  final String upper, lower;
  final CadStackKind kind;
  final CadStackAlign align;

  @override
  String get plain =>
      upper.isEmpty || lower.isEmpty ? '$upper$lower' : '$upper/$lower';

  @override
  bool operator ==(Object other) =>
      other is CadTextStack &&
      other.upper == upper &&
      other.lower == lower &&
      other.kind == kind &&
      other.align == align &&
      other.format == format;

  @override
  int get hashCode => Object.hash(upper, lower, kind, align, format);
}

/// Alignment a paragraph sets for itself.
enum CadParagraphAlign { left, center, right, justify }

/// Paragraph settings (`\pi-2,l2,qc,t4;`). Distances are multiples of the
/// run's text height.
class CadParagraphFormat {
  const CadParagraphFormat({
    this.align,
    this.left = 0,
    this.right = 0,
    this.firstLine = 0,
    this.tabs = const [],
  });

  /// Null follows the run's horizontal anchor.
  final CadParagraphAlign? align;
  final double left, right;

  /// Indent of the first line, relative to [left]; negative hangs.
  final double firstLine;

  /// Tab stops from the left edge; empty means every 4 text heights.
  final List<double> tabs;

  static const plain = CadParagraphFormat();

  bool get isPlain =>
      align == null &&
      left == 0 &&
      right == 0 &&
      firstLine == 0 &&
      tabs.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is CadParagraphFormat &&
      other.align == align &&
      other.left == left &&
      other.right == right &&
      other.firstLine == firstLine &&
      _sameItems(other.tabs, tabs);

  @override
  int get hashCode =>
      Object.hash(align, left, right, firstLine, Object.hashAll(tabs));
}

/// One paragraph of formatted text.
class CadTextParagraph {
  const CadTextParagraph(this.pieces, [this.format = CadParagraphFormat.plain]);

  final List<CadTextPiece> pieces;
  final CadParagraphFormat format;

  String get plain => pieces.map((p) => p.plain).join();

  /// Whether drawing [plain] in the run's own style shows the same thing.
  bool get isPlain =>
      format.isPlain &&
      pieces.every(
        (p) =>
            p is CadTextSpan &&
            p.format == CadTextFormat.plain &&
            !p.text.contains('\t'),
      );

  @override
  bool operator ==(Object other) =>
      other is CadTextParagraph &&
      other.format == format &&
      _sameItems(other.pieces, pieces);

  @override
  int get hashCode => Object.hash(format, Object.hashAll(pieces));
}

bool _sameItems(List<Object> a, List<Object> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
