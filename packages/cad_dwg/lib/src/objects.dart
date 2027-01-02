import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'bit_reader.dart';
import 'dwg_file.dart';

/// Fixed object type codes (spec 20.3).
abstract final class DwgType {
  static const text = 1;
  static const attrib = 2;
  static const attdef = 3;
  static const block = 4;
  static const endblk = 5;
  static const seqend = 6;
  static const insert = 7;
  static const minsert = 8;
  static const vertex2d = 0x0A;
  static const vertex3d = 0x0B;
  static const vertexMesh = 0x0C;
  static const vertexPface = 0x0D;
  static const vertexPfaceFace = 0x0E;
  static const polyline2d = 0x0F;
  static const polyline3d = 0x10;
  static const arc = 0x11;
  static const circle = 0x12;
  static const line = 0x13;
  static const dimOrdinate = 0x14;
  static const dimLinear = 0x15;
  static const dimAligned = 0x16;
  static const dimAng3pt = 0x17;
  static const dimAng2ln = 0x18;
  static const dimRadius = 0x19;
  static const dimDiameter = 0x1A;
  static const point = 0x1B;
  static const face3d = 0x1C;
  static const polylinePface = 0x1D;
  static const polylineMesh = 0x1E;
  static const solid = 0x1F;
  static const trace = 0x20;
  static const shape = 0x21;
  static const viewport = 0x22;
  static const ellipse = 0x23;
  static const spline = 0x24;
  static const region = 0x25;
  static const solid3d = 0x26;
  static const body = 0x27;
  static const ray = 0x28;
  static const xline = 0x29;
  static const dictionary = 0x2A;
  static const mtext = 0x2C;
  static const leader = 0x2D;
  static const tolerance = 0x2E;
  static const mline = 0x2F;
  static const blockControl = 0x30;
  static const blockHeader = 0x31;
  static const layerControl = 0x32;
  static const layer = 0x33;
  static const styleControl = 0x34;
  static const style = 0x35;
  static const vport = 0x41;
  static const dimStyle = 0x45;
  static const ltypeControl = 0x38;
  static const ltype = 0x39;
  static const lwpolyline = 0x4D;
  static const hatch = 0x4E;
  static const xrecord = 0x4F;
  static const layout = 0x52;
  static const mlineStyle = 0x49;

  // Codes of our own for types that only exist as classes, whose numbers
  // differ from file to file.
  static const multileader = -1;
  static const table = -2;
  static const image = -3;
  static const imageDef = -4;
  static const wipeout = -5;
  static const wipeoutVariables = -6;
  static const sortEnts = -7;
  static const dimAssoc = -8;

  static bool isDimension(int t) => t >= dimOrdinate && t <= dimDiameter;

