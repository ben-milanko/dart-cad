import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// A reference to another record in an ACIS file.
class SatRef {
  const SatRef(this.index);

  /// Below zero for none.
  final int index;
}

/// A brace round what a class of its own adds to a record.
enum SatBrace { open, close }

/// One entity of the ACIS modeller: what it is and what it holds.
class SatRecord {
  SatRecord(this.names, this.values);

  static final none = SatRecord(const [''], const []);

  /// Its class and those it is based on, most general last: `plane` and
  /// `surface`.
  final List<String> names;

  /// Numbers, words and strings as [String]s, [bool]s, [SatRef]s and
  /// [SatBrace]s. Points and vectors are three numbers.
  final List<Object> values;

  /// The class all of its kind have.
  String get kind => names.last;
  String get name => names.first;

  double number(int i, [double or = 0]) => switch (at(i)) {
    final num n => n.toDouble(),
    _ => or,
  };

  CadVec3 triple(int i) => CadVec3(number(i), number(i + 1), number(i + 2));

  Object? at(int i) => i >= 0 && i < values.length ? values[i] : null;

  /// Whether value [i] says "the other way round": a word, or in binary and
  /// early files a truth or a number.
  bool reversed(int i) => switch (at(i)) {
    'reversed' || true || 1 => true,
    _ => false,
  };
}

/// The records of an ACIS file, as text (SAT) or binary (SAB).
///
/// Nothing in it throws for a broken file: reading stops at the damage.
class SatFile {
  SatFile(Uint8List bytes) {
    if (_isBinary(bytes)) {
      _readBinary(bytes);
    } else {
      _readText(bytes);
    }
    _listParts();
  }

  /// Whether [bytes] start as an ACIS file does.
  static bool matches(Uint8List bytes) {
    if (_isBinary(bytes)) return true;
    final head = latin1.decode(
      Uint8List.sublistView(
        bytes,
        0,
        bytes.length < 65536 ? bytes.length : 65536,
      ),
    );
    // Version, records, bodies and flags, which other files could have too.
    return _start.hasMatch(head) && _first.hasMatch(head);
  }

  static final _start = RegExp(r'^\s*\d{3,5}[ \t]+\d+[ \t]+\d+[ \t]+\d+\s');
  static final _first = RegExp(r'\s(body|asmheader)\s');

  static bool _isBinary(Uint8List b) {
    if (b.length < _magic) return false;
    final name = latin1.decode(Uint8List.sublistView(b, 0, _magic));
    return name.startsWith('ACIS Binary') || name.startsWith('ASM Binary');
  }

  static const _magic = 15;

  final records = <int, SatRecord>{};

  /// The length of the file's unit in millimetres.
  double unit = 1;

  /// Where each braced part starts that is written in full. Others refer to
  /// them by number.
  final _parts = <(SatRecord, int)>[];

  /// The record that [value] refers to, or an empty one.
  SatRecord one(Object? value) =>
      value is SatRef ? records[value.index] ?? SatRecord.none : SatRecord.none;

  /// The record and place of the brace that opens at [from] in [r], or of the
  /// one that it stands for.
  (SatRecord, int)? braced(SatRecord r, int from) {
    final at = r.values.indexOf(SatBrace.open, from);
    if (at < 0) return null;
    if (r.at(at + 1) != 'ref') return (r, at);
    final n = r.number(at + 2, -1).toInt();
    return n >= 0 && n < _parts.length ? _parts[n] : null;
  }

  void _listParts() {
    for (final r in records.values) {
      for (final (i, v) in r.values.indexed) {
        if (v == SatBrace.open && r.at(i + 1) != 'ref') _parts.add((r, i));
      }
    }
  }

  void _setUnit(double mm) {
    // Below zero when the program didn't say.
    if (mm > 0 && mm.isFinite) unit = mm;
  }

  static const _hash = 0x23, _dollar = 0x24, _at = 0x40;

  static bool _isBrace(int c) => c == 0x7b || c == 0x7d;

