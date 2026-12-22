import 'dart:math' as math;
import 'dart:typed_data';

import 'bit_reader.dart';
import 'dwg_file.dart';
import 'header_vars.dart';
import 'limits.dart';
import 'r2004.dart' show readClassesR18;

/// Literal copy layout for 1..32 bytes (spec 5.10.1): each entry is
/// (count, source index) in destination order, where a block of `count`
/// bytes is itself copied with that count's layout.
const Map<int, List<(int, int)>> _literalLayout = {
  2: [(1, 1), (1, 0)],
  3: [(1, 2), (1, 1), (1, 0)],
  4: [(1, 0), (1, 1), (1, 2), (1, 3)],
  5: [(1, 4), (4, 0)],
  6: [(1, 5), (4, 1), (1, 0)],
  7: [(2, 5), (4, 1), (1, 0)],
  8: [(4, 0), (4, 4)],
  9: [(1, 8), (8, 0)],
  10: [(1, 9), (8, 1), (1, 0)],
  11: [(2, 9), (8, 1), (1, 0)],
  12: [(4, 8), (8, 0)],
  13: [(1, 12), (4, 8), (8, 0)],
  14: [(1, 13), (4, 9), (8, 1), (1, 0)],
  15: [(2, 13), (4, 9), (8, 1), (1, 0)],
  16: [(8, 8), (8, 0)],
  17: [(8, 9), (1, 8), (8, 0)],
  18: [(1, 17), (16, 1), (1, 0)],
  19: [(3, 16), (16, 0)],
  20: [(4, 16), (16, 0)],
  21: [(1, 20), (4, 16), (16, 0)],
  22: [(2, 20), (4, 16), (16, 0)],
  23: [(3, 20), (4, 16), (16, 0)],
  24: [(8, 16), (16, 0)],
  25: [(8, 17), (1, 16), (16, 0)],
  26: [(1, 25), (8, 17), (1, 16), (16, 0)],
  27: [(2, 25), (8, 17), (1, 16), (16, 0)],
  28: [(4, 24), (8, 16), (16, 0)],
  29: [(1, 28), (4, 24), (8, 16), (16, 0)],
  30: [(2, 28), (4, 24), (8, 16), (16, 0)],
  31: [(1, 30), (4, 26), (8, 18), (16, 2), (2, 0)],
  32: [(16, 16), (16, 0)],
};

/// Source index for each destination byte of an n-byte literal block.
final List<List<int>> _literalMaps = List.generate(33, (n) {
  List<int> expand(int count, int base) {
    if (count == 1) return [base];
    return [
      for (final (c, s) in _literalLayout[count]!) ...expand(c, base + s),
    ];
  }

  return n == 0 ? const <int>[] : expand(n, 0);
});