  static const _names = {
    1: 'TEXT', 2: 'ATTRIB', 3: 'ATTDEF', 4: 'BLOCK', 5: 'ENDBLK', //
    6: 'SEQEND', 7: 'INSERT', 8: 'MINSERT', 0x0A: 'VERTEX_2D',
    0x0B: 'VERTEX_3D', 0x0C: 'VERTEX_MESH', 0x0D: 'VERTEX_PFACE',
    0x0E: 'VERTEX_PFACE_FACE', 0x0F: 'POLYLINE_2D', 0x10: 'POLYLINE_3D',
    0x11: 'ARC', 0x12: 'CIRCLE', 0x13: 'LINE', 0x14: 'DIMENSION_ORDINATE',
    0x15: 'DIMENSION_LINEAR', 0x16: 'DIMENSION_ALIGNED',
    0x17: 'DIMENSION_ANG3PT', 0x18: 'DIMENSION_ANG2LN',
    0x19: 'DIMENSION_RADIUS', 0x1A: 'DIMENSION_DIAMETER', 0x1B: 'POINT',
    0x1C: '3DFACE', 0x1D: 'POLYLINE_PFACE', 0x1E: 'POLYLINE_MESH',
    0x1F: 'SOLID', 0x20: 'TRACE', 0x21: 'SHAPE', 0x22: 'VIEWPORT',
    0x23: 'ELLIPSE', 0x24: 'SPLINE', 0x25: 'REGION', 0x26: '3DSOLID',
    0x27: 'BODY', 0x28: 'RAY', 0x29: 'XLINE', 0x2A: 'DICTIONARY',
    0x2B: 'OLEFRAME', 0x2C: 'MTEXT', 0x2D: 'LEADER', 0x2E: 'TOLERANCE',
    0x2F: 'MLINE', 0x30: 'BLOCK_CONTROL', 0x31: 'BLOCK_HEADER',
    0x32: 'LAYER_CONTROL', 0x33: 'LAYER', 0x34: 'STYLE_CONTROL',
    0x35: 'STYLE', 0x38: 'LTYPE_CONTROL', 0x39: 'LTYPE',
    0x3C: 'VIEW_CONTROL', 0x3D: 'VIEW', 0x3E: 'UCS_CONTROL', 0x3F: 'UCS',
    0x40: 'VPORT_CONTROL', 0x41: 'VPORT', 0x42: 'APPID_CONTROL',
    0x43: 'APPID', 0x44: 'DIMSTYLE_CONTROL', 0x45: 'DIMSTYLE',
    0x46: 'VX_CONTROL', 0x47: 'VX_TABLE_RECORD', 0x48: 'GROUP',
    0x49: 'MLINESTYLE', 0x4A: 'OLE2FRAME', 0x4C: 'LONG_TRANSACTION',
    0x4D: 'LWPOLYLINE', 0x4E: 'HATCH', 0x4F: 'XRECORD',
    0x50: 'ACDBPLACEHOLDER', 0x51: 'VBA_PROJECT', 0x52: 'LAYOUT',
    0x1F2: 'ACAD_PROXY_ENTITY', 0x1F3: 'ACAD_PROXY_OBJECT',
  };

  static String? fixedName(int t) => _names[t];

  /// Fixed types that are entities.
  static bool isFixedEntity(int t) =>
      (t >= 1 && t <= 0x29 && t != 9) ||
      (t >= 0x2C && t <= 0x2F) ||
      t == 0x4A ||
      t == 0x4D ||
      t == 0x4E ||
      t == 0x1F2;
}

/// Maps the R2000+ lineweight index (RC) to hundredths of a millimetre.
int lineweightFromIndex(int i) {
  const table = [
    0, 5, 9, 13, 15, 18, 20, 25, 30, 35, 40, 50, //
    53, 60, 70, 80, 90, 100, 106, 120, 140, 158, 200, 211,
  ];
  if (i >= 0 && i < table.length) return table[i];
  return switch (i) {
    29 => CadLineweight.byLayer,
    30 => CadLineweight.byBlock,
    _ => CadLineweight.byDefault,
  };
}

/// Decodes a colour from its index and optional packed RGB word (whose
/// high byte selects the colour method).
CadColor colorFrom(int index, int? packed) {
  if (packed != null) {
    final method = (packed >> 24) & 0xFF;
    switch (method) {
      case 0xC0:
        return CadColor.byLayer;
      case 0xC1:
        return CadColor.byBlock;
      case 0xC2:
        return CadTrueColor(packed & 0xFFFFFF);
      case 0xC3:
        final aci = packed & 0xFF;
        return aci == 0 ? CadColor.byBlock : CadIndexColor(aci);
    }
  }
  final i = index.abs();
  if (i == 0) return CadColor.byBlock;
  if (i >= 256) return CadColor.byLayer;
  return CadIndexColor(i);
}

/// One object opened for decoding: readers positioned at its data, handle
/// and string streams.
class DwgObject {
  DwgObject._(
    this.handle,
    this.type,
    this.typeName,
    this.data,
    this.handles,
    this._strings,
    this.version,
  );

  final int handle;
  final int type;
  final String typeName;

