import 'dart:math' as math;

import 'color.dart';

/// The settings of a dimension style, by the numbers AutoCAD gives them in
/// DXF files and in the overrides of a single dimension.
abstract final class CadDimVar {
  /// DIMPOST and DIMAPOST: text around the measurement, and around the
  /// alternate one.
  static const post = 3, alternatePost = 4;

  /// DIMSCALE: everything with a size is multiplied by this.
  static const scale = 40;

  /// DIMASZ, DIMEXO (gap at the origin of an extension line), DIMDLI
  /// (distance between baseline dimensions), DIMEXE (how far extension
  /// lines pass the dimension line).
  static const arrowSize = 41, extensionOffset = 42;
  static const baselineSpacing = 43, extensionPast = 44;

  /// DIMRND, DIMDLE (how far the line passes tick marks), DIMTP, DIMTM.
  static const rounding = 45, linePast = 46;
  static const tolerancePlus = 47, toleranceMinus = 48;

  /// DIMTOL and DIMLIM.
  static const tolerances = 71, limits = 72;

  /// DIMTIH and DIMTOH: text stays level between, and beyond, the
  /// extension lines.
  static const levelInside = 73, levelOutside = 74;

  /// DIMSE1 and DIMSE2: leave out an extension line.
  static const hideExtension1 = 75, hideExtension2 = 76;

  /// DIMTAD (0 in the line, 4 below, others above), DIMZIN, DIMAZIN.
  static const textAbove = 77, zeros = 78, angleZeros = 79;

  /// DIMTXT, DIMCEN, DIMTSZ, DIMALTF, DIMLFAC, DIMTVP, DIMTFAC, DIMGAP.
  static const textHeight = 140, centerMark = 141, tickSize = 142;
  static const alternateFactor = 143, lengthFactor = 144;
  static const textShift = 145, toleranceHeight = 146, gap = 147;

  /// DIMALT, DIMALTD.
  static const alternate = 170, alternateDecimals = 171;

  /// DIMTOFL (always a line between the extension lines), DIMSAH (own
  /// arrowhead at each end), DIMTIX (text always between them), DIMSOXD.
  static const lineInside = 172, separateArrows = 173;
  static const textInside = 174, hideOutside = 175;

  /// DIMCLRD, DIMCLRE, DIMCLRT, as [CadColor]s.
  static const lineColor = 176, extensionColor = 177, textColor = 178;

  /// DIMADEC (-1: like DIMDEC), DIMDEC, DIMTDEC.
  static const angleDecimals = 179, decimals = 271, toleranceDecimals = 272;

  /// DIMAUNIT, DIMFRAC, DIMLUNIT, DIMDSEP (a character code), DIMTMOVE.
  static const angleUnit = 275, fractions = 276, lengthUnit = 277;
  static const separator = 278, textMove = 279;

  /// DIMJUST, DIMSD1, DIMSD2 (leave out half of the line), DIMATFIT.
  static const justify = 280, hideLine1 = 281, hideLine2 = 282, fit = 289;

  /// DIMTXSTY, as the name of a text style.
  static const textStyle = 340;

  /// DIMLDRBLK, DIMBLK, DIMBLK1 and DIMBLK2, as names of blocks. Empty is
  /// the usual filled arrowhead.
  static const leaderBlock = 341, block = 342, block1 = 343, block2 = 344;

  /// DIMLWD, DIMLWE.
  static const lineWeight = 371, extensionWeight = 372;
}

/// A dimension style: how dimensions, leaders and tolerances look.
class CadDimStyle {
  const CadDimStyle(this.name, [this.values = const {}]);

  final String name;

  /// What the style sets, by the numbers of [CadDimVar]: an [int] or
  /// [double], a [String] for texts and names, a [CadColor] for colours.
  /// What isn't here has AutoCAD's default.
  final Map<int, Object> values;

  /// This style with [overrides] in place of its own values.
  CadDimStyle withValues(Map<int, Object> overrides) =>
      overrides.isEmpty ? this : CadDimStyle(name, {...values, ...overrides});

  /// What this style sets differently from [base].
  Map<int, Object> differencesFrom(CadDimStyle base) => {
    for (final MapEntry(:key, :value) in values.entries)
      if (base.values[key] != value) key: value,
  };

