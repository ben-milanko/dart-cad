/// Programmatic DGN fixtures: V7 (ISFF) elements, compound files and V8
/// element streams, built byte by byte so offsets are always right.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart' show ZLibEncoder;

// ---------------------------------------------------------------------------
// V7 (ISFF)
// ---------------------------------------------------------------------------

/// A VAX D-float, stored word-swapped as DGN does (inverse of `vaxDouble`).
Uint8List vaxBytes(double v) {
  final out = Uint8List(8);
  if (v == 0) return out;
  final sign = v < 0 ? 1 : 0;
  var a = v.abs();
  // a = m * 2^k, m in [0.5, 1).
  var k = 0;
  while (a >= 1) {
    a /= 2;
    k++;
  }
  while (a < 0.5) {
    a *= 2;
    k--;
  }
  final exp = k + 128;
  final mantissa = (a * math.pow(2, 56)).round();
  final fracHi = (mantissa ~/ 4294967296) & 0x7FFFFF;
  final lo = mantissa % 4294967296;
  final hi = (sign << 31) | (exp << 23) | fracHi;
  out[0] = (hi >> 16) & 0xFF;
  out[1] = (hi >> 24) & 0xFF;
  out[2] = hi & 0xFF;
  out[3] = (hi >> 8) & 0xFF;
  out[4] = (lo >> 16) & 0xFF;
  out[5] = (lo >> 24) & 0xFF;
  out[6] = lo & 0xFF;
  out[7] = (lo >> 8) & 0xFF;
  return out;
}

/// Writes V7 element fields at element-relative offsets.
class V7Body {
  V7Body(this.bytes);
  final Uint8List bytes;

  void u8(int at, int v) => bytes[at] = v & 0xFF;
  void u16(int at, int v) {
    bytes[at] = v & 0xFF;
    bytes[at + 1] = (v >> 8) & 0xFF;
  }

  /// Middle-endian 32-bit integer (B2 B3 B0 B1).
  void s32(int at, int v) {
    bytes[at] = (v >> 16) & 0xFF;
    bytes[at + 1] = (v >> 24) & 0xFF;
    bytes[at + 2] = v & 0xFF;
    bytes[at + 3] = (v >> 8) & 0xFF;
  }

  void vax(int at, double v) => bytes.setRange(at, at + 8, vaxBytes(v));

  void bytesAt(int at, List<int> b) => bytes.setRange(at, at + b.length, b);
}

/// One V7 element of [size] bytes (even, at least 36 for a display
/// header). [linkages] are appended after the body and pointed to by the
/// attribute index (and property bit 0x0800 is set).
Uint8List v7Element({
  required int type,
  required int size,
  int level = 1,
  bool complex = false,
  bool deleted = false,
  int props = 0,
  int color = 0,
  int weight = 0,
  int style = 0,
  void Function(V7Body b)? body,
  List<int> linkages = const [],
}) {
  final total = size + linkages.length;
  final b = Uint8List(total);
  final w = V7Body(b);
  w.u16(
    0,
    (level & 0x3F) |
        (complex ? 0x80 : 0) |
        ((type & 0x7F) << 8) |
        (deleted ? 0x8000 : 0),
  );
  w.u16(2, total ~/ 2 - 2);
  if (size >= 36) {
    var p = props;
    if (linkages.isNotEmpty) {
      p |= 0x0800;
      w.u16(30, (size - 32) ~/ 2);
      b.setRange(size, total, linkages);
    }
    w.u16(32, p);
    w.u16(34, ((color & 0xFF) << 8) | ((weight & 0x1F) << 3) | (style & 7));
  }
  body?.call(w);
  return b;
}

/// A V7 fill linkage (user linkage 0x0041, colour byte at +8).
List<int> v7FillLinkage(int color) {
  final l = Uint8List(16);
  // Bit 12: size in words minus one in the low byte.
  l[0] = 7;
  l[1] = 0x10;
  l[2] = 0x41;
  l[3] = 0x00;
  l[8] = color;
  return l;
}