  /// Positioned just after the common header (EED consumed).
  final BitReader data;

  /// Positioned at the start of the handle stream.
  final BitReader handles;
  final BitReader? _strings;
  final DwgVersion version;

  /// Where the extended data starts and how long it is, in bits.
  List<(int, int)> _eed = const [];
  bool get hasExtendedData => _eed.isNotEmpty;

  /// Where the stored picture starts, in bits, and its length in bytes.
  (int, int)? _picture;

  /// The picture stored with the object, for programs that don't know its
  /// type (see `readProxyGraphics`); null when there is none.
  Uint8List? get picture => switch (_picture) {
    (final start, final length) when length > 0 => BitReader(
      data.bytes,
      bitPosition: start,
    ).readBytes(length),
    _ => null,
  };

  /// Dimension style overrides in AutoCAD's extended data (`DSTYLE`), by
  /// DXF group code; handles as their value.
  Map<int, num> get dimOverrides {
    for (final (start, length) in _eed) {
      final r = BitReader(
        data.bytes,
        bitPosition: start,
        bitLimit: start + length,
      );
      try {
        final out = _dimOverrides(r, version);
        if (out != null) return out;
      } on DwgFormatException {
        continue;
      }
    }
    return const {};
  }

  /// The family of a text style's TrueType font and which face of it, from
  /// AutoCAD's extended data: a string, then a number with flags.
  ({String family, bool bold, bool italic})? get typeface {
    for (final (start, length) in _eed) {
      final r = BitReader(
        data.bytes,
        bitPosition: start,
        bitLimit: start + length,
      );
      try {
        final family = _eedString(r, version);
        if (family == null || family.isEmpty) continue;
        if (r.bitsRemaining != 40 || r.readRC() != 71) continue;
        final flags = r.readRL();
        return (
          family: family,
          bold: flags & 0x2000000 != 0,
          italic: flags & 0x1000000 != 0,
        );
      } on DwgFormatException {
        continue;
      }
    }
    return null;
  }

  /// The opacity of a layer, which is stored as extended data that holds a
  /// single number and no name of what it is.
  int get layerOpacity {
    for (final (start, length) in _eed) {
      if (length != 40) continue;
      final r = BitReader(data.bytes, bitPosition: start);
      if (r.readRC() != 71) continue;
      final v = r.readRL();
      if (v & 0xFFFFFF00 == 0x02000000) return v & 0xFF;
    }
    return CadOpacity.opaque;
  }

  /// The owner of a non-entity, such as the block owning a dictionary.
  int owner = 0;

  /// The extension dictionary of an object that is no entity, 0 for none.
  int dictionary = 0;

  bool get isEntity => _isEntity;
  bool _isEntity = false;

  /// TV: reads from the string stream on R2007+.
  String readTV() =>
      version.isR2007Plus ? (_strings ?? data).readTU() : data.readT();

  /// Reads a handle from the handle stream and resolves it.
  int readHandle() => handles.readHandle().absolute(handle);

  /// BT, which is a plain BD before R2000.
  double readBT() => version.isR2000Plus ? data.readBT() : data.readBD();

  /// BE, which is a plain 3BD before R2000.
  CadVec3 readBE() => version.isR2000Plus ? data.readBE() : data.read3BD();

  /// CMC as stored in table records.
  CadColor readCmc() {
    final index = data.readBS();
    if (!version.isR2004Plus) return colorFrom(index, null);
    final rgb = data.readBL();
    final flags = data.readRC();
    if (flags & 1 != 0) readTV();
    if (flags & 2 != 0) readTV();
    return colorFrom(index, rgb);
  }

  /// Raw colour index of a table record, keeping the sign (negative means
  /// the layer is off).
  (CadColor, int) readCmcWithIndex() {
    final index = data.readBS().toSigned(16);
    if (!version.isR2004Plus) return (colorFrom(index, null), index);
    final rgb = data.readBL();
    final flags = data.readRC();
    if (flags & 1 != 0) readTV();
    if (flags & 2 != 0) readTV();
    return (colorFrom(index, rgb), index);
  }
}

