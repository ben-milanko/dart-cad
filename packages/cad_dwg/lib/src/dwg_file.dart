import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'bit_reader.dart';

/// DWG release, from the `ACxxxx` tag. Comparisons use the numeric code.
class DwgVersion implements Comparable<DwgVersion> {
  const DwgVersion._(this.code, this.tag, this.release);

  static const r13 = DwgVersion._(1012, 'AC1012', 'R13');
  static const r14 = DwgVersion._(1014, 'AC1014', 'R14');
  static const r2000 = DwgVersion._(1015, 'AC1015', 'R2000');
  static const r2004 = DwgVersion._(1018, 'AC1018', 'R2004');
  static const r2007 = DwgVersion._(1021, 'AC1021', 'R2007');
  static const r2010 = DwgVersion._(1024, 'AC1024', 'R2010');
  static const r2013 = DwgVersion._(1027, 'AC1027', 'R2013');
  static const r2018 = DwgVersion._(1032, 'AC1032', 'R2018');

  static const all = [r13, r14, r2000, r2004, r2007, r2010, r2013, r2018];

  final int code;
  final String tag;
  final String release;

  static DwgVersion? fromTag(String tag) {
    for (final v in all) {
      if (v.tag == tag) return v;
    }
    return null;
  }

  bool get isR13R14 => code <= 1014;
  bool get isR2000Plus => code >= 1015;
  bool get isR2004Plus => code >= 1018;
  bool get isR2007Plus => code >= 1021;
  bool get isR2010Plus => code >= 1024;
  bool get isR2013Plus => code >= 1027;
  bool get isR2018Plus => code >= 1032;

  @override
  int compareTo(DwgVersion other) => code.compareTo(other.code);

  @override
  String toString() => '$release ($tag)';
}

/// A custom class definition from AcDb:Classes.
class DwgClass {
  const DwgClass({
    required this.number,
    required this.dxfName,
    required this.cppName,
    required this.appName,
    required this.isEntity,
  });

  final int number;
  final String dxfName;
  final String cppName;
  final String appName;
  final bool isEntity;
}

/// Names of the DWG header's code page numbers, as ODA's `OdCodePageId`
/// lists them. 0 is undefined.
const dwgCodePageNames = [
  'undefined', 'ascii', 'iso8859-1', 'iso8859-2', 'iso8859-3', //
  'iso8859-4', 'iso8859-5', 'iso8859-6', 'iso8859-7', 'iso8859-8',
  'iso8859-9', 'dos437', 'dos850', 'dos852', 'dos855', 'dos857', 'dos860',
  'dos861', 'dos863', 'dos864', 'dos865', 'dos869', 'dos932', 'mac-roman',
  'big5', 'ksc5601', 'johab', 'dos866', 'ANSI_1250', 'ANSI_1251',
  'ANSI_1252', 'gb2312', 'ANSI_1253', 'ANSI_1254', 'ANSI_1255', 'ANSI_1256',
  'ANSI_1257', 'ANSI_874', 'ANSI_932', 'ANSI_936', 'ANSI_949', 'ANSI_950',
  'ANSI_1361', 'ANSI_1200', 'ANSI_1258', 'UTF-8',
];

/// The container layer of a DWG: where each object lives, independent of
/// how the file organises its sections (R15 flat file vs R2004+ pages).
class DwgFile {
  DwgFile({
    required this.version,
    required this.codepage,
    required this.classes,
    required this.objectMap,
    required this.objectData,
    required this.headerVars,
    this.readSolidStore,
    List<String>? warnings,
  }) : warnings = warnings ?? [];

  final DwgVersion version;

  /// The code page number from the file header (see [dwgCodePageNames]).
  final int codepage;

  /// How 8-bit text decodes: Windows-1252 when the header names no page or
  /// one [CadCodePage] lacks.
  late final CadCodePage textCodePage =
      CadCodePage.named(codepageName ?? '') ?? CadCodePage.windows1252;

  /// AutoCAD's name for [codepage], or null when the header names none.
  String? get codepageName => codepage > 0 && codepage < dwgCodePageNames.length
      ? dwgCodePageNames[codepage]
      : null;

  /// Keyed by class number (500+).
  final Map<int, DwgClass> classes;

  /// Handle to byte offset in [objectData], in map order.
  final Map<int, int> objectMap;

  /// The bytes object offsets index into: the whole file for R13-R15, the
  /// decompressed AcDb:AcDbObjects section for R2004+.
  final Uint8List objectData;

  /// The raw AcDb:Header section payload (after the sentinel and size), or
  /// null if it could not be located.
  final Uint8List? headerVars;

  /// Reads the AcDb:AcDsPrototype_1b section, where R2013+ files keep the
  /// shapes of solids; null when there is none.
  final Uint8List? Function()? readSolidStore;
  final List<String> warnings;
}

