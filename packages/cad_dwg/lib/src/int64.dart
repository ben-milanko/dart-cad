import 'dart:typed_data';

extension Int64Halves on ByteData {
  /// The little-endian 64-bit integer at [at], from two halves: the getter
  /// for a whole one throws on the web.
  int int64At(int at) =>
      getInt32(at + 4, Endian.little) * 0x100000000 +
      getUint32(at, Endian.little);
}
