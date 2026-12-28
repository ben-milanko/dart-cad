import 'dart:math' as math;
import 'dart:typed_data';

/// Thrown for malformed compound files.
class CfbFormatException implements Exception {
  CfbFormatException(this.message);
  final String message;
  @override
  String toString() => 'CfbFormatException: $message';
}

/// A stream or storage in a compound file.
class CfbEntry {
  CfbEntry(
    this.name,
    this.type,
    this.start,
    this.size,
    this.left,
    this.right,
    this.child,
  );

  final String name;

  /// 1 storage, 2 stream, 5 root.
  final int type;
  final int start;
  final int size;
  final int left, right, child;

  /// Slash-separated path from the root, set by [CfbFile].
  String path = '';

  bool get isStream => type == 2;
}

/// Minimal reader for Microsoft Compound File Binary files ([MS-CFB]),
/// the container MicroStation V8 design files use.
class CfbFile {
  CfbFile._(
    this.bytes,
    this._sectorSize,
    this._fat,
    this._miniFat,
    this.entries,
    this._miniStream,
    this.directory,
  );

  final Uint8List bytes;
  final int _sectorSize;
  final List<int> _fat;
  final List<int> _miniFat;
  final List<CfbEntry> entries;
  final Uint8List _miniStream;

  /// The directory as stored: 128 bytes for each of [entries].
  final Uint8List directory;

  int get sectorSize => _sectorSize;

  static const _endOfChain = 0xFFFFFFFE;
  static const _miniCutoff = 4096;

  static bool isCfb(Uint8List b) =>
      b.length >= 8 &&
      b[0] == 0xD0 &&
      b[1] == 0xCF &&
      b[2] == 0x11 &&
      b[3] == 0xE0 &&
      b[4] == 0xA1 &&
      b[5] == 0xB1 &&
      b[6] == 0x1A &&
      b[7] == 0xE1;

  static CfbFile open(Uint8List bytes) {
    if (!isCfb(bytes) || bytes.length < 512) {
      throw CfbFormatException('not a compound file');
    }
    final h = ByteData.sublistView(bytes, 0, 512);
    // Only two sector sizes exist, tied to the major version, so a damaged
    // size can be told from the version. Mini sectors are always 64 bytes.
    final shift = h.getUint16(0x1E, Endian.little);
    final version = h.getUint16(0x1A, Endian.little);
    final sectorSize = shift == 12 || (shift != 9 && version == 4) ? 4096 : 512;
    // No count or chain can be longer than the file has sectors.
    final sectorCount = bytes.length ~/ sectorSize + 1;
    final numFatSectors = math.min(
      h.getUint32(0x2C, Endian.little),
      sectorCount + 109, // the header's own list can repeat sectors
    );
    final dirStart = h.getUint32(0x30, Endian.little);
    final miniFatStart = h.getUint32(0x3C, Endian.little);
    final numMiniFat = h.getUint32(0x40, Endian.little);
    var difatStart = h.getUint32(0x44, Endian.little);
    final numDifat = math.min(h.getUint32(0x48, Endian.little), sectorCount);

    int sectorOffset(int s) => (s + 1) * sectorSize;
    int u32(int at) => at + 4 <= bytes.length
        ? ByteData.sublistView(bytes, at, at + 4).getUint32(0, Endian.little)
        : _endOfChain;

    // FAT sector list: 109 entries in the header, then DIFAT sectors.
    final fatSectors = <int>[];
    // Unused entries name no sector, so a count that is too low shows.
    for (var i = 0; i < 109; i++) {
      final sector = h.getUint32(0x4C + i * 4, Endian.little);
      if (i >= numFatSectors && sector >= sectorCount) break;
      fatSectors.add(sector);
    }
    for (var d = 0; d < numDifat && difatStart < _endOfChain - 1; d++) {
      final base = sectorOffset(difatStart);
      final per = sectorSize ~/ 4 - 1;
      for (var i = 0; i < per && fatSectors.length < numFatSectors; i++) {
        fatSectors.add(u32(base + i * 4));
      }
      difatStart = u32(base + per * 4);
    }
    final fat = <int>[];
    for (final s in fatSectors) {
      final base = sectorOffset(s);
      for (var i = 0; i < sectorSize ~/ 4; i++) {
        fat.add(u32(base + i * 4));
      }
    }

    Uint8List chain(int start, {int? size}) {
      final out = BytesBuilder(copy: false);
      var s = start;
      var guard = 0;
      while (s < _endOfChain - 1 && s < fat.length && guard++ < sectorCount) {
        final off = sectorOffset(s);
        final end = (off + sectorSize).clamp(0, bytes.length);
        if (off >= bytes.length) break;
        out.add(Uint8List.sublistView(bytes, off, end));
        s = fat[s];
      }
      final all = out.takeBytes();
      return size == null || size >= all.length
          ? all
          : Uint8List.sublistView(all, 0, size);
    }

    final dir = chain(dirStart);
    final entries = <CfbEntry>[];
    for (var p = 0; p + 128 <= dir.length; p += 128) {
      final d = ByteData.sublistView(dir, p, p + 128);
      final nameLen = d.getUint16(0x40, Endian.little);
      final units = <int>[];
      for (var i = 0; i + 1 < nameLen - 2 && i < 64; i += 2) {
        units.add(d.getUint16(i, Endian.little));
      }
      entries.add(
        CfbEntry(
          String.fromCharCodes(units),
          d.getUint8(0x42),
          d.getUint32(0x74, Endian.little),
          d.getUint32(0x78, Endian.little),
          d.getUint32(0x44, Endian.little),
          d.getUint32(0x48, Endian.little),
          d.getUint32(0x4C, Endian.little),
        ),
      );
    }
    if (entries.isEmpty) throw CfbFormatException('empty directory');

    final miniFat = <int>[];
    if (numMiniFat > 0) {
      final mf = chain(miniFatStart);
      for (var i = 0; i + 4 <= mf.length; i += 4) {
        miniFat.add(
          ByteData.sublistView(mf, i, i + 4).getUint32(0, Endian.little),
        );
      }
    }
    final root = entries[0];
    final miniStream = chain(root.start, size: root.size);

    final file = CfbFile._(
      bytes,
      sectorSize,
      fat,
      miniFat,
      entries,
      miniStream,
      dir,
    );
    file._assignPaths(root.child, '');
    return file;
  }

