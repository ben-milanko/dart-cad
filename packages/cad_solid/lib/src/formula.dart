import 'dart:math' as math;

/// Thrown for a formula or a name that can't be used, with the reason in
/// English.
class FormulaException implements Exception {
  const FormulaException(this.message);

  final String message;

  @override
  String toString() => 'FormulaException: $message';
}

/// A calculation such as `width / 2 - 1.5`, with numbers, names, brackets,
/// `+ - * / ^` and the [functions]. Angles are in degrees.
class Formula {
  const Formula._(this.text, this._run, this._places);

  /// Throws a [FormulaException] when [text] can't be read.
  factory Formula(String text) => _Reader(text).read();

  final String text;
  final double Function(double Function(String name) valueOf) _run;

  /// Where each name in [text] is.
  final List<(int, String)> _places;

  static const functions = {
    'sqrt',
    'abs',
    'sin',
    'cos',
    'tan',
    'asin',
    'acos',
    'atan',
    'round',
    'floor',
    'ceil',
    'min',
    'max',
  };

  /// The names it uses.
  Set<String> get names => {for (final (_, n) in _places) n};

  /// What it comes to, with [valueOf] for each name. Throws a
  /// [FormulaException] when that is no number.
  double value(double Function(String name) valueOf) {
    final v = _run(valueOf);
    if (!v.isFinite) throw FormulaException('$text is not a number');
    return v;
  }

  /// [text] with the name [from] changed to [to].
  String renamed(String from, String to) {
    final out = StringBuffer();
    var done = 0;
    for (final (at, name) in _places) {
      if (name != from) continue;
      out
        ..write(text.substring(done, at))
        ..write(to);
      done = at + from.length;
    }
    return (out..write(text.substring(done))).toString();
  }

  /// Whether [text] is a plain number, which nothing has to calculate.
  static bool isNumber(String text) =>
      double.tryParse(text.trim())?.isFinite ?? false;

  /// [formula] with the name [from] changed to [to], or as it is when it
  /// can't be read.
  static String rename(String formula, String from, String to) {
    try {
      return Formula(formula).renamed(from, to);
    } on FormulaException {
      return formula;
    }
  }

  static final _name = RegExp(r'[\p{L}_][\p{L}\p{M}\p{N}_]*', unicode: true);
  static final _number = RegExp(r'(\d+\.?\d*|\.\d+)([eE][-+]?\d+)?');

  /// Why [name] can't be the name of a size, or null when it can.
  static String? problemWith(String name) {
    if (_name.matchAsPrefix(name)?.end != name.length) {
      return 'A name is made of letters, digits and _, and starts with a '
          'letter';
    }
    return functions.contains(name) || name == 'pi'
        ? '$name already has a meaning in formulas'
        : null;
  }
}

typedef _Term = double Function(double Function(String) valueOf);

class _Reader {
  _Reader(this.text);

  final String text;
  final _places = <(int, String)>[];
  var _at = 0;
  var _depth = 0;

  Never _fail() => throw FormulaException('"$text" is not a formula');

  Formula read() {
    final run = _sum();
    _space();
    if (_at < text.length) _fail();
    return Formula._(text, run, List.unmodifiable(_places));
  }

  void _space() {
    while (_at < text.length && text[_at].trim().isEmpty) {
      _at++;
    }
  }

  /// Whether one of [signs] comes next, which is then passed.
  String? _take(String signs) {
    _space();
    if (_at == text.length || !signs.contains(text[_at])) return null;
    return text[_at++];
  }

  _Term _sum() {
    // Brackets in brackets without end would run out of stack.
    if (++_depth > 200) _fail();
    var a = _product();
    for (var sign = _take('+-−'); sign != null; sign = _take('+-−')) {
      final left = a, right = _product(), plus = sign == '+';
      a = plus ? (v) => left(v) + right(v) : (v) => left(v) - right(v);
    }
    _depth--;
    return a;
  }