  void _readText(Uint8List b) {
    var p = 0;
    final n = b.length;
    String? word() {
      while (p < n && b[p] <= 32) {
        p++;
      }
      if (p >= n) return null;
      final from = p++;
      // Braces needn't have space round them.
      if (!_isBrace(b[from])) {
        while (p < n && b[p] > 32 && !_isBrace(b[p])) {
          p++;
        }
      }
      return latin1.decode(Uint8List.sublistView(b, from, p));
    }

    final version = int.tryParse(word() ?? '') ?? 0;
    for (var i = 0; i < 3; i++) {
      word();
    }
    // Newer files say what made them, in three texts that start with their
    // length, and then the units and tolerances.
    if (version >= 200) {
      for (var i = 0; i < 3; i++) {
        final length = int.tryParse((word() ?? '').replaceFirst('@', ''));
        p += 1 + math.max(0, length ?? 0);
      }
      _setUnit(double.tryParse(word() ?? '') ?? 1);
      word();
      word();
      // The newest say whether they have more to tell.
      final from = p;
      switch (word()) {
        case 'F':
          break;
        case 'T':
          final length = int.tryParse((word() ?? '').replaceFirst('@', ''));
          p += 1 + math.max(0, length ?? 0);
        default:
          p = from;
      }
    }
    var next = 0;
    while (true) {
      var name = word();
      if (name == null) return;
      // Some say which record it is.
      if (name.startsWith('-')) {
        next = int.tryParse(name.substring(1)) ?? next;
        name = word() ?? '';
      }
      if (name.startsWith('End-of-') || name.startsWith('Begin-of-')) return;
      final values = <Object>[];
      while (true) {
        final w = word();
        if (w == null) return; // cut short
        final c = w.codeUnitAt(0);
        if (c == _hash) {
          // The next record can follow right after it.
          p -= w.length - 1;
          break;
        }
        if (c == _dollar) {
          values.add(SatRef(int.tryParse(w.substring(1)) ?? -1));
        } else if (c == _at && int.tryParse(w.substring(1)) != null) {
          final start = p + 1, end = start + int.parse(w.substring(1));
          if (end > n) return;
          values.add(_string(Uint8List.sublistView(b, start, end)));
          p = end;
        } else if (w == '{') {
          values.add(SatBrace.open);
        } else if (w == '}') {
          values.add(SatBrace.close);
        } else {
          values.add(num.tryParse(w) ?? w);
        }
      }
      records[next++] = SatRecord(name.split('-'), values);
    }
  }

  static String _string(Uint8List b) {
    try {
      return utf8.decode(b);
    } on FormatException {
      return latin1.decode(b);
    }
  }

  void _readBinary(Uint8List b) {
    // Newer files can have 8-byte integers, and say so.
    final wide = b[_magic - 1] == 0x38;
    final d = ByteData.sublistView(b);
    var p = _magic;
    int integer() {
      final v = d.getInt32(p, Endian.little);
      p += wide ? 8 : 4;
      return v;
    }

    double real() {
      final v = d.getFloat64(p, Endian.little);
      p += 8;
      return v;
    }

    String text(int length) {
      final s = _string(Uint8List.sublistView(b, p, p + length));
      p += length;
      return s;
    }

    // Three strings on where it comes from, then the units and tolerances.
    var header = 6, next = 0;
    final names = <String>[];
    var named = false;
    var values = <Object>[];
    void add(Object v) {
      if (header > 0 && !named) {
        if (header-- == 3 && v is double) _setUnit(v);
      } else {
        values.add(v);
      }
    }

    try {
      // Version, number of records, number of bodies and flags.
      for (var i = 0; i < 4; i++) {
        integer();
      }
      while (p < b.length) {
        switch (b[p++]) {
          case 2:
            p++;
          case 3:
            add(d.getInt16(p, Endian.little));
            p += 2;
          case 4 || 21:
            add(integer());
          case 5:
            add(d.getFloat32(p, Endian.little));
            p += 4;
          case 6:
            add(real());
          case 7:
            add(text(b[p++]));
          case 8:
            p += 2;
            add(text(d.getUint16(p - 2, Endian.little)));
          case 9 || 18:
            p += 4;
            add(text(d.getUint32(p - 4, Endian.little)));
          case 10:
            add(true);
          case 11:
            add(false);
          case 12:
            add(SatRef(integer()));
          case 13:
            // The last part of the record's name, or a name inside it.
            final s = text(b[p++]);
            if (named) {
              add(s);
            } else {
              names.add(s);
              named = true;
              // The end, or what the body was like before.
              if (names case ['End' || 'Begin', 'of', ...]) return;
            }
          case 14:
            final s = text(b[p++]);
            if (named) {
              add(s);
            } else {
              names.add(s);
            }
          case 15:
            add(SatBrace.open);
          case 16:
            add(SatBrace.close);
          case 17:
            records[next++] = SatRecord(
              names.isEmpty ? const [''] : [...names],
              values,
            );
            values = [];
            names.clear();
            named = false;
          case 19 || 20:
            values.addAll([real(), real(), real()]);
          case 22:
            p += 16;
          default:
            return; // what follows can't be told
        }
      }
    } on RangeError {
      // Cut short.
    }
  }
}
