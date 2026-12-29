import 'dart:math' as math;
import 'dart:typed_data';

import 'bit_reader.dart';
import 'dwg_file.dart';
import 'header_vars.dart';
import 'int64.dart';
import 'limits.dart';

/// Decompresses the R2004 LZ77 variant (spec 4.7) from [src] into [dst]
/// starting at [dstOffset]. Returns the number of bytes written.
///
/// Throws [DwgFormatException] on damaged input, unless [onDamage] is
/// given: then it is told why, and what was written so far stands.
int decompressR2004(
  Uint8List src,
  Uint8List dst, {
  int srcOffset = 0,
  int? srcEnd,
  int dstOffset = 0,
  int? dstEnd,
  void Function(String reason)? onDamage,
}) {
  final decoder = _R2004Decoder(
    src,
    srcOffset,
    math.min(srcEnd ?? src.length, src.length),
    dst,
    dstOffset,
    dstEnd ?? dst.length,
  );
  try {
    decoder.run();
  } on DwgFormatException catch (e) {
    if (onDamage == null) rethrow;
    onDamage(e.message);
  }
  return decoder.op - dstOffset;
}

/// State of one [decompressR2004] call. A class rather than closures over
/// local variables so the input and output positions stay in fields the
/// compiler can keep in registers (this loop dominates reading R2004+).
class _R2004Decoder {
  _R2004Decoder(this.src, this.ip, this.iend, this.dst, this.op, this.oend)
    : dstStart = op;

  final Uint8List src;
  final Uint8List dst;
  final int iend;
  final int oend;
  final int dstStart;
  int ip;
  int op;

  void run() {
    final s = src;
    final d = dst;
    final iEnd = iend;
    final oEnd = oend;
    final dStart = dstStart;
    var ip = this.ip;
    var op = this.op;
    try {
      // Initial literal length.
      if (ip >= iEnd) throw DwgFormatException('compressed stream truncated');
      var initLit = 0;
      {
        final b = s[ip++];
        if (b == 0) {
          var total = 0x0F;
          while (true) {
            if (ip >= iEnd) {
              throw DwgFormatException('compressed stream truncated');
            }
            final c = s[ip++];
            if (c == 0) {
              total += 0xFF;
            } else {
              initLit = total + c + 3;
              break;
            }
          }
        } else if ((b & 0xF0) != 0) {
          ip--;
        } else {
          initLit = b + 3;
        }
      }
      if (initLit > 0) {
        if (ip + initLit > iEnd || op + initLit > oEnd) {
          throw DwgFormatException(
            'literal run of $initLit overruns the buffer',
          );
        }
        if (initLit <= 16) {
          for (var i = 0; i < initLit; i++) {
            d[op++] = s[ip++];
          }
        } else {
          d.setRange(op, op + initLit, s, ip);
          ip += initLit;
          op += initLit;
        }
      }
      while (ip < iEnd) {
        final op1 = s[ip++];
        if (op1 == 0x11) break;
        int count, offset, lit;
        if (op1 >= 0x40) {
          count = (op1 >> 4) - 1;
          if (ip >= iEnd) {
            throw DwgFormatException('compressed stream truncated');
          }
          final op2 = s[ip++];
          offset = (op2 << 2) | ((op1 & 0x0C) >> 2);
          lit = op1 & 0x03;
        } else {
          if (op1 >= 0x21) {
            count = op1 - 0x1E;
          } else if (op1 == 0x20) {
            if (ip >= iEnd) {
              throw DwgFormatException('compressed stream truncated');
            }
            var b = s[ip++];
            if (b == 0) {
              var total = 0xFF;
              while (true) {
                if (ip >= iEnd) {
                  throw DwgFormatException('compressed stream truncated');
                }
                b = s[ip++];
                if (b != 0) break;
                total += 0xFF;
              }
              count = total + b + 0x21;
            } else {
              count = b + 0x21;
            }
          } else if (op1 >= 0x12) {
            count = (op1 & 0x0F) + 2;
          } else if (op1 == 0x10) {
            if (ip >= iEnd) {
              throw DwgFormatException('compressed stream truncated');
            }
            var b = s[ip++];
            if (b == 0) {
              var total = 0xFF;
              while (true) {
                if (ip >= iEnd) {
                  throw DwgFormatException('compressed stream truncated');
                }
                b = s[ip++];
                if (b != 0) break;
                total += 0xFF;
              }
              count = total + b + 9;
            } else {
              count = b + 9;
            }
          } else {
            throw DwgFormatException(
              'invalid opcode 0x${op1.toRadixString(16)}',
            );
          }
          // Two-byte offset; opcodes below 0x20 add 0x3FFF.
          if (ip + 2 > iEnd) {
            throw DwgFormatException('compressed stream truncated');
          }
          final first = s[ip++];
          offset = (first >> 2) | (s[ip++] << 6);
          if (op1 < 0x20) offset += 0x3FFF;
          lit = first & 0x03;
        }
        // Back-reference; may overlap its own output.
        var from = op - offset - 1;
        if (from < dStart || op + count > oEnd) {
          throw DwgFormatException('back-reference out of range');
        }
        if (count > 16 && op - from >= count) {
          d.setRange(op, op + count, d, from);
          op += count;
        } else {
          for (var i = 0; i < count; i++) {
            d[op++] = d[from++];
          }
        }
        if (lit == 0) {
          if (ip >= iEnd) {
            throw DwgFormatException('compressed stream truncated');
          }
          final b = s[ip++];
          if (b == 0) {
            var total = 0x0F;
            while (true) {
              if (ip >= iEnd) {
                throw DwgFormatException('compressed stream truncated');
              }
              final c = s[ip++];
              if (c == 0) {
                total += 0xFF;
              } else {
                lit = total + c + 3;
                break;
              }
            }
          } else if ((b & 0xF0) != 0) {
            ip--;
          } else {
            lit = b + 3;
          }
        }
        if (lit > 0) {
          if (ip + lit > iEnd || op + lit > oEnd) {
            throw DwgFormatException('literal run of $lit overruns the buffer');
          }
          if (lit <= 16) {
            for (var i = 0; i < lit; i++) {
              d[op++] = s[ip++];
            }
          } else {
            d.setRange(op, op + lit, s, ip);
            ip += lit;
            op += lit;
          }
        }
      }
    } finally {
      this.ip = ip;
      this.op = op;
    }
  }
}