  _Term _product() {
    var a = _signed();
    for (var sign = _take('*/×·÷'); sign != null; sign = _take('*/×·÷')) {
      final left = a, right = _signed(), over = '/÷'.contains(sign);
      a = over ? (v) => left(v) / right(v) : (v) => left(v) * right(v);
    }
    return a;
  }

  _Term _signed() {
    var minus = false;
    for (var sign = _take('+-−'); sign != null; sign = _take('+-−')) {
      if (sign != '+') minus = !minus;
    }
    final a = _power();
    return minus ? (v) => -a(v) : a;
  }

  _Term _power() {
    final a = _single();
    if (_take('^') == null) return a;
    if (++_depth > 200) _fail();
    final b = _signed();
    _depth--;
    return (v) => math.pow(a(v), b(v)).toDouble();
  }

  _Term _single() {
    if (_take('(') != null) {
      final a = _sum();
      if (_take(')') == null) _fail();
      return a;
    }
    _space();
    if (Formula._number.matchAsPrefix(text, _at) case final m?) {
      _at = m.end;
      final n = double.parse(m[0]!);
      return (_) => n;
    }
    final m = Formula._name.matchAsPrefix(text, _at);
    if (m == null) _fail();
    final name = m[0]!, at = _at;
    _at = m.end;
    if (_take('(') != null) return _function(name);
    if (name == 'pi') return (_) => math.pi;
    _places.add((at, name));
    return (v) => v(name);
  }

  _Term _function(String name) {
    final of = [_sum()];
    while (_take(',;') != null) {
      of.add(_sum());
    }
    if (_take(')') == null) _fail();
    if (!Formula.functions.contains(name)) {
      throw FormulaException('There is no function $name');
    }
    const degree = math.pi / 180;
    if (name == 'min' || name == 'max') {
      final double Function(double, double) pick = name == 'min'
          ? math.min
          : math.max;
      return (v) => of.map((a) => a(v)).reduce(pick);
    }
    if (of.length > 1) _fail();
    final a = of.single;
    // A multiple of 90 degrees comes out whole.
    double whole(double x) =>
        x.roundToDouble() - x == 0 || x.abs() > 1e-15 ? x : 0;
    double Function(double) one = switch (name) {
      'sqrt' => math.sqrt,
      'abs' => (x) => x.abs(),
      'sin' => (x) => whole(math.sin(x * degree)),
      'cos' => (x) => whole(math.cos(x * degree)),
      'tan' => (x) => whole(math.tan(x * degree)),
      'asin' => (x) => math.asin(x) / degree,
      'acos' => (x) => math.acos(x) / degree,
      'atan' => (x) => math.atan(x) / degree,
      'round' => (x) => x.roundToDouble(),
      'floor' => (x) => x.floorToDouble(),
      _ => (x) => x.ceilToDouble(),
    };
    return (v) => one(a(v));
  }
}

/// Whether a size is what its formula comes to, give or take what turning
/// degrees into radians and back does to it.
bool sameSize(double? a, double b) =>
    a != null && (a - b).abs() <= 1e-12 * (1 + b.abs());

/// The named sizes of a part, in the order the user gave them. Each is a
/// number or a formula that may use the others. Immutable; whatever is
/// changed is only accepted when all of them still have a value.
class Parameters {
  const Parameters._(this._formulas, this._values);

  static const none = Parameters._({}, {});

  final Map<String, String> _formulas;
  final Map<String, double> _values;

  Iterable<String> get names => _formulas.keys;
  bool get isEmpty => _formulas.isEmpty;

  /// What [name] was typed as.
  String? formulaOf(String name) => _formulas[name];
  double? valueOf(String name) => _values[name];

  static double _known(Map<String, double> values, String name) =>
      values[name] ?? (throw FormulaException('There is no size called $name'));

  /// What [formula] comes to. Throws a [FormulaException].
  double evaluate(String formula) =>
      Formula(formula).value((n) => _known(_values, n));