/// A V7 design-file header (TCB): [uorPerSub] x [subPerMaster] UORs per
/// master unit, a global origin and the 3D flag.
Uint8List v7Tcb({
  int uorPerSub = 10,
  int subPerMaster = 100,
  double ox = 0,
  double oy = 0,
  double oz = 0,
  bool is3d = false,
}) => v7Element(
  type: 9,
  level: 8,
  size: 1536,
  body: (b) {
    if (is3d) b.u8(1214, 0x40);
    b.s32(1112, uorPerSub);
    b.s32(1116, subPerMaster);
    b.vax(1240, ox);
    b.vax(1248, oy);
    b.vax(1256, oz);
  },
);

/// Concatenates elements and the end-of-design marker.
Uint8List v7File(List<Uint8List> elements, {bool endMarker = true}) {
  final out = BytesBuilder();
  for (final e in elements) {
    out.add(e);
  }
  if (endMarker) out.add([0xFF, 0xFF]);
  return out.takeBytes();
}

// ---------------------------------------------------------------------------
// Compound files
// ---------------------------------------------------------------------------

const _free = 0xFFFFFFFF;
const _end = 0xFFFFFFFE;
const _fatSect = 0xFFFFFFFD;
const _difSect = 0xFFFFFFFC;

/// Writes a Microsoft compound file (version 3, 512-byte sectors) holding
/// [streams] by slash-separated path. Streams under 4096 bytes go in the
/// mini stream, as the format requires.
///
/// [difat] lists the FAT through a DIFAT sector as well as the header
/// (the header's 109 slots repeat FAT sector 0); [miniSectorShift] lets a
/// test write a damaged mini sector size.
Uint8List buildCfb(
  Map<String, Uint8List> streams, {
  bool difat = false,
  int miniSectorShift = 6,
  bool emptyDirectory = false,
  List<String> storages = const [],
}) {
  // Directory tree.
  final entries = <_Dir>[_Dir('Root Entry', 5)];
  _Dir node(String path) {
    var parent = entries[0];
    final parts = path.split('/');
    for (var i = 0; i < parts.length; i++) {
      final last = i == parts.length - 1;
      var child = parent.children.where((c) => c.name == parts[i]).firstOrNull;
      if (child == null) {
        child = _Dir(parts[i], last ? 2 : 1);
        entries.add(child);
        if (parent.children.isNotEmpty) parent.children.last.right = child;
        parent.children.add(child);
      }
      parent = child;
    }
    return parent;
  }

  for (final s in streams.entries) {
    node(s.key).data = s.value;
  }
  for (final s in storages) {
    node(s).type = 1;
  }
  for (var i = 0; i < entries.length; i++) {
    entries[i].index = i;
  }

  // Mini stream.
  final mini = BytesBuilder();
  final miniFat = <int>[];
  for (final e in entries) {
    final d = e.data;
    if (d == null || d.length >= 4096) continue;
    final n = (d.length + 63) ~/ 64;
    e.start = n == 0 ? _end : miniFat.length;
    for (var i = 0; i < n; i++) {
      miniFat.add(i == n - 1 ? _end : miniFat.length + 1);
    }
    mini.add(d);
    final pad = n * 64 - d.length;
    if (pad > 0) mini.add(Uint8List(pad));
  }
  final miniBytes = mini.takeBytes();
  final miniFatBytes = Uint8List(miniFat.length * 4);
  for (var i = 0; i < miniFat.length; i++) {
    ByteData.sublistView(miniFatBytes)
        .setUint32(i * 4, miniFat[i], Endian.little);
  }

  // Regular-sector payloads, allocated after the FAT (and DIFAT) sectors.
  final payloads = <(Uint8List, void Function(int start))>[];
  final dirBytes = Uint8List(emptyDirectory ? 0 : entries.length * 128);
  var dirStart = _end, miniFatStart = _end;
  payloads.add((dirBytes, (s) => dirStart = s));
  if (miniFat.isNotEmpty) {
    payloads.add((miniFatBytes, (s) => miniFatStart = s));
  }
  if (miniBytes.isNotEmpty) {
    payloads.add((miniBytes, (s) => entries[0].start = s));
  }
  entries[0].size = miniBytes.length;
  for (final e in entries) {
    final d = e.data;
    if (d != null && d.length >= 4096) {
      payloads.add((d, (s) => e.start = s));
    }
  }
  var dataSectors = 0;
  for (final (d, _) in payloads) {
    dataSectors += (d.length + 511) ~/ 512;
  }
  final extra = difat ? 1 : 0;
  var fatSectors = 1;
  while (fatSectors * 128 < dataSectors + fatSectors + extra) {
    fatSectors++;
  }
  final fat = List<int>.filled(fatSectors * 128, _free);
  for (var i = 0; i < fatSectors; i++) {
    fat[i] = _fatSect;
  }
  final difatSector = difat ? fatSectors : -1;
  if (difat) fat[difatSector] = _difSect;
  var next = fatSectors + extra;
  final sectorData = <int, Uint8List>{};
  for (final (d, setStart) in payloads) {
    final n = (d.length + 511) ~/ 512;
    if (n == 0) continue;
    setStart(next);
    for (var i = 0; i < n; i++) {
      fat[next + i] = i == n - 1 ? _end : next + i + 1;
      sectorData[next + i] = Uint8List.sublistView(
        d,
        i * 512,
        math.min(d.length, (i + 1) * 512),
      );
    }
    next += n;
  }

  // Directory entries (siblings chained through the right pointer).
  final dd = ByteData.sublistView(dirBytes);
  for (final e in entries) {
    if (emptyDirectory) break;
    final at = e.index * 128;
    final units = e.name.codeUnits;
    for (var i = 0; i < units.length; i++) {
      dd.setUint16(at + i * 2, units[i], Endian.little);
    }
    dd.setUint16(at + 0x40, (units.length + 1) * 2, Endian.little);
    dd.setUint8(at + 0x42, e.type);
    dd.setUint32(at + 0x44, _free, Endian.little);
    dd.setUint32(at + 0x48, e.right?.index ?? _free, Endian.little);
    dd.setUint32(
      at + 0x4C,
      e.children.isEmpty ? _free : e.children.first.index,
      Endian.little,
    );
    dd.setUint32(at + 0x74, e.start, Endian.little);
    dd.setUint32(at + 0x78, e.data?.length ?? e.size, Endian.little);
  }

  final out = Uint8List((next + 1) * 512);
  final h = ByteData.sublistView(out, 0, 512);
  out.setAll(0, [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]);
  h.setUint16(0x18, 0x3E, Endian.little);
  h.setUint16(0x1A, 3, Endian.little);
  h.setUint16(0x1C, 0xFFFE, Endian.little);
  h.setUint16(0x1E, 9, Endian.little);
  h.setUint16(0x20, miniSectorShift, Endian.little);
  h.setUint32(0x2C, difat ? 110 : fatSectors, Endian.little);
  h.setUint32(0x30, dirStart, Endian.little);
  h.setUint32(0x38, 4096, Endian.little);
  h.setUint32(0x3C, miniFatStart, Endian.little);
  h.setUint32(
    0x40,
    miniFat.isEmpty ? 0 : (miniFatBytes.length + 511) ~/ 512,
    Endian.little,
  );
  h.setUint32(0x44, difat ? difatSector : _end, Endian.little);
  h.setUint32(0x48, difat ? 1 : 0, Endian.little);
  for (var i = 0; i < 109; i++) {
    final v = i < fatSectors ? i : (difat ? 0 : _free);
    h.setUint32(0x4C + i * 4, v, Endian.little);
  }
  final body = ByteData.sublistView(out);
  for (var i = 0; i < fat.length; i++) {
    final s = i ~/ 128;
    body.setUint32((s + 1) * 512 + (i % 128) * 4, fat[i], Endian.little);
  }
  if (difat) {
    final base = (difatSector + 1) * 512;
    for (var i = 0; i < 128; i++) {
      body.setUint32(base + i * 4, _free, Endian.little);
    }
    // One more (repeated) FAT sector, then the end of the DIFAT chain.
    body.setUint32(base, 0, Endian.little);
    body.setUint32(base + 127 * 4, _end, Endian.little);
  }
  for (final s in sectorData.entries) {
    out.setAll((s.key + 1) * 512, s.value);
  }
  return out;
}

