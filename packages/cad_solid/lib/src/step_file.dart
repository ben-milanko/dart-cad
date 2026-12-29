import 'dart:convert';
import 'dart:typed_data';

/// A reference to another entity in a STEP file.
class StepRef {
  const StepRef(this.id);

  final int id;
}

/// A word between dots, such as `.T.`.
class StepWord {
  const StepWord(this.name);

  final String name;
}

/// A named list of values: an entity, or one of the parts of a complex one,
/// or a value that says its type.
class StepRecord {
  const StepRecord(this.name, this.values);

  static const none = StepRecord('', []);

  final String name;

  /// Numbers, strings, [StepWord]s, [StepRef]s, [StepRecord]s and lists of
  /// those, and null for what is left out.
  final List<Object?> values;

  Object? operator [](int i) => i < values.length ? values[i] : null;

  double number(int i, [double or = 0]) => numberIn(this[i], or);

  String text(int i) => switch (this[i]) {
    final String s => s,
    _ => '',
  };

  List<Object?> list(int i) => switch (this[i]) {
    final List<Object?> l => l,
    _ => const [],
  };

  /// Whether value [i] is `.T.`, or left out and [or].
  bool flag(int i, [bool or = true]) => switch (this[i]) {
    StepWord(:final name) => name == 'T',
    _ => or,
  };

  /// A number, also one that says its type.
  static double numberIn(Object? v, [double or = 0]) => switch (v) {
    final num n => n.toDouble(),
    StepRecord(values: [final Object? inner, ...]) => numberIn(inner, or),
    _ => or,
  };
}

/// The entities of a STEP file (ISO 10303-21), each read when it is first
/// asked for.
///
/// Nothing in it throws for a broken file: what can't be read is left out.
class StepFile {
  StepFile(this._bytes) : _len = _bytes.length {
    _index();
  }

  /// Whether [bytes] start as a STEP file does.
  static bool matches(Uint8List bytes) {
    const magic = 'ISO-10303-21';
    // Some have a byte order mark, blank lines or a comment first.
    final head = String.fromCharCodes(
      Uint8List.sublistView(
        bytes,
        0,
        bytes.length < 1024 ? bytes.length : 1024,
      ),
    );
    return head.contains(magic);
  }

  final Uint8List _bytes;
  final int _len;

  /// Where the text of each entity starts, after its `=`.
  final _starts = <int, int>{};
  final _read = <int, List<StepRecord>>{};

  int _at = 0;

  Iterable<int> get ids => _starts.keys;

  /// The ids of the entities with each name; complex ones by each of theirs.
  late final Map<String, List<int>> byName = () {
    final out = <String, List<int>>{};
    for (final MapEntry(key: id, value: start) in _starts.entries) {
      // Only the name, which takes no reading of the rest.
      _at = start;
      _space();
      final names = _peek == _open
          ? [for (final r in all(id)) r.name]
          : [_name()];
      for (final n in names) {
        (out[n] ??= []).add(id);
      }
    }
    return out;
  }();

  Iterable<int> named(String name) => byName[name] ?? const [];

  /// The parts of entity [id], one unless it is complex.
  List<StepRecord> all(int id) => _read[id] ??= () {
    final start = _starts[id];
    if (start == null) return const <StepRecord>[];
    _at = start;
    _space();
    if (_peek != _open) return [_record()];
    _at++;
    final out = <StepRecord>[];
    while (true) {
      _space();
      if (_peek == _close || _peek == _end || _peek < 0) return out;
      final before = _at;
      out.add(_record());
      if (_at == before) return out;
    }
  }();

  /// What [value] refers to, or an empty record.
  StepRecord one(Object? value) {
    if (value is! StepRef) return StepRecord.none;
    return all(value.id).firstOrNull ?? StepRecord.none;
  }

  /// The part of entity [id] with [name].
  StepRecord? part(int id, String name) =>
      all(id).where((r) => r.name == name).firstOrNull;

  static const _quote = 0x27,
      _open = 0x28,
      _close = 0x29,
      _comma = 0x2c,
      _end = 0x3b,
      _hash = 0x23,
      _dot = 0x2e,
      _slash = 0x2f,
      _star = 0x2a;

  int get _peek => _at < _len ? _bytes[_at] : -1;

  static bool _digit(int c) => c >= 0x30 && c <= 0x39;

  static bool _letter(int c) =>
      c >= 0x41 && c <= 0x5a || c >= 0x61 && c <= 0x7a || c == 0x5f;

  /// Skips white space and comments.
  void _space() {
    final bytes = _bytes, len = _len;
    var at = _at;
    while (at < len) {
      final c = bytes[at];
      if (c <= 0x20) {
        at++;
      } else if (c == _slash && at + 1 < len && bytes[at + 1] == _star) {
        at += 2;
        while (at + 1 < len &&
            !(bytes[at] == _star && bytes[at + 1] == _slash)) {
          at++;
        }
        at += 2;
      } else {
        break;
      }
    }
    _at = at;
  }

  void _index() {
    final bytes = _bytes, len = _len;
    while (_at < len) {
      _space();
      if (_at < len && bytes[_at] == _hash) {
        _at++;
        final id = _whole();
        _space();
        if (_at < len && bytes[_at] == 0x3d) {
          _at++;
          _starts[id] = _at;
        }
      }
      // To the end of the statement.
      var at = _at;
      while (at < len && bytes[at] != _end) {
        if (bytes[at] == _quote) {
          at++;
          while (at < len && bytes[at] != _quote) {
            at++;
          }
        }
        at++;
      }
      _at = at + 1;
    }
  }