/// The 0x6C-byte XOR mask for the R2004 file header (spec 4.1).
final Uint8List r2004HeaderMagic = () {
  final out = Uint8List(0x100);
  var seed = 1;
  for (var i = 0; i < out.length; i++) {
    seed = (seed * 0x343FD + 0x269EC3) & 0xFFFFFFFF;
    out[i] = (seed >> 16) & 0xFF;
  }
  return out;
}();

class _SectionInfo {
  _SectionInfo(
    this.name,
    this.size,
    this.maxPageSize,
    this.compressed,
    this.encrypted,
    this.pages,
  );
  final String name;
  final int size;
  final int maxPageSize;
  final bool compressed;
  final int encrypted;

  /// (page number, compressed size, start offset).
  final List<(int, int, int)> pages;
}

/// Section directory of an R2004-style file (R2004, R2010, R2013, R2018).
class R2004Sections {
  R2004Sections._(this.bytes, this._pageAddress, this._sections);

  final Uint8List bytes;
  final Map<int, int> _pageAddress;
  final Map<String, _SectionInfo> _sections;

  Iterable<String> get names => _sections.keys;

  static R2004Sections open(Uint8List bytes) {
    if (bytes.length < 0x100) throw DwgFormatException('file too short');
    final hdr = Uint8List(0x6C);
    for (var i = 0; i < 0x6C; i++) {
      hdr[i] = bytes[0x80 + i] ^ r2004HeaderMagic[i];
    }
    const expected = 'AcFssFcAJMB';
    final id = String.fromCharCodes(hdr.sublist(0, 11));
    var wrong = 0;
    for (var i = 0; i < expected.length; i++) {
      if (id.codeUnitAt(i) != expected.codeUnitAt(i)) wrong++;
    }
    // A stray damaged byte here does no harm: nothing else depends on it.
    if (wrong > 2) {
      throw DwgFormatException('bad R2004 file header id "$id"');
    }
    final h = ByteData.sublistView(hdr);
    final pageMapAddr = h.int64At(0x54) + 0x100;
    final sectionMapId = h.getUint32(0x5C, Endian.little);

    // Section page map: (page number, size) running from 0x100.
    final pageMap = _readSystemPage(bytes, pageMapAddr);
    final pm = ByteData.sublistView(pageMap);
    final pageAddress = <int, int>{};
    var addr = 0x100;
    var i = 0;
    while (i + 8 <= pageMap.length) {
      final number = pm.getInt32(i, Endian.little);
      final size = pm.getInt32(i + 4, Endian.little);
      i += 8;
      if (number < 0) {
        i += 16;
      } else {
        pageAddress[number] = addr;
      }
      addr += size;
    }

    final smAddr = pageAddress[sectionMapId];
    if (smAddr == null) throw DwgFormatException('section map page missing');
    final sm = _readSystemPage(bytes, smAddr);
    final s = ByteData.sublistView(sm);
    final count = s.getInt32(0, Endian.little);
    var p = 0x14;
    final sections = <String, _SectionInfo>{};
    for (var n = 0; n < count && p + 0x60 <= sm.length; n++) {
      final size = s.int64At(p);
      final pageCount = s.getUint32(p + 0x08, Endian.little);
      final maxPageSize = s.getUint32(p + 0x0C, Endian.little);
      final compressed = s.getUint32(p + 0x14, Endian.little) == 2;
      final encrypted = s.getUint32(p + 0x1C, Endian.little);
      final nameBytes = sm.sublist(p + 0x20, p + 0x60);
      final z = nameBytes.indexOf(0);
      final name = String.fromCharCodes(
        z < 0 ? nameBytes : nameBytes.sublist(0, z),
      );
      p += 0x60;
      final pages = <(int, int, int)>[];
      for (var k = 0; k < pageCount && p + 16 <= sm.length; k++) {
        pages.add((
          s.getInt32(p, Endian.little),
          s.getUint32(p + 4, Endian.little),
          s.int64At(p + 8),
        ));
        p += 16;
      }
      sections[name] = _SectionInfo(
        name,
        size,
        maxPageSize,
        compressed,
        encrypted,
        pages,
      );
    }
    return R2004Sections._(bytes, pageAddress, sections);
  }