class _Dir {
  _Dir(this.name, this.type);
  final String name;
  int type;
  final children = <_Dir>[];
  Uint8List? data;
  int index = 0;
  int start = _end;
  int size = 0;
  _Dir? right;
}

// ---------------------------------------------------------------------------
// V8
// ---------------------------------------------------------------------------

/// Writes V8 element fields (little-endian) at element-relative offsets.
class V8Body {
  V8Body(this.bytes) : d = ByteData.sublistView(bytes);
  final Uint8List bytes;
  final ByteData d;

  void u8(int at, int v) => d.setUint8(at, v);
  void u16(int at, int v) => d.setUint16(at, v, Endian.little);
  void u32(int at, int v) => d.setUint32(at, v, Endian.little);
  void i32(int at, int v) => d.setInt32(at, v, Endian.little);
  void i64(int at, int v) {
    u32(at, v & 0xFFFFFFFF);
    i32(at + 4, (v / 0x100000000).floor());
  }

  void f64(int at, double v) => d.setFloat64(at, v, Endian.little);
  void f64s(int at, List<double> vs) {
    for (var i = 0; i < vs.length; i++) {
      f64(at + i * 8, vs[i]);
    }
  }

  void bytesAt(int at, List<int> b) => bytes.setRange(at, at + b.length, b);
}

