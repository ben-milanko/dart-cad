import 'dart:typed_data';

import 'cjk_tables.dart';

/// A code page: how 8-bit drawing text maps to Unicode.
///
/// The lower half of every page is ASCII. Korean Johab (1361) is the one
/// page AutoCAD uses that is not covered.
sealed class CadCodePage {
  const CadCodePage._(this.name);

  /// Name for messages, such as `Windows-1251`.
  final String name;

  /// Windows-1252, the default when a drawing does not name a page.
  static final CadCodePage windows1252 = _pages['ansi1252']!;

  /// The page AutoCAD calls [name] (`ANSI_1251`, `dos866`, `ISO8859-5`,
  /// `mac-roman`, `gb2312`), ignoring case and punctuation. Plain `ascii`
  /// is read as Windows-1252, which extends it. Null when unknown.
  static CadCodePage? named(String name) {
    final key = name.toLowerCase().replaceAll(_punctuation, '');
    return switch (key) {
      'ascii' => windows1252,
      'ansi932' || 'dos932' => _japanese,
      // GBK and Windows-949 extend the older national standards.
      'ansi936' || 'gb2312' => _simplifiedChinese,
      'ansi949' || 'ksc5601' => _korean,
      'ansi950' || 'big5' => _traditionalChinese,
      _ => _pages[key],
    };
  }

  /// Whether some characters take two bytes.
  bool get isDoubleByte => this is _DoubleByte;

  static final _punctuation = RegExp('[^a-z0-9]');

  static final _japanese = _DoubleByte('Windows-932', cp932);
  static final _simplifiedChinese = _DoubleByte('Windows-936', cp936);
  static final _korean = _DoubleByte('Windows-949', cp949);
  static final _traditionalChinese = _DoubleByte('Windows-950', cp950);

  /// The byte, or the two bytes as one number, that [rune] is in this page;
  /// null when it isn't in it.
  int? encode(int rune) => rune < 0x80 ? rune : _codes[rune];

  /// Codes of the characters above ASCII, made when first asked for.
  Map<int, int> get _codes;

  /// Decodes [bytes]. Undefined bytes become U+FFFD.
  String decode(Uint8List bytes);

  /// Expands AutoCAD's `\M+nXXXX` escapes: the bytes XXXX of a character in
  /// East Asian code page n. An escape for Johab (4) or an undefined
  /// character stays as it is.
  static String expandMultibyteEscapes(String s) => s.contains(r'\')
      ? s.replaceAllMapped(_multibyteEscape, (m) {
          final page = switch (m[1]) {
            '1' => _japanese,
            '2' => _traditionalChinese,
            '3' => _korean,
            '5' => _simplifiedChinese,
            _ => null,
          };
          final unit = page?._pair(
            int.parse(m[2]!, radix: 16),
            int.parse(m[3]!, radix: 16),
          );
          return unit == null || unit == 0 ? m[0]! : String.fromCharCode(unit);
        })
      : s;

  static final _multibyteEscape = RegExp(
    r'\\[Mm]\+([1-5])([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})',
  );
}

class _SingleByte extends CadCodePage {
  const _SingleByte(super.name, this._high) : super._();

  static final _reverse = Expando<Map<int, int>>();

  @override
  Map<int, int> get _codes => _reverse[this] ??= {
    for (var c = 0xFF; c >= 0x80; c--)
      if (_high.codeUnitAt(c - 0x80) != 0xFFFD) _high.codeUnitAt(c - 0x80): c,
  };

  /// The characters for bytes 0x80-0xFF. Bytes a page leaves undefined are
  /// C1 controls below 0xA0, as Windows decodes them, and U+FFFD above.
  final String _high;

  @override
  String decode(Uint8List bytes) {
    final units = Uint16List(bytes.length);
    for (var i = 0; i < bytes.length; i++) {
      final c = bytes[i];
      units[i] = c < 0x80 ? c : _high.codeUnitAt(c - 0x80);
    }
    return String.fromCharCodes(units);
  }
}

class _DoubleByte extends CadCodePage {
  _DoubleByte(super.name, this._packed) : super._();

  final String _packed;

  /// Characters for bytes 0x80-0xFF, then for pairs; 0 where undefined.
  /// Unpacked on first use, since few drawings need it.
  late final Uint16List _table = _unpack(_packed);

  static const _trails = 191;