  /// Reads a system page (spec 4.3) and returns its decompressed data, up
  /// to the first damage.
  static Uint8List _readSystemPage(Uint8List bytes, int addr) {
    final d = ByteData.sublistView(bytes, addr, addr + 0x14);
    final decompSize = d.getUint32(4, Endian.little);
    final compSize = d.getUint32(8, Endian.little);
    final type = d.getUint32(12, Endian.little);
    final start = addr + 0x14;
    if (type != 2) {
      return Uint8List.sublistView(
        bytes,
        start,
        math.min(start + decompSize, bytes.length),
      );
    }
    final out = Uint8List(math.min(decompSize, maxUnpackedSize(bytes)));
    final n = decompressR2004(
      bytes,
      out,
      srcOffset: start,
      srcEnd: start + compSize,
      onDamage: (_) {},
    );
    return Uint8List.sublistView(out, 0, n);
  }

  /// Assembles the logical section [name], or null if absent.
  ///
  /// Pages are compressed separately, so a damaged one costs only its own
  /// data: the rest of it reads as zeros and [warnings] says so. Throws
  /// [DwgFormatException] when no page can be read.
  Uint8List? section(String name, {List<String>? warnings}) {
    final info = _sections[name];
    if (info == null) return null;
    if (info.encrypted == 1) {
      throw DwgFormatException('section $name is encrypted');
    }
    final limit = maxUnpackedSize(bytes);
    final size = info.size < 0 ? limit : math.min(info.size, limit);
    // Every section that matters here uses 0x7400-byte pages.
    final pageSize = info.maxPageSize > 0 && info.maxPageSize <= limit
        ? info.maxPageSize
        : 0x7400;
    final damage = PageDamage(name, info.pages.length);
    final pages = <(int, int, int)>[]; // (address, compressed size, start)
    var extent = 0;
    for (final (number, compSize, startOffset) in info.pages) {
      final addr = _pageAddress[number];
      if (addr == null || addr < 0 || addr + 32 > bytes.length) {
        damage.add('page $number is not in the file');
      } else if (startOffset < 0 || startOffset >= size) {
        damage.add('page $number starts past the end of the section');
      } else {
        pages.add((addr, compSize, startOffset));
        extent = math.max(extent, startOffset + pageSize);
      }
    }
    if (pages.isEmpty && info.pages.isNotEmpty) {
      throw DwgFormatException('section $name has no readable pages');
    }
    final out = Uint8List(math.min(size, extent));
    // Pages decompress to a full pageSize even when the section ends
    // sooner, so decompress into scratch and copy what fits.
    final page = info.compressed ? Uint8List(pageSize) : null;
    var total = 0;
    for (final (addr, compSize, startOffset) in pages) {
      final mask = (0x4164536B ^ addr) & 0xFFFFFFFF;
      final dataSize =
          ByteData.sublistView(
            bytes,
            addr + 8,
            addr + 12,
          ).getUint32(0, Endian.little) ^
          mask;
      final src = addr + 32;
      final room = math.min(out.length - startOffset, pageSize);
      final int n;
      if (page != null) {
        final written = decompressR2004(
          bytes,
          page,
          srcOffset: src,
          srcEnd: src + (dataSize == 0 ? compSize : dataSize),
          onDamage: damage.add,
        );
        n = math.min(room, written);
        out.setRange(startOffset, startOffset + n, page);
      } else {
        n = math.min(room, bytes.length - src);
        if (n < room) damage.add('the file ends inside a page');
        out.setRange(startOffset, startOffset + n, bytes, src);
      }
      total += n;
    }
    if (total == 0 && out.isNotEmpty) {
      throw DwgFormatException('section $name has no readable pages');
    }
    damage.report(warnings);
    return out;
  }
}

