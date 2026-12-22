import 'dart:convert';

import 'package:pdf_cos/pdf_cos.dart';
import 'package:pdf_document/pdf_document.dart';

/// Gives fonts used by [resources] the table of which letters their codes
/// stand for, where the PDF says it in ways pdf_graphics 16.6 doesn't
/// follow. The document changes in memory only.
void addLetterTables(
  CosDocument cos,
  CosDictionary resources, [
  Set<CosObject>? seen,
]) {
  seen ??= Set.identity();
  if (!seen.add(resources)) return;
  if (cos.resolve(resources['Font']) case final CosDictionary fonts) {
    for (final f in fonts.entries.values) {
      if (cos.resolve(f) case final CosDictionary font when seen.add(font)) {
        _fix(cos, font);
      }
    }
  }
  // Blocks have fonts of their own.
  if (cos.resolve(resources['XObject']) case final CosDictionary forms) {
    for (final f in forms.entries.values) {
      if (cos.resolve(f) case CosStream(:final dictionary)) {
        if (cos.resolve(dictionary['Resources']) case final CosDictionary own) {
          addLetterTables(cos, own, seen);
        }
      }
    }
  }
}

void _fix(CosDocument cos, CosDictionary font) {
  final table = cos.resolve(font['ToUnicode']);
  if (table is CosStream) return;
  // ODA's exporter, and so nanoCAD, names the ready-made table in which
  // codes are Unicode, instead of having one.
  if (table case CosName(value: 'Identity-H' || 'Identity-V')) {
    font['ToUnicode'] = _table([
      '<0020> <D7FF> <0020>',
      '<F900> <FFFC> <F900>',
    ]);
    return;
  }
  final encoding = cos.resolve(font['Encoding']);
  final names = encoding is CosDictionary
      ? cos.resolve(encoding['Differences'])
      : null;
  if (names is! CosArray) return;
  // Letters are glyphs called by themselves: /A is A, whatever its code.
  final ranges = <String>[];
  var code = 0;
  for (final item in names.items) {
    switch (cos.resolve(item)) {
      case CosInteger(:final value):
        code = value;
      case CosName(:final value):
        final rune = value.length == 1
            ? value.codeUnitAt(0)
            : glyphNameUnicode(value);
        if (rune != null && code >= 0 && code < 256) {
          final c = _hex(code, 2);
          ranges.add('<$c> <$c> <${_hex(rune, 4)}>');
        }
        code++;
      default:
    }
  }
  if (ranges.isNotEmpty) font['ToUnicode'] = _table(ranges);
}

String _hex(int v, int digits) =>
    v.toRadixString(16).toUpperCase().padLeft(digits, '0');

CosStream _table(List<String> ranges) => CosStream(
  CosDictionary({}),
  latin1.encode(
    '${ranges.length} beginbfrange\n${ranges.join('\n')}\nendbfrange',
  ),
);
