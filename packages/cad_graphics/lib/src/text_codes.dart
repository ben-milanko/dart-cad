import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'text_format.dart';

/// Converts single-line TEXT control codes (`%%d`, `%%p`, `%%c`, `%%nnn`)
/// to plain characters, dropping underline/overline toggles.
String plainText(String s) =>
    s.contains('%%') ? parseText(s).map((p) => p.text).join() : s;

final _threeDigits = RegExp(r'\d{3}');

/// Splits single-line TEXT at its underline (`%%u`), overline (`%%o`) and
/// strike-through (`%%k`) toggles, converting the other `%%` codes to
/// characters.
List<CadTextSpan> parseText(String s) {
  final spans = <CadTextSpan>[];
  final out = StringBuffer();
  var format = CadTextFormat.plain;
  void toggle(CadTextFormat next) {
    if (out.isNotEmpty) spans.add(CadTextSpan(out.toString(), format));
    out.clear();
    format = next;
  }

  var i = 0;
  while (i < s.length) {
    if (i + 2 < s.length && s[i] == '%' && s[i + 1] == '%') {
      i += 3;
      switch (s[i - 1].toLowerCase()) {
        case 'd':
          out.write('°');
          continue;
        case 'p':
          out.write('±');
          continue;
        case 'c':
          out.write('⌀');
          continue;
        case '%':
          out.write('%');
          continue;
        case 'u':
          toggle(format.copyWith(underline: !format.underline));
          continue;
        case 'o':
          toggle(format.copyWith(overline: !format.overline));
          continue;
        case 'k':
          toggle(format.copyWith(strike: !format.strike));
          continue;
      }
      i -= 3;
      final m = _threeDigits.matchAsPrefix(s, i + 2);
      if (m != null) {
        out.writeCharCode(int.parse(m[0]!));
        i += 5;
        continue;
      }
    }
    out.write(s[i]);
    i++;
  }
  toggle(format);
  return spans;
}

/// Strips MTEXT inline formatting to plain text with '\n' line breaks.
/// Stacked fractions become `1/2`.
String plainMText(String s) => parseMText(s).map((p) => p.plain).join('\n');

final _number = RegExp(r'([+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)(x?);?');
final _integer = RegExp(r'(\d+);?');

/// Parses an MTEXT string into formatted paragraphs.
///
/// [height] and [widthFactor] are the entity's own; absolute values in the
/// text are stored relative to them. [oblique] (radians) is the slant the
/// text starts with. [resolveColor] turns a colour code into a display
/// colour (null ignores colours).
///
/// Malformed codes are dropped or shown, never thrown on.
List<CadTextParagraph> parseMText(
  String s, {
  double height = 1,
  double widthFactor = 1,
  double oblique = 0,
  int Function(CadColor color)? resolveColor,
}) {
  final paragraphs = <CadTextParagraph>[];
  var pieces = <CadTextPiece>[];
  final out = StringBuffer();
  final groups = <(CadTextFormat, CadStackAlign)>[];
  var format = CadTextFormat(oblique: oblique);
  var stackAlign = CadStackAlign.bottom;
  var paragraph = CadParagraphFormat.plain;

  void flush() {
    if (out.isEmpty) return;
    // %%u and friends aren't MTEXT codes, so only the characters count.
    pieces.add(CadTextSpan(plainText(out.toString()), format));
    out.clear();
  }

  void setFormat(CadTextFormat f) {
    if (f == format) return;
    flush();
    format = f;
  }

  void setColor(CadColor c) {
    if (resolveColor == null) return;
    setFormat(format.copyWith(color: resolveColor(c)));
  }

  void endParagraph() {
    flush();
    paragraphs.add(CadTextParagraph(pieces, paragraph));
    pieces = [];
  }

  var i = 0;

  /// The argument up to the closing `;`, moving past it.
  String argument() {
    final end = s.indexOf(';', i);
    final arg = end < 0 ? s.substring(i) : s.substring(i, end);
    i = end < 0 ? s.length : end + 1;
    return arg;
  }

  /// A numeric argument; without a valid one only the code is dropped.
  void number(void Function(double value, bool relative) apply) {
    final m = _number.matchAsPrefix(s, i);
    if (m == null) return;
    i = m.end;
    final v = double.tryParse(m[1]!);
    if (v != null && v.isFinite) apply(v, m[2]!.isNotEmpty);
  }

  while (i < s.length) {
    final ch = s[i];
    if (ch == '{') {
      groups.add((format, stackAlign));
      i++;
      continue;
    }
    if (ch == '}') {
      if (groups.isNotEmpty) {
        final (f, a) = groups.removeLast();
        setFormat(f);
        stackAlign = a;
      }
      i++;
      continue;
    }
    if (ch == '\n') {
      endParagraph();
      i++;
      continue;
    }
    if (ch == '^' && i + 1 < s.length) {
      final c = s[i + 1];
      if (c == 'I' || c == 'J' || c == 'M' || c == ' ') {
        if (c == 'I') out.write('\t');
        if (c == 'J') endParagraph();
        if (c == ' ') out.write('^');
        i += 2;
        continue;
      }
    }
    if (ch != r'\' || i + 1 >= s.length) {
      out.write(ch);
      i++;
      continue;
    }
    final code = s[i + 1];
    i += 2;
    switch (code) {
      case 'P':
      case 'N':
        endParagraph();
      case '~':
        out.write('\u00a0');
      case 'L':
      case 'l':
        setFormat(format.copyWith(underline: code == 'L'));
      case 'O':
      case 'o':
        setFormat(format.copyWith(overline: code == 'O'));
      case 'K':
      case 'k':
        setFormat(format.copyWith(strike: code == 'K'));
      case 'S':
        flush();
        final (stack, end) = _stack(s, i, format, stackAlign);
        pieces.add(stack);
        i = end;
      case 'f':
      case 'F':
        final parts = argument().split('|');
        final name = parts.first.trim();
        bool flag(String f) =>
            parts.skip(1).any((p) => p.trim().toLowerCase() == '${f}1');
        setFormat(
          format.copyWith(
            font: name.isEmpty ? null : name,
            bold: flag('b'),
            italic: flag('i'),
          ),
        );
      case 'H':
        number((v, relative) {
          if (v <= 0) return;
          final scale = relative ? format.heightScale * v : v / height;
          if (scale.isFinite && scale > 0) {
            setFormat(format.copyWith(heightScale: scale));
          }
        });
      case 'W':
        number((v, relative) {
          if (v <= 0) return;
          final w = relative ? format.widthFactor * v : v / widthFactor;
          setFormat(format.copyWith(widthFactor: w));
        });
      case 'T':
        number((v, relative) {
          if (v <= 0) return;
          setFormat(
            format.copyWith(tracking: relative ? format.tracking * v : v),
          );
        });
      case 'Q':
        number((v, _) {
          if (v.abs() >= 86) return;
          setFormat(format.copyWith(oblique: v * math.pi / 180));
        });
      case 'C':
      case 'c':
        final m = _integer.matchAsPrefix(s, i);
        if (m == null) break;
        i = m.end;
        final v = int.tryParse(m[1]!);
        if (v == null) break;
        if (code == 'c') {
          // Stored blue-green-red, unlike every other true colour.
          setColor(
            CadTrueColor((v & 0xFF) << 16 | (v & 0xFF00) | (v >> 16 & 0xFF)),
          );
        } else if (v == 0) {
          setColor(CadColor.byBlock);
        } else if (v == 256) {
          setColor(CadColor.byLayer);
        } else if (v < 256) {
          setColor(CadIndexColor(v));
        }
      case 'A':
        final m = _integer.matchAsPrefix(s, i);
        if (m == null) break;
        i = m.end;
        final v = int.tryParse(m[1]!) ?? 0;
        stackAlign = CadStackAlign.values[v > 2 ? 0 : v];
      case 'p':
        paragraph = _paragraph(argument(), paragraph);
      default:
        // An escaped character (`\\`, `\{`, `\}`), or an unknown code,
        // which is shown as is.
        out.write(code);
    }
  }
  endParagraph();
  return paragraphs;
}