/// Common entity data and handles (spec 20.4.1 / 20.4.2).
class DwgEntityHeader {
  int entmode = 0;
  int owner = 0;
  int layer = 0;
  int ltypeFlags = 0;
  int ltype = 0;
  CadColor color = CadColor.byLayer;
  double ltypeScale = 1;
  int lineweight = CadLineweight.byLayer;
  int opacity = CadOpacity.byLayer;

  /// The colour-book colour (DBCOLOR) that stands in for [color], 0 for none.
  int bookColor = 0;
  bool invisible = false;
}

/// Opens objects from a [DwgFile] by handle.
class DwgObjectReader {
  DwgObjectReader(this.file) : _scratch = BitReader(file.objectData);

  final DwgFile file;
  final BitReader _scratch;
  DwgVersion get version => file.version;

  /// Resolves an object type code to its name (class DXF name for 500+).
  String typeName(int type) =>
      DwgType.fixedName(type) ?? file.classes[type]?.dxfName ?? 'UNKNOWN_$type';

  /// The fixed type code equivalent to a class-based type, so decoders can
  /// switch on one code whether a type is fixed or registered as a class.
  int canonicalType(int type) {
    if (type < 500) return type;
    return switch (file.classes[type]?.dxfName) {
      'LWPOLYLINE' => DwgType.lwpolyline,
      'HATCH' => DwgType.hatch,
      'LAYOUT' => DwgType.layout,
      'ACDBDICTIONARYWDFLT' => DwgType.dictionary,
      'ACDBPLACEHOLDER' => 0x50,
      'MULTILEADER' || 'MLEADER' => DwgType.multileader,
      'ACAD_TABLE' => DwgType.table,
      'IMAGE' => DwgType.image,
      'IMAGEDEF' => DwgType.imageDef,
      'WIPEOUT' => DwgType.wipeout,
      'WIPEOUTVARIABLES' => DwgType.wipeoutVariables,
      'SORTENTSTABLE' => DwgType.sortEnts,
      'DIMASSOC' => DwgType.dimAssoc,
      _ => type,
    };
  }

  bool isEntityType(int type) => type >= 500
      ? (file.classes[type]?.isEntity ?? false)
      : DwgType.isFixedEntity(type);

  /// R2000 objects whose stored checksum failed during the file scan.
  int badChecksums = 0;
  int _checkedBytes = 0;

  /// Peeks at the type code and checks the R2000 object envelope. Keep
  /// reading recoverable geometry even if its checksum is wrong.
  int? peekType(int handle) {
    final offset = file.objectMap[handle];
    if (offset == null || offset < 0 || offset >= file.objectData.length) {
      return null;
    }
    try {
      final r = _scratch..bitPosition = offset * 8;
      final size = r.readMS();
      if (version == DwgVersion.r2000) {
        final data = file.objectData, end = r.bitPosition ~/ 8 + size;
        // Overlapping or repeated offsets must not make the CRC scan quadratic.
        _checkedBytes += end - offset;
        if (end + 2 > data.length ||
            _checkedBytes > data.length ||
            dwgCrc16(data, 0xc0c1, offset, end) !=
                data[end] + 256 * data[end + 1]) {
          badChecksums++;
        }
      }
      if (version.isR2010Plus) {
        r.readUMC();
        return _readObjectType(r);
      }
      return r.readBS();
    } on DwgFormatException {
      return null;
    }
  }

  static int _readObjectType(BitReader r) => switch (r.readBB()) {
    0 => r.readRC(),
    1 => r.readRC() + 0x1F0,
    _ => r.readRC() | (r.readRC() << 8),
  };