/// Parses an R2004-style container (R2004, R2010, R2013, R2018).
DwgFile readR2004Container(Uint8List bytes, DwgVersion version) {
  final warnings = <String>[];
  final secs = R2004Sections.open(bytes);
  final maint = bytes[0x0B];
  final codepage = bytes[0x13] | (bytes[0x14] << 8);

  final objects = secs.section('AcDb:AcDbObjects', warnings: warnings);
  if (objects == null) throw DwgFormatException('no AcDb:AcDbObjects');
  final handles = secs.section('AcDb:Handles', warnings: warnings);
  if (handles == null) throw DwgFormatException('no AcDb:Handles');
  final objectMap = readObjectMap(handles, 0, warnings: warnings);
  if (objectMap.isEmpty) throw DwgFormatException('the object map is empty');

  final classes = <int, DwgClass>{};
  try {
    final cls = secs.section('AcDb:Classes', warnings: warnings);
    if (cls != null) readClassesR18(cls, version, maint, classes);
  } on DwgFormatException catch (e) {
    warnings.add('classes section unreadable: ${e.message}');
  } on RangeError catch (e) {
    warnings.add('classes section unreadable: $e');
  }

  Uint8List? headerSection() {
    try {
      return secs.section('AcDb:Header', warnings: warnings);
    } on DwgFormatException catch (e) {
      warnings.add('header section unreadable: ${e.message}');
      return null;
    }
  }

  return DwgFile(
    version: version,
    codepage: codepage,
    classes: classes,
    objectMap: objectMap,
    objectData: objects,
    headerVars: headerVarsOf(
      headerSection(),
      extraSizeWord: (version.isR2010Plus && maint > 3) || version.isR2018Plus,
    ),
    readSolidStore: () => secs.section('AcDb:AcDsPrototype_1b'),
    warnings: warnings,
  );
}

/// Reads the R2004+ AcDb:Classes section (spec 10.2).
void readClassesR18(
  Uint8List data,
  DwgVersion version,
  int maint,
  Map<int, DwgClass> out,
) {
  final r = BitReader(data, bitPosition: 16 * 8);
  final size = r.readRL();
  if ((version.isR2010Plus && maint > 3) || version.isR2018Plus) r.readRL();
  final start = r.bitPosition;
  var end = start + size * 8;
  BitReader strings = r;
  if (version.isR2007Plus) {
    // The data area begins with its size in bits; strings sit at its end,
    // located the same way as an object's string stream.
    final bits = r.readRL();
    end = start + bits;
    final s = _classStrings(data, start, end);
    if (s != null) strings = s;
  }
  r.bitLimit = end;
  r.readBS(); // max class number
  r.readRC();
  r.readRC();
  r.readBit();
  String tv() => version.isR2007Plus ? strings.readTU() : r.readT();
  while (r.bitsRemaining > 32) {
    final number = r.readBS();
    r.readBS(); // proxy flags
    final app = tv();
    final cpp = tv();
    final dxf = tv();
    r.readBit();
    final itemClass = r.readBS();
    r.readBL(); // number of objects
    r.readBL(); // DWG version
    // The spec has these two as BS, but recent AutoCAD releases write
    // maintenance versions above 255 as 32 bits, so they are BL. (Up to 255
    // the two codes are the same.)
    r.readBL(); // maintenance version
    r.readBL();
    r.readBL();
    out[number] = DwgClass(
      number: number,
      dxfName: dxf,
      cppName: cpp,
      appName: app,
      isEntity: itemClass == 0x1F2,
    );
    if (strings != r && strings.bitsRemaining <= 0) break;
  }
}

BitReader? _classStrings(Uint8List bytes, int start, int endBit) {
  final flagPos = endBit - 1;
  final probe = BitReader(bytes, bitPosition: flagPos);
  if (!probe.readBit()) return null;
  var pos = flagPos - 16;
  probe.bitPosition = pos;
  var size = probe.readRS() & 0xFFFF;
  if (size & 0x8000 != 0) {
    pos -= 16;
    probe.bitPosition = pos;
    final hi = probe.readRS() & 0xFFFF;
    size = (size & 0x7FFF) | (hi << 15);
  }
  final strStart = pos - size;
  if (strStart < start) return null;
  // Keep the data reader from running into the string area.
  return BitReader(bytes, bitPosition: strStart, bitLimit: pos);
}
