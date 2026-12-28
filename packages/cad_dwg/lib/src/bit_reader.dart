import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// Thrown when a read runs past the end of the data.
class DwgFormatException implements Exception {
  DwgFormatException(this.message);
  final String message;
  @override
  String toString() => 'DwgFormatException: $message';
}

/// A handle reference as stored in the bit stream: 4-bit code plus value.
class DwgHandleRef {
  const DwgHandleRef(this.code, this.value);
  static const nil = DwgHandleRef(0, 0);

  final int code;

  /// The raw value; for relative codes (6, 8, 0xA, 0xC) this is the offset.
  final int value;

  /// Resolves relative codes against the handle of the referencing object.
  int absolute(int reference) => switch (code) {
    0x6 => reference + 1,
    0x8 => reference - 1,
    0xA => reference + value,
    0xC => reference - value,
    _ => value,
  };
}

/// Reads the DWG bit-coded types (spec chapter 2) from a byte buffer.
///
/// Bits are consumed most-significant first within each byte; multi-byte
/// raw values are little-endian.
class BitReader {
  BitReader(
    this.bytes, {
    int bitPosition = 0,
    int? bitLimit,
    CadCodePage? codePage,
  }) : codePage = codePage ?? CadCodePage.windows1252,
       _pos = bitPosition,
       _limit = bitLimit == null || bitLimit > bytes.length * 8
           ? bytes.length * 8
           : bitLimit;

  final Uint8List bytes;

  /// How [readT] decodes 8-bit text.
  final CadCodePage codePage;

  /// First bit past the readable range. A limit from a corrupt size field
  /// can't reach past the bytes, so overruns raise [DwgFormatException]
  /// rather than [RangeError].
  int get bitLimit => _limit;
  set bitLimit(int v) => _limit = v > bytes.length * 8 ? bytes.length * 8 : v;
  int _limit;
  int _pos;

  // ignore: unnecessary_getters_setters
  int get bitPosition => _pos;
  set bitPosition(int value) => _pos = value;
  int get bitsRemaining => bitLimit - _pos;

  void _need(int bits) {
    if (_pos + bits > _limit) {
      throw DwgFormatException(
        'read of $bits bits at $_pos passes the end ($bitLimit)',
      );
    }
  }

  /// Advances to the next byte boundary.
  void alignToByte() => _pos = (_pos + 7) & ~7;

  /// B
  bool readBit() {
    _need(1);
    final b = (bytes[_pos >> 3] >> (7 - (_pos & 7))) & 1;
    _pos++;
    return b == 1;
  }

  /// Reads [count] (<= 32) bits as an unsigned integer, MSB first.
  int readBits(int count) {
    _need(count);
    var v = 0;
    var pos = _pos;
    var left = count;
    // Up to a byte at a time.
    while (left > 0) {
      final avail = 8 - (pos & 7);
      final take = left < avail ? left : avail;
      v =
          (v << take) |
          ((bytes[pos >> 3] >> (avail - take)) & ((1 << take) - 1));
      pos += take;
      left -= take;
    }
    _pos = pos;
    return v;
  }

  /// BB
  int readBB() {
    final shift = _pos & 7;
    if (shift > 6) return readBits(2);
    _need(2);
    final v = (bytes[_pos >> 3] >> (6 - shift)) & 3;
    _pos += 2;
    return v;
  }

  /// 3B
  int read3B() {
    var v = 0;
    for (var i = 0; i < 3; i++) {
      final b = readBit();
      v = (v << 1) | (b ? 1 : 0);
      if (!b) break;
    }
    return v;
  }

  /// RC
  int readRC() {
    _need(8);
    final shift = _pos & 7;
    final i = _pos >> 3;
    _pos += 8;
    if (shift == 0) return bytes[i];
    return ((bytes[i] << shift) | (bytes[i + 1] >> (8 - shift))) & 0xFF;
  }

  Uint8List readBytes(int n) {
    _need(n * 8);
    if ((_pos & 7) == 0) {
      final start = _pos >> 3;
      _pos += n * 8;
      return Uint8List.sublistView(bytes, start, start + n);
    }
    final out = Uint8List(n);
    final shift = _pos & 7, from = _pos >> 3, src = bytes;
    _pos += n * 8;
    if (n == 0) return out;
    var b = src[from];
    for (var i = 0; i < n; i++) {
      final next = src[from + i + 1];
      out[i] = (b << shift) | (next >> (8 - shift));
      b = next;
    }
    return out;
  }

  /// RS
  int readRS() {
    final lo = readRC();
    return ((readRC() << 8) | lo).toSigned(16);
  }

  /// RL
  int readRL() {
    final b0 = readRC(), b1 = readRC(), b2 = readRC(), b3 = readRC();
    return (b0 | (b1 << 8) | (b2 << 16) | (b3 << 24)).toSigned(32);
  }

  /// Scratch for assembling doubles.
  static final _f64Bytes = Uint8List(8);
  static final _f64 = ByteData.sublistView(_f64Bytes);

  /// RD
  double readRD() {
    _need(64);
    final out = _f64Bytes;
    final shift = _pos & 7;
    final at = _pos >> 3;
    _pos += 64;
    if (shift == 0) {
      for (var k = 0; k < 8; k++) {
        out[k] = bytes[at + k];
      }
    } else {
      for (var k = 0; k < 8; k++) {
        out[k] = (bytes[at + k] << shift) | (bytes[at + k + 1] >> (8 - shift));
      }
    }
    return _f64.getFloat64(0, Endian.little);
  }