/// Decompresses the R2007 LZ77 variant (spec 5.10).
///
/// Throws [DwgFormatException] on damaged input, unless [onDamage] is
/// given: then it is told why, and the rest of the output stays zero.
Uint8List decompressR2007(
  Uint8List src,
  int outSize, {
  int start = 0,
  int? end,
  void Function(String reason)? onDamage,
}) {
  final dst = Uint8List(outSize);
  var ip = start;
  final iend = math.min(end ?? src.length, src.length);
  var op = 0;

  int byte() {
    if (ip >= iend) throw DwgFormatException('R2007 stream truncated');
    return src[ip++];
  }

  int literalLength(int opcode) {
    var length = opcode + 8;
    if (length == 0x17) {
      var n = byte();
      length += n;
      if (n == 0xFF) {
        do {
          n = byte() | (byte() << 8);
          length += n;
        } while (n == 0xFFFF);
      }
    }
    return length;
  }

  void copyLiteral(int n) {
    if (ip + n > iend || op + n > dst.length) {
      throw DwgFormatException('R2007 literal overruns');
    }
    while (n >= 32) {
      final map = _literalMaps[32];
      for (var i = 0; i < 32; i++) {
        dst[op + i] = src[ip + map[i]];
      }
      ip += 32;
      op += 32;
      n -= 32;
    }
    if (n > 0) {
      final map = _literalMaps[n];
      for (var i = 0; i < n; i++) {
        dst[op + i] = src[ip + map[i]];
      }
      ip += n;
      op += n;
    }
  }

  // Reads one back-reference instruction; returns (offset, length, next
  // opcode).
  (int, int, int) instruction(int opcode) {
    int offset, length;
    switch (opcode >> 4) {
      case 0:
        length = (opcode & 0xF) + 0x13;
        offset = byte();
        opcode = byte();
        length += (opcode >> 3) & 0x10;
        offset += ((opcode & 0x78) << 5) + 1;
      case 1:
        length = (opcode & 0xF) + 3;
        offset = byte();
        opcode = byte();
        offset += ((opcode & 0xF8) << 5) + 1;
      case 2:
        offset = byte();
        offset |= byte() << 8;
        length = opcode & 7;
        if (opcode & 8 == 0) {
          opcode = byte();
          length += opcode & 0xF8;
        } else {
          offset++;
          length += byte() << 3;
          opcode = byte();
          length += ((opcode & 0xF8) << 8) + 0x100;
        }
      default:
        length = opcode >> 4;
        offset = opcode & 0xF;
        opcode = byte();
        offset += ((opcode & 0xF8) << 1) + 1;
    }
    return (offset, length, opcode);
  }

  void run() {
    var length = 0;
    var opcode = ip < iend ? src[ip] : 0;
    if (opcode & 0xF0 == 0x20 && ip + 3 < iend) {
      // The opcode byte and two more are skipped; the next byte's low bits
      // give the first literal length.
      length = src[ip + 3] & 7;
      ip += 4;
    }
    while (ip < iend) {
      if (length == 0) length = literalLength(byte());
      copyLiteral(length);
      if (ip >= iend) break;

      opcode = byte();
      var (offset, count, next) = instruction(opcode);
      opcode = next;
      while (true) {
        var from = op - offset;
        if (from < 0 || op + count > dst.length) {
          throw DwgFormatException(
            'R2007 back-reference out of range (op $op offset $offset count $count ip $ip)',
          );
        }
        for (var i = 0; i < count; i++) {
          dst[op++] = dst[from++];
        }
        length = opcode & 7;
        if (length != 0 || ip >= iend) break;
        opcode = byte();
        if (opcode >> 4 == 0) {
          length = literalLength(opcode);
          break;
        }
        if (opcode >> 4 == 15) opcode &= 15;
        (offset, count, next) = instruction(opcode);
        opcode = next;
      }
    }
  }

  try {
    run();
  } on DwgFormatException catch (e) {
    if (onDamage == null) rethrow;
    onDamage(e.message);
  }
  return dst;
}

/// De-interleaves Reed-Solomon coded data: [blocks] codewords of 255 bytes,
/// each carrying [k] data bytes. Without errors the code is systematic, so
/// the data is just the first k bytes of each codeword.
Uint8List rsData(
  Uint8List src,
  int start,
  int blocks,
  int k, {
  bool interleaved = true,
}) {
  // A count from a damaged header: no page is larger than the file.
  if (blocks < 0 || (blocks - 1) * k > src.length) {
    throw DwgFormatException('page of $blocks blocks is larger than the file');
  }
  final out = Uint8List(blocks * k);
  for (var b = 0; b < blocks; b++) {
    for (var i = 0; i < k; i++) {
      final at = interleaved ? start + i * blocks + b : start + b * k + i;
      out[b * k + i] = at < src.length ? src[at] : 0;
    }
  }
  return out;
}

int _u64(Uint8List b, int at) =>
    ByteData.sublistView(b, at, at + 8).getUint64(0, Endian.little);

class _R21Page {
  _R21Page(this.offset, this.size);
  final int offset, size;
}

class _R21Section {
  _R21Section(this.name, this.size, this.maxSize, this.encoding, this.pages);
  final String name;
  final int size, maxSize, encoding;

  /// (data offset, page id, uncompressed size, compressed size).
  final List<(int, int, int, int)> pages;
}