  // The first of two codes for the same character wins.
  @override
  late final Map<int, int> _codes = () {
    final out = <int, int>{};
    for (var i = 0; i < _table.length; i++) {
      if (_table[i] == 0) continue;
      final pair = i - 128;
      out.putIfAbsent(
        _table[i],
        () => i < 128
            ? i + 0x80
            : (0x81 + pair ~/ _trails) << 8 | (0x40 + pair % _trails),
      );
    }
    return out;
  }();

  /// Reads the format cjk_tables.dart describes.
  static Uint16List _unpack(String packed) {
    final table = Uint16List(128 + 126 * _trails);
    var at = 0;
    for (var i = 0; i < packed.length;) {
      final c = packed.codeUnitAt(i++);
      if (c >= 0x80) {
        table[at++] = c;
        continue;
      }
      var n = 0;
      while (i < packed.length && packed.codeUnitAt(i) < 0x3A) {
        final digit = packed.codeUnitAt(i) - 0x30;
        if (digit < 0) break; // The next + or -.
        n = n * 10 + digit;
        i++;
      }
      if (c == 0x2D) {
        at += n;
      } else {
        for (; n > 0; n--, at++) {
          table[at] = table[at - 1] + 1;
        }
      }
    }
    return table;
  }

  /// The character for a byte pair, or 0.
  int _pair(int lead, int trail) =>
      lead > 0x80 && lead < 0xFF && trail >= 0x40 && trail < 0xFF
      ? _table[128 + (lead - 0x81) * _trails + trail - 0x40]
      : 0;