/// One V8 element: [size] bytes of body (at least 0x68 for graphics) plus
/// [linkages], which the attribute offset points to.
Uint8List v8Element({
  required int type,
  int size = 0x68,
  int level = 1,
  int id = 0,
  bool header = false,
  bool component = false,
  int props = 0,
  int style = 0,
  int weight = 0,
  int color = 0,
  int priority = 0,
  bool is3d = false,
  void Function(V8Body b)? body,
  List<Uint8List> linkages = const [],
}) {
  size = (size + 1) & ~1;
  final link = BytesBuilder();
  for (final l in linkages) {
    link.add(l);
  }
  final lb = link.takeBytes();
  final total = size + lb.length;
  final b = Uint8List(total);
  final w = V8Body(b);
  w.u32(
    0,
    (type & 0xFF) | (header ? 0x20000000 : 0) | (component ? 0x40000000 : 0),
  );
  w.u32(4, total ~/ 2);
  w.u32(8, size ~/ 2);
  w.u32(12, level);
  w.u32(16, id);
  if (size >= 0x38) {
    w.i32(36, priority);
    w.u16(40, props | (is3d ? 0x0800 : 0));
    w.i32(44, style);
    w.u32(48, weight);
    w.u32(52, color);
  }
  b.setRange(size, total, lb);
  body?.call(w);
  return b;
}

/// A linkage with the size bit set: header word, [id], then [payload].
Uint8List v8Linkage(int id, List<int> payload) {
  final bodyLen = (4 + payload.length + 7) & ~7;
  final l = Uint8List(bodyLen);
  final words = bodyLen ~/ 2;
  l[0] = (words - 1) & 0xFF;
  l[1] = 0x10;
  l[2] = id & 0xFF;
  l[3] = (id >> 8) & 0xFF;
  l.setRange(4, 4 + payload.length, payload);
  return l;
}