/// Parses an R2007 container (spec chapter 5).
DwgFile readR2007Container(Uint8List bytes, DwgVersion version) {
  final warnings = <String>[];
  // File header: 0x3D8 bytes RS(255,239) x3 at 0x80.
  final hdr = rsData(bytes, 0x80, 3, 239);
  final comprLen = ByteData.sublistView(
    hdr,
    0x18,
    0x1C,
  ).getInt32(0, Endian.little);
  final Uint8List header;
  if (comprLen < 0) {
    header = Uint8List.sublistView(hdr, 0x20, 0x20 - comprLen);
  } else {
    header = decompressR2007(hdr, 0x110, start: 0x20, end: 0x20 + comprLen);
  }
  final pagesMapOffset = _u64(header, 0x38);
  final pagesMapSizeComp = _u64(header, 0x50);
  final pagesMapSizeRaw = _u64(header, 0x58);
  final pagesMapFactor = _u64(header, 0x18);
  final sectionsMapId = _u64(header, 0xC0);
  final sectionsMapSizeComp = _u64(header, 0xB0);
  final sectionsMapSizeRaw = _u64(header, 0xC8);
  final sectionsMapFactor = _u64(header, 0xD8);

  final pageMap = _systemPage(
    bytes,
    0x480 + pagesMapOffset,
    pagesMapSizeComp,
    pagesMapSizeRaw,
    pagesMapFactor,
  );
  final pages = <int, _R21Page>{};
  var offset = 0;
  for (var p = 0; p + 16 <= pageMap.length; p += 16) {
    final size = _u64(pageMap, p);
    final id = ByteData.sublistView(
      pageMap,
      p + 8,
      p + 16,
    ).getInt64(0, Endian.little);
    pages[id.abs()] = _R21Page(offset, size);
    offset += size;
  }

  final smPage = pages[sectionsMapId];
  if (smPage == null) throw DwgFormatException('R2007 section map missing');
  final sm = _systemPage(
    bytes,
    0x480 + smPage.offset,
    sectionsMapSizeComp,
    sectionsMapSizeRaw,
    sectionsMapFactor,
  );
  final sections = <String, _R21Section>{};
  var p = 0;
  while (p >= 0 && p + 0x40 <= sm.length) {
    final size = _u64(sm, p);
    final maxSize = _u64(sm, p + 0x08);
    final nameLen = _u64(sm, p + 0x20);
    final encoding = _u64(sm, p + 0x30);
    final numPages = _u64(sm, p + 0x38);
    p += 0x40;
    var name = '';
    if (nameLen > 0) {
      // Length is in bytes, including the UTF-16 terminator.
      final units = <int>[];
      for (var i = 0; i + 1 < nameLen && p + i + 1 < sm.length; i += 2) {
        units.add(sm[p + i] | (sm[p + i + 1] << 8));
      }
      name = String.fromCharCodes(units.takeWhile((u) => u != 0));
      p += nameLen;
    }
    final list = <(int, int, int, int)>[];
    for (var i = 0; i < numPages && p + 56 <= sm.length; i++) {
      list.add((
        _u64(sm, p),
        _u64(sm, p + 16),
        _u64(sm, p + 24),
        _u64(sm, p + 32),
      ));
      p += 56;
    }
    sections[name] = _R21Section(name, size, maxSize, encoding, list);
  }

  Uint8List? section(String name) {
    final s = sections[name];
    if (s == null) return null;
    final limit = maxUnpackedSize(bytes);
    final damage = PageDamage(name, s.pages.length);
    var extent = 0;
    for (final (dataOffset, _, rawSize, _) in s.pages) {
      if (dataOffset < 0 || dataOffset > limit) continue;
      if (rawSize < 0 || rawSize > limit) continue;
      extent = math.max(extent, dataOffset + rawSize);
    }
    final size = s.size < 0 ? limit : math.min(s.size, limit);
    final out = Uint8List(math.min(size, extent));
    for (final (dataOffset, id, rawSize, compSize) in s.pages) {
      final page = pages[id];
      if (page == null ||
          dataOffset < 0 ||
          dataOffset >= out.length ||
          rawSize < 0 ||
          rawSize > limit) {
        damage.add('page $id is not where the section map says');
        continue;
      }
      final aligned = (compSize + 7) & ~7;
      final blocks = (aligned + 250) ~/ 251;
      final at = 0x480 + page.offset;
      if (at < 0 || at >= bytes.length) {
        damage.add('page $id is not in the file');
        continue;
      }
      final Uint8List plain;
      try {
        final data = rsData(
          bytes,
          at,
          blocks,
          251,
          interleaved: s.encoding == 4,
        );
        plain = compSize < rawSize
            ? decompressR2007(
                data,
                rawSize,
                end: compSize,
                onDamage: damage.add,
              )
            : Uint8List.sublistView(data, 0, rawSize);
      } on DwgFormatException catch (e) {
        damage.add(e.message);
        continue;
      }
      final n = math.min(out.length - dataOffset, plain.length);
      out.setRange(dataOffset, dataOffset + n, plain);
    }
    if (s.size != 0 && s.pages.isNotEmpty && out.every((b) => b == 0)) {
      throw DwgFormatException('section $name has no readable pages');
    }
    damage.report(warnings);
    return out;
  }

  final objects = section('AcDb:AcDbObjects');
  final handles = section('AcDb:Handles');
  if (objects == null || handles == null) {
    throw DwgFormatException('R2007 objects or handles section missing');
  }
  final objectMap = readObjectMap(handles, 0, warnings: warnings);
  if (objectMap.isEmpty) throw DwgFormatException('the object map is empty');

  final classes = <int, DwgClass>{};
  try {
    final cls = section('AcDb:Classes');
    if (cls != null) readClassesR18(cls, version, bytes[0x0B], classes);
  } on DwgFormatException catch (e) {
    warnings.add('classes section unreadable: ${e.message}');
  } on RangeError catch (e) {
    warnings.add('classes section unreadable: $e');
  }

  Uint8List? headerSection() {
    try {
      return section('AcDb:Header');
    } on DwgFormatException catch (e) {
      warnings.add('header section unreadable: ${e.message}');
      return null;
    }
  }

  return DwgFile(
    version: version,
    codepage: bytes[0x13] | (bytes[0x14] << 8),
    classes: classes,
    objectMap: objectMap,
    objectData: objects,
    headerVars: headerVarsOf(headerSection(), extraSizeWord: false),
    warnings: warnings,
  );
}