  double number(int code) => switch (values[code] ?? _defaults[code]) {
    final num n when n.isFinite => n.toDouble(),
    _ => 0,
  };
  int integer(int code) => number(code).toInt();
  bool flag(int code) => integer(code) != 0;
  String string(int code) => switch (values[code]) {
    final String s => s,
    _ => '',
  };
  CadColor color(int code) => switch (values[code]) {
    final CadColor c => c,
    _ => CadColor.byBlock,
  };

  static const _defaults = <int, num>{
    CadDimVar.scale: 1,
    CadDimVar.arrowSize: 0.18,
    CadDimVar.extensionOffset: 0.0625,
    CadDimVar.baselineSpacing: 0.38,
    CadDimVar.extensionPast: 0.18,
    CadDimVar.levelInside: 1,
    CadDimVar.levelOutside: 1,
    CadDimVar.textHeight: 0.18,
    CadDimVar.centerMark: 0.09,
    CadDimVar.alternateFactor: 25.4,
    CadDimVar.lengthFactor: 1,
    CadDimVar.toleranceHeight: 1,
    CadDimVar.gap: 0.09,
    CadDimVar.alternateDecimals: 2,
    CadDimVar.decimals: 4,
    CadDimVar.toleranceDecimals: 4,
    CadDimVar.lengthUnit: 2,
    CadDimVar.separator: 46,
    CadDimVar.fit: 3,
    CadDimVar.lineWeight: -2,
    CadDimVar.extensionWeight: -2,
  };

  /// DIMSCALE, with 0 (fit to the layout) taken as 1.
  double get scale {
    final s = number(CadDimVar.scale);
    return s == 0 ? 1 : s;
  }

  double get textHeight => number(CadDimVar.textHeight);
  double get arrowSize => number(CadDimVar.arrowSize);
  double get gap => number(CadDimVar.gap).abs();

  String get textStyle => switch (string(CadDimVar.textStyle)) {
    '' => 'Standard',
    final s => s,
  };

  /// Block of the arrowhead at the first or second end.
  String arrowBlock({required bool second}) => string(
    !flag(CadDimVar.separateArrows)
        ? CadDimVar.block
        : second
        ? CadDimVar.block2
        : CadDimVar.block1,
  );

  /// The text of a measured [length] as this style writes it, with its
  /// tolerance and alternate unit. [symbol] (a radius or diameter sign)
  /// goes in front unless the style has a prefix.
  String formatLength(double length, {String symbol = ''}) {
    final factor = number(CadDimVar.lengthFactor);
    // A negative factor is for paper space only.
    final value = length * (factor > 0 ? factor : 1);
    String around(int code, String s, String symbol) {
      final post = string(code);
      final at = post.indexOf('<>');
      if (at < 0) return '$symbol$s$post';
      return '${at == 0 ? symbol : ''}${post.replaceFirst('<>', s)}';
    }

    final places = integer(CadDimVar.decimals);
    final unit = integer(CadDimVar.lengthUnit);
    final plus = number(CadDimVar.tolerancePlus);
    final minus = number(CadDimVar.toleranceMinus);
    String main(double v) =>
        _length(_rounded(v, number(CadDimVar.rounding)), unit, places);
    String part(double v) =>
        _length(v, unit, integer(CadDimVar.toleranceDecimals));

    var s = flag(CadDimVar.limits)
        ? '\\S${main(value + plus)}^ ${main(value - minus)};'
        : main(value);
    if (flag(CadDimVar.tolerances) && !flag(CadDimVar.limits)) {
      final small = _trim(number(CadDimVar.toleranceHeight));
      s += plus == minus
          ? '{\\H${small}x;±${part(plus)}}'
          : '{\\H${small}x;\\S${plus < 0 ? '-' : '+'}${part(plus.abs())}^ '
                '${minus < 0 ? '+' : '-'}${part(minus.abs())};}';
    }
    s = around(CadDimVar.post, s, symbol);
    if (flag(CadDimVar.alternate)) {
      final other = _length(
        value * number(CadDimVar.alternateFactor),
        2,
        integer(CadDimVar.alternateDecimals),
      );
      s += ' [${around(CadDimVar.alternatePost, other, symbol)}]';
    }
    return s;
  }

