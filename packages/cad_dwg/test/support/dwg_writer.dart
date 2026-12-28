/// Test-side encoders for DWG bit streams, objects and whole containers.
///
/// Everything here is written from the ODA spec (chapters 2-5, 20, 23) and
/// mirrors what the reader expects, so fixtures carry correct offsets and
/// sizes without any real drawing.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_model/cad_model.dart';

/// Writes DWG bit-coded values, most significant bit first.
class BitWriter {
  final List<int> _bits = [];

  int get length => _bits.length;

  void bit(bool b) => _bits.add(b ? 1 : 0);

  void bits(int v, int n) {
    for (var i = n - 1; i >= 0; i--) {
      _bits.add((v >> i) & 1);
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
    final b = ByteData(8)..setFloat64(0, d, Endian.little);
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

  void bll(int v) {
    var n = 0;
    while (n < 7 && (v >> (8 * n)) != 0) {
      n++;
    }
    bits(n, 3);
    for (var i = 0; i < n; i++) {
      rc(v >> (8 * i));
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
    if (v == def) {
      bb(0);
    } else {
      bb(3);
      rd(v);
    }
  }

  /// DD code 1: patch the low four bytes of [def] with those of [v].
  void dd1(double v) {
    final b = ByteData(8)..setFloat64(0, v, Endian.little);
    bb(1);
    for (var i = 0; i < 4; i++) {
      rc(b.getUint8(i));
    }
  }

  /// DD code 2: patch bytes 4, 5 and 0-3 of [def] with those of [v].
  void dd2(double v) {
    final b = ByteData(8)..setFloat64(0, v, Endian.little);
    bb(2);
    rc(b.getUint8(4));
    rc(b.getUint8(5));
    for (var i = 0; i < 4; i++) {
      rc(b.getUint8(i));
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

  void t(String s) {
    final b = latin1.encode(s);
    bs(b.length);
    bytes(b);
  }

  void tu(String s) {
    bs(s.length);
    for (final u in s.codeUnits) {
      rs(u);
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

  void rd3(CadVec3 v) {
    rd(v.x);
    rd(v.y);
    rd(v.z);
  }

  void bd2(CadVec3 v) {
    bd(v.x);
    bd(v.y);
  }

  void bd3(CadVec3 v) {
    bd(v.x);
    bd(v.y);
    bd(v.z);
  }

  void append(BitWriter o) => _bits.addAll(o._bits);

  /// Overwrites 32 bits at [pos] with an RL.
  void patchRl(int pos, int v) {
    for (var i = 0; i < 4; i++) {
      final byte = (v >> (8 * i)) & 0xFF;
      for (var k = 0; k < 8; k++) {
        _bits[pos + i * 8 + k] = (byte >> (7 - k)) & 1;
      }
    }
  }

  Uint8List toBytes() {
    final out = Uint8List((_bits.length + 7) ~/ 8);
    for (var i = 0; i < _bits.length; i++) {
      if (_bits[i] == 1) out[i >> 3] |= 0x80 >> (i & 7);
    }
    return out;
  }
}

/// Options for the common entity data (spec 20.4.1).
class Ent {
  const Ent({
    this.entmode = 2,
    this.owner = 0,
    this.reactors = const [],
    this.xdic,
    this.color = 256,
    this.rgb,
    this.colorBook,
    this.transparency,
    this.ltScale = 1,
    this.ltypeFlags = 0,
    this.ltype = 0,
    this.plotStyle,
    this.material,
    this.visualStyles = const [false, false, false],
    this.invisible = false,
    this.lineweight = 29,
    this.layer = 0,
    this.links,
  });

  final int entmode;
  final int owner;
  final List<int> reactors;
  final int? xdic;
  final int color;
  final int? rgb;
  final int? colorBook;
  final int? transparency;
  final double ltScale;
  final int ltypeFlags;
  final int ltype;
  final int? plotStyle;
  final int? material;
  final List<bool> visualStyles;
  final bool invisible;
  final int lineweight;
  final int layer;

  /// Pre-R2004 previous/next entity links; null writes "nolinks".
  final (int, int)? links;
}

/// Builds one object: the common header, then type data written by the
/// test into [d] (data), [h] (handles) and, via [tv], the string stream.
class ObjWriter {
  ObjWriter(
    this.version,
    this.type,
    this.handle, {
    required this.isEntity,
    bool eed = false,
    List<int>? eedBytes,
    List<int>? graphics,
  }) {
    if (version.isR2010Plus) {
      if (type < 0x100) {
        d.bb(0);
        d.rc(type);
      } else if (type >= 0x1F0 && type < 0x2F0) {
        d.bb(1);
        d.rc(type - 0x1F0);
      } else {
        d.bb(2);
        d.rc(type);
        d.rc(type >> 8);
      }
    } else {
      d.bs(type);
    }
    if (version.isR2000Plus && !version.isR2010Plus) {
      _rlPos = d.length;
      d.rl(0);
    }
    d.handle(0, handle);
    if (eed) {
      d.bs(3);
      d.handle(5, 0x12);
      d.bytes([1, 2, 3]);
    }
    if (eedBytes != null) {
      d.bs(eedBytes.length);
      d.handle(5, 0x12);
      d.bytes(eedBytes);
    }
    d.bs(0);
    if (isEntity) {
      if (graphics == null) {
        d.bit(false);
      } else {
        d.bit(true);
        if (version.isR2010Plus) {
          d.bll(graphics.length);
        } else {
          d.rl(graphics.length);
        }
        d.bytes(graphics);
      }
    }
    if (version.isR13R14) {
      _rlPos = d.length;
      d.rl(0);
    }
  }

  final DwgVersion version;
  final int type;
  final int handle;
  final bool isEntity;
  final d = BitWriter();
  final h = BitWriter();
  final s = BitWriter();
  int? _rlPos;

  /// Forces the R2007+ string stream flag off (TV then falls back to the
  /// data stream).
  bool noStringStream = false;

  void tv(String x) {
    if (version.isR2007Plus) {
      (noStringStream ? d : s).tu(x);
    } else {
      d.t(x);
    }
  }

  /// An absolute (code 5) handle reference.
  void ref(int target) => h.handle(5, target);

  /// Common non-entity data: reactors, xdictionary, owner.
  void object({int owner = 0, List<int> reactors = const [], int? xdic}) {
    d.bl(reactors.length);
    if (version.isR2004Plus) d.bit(xdic == null);
    if (version.isR2013Plus) d.bit(false);
    ref(owner);
    reactors.forEach(ref);
    // Before R2004 the xdictionary handle is always present.
    if (xdic != null || !version.isR2004Plus) ref(xdic ?? 0);
  }

  void entity(Ent e) {
    final v = version;
    d.bb(e.entmode);
    d.bl(e.reactors.length);
    if (v.isR2004Plus) d.bit(e.xdic == null);
    if (v.isR2013Plus) d.bit(false);
    if (v.isR13R14) d.bit(e.ltypeFlags != 3);
    if (!v.isR2004Plus) d.bit(e.links == null);
    if (v.isR2004Plus) {
      var cn = e.color & 0x1FF;
      if (e.rgb != null) cn |= 0x8000;
      if (e.colorBook != null) cn |= 0x4000;
      if (e.transparency != null) cn |= 0x2000;
      d.bs(cn);
      // Not written beside a colour book, as real files have it.
      if (e.rgb != null && e.colorBook == null) d.bl(e.rgb!);
      if (e.transparency != null) d.bl(e.transparency!);
    } else {
      d.bs(e.color);
    }
    d.bd(e.ltScale);
    if (v.isR2000Plus) {
      d.bb(e.ltypeFlags);
      d.bb(e.plotStyle == null ? 0 : 3);
    }
    if (v.isR2007Plus) {
      d.bb(e.material == null ? 0 : 3);
      d.rc(0);
    }
    if (v.isR2010Plus) {
      for (final b in e.visualStyles) {
        d.bit(b);
      }
    }
    d.bs(e.invisible ? 1 : 0);
    if (v.isR2000Plus) d.rc(e.lineweight);

    if (e.entmode == 0) ref(e.owner);
    e.reactors.forEach(ref);
    if (e.xdic != null || !v.isR2004Plus) ref(e.xdic ?? 0);
    if (v.isR13R14) {
      ref(e.layer);
      if (e.ltypeFlags == 3) ref(e.ltype);
    }
    if (!v.isR2004Plus && e.links != null) {
      ref(e.links!.$1);
      ref(e.links!.$2);
    }
    if (e.colorBook != null) ref(e.colorBook!);
    if (v.isR2000Plus) {
      ref(e.layer);
      if (e.ltypeFlags == 3) ref(e.ltype);
    }
    if (v.isR2007Plus && e.material != null) ref(e.material!);
    if (v.isR2000Plus && e.plotStyle != null) ref(e.plotStyle!);
    for (final b in e.visualStyles) {
      if (b) ref(0x99);
    }
  }

  /// Table-record prefix: name, 64-flag, xref index, xdep.
  void tableName(String name) {
    tv(name);
    d.bit(false);
    if (!version.isR2007Plus) d.bs(0);
    d.bit(false);
  }

  /// The encoded object: MS size, [UMC handle bits], data and handle
  /// streams, and a (zero) CRC.
  Uint8List encode() {
    final body = BitWriter()..append(d);
    if (version.isR2007Plus) {
      if (noStringStream) {
        body.bit(false);
      } else {
        body.append(s);
        final size = s.length;
        if (size >= 0x8000) {
          body.rs(size >> 15);
          body.rs((size & 0x7FFF) | 0x8000);
        } else {
          body.rs(size);
        }
        body.bit(true);
      }
    }
    final dataBits = body.length;
    if (_rlPos != null) body.patchRl(_rlPos!, dataBits);
    body.append(h);
    final bytes = body.toBytes();
    final out = BitWriter()..ms(bytes.length);
    if (version.isR2010Plus) out.umc(bytes.length * 8 - dataBits);
    out.bytes(bytes);
    out.rs(0);
    return out.toBytes();
  }
}

/// A class definition to store in AcDb:Classes.
class ClassDef {
  const ClassDef(this.number, this.dxfName, {this.isEntity = false});
  final int number;
  final String dxfName;
  final bool isEntity;
}

/// A set of encoded objects, assembled into containers.
class DwgBuild {
  DwgBuild(this.version, {this.codepage = 30});

  final DwgVersion version;

  /// The header's code page number (30 is Windows-1252).
  final int codepage;
  final objects = <int, Uint8List>{};
  final classes = <ClassDef>[];

  ObjWriter obj(int type, int handle) =>
      ObjWriter(version, type, handle, isEntity: false);

  ObjWriter ent(int type, int handle, {bool eed = false, List<int>? gfx}) =>
      ObjWriter(version, type, handle, isEntity: true, eed: eed, graphics: gfx);

  void add(ObjWriter o) => objects[o.handle] = o.encode();

  /// Objects concatenated from [base], with their offsets.
  (Uint8List, Map<int, int>) objectData([int base = 0]) {
    final b = BytesBuilder();
    final map = <int, int>{};
    for (final e in objects.entries) {
      map[e.key] = base + b.length;
      b.add(e.value);
    }
    return (b.toBytes(), map);
  }

  /// A [DwgFile] for the object layer alone (no container).
  DwgFile toFile({List<String>? warnings}) {
    final (data, map) = objectData();
    return DwgFile(
      version: version,
      codepage: codepage,
      classes: {
        for (final c in classes)
          c.number: DwgClass(
            number: c.number,
            dxfName: c.dxfName,
            cppName: 'Cpp${c.dxfName}',
            appName: 'App',
            isEntity: c.isEntity,
          ),
      },
      objectMap: map,
      objectData: data,
      headerVars: null,
      warnings: warnings,
    );
  }

  /// R13-R15 class data (spec 3.3).
  Uint8List classDataR15() {
    final w = BitWriter();
    for (final c in classes) {
      w.bs(c.number);
      w.bs(0);
      w.t('ObjectDBX Classes');
      w.t('AcDb${c.dxfName}');
      w.t(c.dxfName);
      w.bit(false);
      w.bs(c.isEntity ? 0x1F2 : 0x1F3);
    }
    return w.toBytes();
  }

  /// A whole R13/R14/R2000 file.
  Uint8List toR15Bytes({
    bool withClasses = true,
    bool withHeader = true,
    bool withMap = true,
    Uint8List? headerVars,
  }) {
    final out = BytesBuilder();
    final head = Uint8List(0x80);
    head.setAll(0, version.tag.codeUnits);
    head[0x13] = codepage;
    out.add(head);
    final seekers = <(int, int, int)>[];

    if (withHeader) {
      final hv = headerVars ?? Uint8List.fromList([1, 2, 3, 4]);
      seekers.add((0, out.length, 16 + 4 + hv.length + 2 + 16));
      out.add(Uint8List(16));
      out.add(_u32(hv.length));
      out.add(hv);
      out.add(Uint8List(2 + 16));
    }
    if (withClasses) {
      final cd = classDataR15();
      seekers.add((1, out.length, 16 + 4 + cd.length + 2 + 16));
      out.add(Uint8List(16));
      out.add(_u32(cd.length));
      out.add(cd);
      out.add(Uint8List(2 + 16));
    }
    final (data, map) = objectData(out.length);
    out.add(data);
    if (withMap) {
      seekers.add((2, out.length, 0));
      out.add(objectMapBytes(map));
    }
    final bytes = out.toBytes();
    final bd = ByteData.sublistView(bytes);
    bd.setUint32(0x15, seekers.length, Endian.little);
    var p = 0x19;
    for (final (no, at, size) in seekers) {
      bytes[p] = no;
      bd.setUint32(p + 1, at, Endian.little);
      bd.setUint32(p + 5, size, Endian.little);
      p += 9;
    }
    return bytes;
  }

  /// R2004+ AcDb:Classes section (spec 10.2 / 5.8 for R2007+).
  Uint8List classSectionR18(int maint) {
    final r2007 = version.isR2007Plus;
    final d = BitWriter();
    final s = BitWriter();
    void tv(String x) => r2007 ? s.tu(x) : d.t(x);
    if (r2007) d.rl(0); // bit size, patched below
    d.bs(classes.isEmpty ? 0 : classes.last.number);
    d.rc(0);
    d.rc(0);
    d.bit(true);
    for (final c in classes) {
      d.bs(c.number);
      d.bs(0);
      tv('ObjectDBX Classes');
      tv('AcDb${c.dxfName}');
      tv(c.dxfName);
      d.bit(false);
      d.bs(c.isEntity ? 0x1F2 : 0x1F3);
      d.bl(3);
      d.bl(33);
      // Above 255, as recent releases write it.
      d.bl(329);
      d.bl(0);
      d.bl(0);
    }
    if (r2007) {
      d.append(s);
      if (s.length >= 0x8000) {
        d.rs(s.length >> 15);
        d.rs((s.length & 0x7FFF) | 0x8000);
      } else {
        d.rs(s.length);
      }
      d.bit(true);
      d.patchRl(0, d.length);
    }
    final data = d.toBytes();
    final out = BytesBuilder()
      ..add(Uint8List(16))
      ..add(_u32(data.length));
    if ((version.isR2010Plus && maint > 3) || version.isR2018Plus) {
      out.add(_u32(0));
    }
    out
      ..add(data)
      ..add(Uint8List(2 + 16));
    return out.toBytes();
  }

  /// R2004+ AcDb:Header section wrapping [vars].
  Uint8List headerSectionR18(int maint, Uint8List vars) {
    final out = BytesBuilder()
      ..add(Uint8List(16))
      ..add(_u32(vars.length));
    if ((version.isR2010Plus && maint > 3) || version.isR2018Plus) {
      out.add(_u32(0));
    }
    out
      ..add(vars)
      ..add(Uint8List(2 + 16));
    return out.toBytes();
  }
}

Uint8List _u32(int v) =>
    Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little);

/// Object map (spec 23) for [map] (handle -> offset), in sections of at
/// most [perSection] entries, followed by the empty terminating section.
Uint8List objectMapBytes(Map<int, int> map, {int perSection = 1000}) {
  final out = BytesBuilder();
  // Handle deltas are unsigned: the map is in handle order.
  final entries = map.entries.toList()..sort((a, b) => a.key - b.key);
  for (var i = 0; i < entries.length; i += perSection) {
    final w = BitWriter();
    var handle = 0, loc = 0;
    for (final e in entries.skip(i).take(perSection)) {
      w.umc(e.key - handle);
      w.mc(e.value - loc);
      handle = e.key;
      loc = e.value;
    }
    final body = w.toBytes();
    final size = body.length + 2;
    out
      ..addByte(size >> 8)
      ..addByte(size & 0xFF)
      ..add(body)
      ..add([0, 0]);
  }
  out.add([0, 2, 0, 0]);
  return out.toBytes();
}

/// Literal-only R2004 compression (spec 4.7): one literal run then the
/// 0x11 terminator. [data] must be at least 4 bytes.
Uint8List compressR2004Literal(Uint8List data) {
  final out = BytesBuilder();
  final n = data.length - 3;
  if (n <= 0x0F) {
    out.addByte(n);
  } else {
    out.addByte(0);
    var rest = n - 0x0F;
    while (rest > 0xFF) {
      out.addByte(0);
      rest -= 0xFF;
    }
    out.addByte(rest);
  }
  out
    ..add(data)
    ..addByte(0x11);
  return out.toBytes();
}

/// One logical section for the R2004 container writer.
class SectionSpec {
  SectionSpec(
    this.name,
    this.data, {
    this.compressed = false,
    this.encrypted = false,
    this.pageSize = 0x7400,
    this.splitAt,
  });
  final String name;
  final Uint8List data;
  final bool compressed;
  final bool encrypted;
  final int pageSize;

  /// Store the section in two pages split at this offset.
  final int? splitAt;
}

/// Writes an R2004-style container (spec chapter 4): file header, data
/// pages, section map and page map. System pages can be compressed.
Uint8List r2004Container(
  DwgVersion version,
  List<SectionSpec> sections, {
  int maint = 0,
  bool compressSystemPages = false,
  bool gapPage = true,
  bool dropSectionMap = false,
  String id = 'AcFssFcAJMB',
}) {
  final file = BytesBuilder();
  final head = Uint8List(0x100);
  head.setAll(0, version.tag.codeUnits);
  head[0x0B] = maint;
  head[0x13] = 30;
  file.add(head);

  final pageEntries = <(int, int)>[]; // (number, size)
  var nextPage = 1;

  // A gap entry (negative number) in the page map.
  if (gapPage) {
    file.add(Uint8List(0x20));
    pageEntries.add((-1, 0x20));
  }

  final secMap = BytesBuilder();
  secMap.add(_u32(sections.length));
  secMap.add(Uint8List(0x10));
  for (final s in sections) {
    final chunks = <(int, Uint8List)>[];
    if (s.splitAt != null) {
      chunks.add((0, Uint8List.sublistView(s.data, 0, s.splitAt)));
      chunks.add((s.splitAt!, Uint8List.sublistView(s.data, s.splitAt!)));
    } else {
      chunks.add((0, s.data));
    }
    final pages = <(int, int, int)>[];
    for (final (start, chunk) in chunks) {
      final addr = file.length;
      final payload = s.compressed ? compressR2004Literal(chunk) : chunk;
      final hdr = ByteData(32);
      hdr.setUint32(0, 0x4163043B, Endian.little);
      hdr.setUint32(8, payload.length, Endian.little);
      hdr.setUint32(12, chunk.length, Endian.little);
      final mask = 0x4164536B ^ addr;
      for (var j = 0; j < 8; j++) {
        hdr.setUint32(
          j * 4,
          hdr.getUint32(j * 4, Endian.little) ^ (mask & 0xFFFFFFFF),
          Endian.little,
        );
      }
      file.add(hdr.buffer.asUint8List());
      file.add(payload);
      final number = nextPage++;
      pageEntries.add((number, 32 + payload.length));
      pages.add((number, payload.length, start));
    }
    final e = ByteData(0x60);
    e.setUint64(0, s.data.length, Endian.little);
    e.setUint32(8, pages.length, Endian.little);
    e.setUint32(0x0C, s.pageSize, Endian.little);
    e.setUint32(0x14, s.compressed ? 2 : 1, Endian.little);
    e.setUint32(0x1C, s.encrypted ? 1 : 0, Endian.little);
    final eb = e.buffer.asUint8List();
    eb.setAll(0x20, s.name.codeUnits);
    secMap.add(eb);
    for (final (number, size, start) in pages) {
      final p = ByteData(16);
      p.setInt32(0, number, Endian.little);
      p.setUint32(4, size, Endian.little);
      p.setUint64(8, start, Endian.little);
      secMap.add(p.buffer.asUint8List());
    }
  }

  Uint8List systemPage(Uint8List data) {
    final payload = compressSystemPages ? compressR2004Literal(data) : data;
    final h = ByteData(0x14);
    h.setUint32(0, 0x41630E3B, Endian.little);
    h.setUint32(4, data.length, Endian.little);
    h.setUint32(8, payload.length, Endian.little);
    h.setUint32(12, compressSystemPages ? 2 : 1, Endian.little);
    return (BytesBuilder()
          ..add(h.buffer.asUint8List())
          ..add(payload))
        .toBytes();
  }

  final smPage = systemPage(secMap.toBytes());
  final smNumber = nextPage++;
  file.add(smPage);
  pageEntries.add((smNumber, smPage.length));

  // The page map lists itself last; its size is fixed by the entry count.
  final pmNumber = nextPage++;
  final pmAddr = file.length;
  Uint8List pmData(int ownSize) {
    final b = BytesBuilder();
    for (final (n, size) in [...pageEntries, (pmNumber, ownSize)]) {
      final e = ByteData(8);
      e.setInt32(0, n, Endian.little);
      e.setInt32(4, size, Endian.little);
      b.add(e.buffer.asUint8List());
      if (n < 0) b.add(Uint8List(16));
    }
    return b.toBytes();
  }

  var pm = systemPage(pmData(0));
  pm = systemPage(pmData(pm.length));
  file.add(pm);

  final bytes = file.toBytes();
  final fh = ByteData(0x6C);
  final fhb = fh.buffer.asUint8List();
  fhb.setAll(0, id.codeUnits);
  fh.setUint64(0x54, pmAddr - 0x100, Endian.little);
  fh.setUint32(0x5C, dropSectionMap ? 999 : smNumber, Endian.little);
  for (var i = 0; i < 0x6C; i++) {
    bytes[0x80 + i] = fhb[i] ^ r2004Magic[i];
  }
  return bytes;
}

/// The R2004 header XOR sequence (spec 4.1), computed independently.
final Uint8List r2004Magic = () {
  final out = Uint8List(0x6C);
  var seed = 1;
  for (var i = 0; i < out.length; i++) {
    seed = (seed * 0x343FD + 0x269EC3) & 0xFFFFFFFF;
    out[i] = (seed >> 16) & 0xFF;
  }
  return out;
}();

/// Interleaves [data] as [blocks] RS codewords of 255 bytes carrying [k]
/// data bytes each (parity left zero; the reader doesn't check it).
Uint8List rsEncode(Uint8List data, int k, {bool interleaved = true}) {
  final blocks = (data.length + k - 1) ~/ k;
  final out = Uint8List(blocks * 255);
  for (var b = 0; b < blocks; b++) {
    for (var i = 0; i < k; i++) {
      final src = b * k + i;
      final v = src < data.length ? data[src] : 0;
      final at = interleaved ? i * blocks + b : b * k + i;
      out[at] = v;
    }
  }
  return out;
}

/// One section for the R2007 container writer.
class R21SectionSpec {
  R21SectionSpec(this.name, this.data, {this.interleaved = true});
  final String name;
  final Uint8List data;
  final bool interleaved;
}

/// Writes an R2007 container (spec chapter 5) with uncompressed pages.
Uint8List r2007Container(
  List<R21SectionSpec> sections, {
  bool compressedHeader = false,
  bool dropSectionMap = false,
  bool compressPages = false,
}) {
  (Uint8List, Uint8List) pack(Uint8List data) =>
      compressPages ? r2007Compress(data) : (data, data);
  final pages = BytesBuilder(); // from 0x480
  final pageMapEntries = <(int, int)>[]; // (size, id)
  var nextId = 1;

  // Data pages, then the section map and the page map.
  final smb = BytesBuilder();
  for (final s in sections) {
    final (raw, stored) = pack(s.data);
    final aligned = (stored.length + 7) & ~7;
    final padded = Uint8List(aligned)..setAll(0, stored);
    final blocks = (aligned + 250) ~/ 251;
    final enc = Uint8List(blocks * 255);
    final rs = rsEncode(padded, 251, interleaved: s.interleaved);
    enc.setAll(0, rs);
    final id = nextId++;
    pages.add(enc);
    pageMapEntries.add((enc.length, id));

    final name = <int>[];
    for (final u in '${s.name}\u0000'.codeUnits) {
      name
        ..add(u & 0xFF)
        ..add(u >> 8);
    }
    final e = ByteData(0x40);
    e.setUint64(0, raw.length, Endian.little);
    e.setUint64(8, 0x7400, Endian.little);
    e.setUint64(0x20, name.length, Endian.little);
    e.setUint64(0x30, s.interleaved ? 4 : 1, Endian.little);
    e.setUint64(0x38, 1, Endian.little);
    smb
      ..add(e.buffer.asUint8List())
      ..add(name);
    final p = ByteData(56);
    p.setUint64(0, 0, Endian.little);
    p.setUint64(16, id, Endian.little);
    p.setUint64(24, raw.length, Endian.little);
    p.setUint64(32, stored.length, Endian.little);
    smb.add(p.buffer.asUint8List());
  }
  // A section with no name and no pages.
  smb.add(Uint8List(0x40));

  Uint8List sysPage(Uint8List data) {
    final aligned = (data.length + 7) & ~7;
    final padded = Uint8List(aligned)..setAll(0, data);
    return rsEncode(padded, 239);
  }

  final (sm, smStored) = pack(smb.toBytes());
  final smEnc = sysPage(smStored);
  final smId = nextId++;
  pages.add(smEnc);
  pageMapEntries.add((smEnc.length, smId));

  final pmId = nextId++;
  final pmOffset = pages.length;
  Uint8List pmRaw(int ownSize) {
    final b = ByteData(16 * (pageMapEntries.length + 1));
    var i = 0;
    for (final (size, id) in [...pageMapEntries, (ownSize, pmId)]) {
      b.setUint64(i, size, Endian.little);
      // Negative ids mark free pages; the reader takes the magnitude.
      b.setInt64(i + 8, id == pmId ? -id : id, Endian.little);
      i += 16;
    }
    return b.buffer.asUint8List();
  }

  var pmEnc = sysPage(pmRaw(0));
  final pm = pmRaw(pmEnc.length);
  pmEnc = sysPage(pm);
  pages.add(pmEnc);

  final header = ByteData(0x110);
  header.setUint64(0x18, 1, Endian.little); // page map factor
  header.setUint64(0x38, pmOffset, Endian.little);
  header.setUint64(0x50, pm.length, Endian.little);
  header.setUint64(0x58, pm.length, Endian.little);
  header.setUint64(0xB0, smStored.length, Endian.little);
  header.setUint64(0xC0, dropSectionMap ? 999 : smId, Endian.little);
  header.setUint64(0xC8, sm.length, Endian.little);
  header.setUint64(0xD8, 0, Endian.little);
  final hb = header.buffer.asUint8List();

  final fileHdr = Uint8List(3 * 239);
  final fh = ByteData.sublistView(fileHdr);
  if (compressedHeader) {
    // Literal-only R2007 stream: 0x0F (length 0x17 + n), then the bytes in
    // the 32-byte literal block order.
    final comp = compressR2007Literal(hb);
    fh.setInt32(0x18, comp.length, Endian.little);
    fileHdr.setAll(0x20, comp);
  } else {
    fh.setInt32(0x18, -hb.length, Endian.little);
    fileHdr.setAll(0x20, hb);
  }

  final out = BytesBuilder();
  final head = Uint8List(0x80);
  head.setAll(0, DwgVersion.r2007.tag.codeUnits);
  head[0x13] = 30;
  out.add(head);
  final fhEnc = rsEncode(fileHdr, 239);
  out.add(fhEnc);
  out.add(Uint8List(0x480 - out.length));
  out.add(pages.toBytes());
  return out.toBytes();
}

/// The destination-to-source permutation of an n-byte R2007 literal block
/// (spec 5.10.1), computed here from the same table the spec prints.
const Map<int, List<(int, int)>> _layout = {
  2: [(1, 1), (1, 0)],
  4: [(1, 0), (1, 1), (1, 2), (1, 3)],
  8: [(4, 0), (4, 4)],
  16: [(8, 8), (8, 0)],
  24: [(8, 16), (16, 0)],
  32: [(16, 16), (16, 0)],
};

List<int> _map(int count, int base) => count == 1
    ? [base]
    : [for (final (c, s) in _layout[count]!) ..._map(c, base + s)];

/// Literal-only R2007 compression for data whose length is a multiple of 8
/// and at least 0x17 + 8 bytes: copies 32-byte blocks and an 8/16-byte
/// tail through the spec's literal permutations.
Uint8List compressR2007Literal(Uint8List data) {
  final n = data.length;
  final out = BytesBuilder();
  // Opcode 0x0F gives length 0x17 + next byte (+ 16-bit chunks).
  var extra = n - 0x17;
  out.addByte(0x0F);
  if (extra < 0xFF) {
    out.addByte(extra);
  } else {
    out.addByte(0xFF);
    extra -= 0xFF;
    while (extra >= 0xFFFF) {
      out
        ..addByte(0xFF)
        ..addByte(0xFF);
      extra -= 0xFFFF;
    }
    out
      ..addByte(extra & 0xFF)
      ..addByte(extra >> 8);
  }
  var pos = 0;
  while (pos < n) {
    final size = n - pos >= 32 ? 32 : n - pos;
    final m = _map(size, 0);
    final block = Uint8List(size);
    for (var i = 0; i < size; i++) {
      block[m[i]] = data[pos + i];
    }
    out.add(block);
    pos += size;
  }
  return out.toBytes();
}

/// Compresses [data] for an R2007 page: a literal of [data] (plus at least
/// one zero, padded to 8 bytes) then one back-reference appending 32 more
/// zeros. Returns (the raw bytes this decompresses to, the stream).
(Uint8List, Uint8List) r2007Compress(Uint8List data) {
  var n = (data.length + 1 + 7) & ~7;
  if (n < 0x18) n = 0x18;
  final lit = Uint8List(n)..setAll(0, data);
  final raw = Uint8List(n + 32)..setAll(0, lit);
  // Opcode 0x0D: case 0, length 0x0D + 0x13 = 32, offset 0 + 1.
  final comp = Uint8List.fromList([
    ...compressR2007Literal(lit),
    0x0D,
    0x00,
    0x00,
  ]);
  return (raw, comp);
}