  /// Throws a [FormulaException] when one of [formulas] has no value with
  /// these, but had one with those [before].
  void checkFor(Iterable<String> formulas, {required Parameters before}) {
    for (final f in formulas) {
      try {
        evaluate(f);
      } on FormulaException {
        try {
          before.evaluate(f);
        } on FormulaException {
          continue;
        }
        rethrow;
      }
    }
  }

  /// What the user typed for a size: a formula, or a new name with its own
  /// after an equals sign, as in `flange = width / 2`. Gives the formula for
  /// the size and these with the name. Throws a [FormulaException].
  (String, Parameters) typed(String text) {
    final i = text.indexOf('=');
    if (i < 0) {
      evaluate(text);
      return (text.trim(), this);
    }
    final name = text.substring(0, i).trim();
    if (_formulas.containsKey(name)) {
      throw FormulaException('There already is a size called $name');
    }
    return (name, set(name, text.substring(i + 1)));
  }

  static Parameters _of(Map<String, String> formulas) {
    final values = <String, double>{};
    final open = <String>{};
    double find(String name) {
      if (values[name] case final v?) return v;
      final text = formulas[name];
      if (text == null) return _known(values, name);
      if (!open.add(name)) {
        throw FormulaException('$name depends on itself');
      }
      final v = Formula(text).value(find);
      open.remove(name);
      return values[name] = v;
    }

    formulas.keys.forEach(find);
    return Parameters._(Map.unmodifiable(formulas), values);
  }

  /// This with [name] set to [formula], after the others when it is new.
  /// Throws a [FormulaException] for a name or a formula that can't be, also
  /// when another formula can't be calculated any more.
  Parameters set(String name, String formula) {
    if (Formula.problemWith(name) case final why?) throw FormulaException(why);
    return _of({..._formulas, name: formula.trim()});
  }

  /// This without [name]. Throws a [FormulaException] when another one uses
  /// it.
  Parameters remove(String name) => _of({..._formulas}..remove(name));

  /// This with [from] called [to], also in the formulas of the others. Throws
  /// a [FormulaException] when that name can't be, or is another's.
  Parameters rename(String from, String to) {
    if (from == to) return this;
    if (Formula.problemWith(to) case final why?) throw FormulaException(why);
    if (_formulas.containsKey(to)) {
      throw FormulaException('There already is a size called $to');
    }
    return _of({
      for (final MapEntry(:key, :value) in _formulas.entries)
        key == from ? to : key: Formula(value).renamed(from, to),
    });
  }

  /// This with those of [other] added, or null when both have one of the same
  /// name that isn't the same.
  Parameters? joined(Parameters other) {
    if (other.isEmpty) return this;
    final same = other.names.every(
      (n) => (formulaOf(n) ?? other.formulaOf(n)) == other.formulaOf(n),
    );
    return same ? _of({..._formulas, ...other._formulas}) : null;
  }

  List<Object?> toJson() => [
    for (final MapEntry(:key, :value) in _formulas.entries)
      {'name': key, 'formula': value},
  ];

  /// Reads what [toJson] wrote. Those without a value, as in a damaged file,
  /// are left out.
  factory Parameters.fromJson(Object? json) {
    var out = none;
    var left = [
      if (json is List)
        for (final p in json)
          if (p case {
            'name': final String name,
            'formula': final String formula,
          })
            (name, formula),
    ];
    final all = {for (final (name, formula) in left) name: formula};
    try {
      return _of(all);
    } on FormulaException {
      // One by one, and again as long as that helps.
    }
    for (var before = -1; before != left.length;) {
      before = left.length;
      left = [
        for (final (name, formula) in left)
          if (() {
            try {
              out = out.set(name, formula);
              return false;
            } on FormulaException {
              return true;
            }
          }())
            (name, formula),
      ];
    }
    return out;
  }
}