  /// Opens the object at [handle] and consumes the common header up to its
  /// type-specific data. For entities this includes the common entity data
  /// and the common entity handles, returned in [DwgEntityHeader].
  (DwgObject, DwgEntityHeader?)? open(int handle) {
    final offset = file.objectMap[handle];
    if (offset == null) return null;
    final bytes = file.objectData;
    final r = BitReader(
      bytes,
      bitPosition: offset * 8,
      codePage: file.textCodePage,
    );
    final size = r.readMS();
    var handleBits = 0;
    // R2010+ puts the handle-stream size first; the object size counts
    // from after it.
    if (version.isR2010Plus) handleBits = r.readUMC();
    final start = r.bitPosition;
    final limit = start + size * 8;
    if (limit > bytes.length * 8) {
      throw DwgFormatException('object $handle overruns the data');
    }
    r.bitLimit = limit;
    final type = version.isR2010Plus ? _readObjectType(r) : r.readBS();
    var endBit = 0;
    if (version.isR2010Plus) {
      endBit = limit - handleBits;
    } else if (version.isR2000Plus) {
      endBit = start + r.readRL();
    }
    final ownHandle = r.readHandle().value;
    List<(int, int)>? eed;
    // EED: repeated (size, app handle, bytes) until size 0.
    while (true) {
      final eedSize = r.readBS();
      if (eedSize <= 0) break;
      r.readHandle();
      (eed ??= []).add((r.bitPosition, eedSize * 8));
      r.bitPosition += eedSize * 8;
    }
    final entity = isEntityType(type);
    (int, int)? picture;
    if (entity) {
      if (r.readBit()) {
        final n = version.isR2010Plus ? r.readBLL() : r.readRL();
        picture = (r.bitPosition, n);
        r.bitPosition += n * 8;
      }
    }
    if (version.isR13R14) endBit = start + r.readRL();
    // A damaged size must not let counts run on into later objects.
    if (endBit > limit) endBit = limit;

    BitReader? strings;
    if (version.isR2007Plus) strings = _stringStream(bytes, start, endBit);

    final hr = BitReader(bytes, bitPosition: endBit, bitLimit: limit);
    final obj = DwgObject._(
      ownHandle,
      canonicalType(type),
      typeName(type),
      r,
      hr,
      strings,
      version,
    ).._isEntity = entity;
    if (eed != null) obj._eed = eed;
    obj._picture = picture;
    r.bitLimit = endBit;
    if (!entity) {
      final numReactors = r.readBL();
      var xdicMissing = false;
      if (version.isR2004Plus) xdicMissing = r.readBit();
      if (version.isR2013Plus) r.readBit();
      obj.owner = obj.readHandle();
      for (var i = 0; i < numReactors; i++) {
        obj.readHandle();
      }
      if (!xdicMissing) obj.dictionary = obj.readHandle();
      return (obj, null);
    }
    return (obj, _readEntityCommon(obj));
  }

  /// Locates the R2007+ string stream at the end of the data section.
  BitReader? _stringStream(Uint8List bytes, int start, int endBit) {
    final flagPos = endBit - 1;
    if (flagPos < start) return null;
    if ((bytes[flagPos >> 3] & (0x80 >> (flagPos & 7))) == 0) return null;
    final probe = _scratch;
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
    return BitReader(bytes, bitPosition: strStart, bitLimit: pos);
  }