  @override
  String decode(Uint8List bytes) {
    final units = Uint16List(bytes.length);
    var n = 0;
    for (var i = 0; i < bytes.length; i++) {
      final c = bytes[i];
      var unit = c < 0x80 ? c : _table[c - 0x80];
      if (unit == 0 && c >= 0x80) {
        final trail = i + 1 < bytes.length ? bytes[i + 1] : 0;
        unit = _pair(c, trail);
        // An ASCII byte after a bad lead byte is kept: it may be a line end.
        if (unit != 0 || trail >= 0x80) i++;
        if (unit == 0) unit = 0xFFFD;
      }
      units[n++] = unit;
    }
    return String.fromCharCodes(units, 0, n);
  }
}

// Generated from Python's codecs, which follow the Unicode Consortium's
// mapping tables. Combining, right-to-left and invisible characters are
// escaped to keep the source readable.
const _pages = <String, CadCodePage>{
  'ansi874': _SingleByte(
    'Windows-874',
    '€\u0081\u0082\u0083\u0084…\u0086\u0087'
        '\u0088\u0089\u008A\u008B\u008C\u008D\u008E\u008F'
        '\u0090‘’“”•–—\u0098\u0099\u009A\u009B\u009C\u009D\u009E\u009F'
        '\u00A0\u0E01\u0E02\u0E03\u0E04\u0E05\u0E06\u0E07'
        '\u0E08\u0E09\u0E0A\u0E0B\u0E0C\u0E0D\u0E0E\u0E0F'
        '\u0E10\u0E11\u0E12\u0E13\u0E14\u0E15\u0E16\u0E17'
        '\u0E18\u0E19\u0E1A\u0E1B\u0E1C\u0E1D\u0E1E\u0E1F'
        '\u0E20\u0E21\u0E22\u0E23\u0E24\u0E25\u0E26\u0E27'
        '\u0E28\u0E29\u0E2A\u0E2B\u0E2C\u0E2D\u0E2E\u0E2F'
        '\u0E30\u0E31\u0E32\u0E33\u0E34\u0E35\u0E36\u0E37'
        '\u0E38\u0E39\u0E3A\uFFFD\uFFFD\uFFFD\uFFFD\u0E3F'
        '\u0E40\u0E41\u0E42\u0E43\u0E44\u0E45\u0E46\u0E47'
        '\u0E48\u0E49\u0E4A\u0E4B\u0E4C\u0E4D\u0E4E\u0E4F'
        '\u0E50\u0E51\u0E52\u0E53\u0E54\u0E55\u0E56\u0E57'
        '\u0E58\u0E59\u0E5A\u0E5B\uFFFD\uFFFD\uFFFD\uFFFD',
  ),
  'ansi1250': _SingleByte(
    'Windows-1250',
    '€\u0081‚\u0083„…†‡\u0088‰Š‹ŚŤŽŹ'
        '\u0090‘’“”•–—\u0098™š›śťžź'
        '\u00A0\u02C7\u02D8Ł¤Ą¦§\u00A8©Ş«¬\u00AD®Ż'
        '°±\u02DBł\u00B4µ¶·\u00B8ąş»Ľ\u02DDľż'
        'ŔÁÂĂÄĹĆÇČÉĘËĚÍÎĎ'
        'ĐŃŇÓÔŐÖ×ŘŮÚŰÜÝŢß'
        'ŕáâăäĺćçčéęëěíîď'
        'đńňóôőö÷řůúűüýţ\u02D9',
  ),
  'ansi1251': _SingleByte(
    'Windows-1251',
    'ЂЃ‚ѓ„…†‡€‰Љ‹ЊЌЋЏ'
        'ђ‘’“”•–—\u0098™љ›њќћџ'
        '\u00A0ЎўЈ¤Ґ¦§Ё©Є«¬\u00AD®Ї'
        '°±Ііґµ¶·ё№є»јЅѕї'
        'АБВГДЕЖЗИЙКЛМНОП'
        'РСТУФХЦЧШЩЪЫЬЭЮЯ'
        'абвгдежзийклмноп'
        'рстуфхцчшщъыьэюя',
  ),
  'ansi1252': _SingleByte(
    'Windows-1252',
    '€\u0081‚ƒ„…†‡\u02C6‰Š‹Œ\u008DŽ\u008F'
        '\u0090‘’“”•–—\u02DC™š›œ\u009DžŸ'
        '\u00A0¡¢£¤¥¦§\u00A8©ª«¬\u00AD®\u00AF'
        '°±²³\u00B4µ¶·\u00B8¹º»¼½¾¿'
        'ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏ'
        'ÐÑÒÓÔÕÖ×ØÙÚÛÜÝÞß'
        'àáâãäåæçèéêëìíîï'
        'ðñòóôõö÷øùúûüýþÿ',
  ),
  'ansi1253': _SingleByte(
    'Windows-1253',
    '€\u0081‚ƒ„…†‡\u0088‰\u008A‹\u008C\u008D\u008E\u008F'
        '\u0090‘’“”•–—\u0098™\u009A›\u009C\u009D\u009E\u009F'
        '\u00A0\u0385Ά£¤¥¦§\u00A8©\uFFFD«¬\u00AD®―'
        '°±²³\u0384µ¶·ΈΉΊ»Ό½ΎΏ'
        'ΐΑΒΓΔΕΖΗΘΙΚΛΜΝΞΟ'
        'ΠΡ\uFFFDΣΤΥΦΧΨΩΪΫάέήί'
        'ΰαβγδεζηθικλμνξο'
        'πρςστυφχψωϊϋόύώ\uFFFD',
  ),
  'ansi1254': _SingleByte(
    'Windows-1254',
    '€\u0081‚ƒ„…†‡\u02C6‰Š‹Œ\u008D\u008E\u008F'
        '\u0090‘’“”•–—\u02DC™š›œ\u009D\u009EŸ'
        '\u00A0¡¢£¤¥¦§\u00A8©ª«¬\u00AD®\u00AF'
        '°±²³\u00B4µ¶·\u00B8¹º»¼½¾¿'
        'ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏ'
        'ĞÑÒÓÔÕÖ×ØÙÚÛÜİŞß'
        'àáâãäåæçèéêëìíîï'
        'ğñòóôõö÷øùúûüışÿ',
  ),
  'ansi1255': _SingleByte(
    'Windows-1255',
    '€\u0081‚ƒ„…†‡\u02C6‰\u008A‹\u008C\u008D\u008E\u008F'
        '\u0090‘’“”•–—\u02DC™\u009A›\u009C\u009D\u009E\u009F'
        '\u00A0¡¢£₪¥¦§\u00A8©×«¬\u00AD®\u00AF'
        '°±²³\u00B4µ¶·\u00B8¹÷»¼½¾¿'
        '\u05B0\u05B1\u05B2\u05B3\u05B4\u05B5\u05B6\u05B7'
        '\u05B8\u05B9\uFFFD\u05BB\u05BC\u05BD\u05BE\u05BF'
        '\u05C0\u05C1\u05C2\u05C3\u05F0\u05F1\u05F2\u05F3'
        '\u05F4\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD'
        '\u05D0\u05D1\u05D2\u05D3\u05D4\u05D5\u05D6\u05D7'
        '\u05D8\u05D9\u05DA\u05DB\u05DC\u05DD\u05DE\u05DF'
        '\u05E0\u05E1\u05E2\u05E3\u05E4\u05E5\u05E6\u05E7'
        '\u05E8\u05E9\u05EA\uFFFD\uFFFD\u200E\u200F\uFFFD',
  ),
  'ansi1256': _SingleByte(
    'Windows-1256',
    '€\u067E‚ƒ„…†‡\u02C6‰\u0679‹Œ\u0686\u0698\u0688'
        '\u06AF‘’“”•–—\u06A9™\u0691›œ\u200C\u200D\u06BA'
        '\u00A0\u060C¢£¤¥¦§\u00A8©\u06BE«¬\u00AD®\u00AF'
        '°±²³\u00B4µ¶·\u00B8¹\u061B»¼½¾\u061F'
        '\u06C1\u0621\u0622\u0623\u0624\u0625\u0626\u0627'
        '\u0628\u0629\u062A\u062B\u062C\u062D\u062E\u062F'
        '\u0630\u0631\u0632\u0633\u0634\u0635\u0636×'
        '\u0637\u0638\u0639\u063A\u0640\u0641\u0642\u0643'
        'à\u0644â\u0645\u0646\u0647\u0648çèéêë\u0649\u064Aîï'
        '\u064B\u064C\u064D\u064Eô\u064F\u0650÷'
        '\u0651ù\u0652ûü\u200E\u200F\u06D2',
  ),
  'ansi1257': _SingleByte(
    'Windows-1257',
    '€\u0081‚\u0083„…†‡\u0088‰\u008A‹\u008C\u00A8\u02C7\u00B8'
        '\u0090‘’“”•–—\u0098™\u009A›\u009C\u00AF\u02DB\u009F'
        '\u00A0\uFFFD¢£¤\uFFFD¦§Ø©Ŗ«¬\u00AD®Æ'
        '°±²³\u00B4µ¶·ø¹ŗ»¼½¾æ'
        'ĄĮĀĆÄÅĘĒČÉŹĖĢĶĪĻ'
        'ŠŃŅÓŌÕÖ×ŲŁŚŪÜŻŽß'
        'ąįāćäåęēčéźėģķīļ'
        'šńņóōõö÷ųłśūüżž\u02D9',
  ),
  'ansi1258': _SingleByte(
    'Windows-1258',
    '€\u0081‚ƒ„…†‡\u02C6‰\u008A‹Œ\u008D\u008E\u008F'
        '\u0090‘’“”•–—\u02DC™\u009A›œ\u009D\u009EŸ'
        '\u00A0¡¢£¤¥¦§\u00A8©ª«¬\u00AD®\u00AF'
        '°±²³\u00B4µ¶·\u00B8¹º»¼½¾¿'
        'ÀÁÂĂÄÅÆÇÈÉÊË\u0300ÍÎÏ'
        'ĐÑ\u0309ÓÔƠÖ×ØÙÚÛÜƯ\u0303ß'
        'àáâăäåæçèéêë\u0301íîï'
        'đñ\u0323óôơö÷øùúûüư₫ÿ',
  ),
  'iso88591': _SingleByte(
    'ISO 8859-1',
    '\u0080\u0081\u0082\u0083\u0084\u0085\u0086\u0087'
        '\u0088\u0089\u008A\u008B\u008C\u008D\u008E\u008F'
        '\u0090\u0091\u0092\u0093\u0094\u0095\u0096\u0097'
        '\u0098\u0099\u009A\u009B\u009C\u009D\u009E\u009F'
        '\u00A0¡¢£¤¥¦§\u00A8©ª«¬\u00AD®\u00AF'
        '°±²³\u00B4µ¶·\u00B8¹º»¼½¾¿'
        'ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏ'
        'ÐÑÒÓÔÕÖ×ØÙÚÛÜÝÞß'
        'àáâãäåæçèéêëìíîï'
        'ðñòóôõö÷øùúûüýþÿ',
  ),
  'iso88592': _SingleByte(
    'ISO 8859-2',
    '\u0080\u0081\u0082\u0083\u0084\u0085\u0086\u0087'
        '\u0088\u0089\u008A\u008B\u008C\u008D\u008E\u008F'
        '\u0090\u0091\u0092\u0093\u0094\u0095\u0096\u0097'
        '\u0098\u0099\u009A\u009B\u009C\u009D\u009E\u009F'
        '\u00A0Ą\u02D8Ł¤ĽŚ§\u00A8ŠŞŤŹ\u00ADŽŻ'
        '°ą\u02DBł\u00B4ľś\u02C7\u00B8šşťź\u02DDžż'
        'ŔÁÂĂÄĹĆÇČÉĘËĚÍÎĎ'
        'ĐŃŇÓÔŐÖ×ŘŮÚŰÜÝŢß'
        'ŕáâăäĺćçčéęëěíîď'
        'đńňóôőö÷řůúűüýţ\u02D9',
  ),
  'iso88593': _SingleByte(
    'ISO 8859-3',
    '\u0080\u0081\u0082\u0083\u0084\u0085\u0086\u0087'
        '\u0088\u0089\u008A\u008B\u008C\u008D\u008E\u008F'
        '\u0090\u0091\u0092\u0093\u0094\u0095\u0096\u0097'
        '\u0098\u0099\u009A\u009B\u009C\u009D\u009E\u009F'
        '\u00A0Ħ\u02D8£¤\uFFFDĤ§\u00A8İŞĞĴ\u00AD\uFFFDŻ'
        '°ħ²³\u00B4µĥ·\u00B8ışğĵ½\uFFFDż'
        'ÀÁÂ\uFFFDÄĊĈÇÈÉÊËÌÍÎÏ'
        '\uFFFDÑÒÓÔĠÖ×ĜÙÚÛÜŬŜß'
        'àáâ\uFFFDäċĉçèéêëìíîï'
        '\uFFFDñòóôġö÷ĝùúûüŭŝ\u02D9',
  ),
  'iso88594': _SingleByte(
    'ISO 8859-4',
    '\u0080\u0081\u0082\u0083\u0084\u0085\u0086\u0087'
        '\u0088\u0089\u008A\u008B\u008C\u008D\u008E\u008F'
        '\u0090\u0091\u0092\u0093\u0094\u0095\u0096\u0097'
        '\u0098\u0099\u009A\u009B\u009C\u009D\u009E\u009F'
        '\u00A0ĄĸŖ¤ĨĻ§\u00A8ŠĒĢŦ\u00ADŽ\u00AF'
        '°ą\u02DBŗ\u00B4ĩļ\u02C7\u00B8šēģŧŊžŋ'
        'ĀÁÂÃÄÅÆĮČÉĘËĖÍÎĪ'
        'ĐŅŌĶÔÕÖ×ØŲÚÛÜŨŪß'
        'āáâãäåæįčéęëėíîī'
        'đņōķôõö÷øųúûüũū\u02D9',
  ),
  'iso88595': _SingleByte(
    'ISO 8859-5',
    '\u0080\u0081\u0082\u0083\u0084\u0085\u0086\u0087'
        '\u0088\u0089\u008A\u008B\u008C\u008D\u008E\u008F'
        '\u0090\u0091\u0092\u0093\u0094\u0095\u0096\u0097'
        '\u0098\u0099\u009A\u009B\u009C\u009D\u009E\u009F'
        '\u00A0ЁЂЃЄЅІЇЈЉЊЋЌ\u00ADЎЏ'
        'АБВГДЕЖЗИЙКЛМНОП'
        'РСТУФХЦЧШЩЪЫЬЭЮЯ'
        'абвгдежзийклмноп'
        'рстуфхцчшщъыьэюя'
        '№ёђѓєѕіїјљњћќ§ўџ',
  ),
  'iso88596': _SingleByte(
    'ISO 8859-6',
    '\u0080\u0081\u0082\u0083\u0084\u0085\u0086\u0087'
        '\u0088\u0089\u008A\u008B\u008C\u008D\u008E\u008F'
        '\u0090\u0091\u0092\u0093\u0094\u0095\u0096\u0097'
        '\u0098\u0099\u009A\u009B\u009C\u009D\u009E\u009F'
        '\u00A0\uFFFD\uFFFD\uFFFD¤\uFFFD\uFFFD\uFFFD'
        '\uFFFD\uFFFD\uFFFD\uFFFD\u060C\u00AD\uFFFD\uFFFD'
        '\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD'
        '\uFFFD\uFFFD\uFFFD\u061B\uFFFD\uFFFD\uFFFD\u061F'
        '\uFFFD\u0621\u0622\u0623\u0624\u0625\u0626\u0627'
        '\u0628\u0629\u062A\u062B\u062C\u062D\u062E\u062F'
        '\u0630\u0631\u0632\u0633\u0634\u0635\u0636\u0637'
        '\u0638\u0639\u063A\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD'
        '\u0640\u0641\u0642\u0643\u0644\u0645\u0646\u0647'
        '\u0648\u0649\u064A\u064B\u064C\u064D\u064E\u064F'
        '\u0650\u0651\u0652\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD'
        '\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD',
  ),
  'iso88597': _SingleByte(
    'ISO 8859-7',
    '\u0080\u0081\u0082\u0083\u0084\u0085\u0086\u0087'
        '\u0088\u0089\u008A\u008B\u008C\u008D\u008E\u008F'
        '\u0090\u0091\u0092\u0093\u0094\u0095\u0096\u0097'
        '\u0098\u0099\u009A\u009B\u009C\u009D\u009E\u009F'
        '\u00A0‘’£€₯¦§\u00A8©\u037A«¬\u00AD\uFFFD―'
        '°±²³\u0384\u0385Ά·ΈΉΊ»Ό½ΎΏ'
        'ΐΑΒΓΔΕΖΗΘΙΚΛΜΝΞΟ'
        'ΠΡ\uFFFDΣΤΥΦΧΨΩΪΫάέήί'
        'ΰαβγδεζηθικλμνξο'
        'πρςστυφχψωϊϋόύώ\uFFFD',
  ),
  'iso88598': _SingleByte(
    'ISO 8859-8',
    '\u0080\u0081\u0082\u0083\u0084\u0085\u0086\u0087'
        '\u0088\u0089\u008A\u008B\u008C\u008D\u008E\u008F'
        '\u0090\u0091\u0092\u0093\u0094\u0095\u0096\u0097'
        '\u0098\u0099\u009A\u009B\u009C\u009D\u009E\u009F'
        '\u00A0\uFFFD¢£¤¥¦§\u00A8©×«¬\u00AD®\u00AF'
        '°±²³\u00B4µ¶·\u00B8¹÷»¼½¾\uFFFD'
        '\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD'
        '\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD'
        '\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD'
        '\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD\uFFFD‗'
        '\u05D0\u05D1\u05D2\u05D3\u05D4\u05D5\u05D6\u05D7'
        '\u05D8\u05D9\u05DA\u05DB\u05DC\u05DD\u05DE\u05DF'
        '\u05E0\u05E1\u05E2\u05E3\u05E4\u05E5\u05E6\u05E7'
        '\u05E8\u05E9\u05EA\uFFFD\uFFFD\u200E\u200F\uFFFD',
  ),
  'iso88599': _SingleByte(
    'ISO 8859-9',
    '\u0080\u0081\u0082\u0083\u0084\u0085\u0086\u0087'
        '\u0088\u0089\u008A\u008B\u008C\u008D\u008E\u008F'
        '\u0090\u0091\u0092\u0093\u0094\u0095\u0096\u0097'
        '\u0098\u0099\u009A\u009B\u009C\u009D\u009E\u009F'
        '\u00A0¡¢£¤¥¦§\u00A8©ª«¬\u00AD®\u00AF'
        '°±²³\u00B4µ¶·\u00B8¹º»¼½¾¿'
        'ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏ'
        'ĞÑÒÓÔÕÖ×ØÙÚÛÜİŞß'
        'àáâãäåæçèéêëìíîï'
        'ğñòóôõö÷øùúûüışÿ',
  ),
  'dos437': _SingleByte(
    'DOS 437',
    'ÇüéâäàåçêëèïîìÄÅ'
        'ÉæÆôöòûùÿÖÜ¢£¥₧ƒ'
        'áíóúñÑªº¿⌐¬½¼¡«»'
        '░▒▓│┤╡╢╖╕╣║╗╝╜╛┐'
        '└┴┬├─┼╞╟╚╔╩╦╠═╬╧'
        '╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀'
        'αßΓπΣσµτΦΘΩδ∞φε∩'
        '≡±≥≤⌠⌡÷≈°∙·√\u207F²■\u00A0',
  ),
  'dos850': _SingleByte(
    'DOS 850',
    'ÇüéâäàåçêëèïîìÄÅ'
        'ÉæÆôöòûùÿÖÜø£Ø×ƒ'
        'áíóúñÑªº¿®¬½¼¡«»'
        '░▒▓│┤ÁÂÀ©╣║╗╝¢¥┐'
        '└┴┬├─┼ãÃ╚╔╩╦╠═╬¤'
        'ðÐÊËÈıÍÎÏ┘┌█▄¦Ì▀'
        'ÓßÔÒõÕµþÞÚÛÙýÝ\u00AF\u00B4'
        '\u00AD±‗¾¶§÷\u00B8°\u00A8·¹³²■\u00A0',
  ),
  'dos852': _SingleByte(
    'DOS 852',
    'ÇüéâäůćçłëŐőîŹÄĆ'
        'ÉĹĺôöĽľŚśÖÜŤťŁ×č'
        'áíóúĄąŽžĘę¬źČş«»'
        '░▒▓│┤ÁÂĚŞ╣║╗╝Żż┐'
        '└┴┬├─┼Ăă╚╔╩╦╠═╬¤'
        'đĐĎËďŇÍÎě┘┌█▄ŢŮ▀'
        'ÓßÔŃńňŠšŔÚŕŰýÝţ\u00B4'
        '\u00AD\u02DD\u02DB\u02C7\u02D8§÷\u00B8°\u00A8\u02D9űŘř■\u00A0',
  ),
  'dos855': _SingleByte(
    'DOS 855',
    'ђЂѓЃёЁєЄѕЅіІїЇјЈ'
        'љЉњЊћЋќЌўЎџЏюЮъЪ'
        'аАбБцЦдДеЕфФгГ«»'
        '░▒▓│┤хХиИ╣║╗╝йЙ┐'
        '└┴┬├─┼кК╚╔╩╦╠═╬¤'
        'лЛмМнНоОп┘┌█▄Пя▀'
        'ЯрРсСтТуУжЖвВьЬ№'
        '\u00ADыЫзЗшШэЭщЩчЧ§■\u00A0',
  ),
  'dos857': _SingleByte(
    'DOS 857',
    'ÇüéâäàåçêëèïîıÄÅ'
        'ÉæÆôöòûùİÖÜø£ØŞş'
        'áíóúñÑĞğ¿®¬½¼¡«»'
        '░▒▓│┤ÁÂÀ©╣║╗╝¢¥┐'
        '└┴┬├─┼ãÃ╚╔╩╦╠═╬¤'
        'ºªÊËÈ\uFFFDÍÎÏ┘┌█▄¦Ì▀'
        'ÓßÔÒõÕµ\uFFFD×ÚÛÙìÿ\u00AF\u00B4'
        '\u00AD±\uFFFD¾¶§÷\u00B8°\u00A8·¹³²■\u00A0',
  ),
  'dos860': _SingleByte(
    'DOS 860',
    'ÇüéâãàÁçêÊèÍÔìÃÂ'
        'ÉÀÈôõòÚùÌÕÜ¢£Ù₧Ó'
        'áíóúñÑªº¿Ò¬½¼¡«»'
        '░▒▓│┤╡╢╖╕╣║╗╝╜╛┐'
        '└┴┬├─┼╞╟╚╔╩╦╠═╬╧'
        '╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀'
        'αßΓπΣσµτΦΘΩδ∞φε∩'
        '≡±≥≤⌠⌡÷≈°∙·√\u207F²■\u00A0',
  ),
  'dos861': _SingleByte(
    'DOS 861',
    'ÇüéâäàåçêëèÐðÞÄÅ'
        'ÉæÆôöþûÝýÖÜø£Ø₧ƒ'
        'áíóúÁÍÓÚ¿⌐¬½¼¡«»'
        '░▒▓│┤╡╢╖╕╣║╗╝╜╛┐'
        '└┴┬├─┼╞╟╚╔╩╦╠═╬╧'
        '╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀'
        'αßΓπΣσµτΦΘΩδ∞φε∩'
        '≡±≥≤⌠⌡÷≈°∙·√\u207F²■\u00A0',
  ),
  'dos863': _SingleByte(
    'DOS 863',
    'ÇüéâÂà¶çêëèïî‗À§'
        'ÉÈÊôËÏûù¤ÔÜ¢£ÙÛƒ'
        '¦\u00B4óú\u00A8\u00B8³\u00AFÎ⌐¬½¼¾«»'
        '░▒▓│┤╡╢╖╕╣║╗╝╜╛┐'
        '└┴┬├─┼╞╟╚╔╩╦╠═╬╧'
        '╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀'
        'αßΓπΣσµτΦΘΩδ∞φε∩'
        '≡±≥≤⌠⌡÷≈°∙·√\u207F²■\u00A0',
  ),
  'dos864': _SingleByte(
    'DOS 864',
    '°·∙√▒─│┼┤┬├┴┐┌└┘'
        'β∞φ±½¼≈«»\uFEF7\uFEF8\u009B\u009C\uFEFB\uFEFC\u009F'
        '\u00A0\u00AD\uFE82£¤\uFE84\uFFFD\uFFFD'
        '\uFE8E\uFE8F\uFE95\uFE99\u060C\uFE9D\uFEA1\uFEA5'
        '\u0660\u0661\u0662\u0663\u0664\u0665\u0666\u0667'
        '\u0668\u0669\uFED1\u061B\uFEB1\uFEB5\uFEB9\u061F'
        '¢\uFE80\uFE81\uFE83\uFE85\uFECA\uFE8B\uFE8D'
        '\uFE91\uFE93\uFE97\uFE9B\uFE9F\uFEA3\uFEA7\uFEA9'
        '\uFEAB\uFEAD\uFEAF\uFEB3\uFEB7\uFEBB\uFEBF\uFEC1'
        '\uFEC5\uFECB\uFECF¦¬÷×\uFEC9'
        '\u0640\uFED3\uFED7\uFEDB\uFEDF\uFEE3\uFEE7\uFEEB'
        '\uFEED\uFEEF\uFEF3\uFEBD\uFECC\uFECE\uFECD\uFEE1'
        '\uFE7D\u0651\uFEE5\uFEE9\uFEEC\uFEF0\uFEF2\uFED0'
        '\uFED5\uFEF5\uFEF6\uFEDD\uFED9\uFEF1■\uFFFD',
  ),
  'dos865': _SingleByte(
    'DOS 865',
    'ÇüéâäàåçêëèïîìÄÅ'
        'ÉæÆôöòûùÿÖÜø£Ø₧ƒ'
        'áíóúñÑªº¿⌐¬½¼¡«¤'
        '░▒▓│┤╡╢╖╕╣║╗╝╜╛┐'
        '└┴┬├─┼╞╟╚╔╩╦╠═╬╧'
        '╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀'
        'αßΓπΣσµτΦΘΩδ∞φε∩'
        '≡±≥≤⌠⌡÷≈°∙·√\u207F²■\u00A0',
  ),
  'dos866': _SingleByte(
    'DOS 866',
    'АБВГДЕЖЗИЙКЛМНОП'
        'РСТУФХЦЧШЩЪЫЬЭЮЯ'
        'абвгдежзийклмноп'
        '░▒▓│┤╡╢╖╕╣║╗╝╜╛┐'
        '└┴┬├─┼╞╟╚╔╩╦╠═╬╧'
        '╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀'
        'рстуфхцчшщъыьэюя'
        'ЁёЄєЇїЎў°∙·√№¤■\u00A0',
  ),
  'dos869': _SingleByte(
    'DOS 869',
    '\u0080\u0081\u0082\u0083\u0084\u0085Ά\u0087·¬¦‘’Έ―Ή'
        'ΊΪΌ\u0093\u0094ΎΫ©Ώ²³ά£έήί'
        'ϊΐόύΑΒΓΔΕΖΗ½ΘΙ«»'
        '░▒▓│┤ΚΛΜΝ╣║╗╝ΞΟ┐'
        '└┴┬├─┼ΠΡ╚╔╩╦╠═╬Σ'
        'ΤΥΦΧΨΩαβγ┘┌█▄δε▀'
        'ζηθικλμνξοπρσςτ\u0384'
        '\u00AD±υφχ§ψ\u0385°\u00A8ωϋΰώ■\u00A0',
  ),
  'macroman': _SingleByte(
    'Mac Roman',
    'ÄÅÇÉÑÖÜáàâäãåçéè'
        'êëíìîïñóòôöõúùûü'
        '†°¢£§•¶ß®©™\u00B4\u00A8≠ÆØ'
        '∞±≤≥¥µ∂∑∏π∫ªºΩæø'
        '¿¡¬√ƒ≈∆«»…\u00A0ÀÃÕŒœ'
        '–—“”‘’÷◊ÿŸ⁄€‹›\uFB01\uFB02'
        '‡·‚„‰ÂÊÁËÈÍÎÏÌÓÔ'
        '\uF8FFÒÚÛÙı\u02C6\u02DC'
        '\u00AF\u02D8\u02D9\u02DA\u00B8\u02DD\u02DB\u02C7',
  ),
};
