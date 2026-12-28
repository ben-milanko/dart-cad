import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// DWG bit codes (ODA spec chapter 2). Bits fill each byte from the high
/// end. Raw numbers are little endian, even at unaligned positions.
class BitWriter {
  final _double = ByteData(8);
  Uint8List _bytes = Uint8List(64);
  int _length = 0;

  int get length => _length;

  void bit(bool value) => bits(value ? 1 : 0, 1);

  void bits(int v, int n) {
    while (n > 0) {
      final i = _length >> 3;
      if (i == _bytes.length) {
        _bytes = Uint8List(i * 2)..setAll(0, _bytes);
      }
      final room = 8 - (_length & 7);
      final take = n < room ? n : room;
      n -= take;
      _bytes[i] |= ((v >> n) & ((1 << take) - 1)) << (room - take);
      _length += take;
    }
  }

  void bb(int v) => bits(v, 2);
  void rc(int v) => bits(v & 0xFF, 8);
  void rs(int v) {
    rc(v);
    rc(v >> 8);
  }

  void rl(int v) {
    for (var i = 0; i < 4; i++) {
      rc(v >> (8 * i));
    }
  }

  void rd(double d) {
    final b = _double..setFloat64(0, d, Endian.little);
    for (var i = 0; i < 8; i++) {
      rc(b.getUint8(i));
    }
  }

  void bytes(List<int> b) {
    for (final x in b) {
      rc(x);
    }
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
    final whole = other.length >> 3, tail = other.length & 7;
    for (var i = 0; i < whole; i++) {
      rc(other._bytes[i]);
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