  DwgEntityHeader _readEntityCommon(DwgObject o) {
    final r = o.data;
    final h = DwgEntityHeader();
    h.entmode = r.readBB();
    final numReactors = r.readBL();
    var xdicMissing = false;
    if (version.isR2004Plus) xdicMissing = r.readBit();
    if (version.isR2013Plus) r.readBit();
    var isByLayerLt = true;
    if (version.isR13R14) isByLayerLt = r.readBit();
    // The spec lists "nolinks" for R2004+ too, but real files omit it there
    // (links are never stored from R2004 on).
    final noLinks = version.isR2004Plus ? true : r.readBit();
    var colorBookHandle = false;
    if (version.isR2004Plus) {
      final cn = r.readBS();
      int? rgb;
      colorBookHandle = cn & 0x4000 != 0;
      // The spec has the RGB value follow whenever 0x8000 is set, but real
      // files leave it out when the colour is in a colour book.
      if (cn & 0x8000 != 0 && !colorBookHandle) rgb = r.readBL();
      if (cn & 0x2000 != 0) h.opacity = opacityFrom(r.readBL());
      h.color = colorFrom(cn & 0x1FF, rgb);
    } else {
      h.color = colorFrom(r.readBS().toSigned(16), null);
    }
    h.ltypeScale = r.readBD();
    var plotFlags = 0;
    var matFlags = 0;
    var visualStyles = 0;
    if (version.isR2000Plus) {
      h.ltypeFlags = r.readBB();
      plotFlags = r.readBB();
    } else {
      h.ltypeFlags = isByLayerLt ? 0 : 3;
    }
    if (version.isR2007Plus) {
      matFlags = r.readBB();
      r.readRC();
    }
    if (version.isR2010Plus) {
      for (var i = 0; i < 3; i++) {
        if (r.readBit()) visualStyles++;
      }
    }
    h.invisible = (r.readBS() & 1) != 0;
    if (version.isR2000Plus) h.lineweight = lineweightFromIndex(r.readRC());

    if (h.entmode == 0) h.owner = o.readHandle();
    for (var i = 0; i < numReactors; i++) {
      o.readHandle();
    }
    if (!xdicMissing) o.readHandle();
    if (version.isR13R14) {
      h.layer = o.readHandle();
      if (!isByLayerLt) h.ltype = o.readHandle();
    }
    if (!version.isR2004Plus && !noLinks) {
      o.readHandle();
      o.readHandle();
    }
    if (colorBookHandle) h.bookColor = o.readHandle();
    if (version.isR2000Plus) {
      h.layer = o.readHandle();
      if (h.ltypeFlags == 3) h.ltype = o.readHandle();
    }
    if (version.isR2007Plus && matFlags == 3) o.readHandle();
    if (version.isR2000Plus && plotFlags == 3) o.readHandle();
    for (var i = 0; i < visualStyles; i++) {
      o.readHandle();
    }
    return h;
  }
}

/// The [CadOpacity] in a stored transparency, whose top byte is its kind.
int opacityFrom(int v) => switch (v >> 24 & 0xFF) {
  1 => CadOpacity.byBlock,
  2 => v & 0xFF,
  _ => CadOpacity.byLayer,
};

/// The next value of extended data when it is a string, else null.
String? _eedString(BitReader r, DwgVersion version) {
  final out = StringBuffer();
  if (r.readRC() != 0) return null;
  if (version.isR2007Plus) {
    for (var n = r.readRS(); n > 0; n--) {
      out.writeCharCode(r.readRS() & 0xFFFF);
    }
  } else {
    final n = r.readRC();
    r.readRS(); // code page
    out.write(String.fromCharCodes(r.readBytes(n)));
  }
  return '$out';
}

/// Reads extended data (spec chapter 28) as `DSTYLE { code value ... }`,
/// or returns null when it is something else.
Map<int, num>? _dimOverrides(BitReader r, DwgVersion version) {
  if (_eedString(r, version)?.toUpperCase() != 'DSTYLE') return null;
  final out = <int, num>{};
  int? code;
  while (r.bitsRemaining >= 16) {
    final num value;
    switch (r.readRC()) {
      case 2: // a brace
        r.readRC();
        continue;
      case 70:
        final v = r.readRS().toSigned(16);
        if (code == null) {
          code = v;
          continue;
        }
        value = v;
      case 40:
        value = r.readRD();
      case 71:
        value = r.readRL().toSigned(32);
      case 5:
        // Most significant byte first, unlike the numbers.
        var h = 0;
        for (final b in r.readBytes(8)) {
          h = h * 256 + b;
        }
        value = h;
      default: // strings: prefixes and the like, none of which we use
        return out;
    }
    if (code != null) out[code] = value;
    code = null;
  }
  return out;
}