/// A string linkage (0x56D2) of [subtype]: Latin-1, NUL-terminated.
Uint8List v8StringLinkage(int subtype, String s, {bool utf16 = false}) {
  final str = utf16
      ? [
          0xFF,
          0xFD,
          for (final u in s.codeUnits) ...[u & 0xFF, u >> 8],
          0,
          0,
        ]
      : [...latin1.encode(s), 0];
  final p = Uint8List(8 + str.length);
  final d = ByteData.sublistView(p);
  d.setUint32(0, subtype, Endian.little);
  d.setUint32(4, str.length, Endian.little);
  p.setRange(8, p.length, str);
  return v8Linkage(0x56D2, p);
}

/// A fill linkage (0x0041): the fill colour as a u32 at +8.
/// [kind] 8 is a fill.
Uint8List v8FillLinkage(int color, {int kind = 8}) {
  final p = Uint8List(8);
  ByteData.sublistView(p)
    ..setUint32(0, kind, Endian.little)
    ..setUint32(4, color, Endian.little);
  return v8Linkage(0x0041, p);
}

/// How clear an element is, from 0 to 1.
Uint8List v8TransparencyLinkage(double clear) {
  final p = Uint8List(12);
  ByteData.sublistView(p)
    ..setUint32(0, 0x10009, Endian.little)
    ..setFloat64(4, clear, Endian.little);
  return v8Linkage(0x0041, p);
}

/// The levels a reference shows in view [view]: a slot each, 0 hidden, 1
/// shown and 2 not in use.
Uint8List v8LevelMask(List<int> slots, {int view = 0, int bits = 2}) {
  final p = Uint8List(16 + (slots.length + 7) ~/ 8 * 2);
  ByteData.sublistView(p)
    ..setUint32(0, 0x20001, Endian.little)
    ..setUint32(4, bits, Endian.little)
    ..setUint32(8, slots.length, Endian.little)
    ..setUint32(12, (slots.length + 7) ~/ 8, Endian.little);
  for (final (i, v) in slots.indexed) {
    p[16 + i ~/ 4] |= v << i % 4 * 2;
  }
  return v8Element(
    type: 99,
    size: 0x3C,
    body: (w) => w.u16(0x26, view),
    linkages: [v8Linkage(0x5710, p)],
  );
}

/// The stream that lists colours outside the table, after another record.
Uint8List v8ExtendedColors(String xml) {
  Uint8List record(int kind, String s) {
    final z = const ZLibEncoder().encodeBytes([
      for (final u in s.codeUnits) ...[u & 0xFF, u >> 8],
    ]);
    final head = Uint8List(32);
    ByteData.sublistView(head)
      ..setUint16(10, kind, Endian.little)
      ..setUint32(24, 3, Endian.little)
      ..setUint32(28, s.length * 2, Endian.little);
    return Uint8List.fromList([...head, ...z]);
  }

  return Uint8List.fromList([
    ...Uint8List(16),
    ...const ZLibEncoder().encodeBytes([
      ...record(0x5709, '<Other/>'),
      ...record(0x5709, xml),
    ]),
  ]);
}

/// A hatching linkage (0x7D28), measured in [matrix] and starting [from] an
/// element's first point or low corner, in UORs.
Uint8List v8HatchLinkage(
  double spacing,
  double angle, {
  int flags = 0x81B83,
  List<double> matrix = const [1, 0, 0, 1],
  List<double> from = const [0, 0],
}) {
  final p = Uint8List(92);
  final d = ByteData.sublistView(p);
  d.setUint32(0, flags, Endian.little);
  d.setFloat64(4, spacing, Endian.little);
  d.setFloat64(12, angle, Endian.little);
  d.setUint32(24, 2, Endian.little); // weight
  d.setUint32(28, 4, Endian.little); // colour
  for (final (i, v) in [...matrix, ...from].indexed) {
    d.setFloat64(32 + 8 * i, v, Endian.little);
  }
  return v8Linkage(0x7D28, p);
}