/// Parses the stack whose body starts at [i]; also returns where it ends.
(CadTextStack, int) _stack(
  String s,
  int i,
  CadTextFormat format,
  CadStackAlign align,
) {
  final halves = [StringBuffer(), StringBuffer()];
  CadStackKind? kind;
  while (i < s.length && s[i] != ';') {
    if (s[i] == r'\' && i + 1 < s.length) {
      halves[kind == null ? 0 : 1].write(s[i + 1]);
      i += 2;
      continue;
    }
    final k = switch (s[i]) {
      '/' => CadStackKind.fraction,
      '#' => CadStackKind.diagonal,
      '^' => CadStackKind.tolerance,
      _ => null,
    };
    if (kind == null && k != null) {
      kind = k;
    } else {
      halves[kind == null ? 0 : 1].write(s[i]);
    }
    i++;
  }
  String half(int n) => plainText(halves[n].toString()).trim();
  return (
    CadTextStack(
      half(0),
      half(1),
      kind: kind ?? CadStackKind.tolerance,
      align: align,
      format: format,
    ),
    math.min(i + 1, s.length),
  );
}

/// Applies `\p` arguments (`xi-3,l3,qc,t3,8`) on top of [old].
CadParagraphFormat _paragraph(String args, CadParagraphFormat old) {
  var align = old.align;
  var left = old.left, right = old.right, first = old.firstLine;
  var tabs = old.tabs;
  var inTabs = false;
  for (var a in args.split(',')) {
    a = a.trim();
    while (a.startsWith('x')) {
      a = a.substring(1);
    }
    if (a.isEmpty) continue;
    final rest = a.substring(1);
    // `*` puts a value back to its default, so an unreadable one may too.
    final v = double.tryParse(rest) ?? 0;
    switch (a[0]) {
      case 'i':
        first = v;
        inTabs = false;
      case 'l':
        left = v;
        inTabs = false;
      case 'r' when !inTabs:
        right = v;
      case 'q':
        align = switch (rest) {
          'l' => CadParagraphAlign.left,
          'c' => CadParagraphAlign.center,
          'r' => CadParagraphAlign.right,
          'j' || 'd' => CadParagraphAlign.justify,
          _ => null,
        };
        inTabs = false;
      case 't':
        inTabs = true;
        tabs = [if (v > 0) v];
      default:
        // More tab stops; `c` and `r` ones are treated as left stops.
        if (!inTabs) break;
        final stop = 'cr'.contains(a[0]) ? v : double.tryParse(a) ?? 0;
        if (stop > 0) tabs = [...tabs, stop];
    }
  }
  return CadParagraphFormat(
    align: align,
    left: left,
    right: right,
    firstLine: first,
    tabs: tabs,
  );
}
