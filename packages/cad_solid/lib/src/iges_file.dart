import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// One entity of an IGES file: a directory entry and its parameters.
class IgesEntity {
  IgesEntity(this.id, this._fields, this.values);

  static final none = IgesEntity(0, List.filled(20, ''), const []);

  /// The line of its directory entry, which others refer to it by.
  final int id;
  final List<String> _fields;

  /// What follows its type: numbers, texts, and null for what is left out.
  final List<Object?> values;

  int _field(int i) => int.tryParse(_fields[i].trim()) ?? 0;

  int get type => _field(0);
  int get form => _field(14);

  /// The entity that says how it is moved, zero for none.
  int get matrix => _field(6);

  /// One of eight colours, or below zero the entity that has it.
  int get color => _field(12);

  String get _status => _fields[8].trim().padLeft(8, '0');

  /// Whether the file wants it hidden.
  bool get isHidden => _status.startsWith('01');

  /// Whether it is a shape by itself, and not for a definition or a note.
  bool get isGeometry => _status.substring(4, 6) == '00';

  /// A name of up to 8 letters, with a number.
  String get label {
    final n = _fields[18].trim();
    return n.isEmpty ? _fields[17].trim() : '${_fields[17].trim()}$n';
  }

  Object? operator [](int i) => i >= 0 && i < values.length ? values[i] : null;

  double number(int i, [double or = 0]) => switch (this[i]) {
    final num n => n.toDouble(),
    _ => or,
  };

  int whole(int i, [int or = 0]) {
    final n = number(i, or.toDouble());
    return n.isFinite ? n.toInt() : or;
  }

  /// How many of something there are, of [each] values from [from] on: no
  /// more than fit.
  int count(int i, int from, [int each = 1]) =>
      whole(i).clamp(0, math.max(0, values.length - from) ~/ each);
}

/// The entities of an IGES file, in its form with lines of 80 letters.
///
/// Nothing in it throws for a broken file: what can't be read is left out.
class IgesFile {
  IgesFile(Uint8List bytes) {
    final global = StringBuffer();
    final directory = <String>[];
    final parameters = <int, String>{};
    for (final line in const LineSplitter().convert(_text(bytes))) {
      if (line.length < 73) continue;
      final number = int.tryParse(line.substring(73).trim()) ?? 0;
      switch (line[72]) {
        case 'G':
          global.write(line.substring(0, 72));
        case 'D':
          directory.add(line.substring(0, 72));
        case 'P':
          parameters[number] = line.substring(0, 64);
      }
    }
    _readGlobal(global.toString());
    for (var i = 0; i + 1 < directory.length; i += 2) {
      final fields = [
        for (final l in [directory[i], directory[i + 1]])
          for (var k = 0; k < 72; k += 8) l.substring(k, k + 8),
      ];
      // The number of the line itself would be the tenth of each.
      final all = [
        ...fields.take(9),
        '${i + 1}',
        ...fields.skip(9),
        '${i + 2}',
      ];
      final from = int.tryParse(all[1].trim()) ?? 0;
      final lines = int.tryParse(all[13].trim()) ?? 1;
      final text = StringBuffer();
      for (var k = 0; k < math.max(1, lines); k++) {
        final line = parameters[from + k];
        if (line == null) break;
        text.write(line);
      }
      final values = _values(text.toString());
      entities[i + 1] = IgesEntity(
        i + 1,
        all,
        values.isEmpty ? const [] : values.sublist(1),
      );
    }
  }

  /// Whether [bytes] start as an IGES file does.
  static bool matches(Uint8List bytes) {
    final head = _text(
      bytes.length > 65536 ? Uint8List.sublistView(bytes, 0, 65536) : bytes,
    );
    // The start, which people write, then the first line of the settings.
    var lines = 0;
    for (final line in const LineSplitter().convert(head)) {
      if (line.trim().isEmpty) continue;
      if (line.length < 73) return false;
      final own = line.substring(73).trim();
      if (line[72] == 'G') return own == '1' || int.tryParse(own) == 1;
      if (line[72] != 'S' || int.tryParse(own) == null) return false;
      if (++lines > 800) return false;
    }
    return false;
  }