  void _assignPaths(int index, String prefix) {
    final visited = <int>{};
    void walk(int i, String prefix) {
      if (i >= entries.length || !visited.add(i)) return;
      final e = entries[i];
      e.path = prefix.isEmpty ? e.name : '$prefix/${e.name}';
      walk(e.left, prefix);
      walk(e.right, prefix);
      if (e.type == 1) walk(e.child, e.path);
    }

    walk(index, prefix);
  }

  /// All streams, by path.
  Iterable<CfbEntry> get streams => entries.where((e) => e.isStream);

  CfbEntry? entry(String path) {
    for (final e in entries) {
      if (e.path == path) return e;
    }
    return null;
  }

  /// Reads a stream's bytes.
  Uint8List read(CfbEntry e) {
    if (e.size < _miniCutoff && e.type == 2) {
      final out = BytesBuilder(copy: false);
      var s = e.start;
      var guard = 0;
      while (s < _endOfChain - 1 &&
          s < _miniFat.length &&
          guard++ < _miniFat.length) {
        final off = s * 64;
        if (off >= _miniStream.length) break;
        out.add(
          Uint8List.sublistView(
            _miniStream,
            off,
            (off + 64).clamp(0, _miniStream.length),
          ),
        );
        s = _miniFat[s];
      }
      final all = out.takeBytes();
      return Uint8List.sublistView(all, 0, e.size.clamp(0, all.length));
    }
    final out = BytesBuilder(copy: false);
    var s = e.start;
    var guard = 0;
    final sectorCount = bytes.length ~/ _sectorSize + 1;
    while (s < _endOfChain - 1 && s < _fat.length && guard++ < sectorCount) {
      final off = (s + 1) * _sectorSize;
      if (off >= bytes.length) break;
      out.add(
        Uint8List.sublistView(
          bytes,
          off,
          (off + _sectorSize).clamp(0, bytes.length),
        ),
      );
      s = _fat[s];
    }
    final all = out.takeBytes();
    return Uint8List.sublistView(all, 0, e.size.clamp(0, all.length));
  }
}