  /// The text of a measured angle in [radians] as this style writes it.
  String formatAngle(double radians) {
    final own = integer(CadDimVar.angleDecimals);
    final places = (own < 0 ? integer(CadDimVar.decimals) : own).clamp(0, 8);
    final zeros = integer(CadDimVar.angleZeros);
    String plain(double v) =>
        _zeros(v.toStringAsFixed(places), zeros & 1 != 0, zeros & 2 != 0);
    final degrees = radians * 180 / math.pi;
    final s = switch (integer(CadDimVar.angleUnit)) {
      1 => _sexagesimal(degrees, places),
      2 => '${plain(degrees / 0.9)}g',
      3 => '${plain(radians)}r',
      _ => '${plain(degrees)}°',
    };
    final post = string(CadDimVar.post);
    return post.contains('<>') ? post.replaceFirst('<>', s) : '$s$post';
  }

  String _sexagesimal(double degrees, int places) {
    if (places == 0) return '${degrees.toStringAsFixed(0)}°';
    if (places <= 2) {
      final m = (degrees * 60).round();
      return "${m ~/ 60}°${m % 60}'";
    }
    final unit = math.pow(10, math.max(0, places - 4)).toInt();
    final total = (degrees * 3600 * unit).round();
    final seconds = total % (60 * unit) / unit;
    final m = total ~/ (60 * unit);
    return "${m ~/ 60}°${m % 60}'"
        '${seconds.toStringAsFixed(math.max(0, places - 4))}"';
  }

  static double _rounded(double v, double to) =>
      to > 0 ? (v / to).round() * to : v;

  static String _zeros(String s, bool leading, bool trailing) {
    if (trailing && s.contains('.')) {
      s = s.replaceFirst(RegExp(r'\.?0+$'), '');
    }
    if (leading) {
      s = s.replaceFirstMapped(RegExp(r'^(-?)0\.'), (m) => '${m[1]}.');
    }
    return s;
  }

  static String _trim(double v) => _zeros(v.toStringAsFixed(4), false, true);

  String _length(double v, int unit, int decimals) {
    final places = decimals.clamp(0, 8);
    final zeros = integer(CadDimVar.zeros);
    String point(String s) {
      final code = integer(CadDimVar.separator);
      return code == 46 || code <= 0
          ? s
          : s.replaceFirst('.', String.fromCharCode(code));
    }

    String fixed(double v) =>
        _zeros(v.toStringAsFixed(places), zeros & 4 != 0, zeros & 8 != 0);

    switch (unit) {
      case 1:
        final s = v.toStringAsExponential(places).toUpperCase();
        // At least two digits in the exponent.
        return point(
          s.replaceFirstMapped(
            RegExp(r'E([+-])(\d)$'),
            (m) => 'E${m[1]}0${m[2]}',
          ),
        );
      case 3 || 4:
        final sign = v < 0 ? '-' : '';
        final step = unit == 3 ? math.pow(10, places) : math.pow(2, places);
        final whole = (v.abs() * step).round();
        final foot = (12 * step).toInt();
        final feet = whole ~/ foot;
        final rest = whole % foot;
        final inches = unit == 3
            ? fixed(rest / step)
            : _fraction(rest, step.toInt());
        final style = zeros & 3;
        final showFeet = feet != 0 || style == 1 || style == 2;
        final showInches = rest != 0 || style == 1 || style == 3;
        if (!showFeet) return '$sign${rest == 0 ? '0' : inches}"';
        return showInches ? "$sign$feet'-$inches\"" : "$sign$feet'";
      case 5:
        final step = math.pow(2, places).toInt();
        return '${v < 0 ? '-' : ''}${_fraction((v.abs() * step).round(), step)}';
      default:
        return point(fixed(v));
    }
  }

  /// [n] parts of 1/[of], as a whole number and a reduced fraction.
  static String _fraction(int n, int of) {
    final whole = n ~/ of, rest = n % of;
    if (rest == 0) return '$whole';
    final d = rest.gcd(of);
    final part = '${rest ~/ d}/${of ~/ d}';
    return whole == 0 ? part : '$whole $part';
  }
}