  static String _text(Uint8List b) {
    try {
      return utf8.decode(b);
    } on FormatException {
      return latin1.decode(b);
    }
  }

  final entities = <int, IgesEntity>{};

  /// The length of the file's unit in millimetres.
  double unit = 1;

  /// How far apart points can be that are meant to be one, in millimetres.
  double resolution = 0;

  int _comma = 0x2c, _end = 0x3b;

  /// The entity that [value] refers to, or an empty one.
  IgesEntity one(Object? value) => value is num && value.isFinite
      ? entities[value.toInt().abs()] ?? IgesEntity.none
      : IgesEntity.none;

  static const _units = {
    1: 25.4,
    2: 1.0,
    4: 304.8,
    5: 1609344.0,
    6: 1000.0,
    7: 1e6,
    8: 0.0254,
    9: 1e-3,
    10: 10.0,
    11: 2.54e-5,
  };

  static const _named = {
    'IN': 1,
    'INCH': 1,
    'MM': 2,
    'FT': 4,
    'MI': 5,
    'M': 6,
    'KM': 7,
    'MIL': 8,
    'UM': 9,
    'CM': 10,
    'UIN': 11,
  };

  void _readGlobal(String text) {
    // It starts with the two letters that keep values and entities apart,
    // which are a comma and a semicolon when they are left out.
    var rest = text;
    String? letter() {
      if (rest.length > 2 && rest.startsWith(RegExp('1H'))) {
        final c = rest[2];
        rest = rest.substring(3);
        return c;
      }
      return null;
    }

    _comma = (letter() ?? ',').codeUnitAt(0);
    if (rest.isNotEmpty) rest = rest.substring(1);
    _end = (letter() ?? ';').codeUnitAt(0);
    final v = [null, null, ..._values(rest.isEmpty ? '' : rest.substring(1))];
    Object? at(int i) => i < v.length ? v[i] : null;
    final flag = at(13), name = at(14);
    final known = switch (flag) {
      final num n when n != 3 => n.toInt(),
      _ => name is String ? _named[name.trim().toUpperCase()] : null,
    };
    unit = _units[known] ?? (flag == null && name == null ? 25.4 : 1);
    if (at(18) case final num n when n > 0 && n.isFinite) {
      resolution = n * unit;
    }
  }

  static bool _digit(int c) => c >= 0x30 && c <= 0x39;

  /// The values in [s], up to its end mark.
  List<Object?> _values(String s) {
    final out = <Object?>[];
    var p = 0;
    while (p < s.length) {
      while (p < s.length && s.codeUnitAt(p) <= 32) {
        p++;
      }
      // A text says how long it is: `4HIGES`.
      var q = p;
      while (q < s.length && _digit(s.codeUnitAt(q))) {
        q++;
      }
      if (q > p && q < s.length && s[q] == 'H') {
        final length = int.tryParse(s.substring(p, q)) ?? 0;
        final end = math.min(s.length, q + 1 + length);
        out.add(s.substring(q + 1, end));
        p = end;
        while (p < s.length &&
            s.codeUnitAt(p) != _comma &&
            s.codeUnitAt(p) != _end) {
          p++;
        }
      } else {
        q = p;
        while (q < s.length &&
            s.codeUnitAt(q) != _comma &&
            s.codeUnitAt(q) != _end) {
          q++;
        }
        // Fortran has D for numbers of double length.
        final word = s.substring(p, q).trim();
        out.add(
          num.tryParse(word) ??
              num.tryParse(word.replaceFirst(RegExp('[dD]'), 'e')),
        );
        p = q;
      }
      if (p >= s.length || s.codeUnitAt(p) == _end) return out;
      p++;
    }
    return out;
  }
}