  /// BS
  int readBS() => switch (readBB()) {
    0 => readRS(),
    1 => readRC(),
    2 => 0,
    _ => 256,
  };

  /// BL
  int readBL() => switch (readBB()) {
    0 => readRL(),
    1 => readRC(),
    2 => 0,
    _ => throw DwgFormatException('invalid BL code 3 at ${_pos - 2}'),
  };

  /// BLL. The byte count is three plain bits; the spec points at the 3B
  /// encoding, but real files use a fixed-width count.
  int readBLL() {
    final n = readBits(3);
    var v = 0;
    for (var i = 0; i < n; i++) {
      v |= readRC() << (8 * i);
    }
    return v;
  }

  /// BD
  double readBD() => switch (readBB()) {
    0 => readRD(),
    1 => 1.0,
    2 => 0.0,
    _ => throw DwgFormatException('invalid BD code 3 at ${_pos - 2}'),
  };

  /// DD: a double patched over [def].
  double readDD(double def) {
    final code = readBB();
    if (code == 0) return def;
    if (code == 3) return readRD();
    final b = _f64..setFloat64(0, def, Endian.little);
    if (code == 1) {
      for (var i = 0; i < 4; i++) {
        b.setUint8(i, readRC());
      }
    } else {
      b.setUint8(4, readRC());
      b.setUint8(5, readRC());
      for (var i = 0; i < 4; i++) {
        b.setUint8(i, readRC());
      }
    }
    return b.getFloat64(0, Endian.little);
  }

  CadVec3 read2RD() => CadVec3(readRD(), readRD());
  CadVec3 read3RD() => CadVec3(readRD(), readRD(), readRD());
  CadVec3 read2BD() => CadVec3(readBD(), readBD());
  CadVec3 read3BD() => CadVec3(readBD(), readBD(), readBD());

  /// MC read from the bit stream (signed).
  int readMC() {
    var v = 0;
    var shift = 0;
    for (var i = 0; i < 5; i++) {
      final b = readRC();
      if ((b & 0x80) == 0) {
        if ((b & 0x40) != 0) return -(v | ((b & 0x3F) << shift));
        return v | ((b & 0x7F) << shift);
      }
      v |= (b & 0x7F) << shift;
      shift += 7;
    }
    return v;
  }

  /// Unsigned MC.
  int readUMC() {
    var v = 0;
    var shift = 0;
    for (var i = 0; i < 9; i++) {
      final b = readRC();
      v |= (b & 0x7F) << shift;
      if ((b & 0x80) == 0) return v;
      shift += 7;
    }
    return v;
  }

  /// MS
  int readMS() {
    var v = 0;
    var shift = 0;
    for (var i = 0; i < 2; i++) {
      final w = readRC() | (readRC() << 8);
      v |= (w & 0x7FFF) << shift;
      if ((w & 0x8000) == 0) return v;
      shift += 15;
    }
    return v;
  }

  /// H
  DwgHandleRef readHandle() {
    final code = readBits(4);
    final count = readBits(4);
    var v = 0;
    for (var i = 0; i < count; i++) {
      v = (v << 8) | readRC();
    }
    return DwgHandleRef(code, v);
  }

  /// T: 8-bit text in the drawing code page (R2004 and earlier).
  String readT() {
    final len = readBS();
    if (len <= 0) return '';
    return decodeAnsi(readBytes(len), codePage);
  }

  /// TU: UTF-16LE text (R2007+).
  String readTU() {
    final len = readBS();
    if (len <= 0) return '';
    final units = List<int>.generate(len, (_) => readRS() & 0xFFFF);
    final end = units.indexOf(0);
    return expandUnicodeEscapes(
      String.fromCharCodes(end < 0 ? units : units.sublist(0, end)),
    );
  }

  /// BE
  CadVec3 readBE() => readBit() ? CadVec3.unitZ : read3BD();

  /// BT
  double readBT() => readBit() ? 0.0 : readBD();

  /// CMC as used by R2000 and earlier (a BS colour index).
  int readColorIndex() => readBS();
}

/// Decodes 8-bit drawing text. Strips trailing NULs and expands `\U+XXXX`
/// and `\M+nXXXX` escapes.
String decodeAnsi(Uint8List raw, CadCodePage codePage) {
  var end = raw.length;
  while (end > 0 && raw[end - 1] == 0) {
    end--;
  }
  final s = codePage.decode(Uint8List.sublistView(raw, 0, end));
  return expandUnicodeEscapes(s);
}

final _unicodeEscape = RegExp(r'\\[Uu]\+([0-9A-Fa-f]{4})');

/// Expands AutoCAD's `\U+XXXX` and `\M+nXXXX` escapes.
String expandUnicodeEscapes(String s) => s.contains(r'\')
    ? CadCodePage.expandMultibyteEscapes(s).replaceAllMapped(
        _unicodeEscape,
        (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)),
      )
    : s;

/// The 16-bit CRC used by R13+ (spec 2.14.1; CRC-16/ARC table).
int dwgCrc16(Uint8List data, int seed, [int start = 0, int? end]) {
  var dx = seed & 0xFFFF;
  for (var i = start; i < (end ?? data.length); i++) {
    final al = (data[i] ^ dx) & 0xFF;
    dx = (dx >> 8) ^ _crc16Table[al];
  }
  return dx;
}

final List<int> _crc16Table = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? (c >> 1) ^ 0xA001 : c >> 1;
  }
  return c;
});