const _headerSentinelLen = 16;

/// Parses an R13, R14 or R2000 file (spec chapter 3).
DwgFile readR15Container(Uint8List bytes, DwgVersion version) {
  final r = BitReader(bytes);
  final warnings = <String>[];
  r.bitPosition = 0x13 * 8;
  final codepage = r.readRS();
  final count = r.readRL();
  final locators = <(int, int)>[];
  final seekers = <int, (int, int)>{};
  // R13-R2000 files have at most six locators; any other count is damage,
  // and the first of each number is then the real one.
  for (var i = 0; i < (count > 0 && count <= 32 ? count : 6); i++) {
    final no = r.readRC();
    final seeker = r.readRL();
    final size = r.readRL();
    locators.add((seeker, size));
    seekers.putIfAbsent(no, () => (seeker, size));
  }

  final classes = <int, DwgClass>{};
  final classLoc = seekers[1];
  if (classLoc != null) {
    try {
      final cr = BitReader(bytes, bitPosition: (classLoc.$1 + 16) * 8);
      final size = cr.readRL();
      if (cr.bitPosition ~/ 8 + size > bytes.length) {
        throw DwgFormatException('size $size passes the end of the file');
      }
      _readClassesR15(bytes, cr.bitPosition, size, classes);
    } on DwgFormatException catch (e) {
      warnings.add('classes section unreadable: ${e.message}');
    } on RangeError catch (e) {
      warnings.add('classes section unreadable: $e');
    }
  } else {
    warnings.add('no classes section locator');
  }

  // Locators are stored in number order, so a damaged number still leaves
  // the object map third.
  final mapLoc = seekers[2] ?? locators.elementAtOrNull(2);
  if (mapLoc == null) {
    throw DwgFormatException('no object map section locator');
  }
  if (mapLoc.$1 < 0) throw DwgFormatException('object map outside the file');
  final objectMap = readObjectMap(bytes, mapLoc.$1, warnings: warnings);
  if (objectMap.isEmpty) throw DwgFormatException('the object map is empty');

  Uint8List? headerVars;
  final hdrLoc = seekers[0];
  if (hdrLoc != null) {
    final start = hdrLoc.$1 + _headerSentinelLen;
    if (start >= 0 && start + 4 <= bytes.length) {
      final size = ByteData.sublistView(
        bytes,
        start,
        start + 4,
      ).getUint32(0, Endian.little);
      if (start + 4 + size <= bytes.length) {
        headerVars = Uint8List.sublistView(bytes, start + 4, start + 4 + size);
      }
    }
  }

  return DwgFile(
    version: version,
    codepage: codepage,
    classes: classes,
    objectMap: objectMap,
    objectData: bytes,
    headerVars: headerVars,
    warnings: warnings,
  );
}

void _readClassesR15(
  Uint8List bytes,
  int bitStart,
  int size,
  Map<int, DwgClass> out,
) {
  final end = bitStart + size * 8;
  final r = BitReader(bytes, bitPosition: bitStart, bitLimit: end);
  // Each class is at least 7 fields; stop when too little remains to hold
  // another (the tail is padding before the CRC).
  while (r.bitsRemaining > 32) {
    final number = r.readBS();
    r.readBS(); // version / flags
    final app = r.readT();
    final cpp = r.readT();
    final dxf = r.readT();
    r.readBit(); // was a zombie
    final itemClass = r.readBS();
    out[number] = DwgClass(
      number: number,
      dxfName: dxf,
      cppName: cpp,
      appName: app,
      isEntity: itemClass == 0x1F2,
    );
  }
}

/// Parses the object map (spec 23): runs of (handle delta, offset delta)
/// modular chars in big-endian-sized sections. The first pair of each
/// section is absolute.
Map<int, int> readObjectMap(
  Uint8List bytes,
  int start, {
  List<String>? warnings,
  int? end,
}) {
  final map = <int, int>{};
  var pos = start;
  final limit = end ?? bytes.length;
  while (pos + 2 <= limit) {
    final size = (bytes[pos] << 8) | bytes[pos + 1];
    if (size <= 2) break;
    final sectionEnd = pos + size;
    // Each section restarts the running handle and offset.
    var handle = 0;
    var loc = 0;
    final r = BitReader(
      bytes,
      bitPosition: (pos + 2) * 8,
      bitLimit: sectionEnd * 8,
    );
    try {
      while (r.bitPosition < sectionEnd * 8) {
        handle += r.readUMC();
        loc += r.readMC();
        map[handle] = loc;
      }
    } on DwgFormatException {
      warnings?.add('object map section at $pos truncated');
    }
    // The section is followed by a big-endian CRC.
    pos = sectionEnd + 2;
  }
  return map;
}
