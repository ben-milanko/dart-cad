/// Converts single-line TEXT control codes (`%%d`, `%%p`, `%%c`, `%%nnn`)
/// to plain characters, dropping underline/overline toggles.
String plainText(String s) {
  if (!s.contains('%%')) return s;
  final out = StringBuffer();
  var i = 0;
  while (i < s.length) {
    if (i + 2 < s.length && s[i] == '%' && s[i + 1] == '%') {
      final c = s[i + 2].toLowerCase();
      switch (c) {
        case 'd':
          out.write('°');
          i += 3;
          continue;
        case 'p':
          out.write('±');
          i += 3;
          continue;
        case 'c':
          out.write('⌀');
          i += 3;
          continue;
        case '%':
          out.write('%');
          i += 3;
          continue;
        case 'u':
        case 'o':
        case 'k':
          i += 3;
          continue;
      }
      final m = RegExp(r'^\d{3}').firstMatch(s.substring(i + 2));
      if (m != null) {
        out.writeCharCode(int.parse(m[0]!));
        i += 5;
        continue;
      }
    }
    out.write(s[i]);
    i++;
  }
  return out.toString();
}

/// Strips MTEXT inline formatting to plain text with '\n' line breaks.
///
/// Handles paragraph breaks (`\P`), non-breaking spaces (`\~`), escaped
/// characters, formatting groups, stacked fractions (`\S1/2;` -> "1/2"),
/// and parameterised codes such as `\f...;`, `\H...;`, `\C...;`.
String plainMText(String s) {
  final out = StringBuffer();
  var i = 0;
  while (i < s.length) {
    final ch = s[i];
    if (ch == '{' || ch == '}') {
      i++;
      continue;
    }
    if (ch != r'\' || i + 1 >= s.length) {
      out.write(ch);
      i++;
      continue;
    }
    final code = s[i + 1];
    switch (code) {
      case 'P':
      case 'N':
        out.write('\n');
        i += 2;
      case '~':
        out.write(' ');
        i += 2;
      case r'\':
      case '{':
      case '}':
        out.write(code);
        i += 2;
      case 'L':
      case 'l':
      case 'O':
      case 'o':
      case 'K':
      case 'k':
        i += 2;
      case 'S':
        final end = s.indexOf(';', i + 2);
        final body = end < 0 ? s.substring(i + 2) : s.substring(i + 2, end);
        out.write(body.replaceAll('^', '/').replaceAll('#', '/'));
        i = end < 0 ? s.length : end + 1;
      case 'f':
      case 'F':
      case 'H':
      case 'W':
      case 'Q':
      case 'T':
      case 'A':
      case 'C':
      case 'c':
      case 'p':
        final end = s.indexOf(';', i + 2);
        i = end < 0 ? s.length : end + 1;
      default:
        // Unknown escape: keep the character.
        out.write(code);
        i += 2;
    }
  }
  return plainText(out.toString());
}
