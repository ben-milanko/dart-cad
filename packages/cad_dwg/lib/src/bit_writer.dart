import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// DWG bit codes (ODA spec chapter 2). Bits fill each byte from the high
/// end. Raw numbers are little endian, even at unaligned positions.
class BitWriter {
  static final _f64Bytes = Uint8List(8);
  static final _f64 = ByteData.sublistView(_f64Bytes);

  Uint8List _bytes = Uint8List(64);
  int _length = 0;

  int get length => _length;

  @pragma('vm:prefer-inline')
  void _ensure(int extraBits) {
    final need = (_length + extraBits + 7) >> 3;
    if (need > _bytes.length) _grow(need);
  }

  void _grow(int need) {
    var cap = _bytes.length * 2;
    while (cap < need) {
      cap *= 2;
    }
    _bytes = Uint8List(cap)..setAll(0, _bytes);
  }

  void bit(bool value) {
    _ensure(1);
    if (value) _bytes[_length >> 3] |= 0x80 >> (_length & 7);
    _length++;
  }

  void bits(int v, int n) {
    if (n <= 0) return;
    _ensure(n);
    final dst = _bytes;
    var len = _length;
    var left = n;
    while (left > 0) {
      final i = len >> 3;
      final room = 8 - (len & 7);
      final take = left < room ? left : room;
      left -= take;
      dst[i] |= ((v >> left) & ((1 << take) - 1)) << (room - take);
      len += take;
    }
    _length = len;
  }

  void bb(int v) {
    _ensure(2);
    final i = _length >> 3;
    final shift = _length & 7;
    final b = v & 3;
    if (shift <= 6) {
      _bytes[i] |= b << (6 - shift);
    } else {
      _bytes[i] |= b >> 1;
      _bytes[i + 1] = (b & 1) << 7;
    }
    _length += 2;
  }

  void rc(int v) {
    _ensure(8);
    final i = _length >> 3;
    final shift = _length & 7;
    final b = v & 0xFF;
    if (shift == 0) {
      _bytes[i] = b;
    } else {
      _bytes[i] |= b >> shift;
      _bytes[i + 1] = (b << (8 - shift)) & 0xFF;
    }
    _length += 8;
  }

  void rs(int v) {
    _ensure(16);
    final i = _length >> 3;
    final shift = _length & 7;
    final dst = _bytes;
    final b0 = v & 0xFF;
    final b1 = (v >> 8) & 0xFF;
    if (shift == 0) {
      dst[i] = b0;
      dst[i + 1] = b1;
    } else {
      final rShift = 8 - shift;
      dst[i] |= b0 >> shift;
      dst[i + 1] = ((b0 << rShift) | (b1 >> shift)) & 0xFF;
      dst[i + 2] = (b1 << rShift) & 0xFF;
    }
    _length += 16;
  }

  void rl(int v) {
    _ensure(32);
    final i = _length >> 3;
    final shift = _length & 7;
    final dst = _bytes;
    final b0 = v & 0xFF;
    final b1 = (v >> 8) & 0xFF;
    final b2 = (v >> 16) & 0xFF;
    final b3 = (v >> 24) & 0xFF;
    if (shift == 0) {
      dst[i] = b0;
      dst[i + 1] = b1;
      dst[i + 2] = b2;
      dst[i + 3] = b3;
    } else {
      final rShift = 8 - shift;
      dst[i] |= b0 >> shift;
      dst[i + 1] = ((b0 << rShift) | (b1 >> shift)) & 0xFF;
      dst[i + 2] = ((b1 << rShift) | (b2 >> shift)) & 0xFF;
      dst[i + 3] = ((b2 << rShift) | (b3 >> shift)) & 0xFF;
      dst[i + 4] = (b3 << rShift) & 0xFF;
    }
    _length += 32;
  }

  void rd(double d) {
    _f64.setFloat64(0, d, Endian.little);
    _ensure(64);
    final i = _length >> 3;
    final shift = _length & 7;
    final dst = _bytes;
    final src = _f64Bytes;
    if (shift == 0) {
      dst[i] = src[0];
      dst[i + 1] = src[1];
      dst[i + 2] = src[2];
      dst[i + 3] = src[3];
      dst[i + 4] = src[4];
      dst[i + 5] = src[5];
      dst[i + 6] = src[6];
      dst[i + 7] = src[7];
    } else {
      final rShift = 8 - shift;
      final b0 = src[0], b1 = src[1], b2 = src[2], b3 = src[3];
      final b4 = src[4], b5 = src[5], b6 = src[6], b7 = src[7];
      dst[i] |= b0 >> shift;
      dst[i + 1] = ((b0 << rShift) | (b1 >> shift)) & 0xFF;
      dst[i + 2] = ((b1 << rShift) | (b2 >> shift)) & 0xFF;
      dst[i + 3] = ((b2 << rShift) | (b3 >> shift)) & 0xFF;
      dst[i + 4] = ((b3 << rShift) | (b4 >> shift)) & 0xFF;
      dst[i + 5] = ((b4 << rShift) | (b5 >> shift)) & 0xFF;
      dst[i + 6] = ((b5 << rShift) | (b6 >> shift)) & 0xFF;
      dst[i + 7] = ((b6 << rShift) | (b7 >> shift)) & 0xFF;
      dst[i + 8] = (b7 << rShift) & 0xFF;
    }
    _length += 64;
  }