/// A line style scale linkage (0x79F9): flags at +4, scale at +8.
Uint8List v8StyleScaleLinkage(double scale) {
  final p = Uint8List(12);
  final d = ByteData.sublistView(p);
  d.setUint32(0, 1, Endian.little);
  d.setFloat64(4, scale, Endian.little);
  return v8Linkage(0x79F9, p);
}

/// An element stream: a 16-byte header then zlib data (each element after a
/// u32 of 0).
Uint8List v8Stream(List<Uint8List> elements, {bool zlibOnly = false}) {
  final data = BytesBuilder();
  for (final e in elements) {
    data
      ..add(Uint8List(4))
      ..add(e);
  }
  final z = const ZLibEncoder().encodeBytes(data.takeBytes());
  if (zlibOnly) return Uint8List.fromList(z);
  final head = Uint8List(16);
  ByteData.sublistView(head).setUint32(0, elements.length, Endian.little);
  return Uint8List.fromList([...head, ...z]);
}

/// A model header element: master unit [masterNum]/[masterDen] per metre,
/// storage units per metre and UORs per storage unit; [sheet] adds the
/// paper size linkage.
Uint8List v8ModelHeader({
  String? name,
  double masterNum = 1000,
  double masterDen = 1,
  double storagePerMetre = 1000,
  double uorPerStorage = 1,
  bool sheet = false,
}) => v8Element(
  type: 66,
  size: 0xF0,
  body: (b) {
    b.f64(0x50, masterNum);
    b.f64(0x58, masterDen);
    b.f64(0xE0, storagePerMetre);
    b.f64(0xE8, uorPerStorage);
  },
  linkages: [
    if (name != null) v8StringLinkage(1, name),
    if (sheet) v8StringLinkage(0x35, 'ISO A3'),
  ],
);

/// The `Dgn~Mh` stream: a 4096-byte block, then the header element.
Uint8List v8ModelHeaderStream(Uint8List headerElement) {
  final data = Uint8List(0x1004 + headerElement.length + 16)
    ..setRange(0x1004, 0x1004 + headerElement.length, headerElement);
  final z = const ZLibEncoder().encodeBytes(data);
  return Uint8List.fromList([...Uint8List(16), ...z]);
}

/// One model of a synthetic V8 file.
class V8Model {
  V8Model({
    this.header,
    this.graphics = const [],
    this.control = const [],
    this.headerStream,
    this.noStream = false,
  });

  /// Model header element (see [v8ModelHeader]); null for no `Dgn~Mh`.
  final Uint8List? header;

  /// Overrides the `Dgn~Mh` stream bytes.
  final Uint8List? headerStream;
  final List<Uint8List> graphics;
  final List<Uint8List> control;

  /// Leaves the storage for graphics empty.
  final bool noStream;
}

/// A whole V8 design file.
Uint8List v8File({
  List<Uint8List> nonModel = const [],
  required List<V8Model> models,
  Map<String, Uint8List> extraStreams = const {},
}) {
  final streams = <String, Uint8List>{
    if (nonModel.isNotEmpty) r'Dgn^Nm/$1': v8Stream(nonModel),
  };
  final storages = <String>[];
  for (var i = 0; i < models.length; i++) {
    final m = models[i];
    final folder = 'Dgn-Md/#${i.toRadixString(16).padLeft(6, '0')}';
    final hs =
        m.headerStream ??
        (m.header == null ? null : v8ModelHeaderStream(m.header!));
    if (hs != null) streams['$folder/Dgn~Mh'] = hs;
    if (m.noStream) {
      storages.add('$folder/Dgn^G');
    } else {
      streams['$folder/Dgn^G/\$1'] = v8Stream(m.graphics);
    }
    if (m.control.isNotEmpty) {
      streams['$folder/Dgn^C/\$1'] = v8Stream(m.control);
    }
  }
  streams.addAll(extraStreams);
  return buildCfb(streams, storages: storages);
}
