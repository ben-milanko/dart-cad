import 'package:cad_model/cad_model.dart';

import 'entity_ops.dart';

/// A font for text styles: a file, and for TrueType and OpenType fonts the
/// family in it.
class CadFontChoice {
  const CadFontChoice(
    this.file, {
    this.typeface = '',
    this.bold = false,
    this.italic = false,
  });

  /// `romans.shx`, `arialbd.ttf`.
  final String file;

  /// Empty for SHX fonts.
  final String typeface;
  final bool bold, italic;

  /// [style] in this font. A big font only goes with an SHX font.
  CadTextStyle applyTo(CadTextStyle style) => style.copyWith(
    font: file,
    bigFont: typeface.isEmpty ? null : '',
    typeface: typeface,
    bold: bold,
    italic: italic,
  );
}

/// The style of [drawing] called [name], in any case.
CadTextStyle? textStyleNamed(CadDrawing drawing, String name) =>
    drawing.textStyles[name] ??
    drawing.textStyles.values
        .where((s) => s.name.toUpperCase() == name.toUpperCase())
        .firstOrNull;

/// A style that is [like] but in [font]: one that [drawing] has, or a new one
/// named after the font, which still has to be defined.
CadTextStyle textStyleInFont(
  CadDrawing drawing,
  CadFontChoice font, {
  required CadTextStyle like,
}) {
  final wanted = font.applyTo(like);
  String shown(CadTextStyle s) => s.shownFont.toLowerCase();
  for (final s in [like, ...drawing.textStyles.values]) {
    if (!s.fromXref &&
        textStyleNamed(drawing, s.name) != null &&
        shown(s) == shown(wanted) &&
        s.bigFont.toLowerCase() == wanted.bigFont.toLowerCase() &&
        s.height == wanted.height &&
        s.widthFactor == wanted.widthFactor &&
        s.oblique == wanted.oblique) {
      return s;
    }
  }
  final base = font.typeface.isEmpty
      ? font.file.replaceFirst(RegExp(r'\.\w+$'), '')
      : [
          font.typeface,
          if (font.bold) 'Bold',
          if (font.italic) 'Italic',
        ].join(' ');
  // Characters no name in a drawing may have.
  final plain = base.replaceAll(RegExp(r'[<>/\\":;?*|,=`]'), '').trim();
  final stem = plain.isEmpty ? 'Style' : plain;
  var name = stem;
  for (var i = 2; textStyleNamed(drawing, name) != null; i++) {
    name = '$stem $i';
  }
  return wanted.copyWith(name: name, fromXref: false);
}

/// [e], a [CadText] or [CadMText], in [style] and as wide and slanted as that
/// says; anything else as it is. With [plain] a paragraph loses fonts of its
/// own, which would hide the style's.
CadEntity withTextStyle(
  CadEntity e,
  CadTextStyle style, {
  bool plain = false,
}) => switch (e) {
  CadText() => copyText(
    e,
    style: style.name,
    widthFactor: style.widthFactor,
    oblique: style.oblique,
  ),
  CadMText() => copyMText(
    e,
    style: style.name,
    text: plain ? withoutFontCodes(e.text) : null,
  ),
  _ => e,
};

/// MTEXT contents without the codes that change the font (`\fArial|b0;`).
String withoutFontCodes(String text) => text.replaceAllMapped(
  // Whole pairs, so that the second half of \\ starts nothing.
  RegExp(r'\\[fF][^;\\{}]*;|\\.', dotAll: true),
  (m) => m[0]!.length > 2 && 'fF'.contains(m[0]![1]) ? '' : m[0]!,
);