  void bytes(List<int> b) {
    final n = b.length;
    if (n == 0) return;
    _ensure(n * 8);
    final i = _length >> 3;
    final shift = _length & 7;
    final dst = _bytes;
    if (shift == 0) {
      dst.setRange(i, i + n, b);
    } else {
      final rShift = 8 - shift;
      var prev = b[0] & 0xFF;
      dst[i] |= prev >> shift;
      for (var k = 1; k < n; k++) {
        final cur = b[k] & 0xFF;
        dst[i + k] = ((prev << rShift) | (cur >> shift)) & 0xFF;
        prev = cur;
      }
      dst[i + n] = (prev << rShift) & 0xFF;
    }
    _length += n * 8;
  }

  void bl(int v) {
    if (v == 0) {
      bb(2);
    } else if (v > 0 && v < 256) {
      bb(1);
      rc(v);
    } else {
      bb(0);
      rl(v);
    }
  }

  void mc(int v) {
    var x = v.abs();
    while (x >= 0x40) {
      rc(0x80 | (x & 0x7F));
      x >>= 7;
    }
    rc(x | (v < 0 ? 0x40 : 0));
  }

  void umc(int v) {
    var x = v;
    while (x >= 0x80) {
      rc(0x80 | (x & 0x7F));
      x >>= 7;
    }
    rc(x);
  }

  void ms(int v) {
    if (v < 0x8000) {
      rs(v);
    } else {
      rs(0x8000 | (v & 0x7FFF));
      rs(v >> 15);
    }
  }

  void handle(int code, int value) {
    final out = <int>[];
    var x = value;
    while (x != 0) {
      out.insert(0, x & 0xFF);
      x >>= 8;
    }
    bits(code, 4);
    bits(out.length, 4);
    bytes(out);
  }

  void bs(int v) {
    if (v == 0) {
      bb(2);
    } else if (v == 256) {
      bb(3);
    } else if (v > 0 && v < 256) {
      bb(1);
      rc(v);
    } else {
      bb(0);
      rs(v);
    }
  }

  void bd(double v) {
    if (v == 0 && !v.isNegative) {
      bb(2);
    } else if (v == 1) {
      bb(1);
    } else {
      bb(0);
      rd(v);
    }
  }

  /// DD against [def]: unchanged, or a full RD.
  void dd(double v, double def) {
    if (v == def && v.isNegative == def.isNegative) {
      bb(0);
    } else {
      bb(3);
      rd(v);
    }
  }

  void be(CadVec3 v) {
    if (v == CadVec3.unitZ) {
      bit(true);
    } else {
      bit(false);
      bd3(v);
    }
  }

  void bt(double v) {
    if (v == 0) {
      bit(true);
    } else {
      bit(false);
      bd(v);
    }
  }

  void rd2(CadVec3 v) {
    rd(v.x);
    rd(v.y);
  }

  void bd3(CadVec3 v) {
    bd(v.x);
    bd(v.y);
    bd(v.z);
  }

  /// Copies exactly the written bits, leaving out the padding of the last byte.
  void append(BitWriter other) {
    final otherLen = other._length;
    if (otherLen == 0) return;
    _ensure(otherLen);
    final whole = otherLen >> 3;
    final tail = otherLen & 7;
    if (whole > 0) {
      final i = _length >> 3;
      final shift = _length & 7;
      final dst = _bytes;
      final src = other._bytes;
      if (shift == 0) {
        dst.setRange(i, i + whole, src);
      } else {
        final rShift = 8 - shift;
        var prev = src[0];
        dst[i] |= prev >> shift;
        for (var k = 1; k < whole; k++) {
          final cur = src[k];
          dst[i + k] = ((prev << rShift) | (cur >> shift)) & 0xFF;
          prev = cur;
        }
        dst[i + whole] = (prev << rShift) & 0xFF;
      }
      _length += whole * 8;
    }
    if (tail != 0) bits(other._bytes[whole] >> (8 - tail), tail);
  }

  /// Fills a reserved size field without disturbing the bits either side.
  void patchRl(int pos, int v) {
    RangeError.checkValueInInterval(pos, 0, length - 32);
    for (var i = 0; i < 32; i++) {
      final index = (pos + i) >> 3, mask = 0x80 >> ((pos + i) & 7);
      // Reverse bit order within each byte, keeping the low byte first.
      final set = (v & (1 << (i ^ 7))) != 0;
      _bytes[index] = set ? _bytes[index] | mask : _bytes[index] & ~mask;
    }
  }

  Uint8List toBytes() => _bytes.sublist(0, (_length + 7) >> 3);
}