/// A system page (spec 5.3): RS(255,239) interleaved, the data repeated
/// [factor] times; the first copy is decompressed.
Uint8List _systemPage(
  Uint8List bytes,
  int at,
  int compSize,
  int rawSize,
  int factor,
) {
  final aligned = (compSize + 7) & ~7;
  final blocks = (aligned * (factor == 0 ? 1 : factor) + 238) ~/ 239;
  final data = rsData(bytes, at, blocks, 239);
  if (rawSize < 0 || rawSize > maxUnpackedSize(bytes)) {
    throw DwgFormatException('R2007 system page of $rawSize bytes');
  }
  if (compSize >= rawSize) return Uint8List.sublistView(data, 0, rawSize);
  return decompressR2007(data, rawSize, end: compSize);
}

/// For debugging: the decoded R2007 file header fields.
Map<String, int> r2007FileHeader(Uint8List bytes) {
  final hdr = rsData(bytes, 0x80, 3, 239);
  final comprLen = ByteData.sublistView(
    hdr,
    0x18,
    0x1C,
  ).getInt32(0, Endian.little);
  final h = comprLen < 0
      ? Uint8List.sublistView(hdr, 0x20, 0x20 - comprLen)
      : decompressR2007(hdr, 0x110, start: 0x20, end: 0x20 + comprLen);
  return {
    'headerSize': _u64(h, 0),
    'fileSize': _u64(h, 8),
    'pagesMapOffset': _u64(h, 0x38),
    'pagesMapId': _u64(h, 0x40),
    'pagesMapSizeComp': _u64(h, 0x50),
    'pagesMapSizeRaw': _u64(h, 0x58),
    'sectionsMapId': _u64(h, 0xC0),
  };
}