  int _whole() {
    final bytes = _bytes, len = _len;
    var at = _at, n = 0;
    while (at < len) {
      final d = bytes[at] - 0x30;
      if (d < 0 || d > 9) break;
      n = n * 10 + d;
      at++;
    }
    _at = at;
    return n;
  }

  String _name() {
    final bytes = _bytes, len = _len, from = _at;
    var at = from, hasLower = false;
    while (at < len) {
      final c = bytes[at];
      if ((c >= 0x41 && c <= 0x5a) ||
          c == 0x5f ||
          (c >= 0x30 && c <= 0x39) ||
          c == 0x2d) {
        at++;
      } else if (c >= 0x61 && c <= 0x7a) {
        hasLower = true;
        at++;
      } else {
        break;
      }
    }
    _at = at;
    final raw = String.fromCharCodes(bytes, from, at);
    return hasLower ? raw.toUpperCase() : raw;
  }

  StepRecord _record() {
    final name = _name();
    _space();
    return StepRecord(name, _peek == _open ? _list() : const []);
  }

  List<Object?> _list() {
    _at++;
    final out = <Object?>[];
    while (true) {
      _space();
      final c = _peek;
      if (c < 0 || c == _end) return out;
      if (c == _close) {
        _at++;
        return out;
      }
      if (c == _comma) {
        _at++;
        continue;
      }
      out.add(_value());
    }
  }

  Object? _value() {
    final c = _peek;
    if (c == _hash) {
      _at++;
      return StepRef(_whole());
    }
    if (c == _open) return _list();
    if (c == _quote) return _string();
    if (_digit(c) || c == 0x2d || c == 0x2b) return _number();
    if (c == _dot) {
      if (_at + 1 < _bytes.length && _digit(_bytes[_at + 1])) return _number();
      _at++;
      final name = _name();
      if (_peek == _dot) _at++;
      return StepWord(name);
    }
    if (_letter(c)) return _record();
    // `$` and `*`, and whatever else.
    _at++;
    return null;
  }

  static const _pow10 = <double>[
    1e0,
    1e1,
    1e2,
    1e3,
    1e4,
    1e5,
    1e6,
    1e7,
    1e8,
    1e9,
    1e10,
    1e11,
    1e12,
    1e13,
    1e14,
    1e15,
  ];

  double? _number() {
    final bytes = _bytes, len = _len, from = _at;
    var at = from;
    var neg = false;
    if (at < len) {
      final c = bytes[at];
      if (c == 0x2d) {
        neg = true;
        at++;
      } else if (c == 0x2b) {
        at++;
      }
    }
    var mantissa = 0;
    var digits = 0;
    var frac = 0;
    var dot = false;
    var hasDigit = false;
    var fast = true;
    while (at < len) {
      final c = bytes[at];
      if (c >= 0x30 && c <= 0x39) {
        hasDigit = true;
        if (fast) {
          if (mantissa != 0 || c != 0x30) {
            digits++;
            if (digits > 15) {
              fast = false;
            } else {
              mantissa = mantissa * 10 + (c - 0x30);
            }
          }
          if (dot) {
            frac++;
            if (frac > 15) fast = false;
          }
        }
        at++;
      } else if (c == _dot) {
        if (dot) fast = false;
        dot = true;
        at++;
      } else if (c == 0x45 || c == 0x65 || c == 0x2d || c == 0x2b) {
        fast = false;
        at++;
      } else {
        break;
      }
    }
    _at = at;
    if (fast && hasDigit) {
      final v = frac == 0 ? mantissa.toDouble() : mantissa / _pow10[frac];
      return neg ? -v : v;
    }
    return double.tryParse(String.fromCharCodes(bytes, from, at));
  }

  String _string() {
    final out = <int>[];
    _at++;
    while (_at < _bytes.length) {
      final c = _bytes[_at++];
      if (c == _quote) {
        if (_peek != _quote) break;
        _at++;
      }
      out.add(c);
    }
    return _decode(out);
  }

  static final _escape = RegExp(
    r'\\X2\\([0-9A-Fa-f]*)\\X0\\|\\X4\\([0-9A-Fa-f]*)\\X0\\'
    r'|\\X\\([0-9A-Fa-f]{2})|\\S\\(.)|\\P[A-I]\\|\\\\',
    dotAll: true,
  );

  static String _decode(List<int> bytes) {
    final raw = _utf8(bytes) ?? String.fromCharCodes(bytes);
    if (!raw.contains(r'\')) return raw;
    String hex(String s, int each) => String.fromCharCodes([
      for (var i = 0; i + each <= s.length; i += each)
        switch (int.parse(s.substring(i, i + each), radix: 16)) {
          > 0x10ffff => 0xfffd,
          final c => c,
        },
    ]);
    return raw.replaceAllMapped(_escape, (m) {
      if (m[1] case final s?) return hex(s, 4);
      if (m[2] case final s?) return hex(s, 8);
      if (m[3] case final s?) return hex(s, 2);
      if (m[4] case final s?) {
        return String.fromCharCode(s.codeUnitAt(0) + 0x80);
      }
      return m[0] == r'\\' ? r'\' : '';
    });
  }

  /// Newer programs write names in UTF-8 as they are.
  static String? _utf8(List<int> bytes) {
    if (bytes.every((b) => b < 0x80)) return null;
    try {
      return const Utf8Decoder().convert(bytes);
    } on FormatException {
      return null;
    }
  }
}
