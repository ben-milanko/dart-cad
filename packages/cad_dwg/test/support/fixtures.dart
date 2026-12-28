/// Table records and entity bodies written per version, for building
/// synthetic drawings.
library;

import 'package:cad_dwg/src/objects.dart';
import 'package:cad_model/cad_model.dart';

import 'dwg_writer.dart';

/// Handles used by [standardTables].
abstract final class H {
  static const layer0 = 0x10;
  static const walls = 0x11;
  static const dashed = 0x14;
  static const continuous = 0x15;
  static const standard = 0x16;
  static const romans = 0x17;
  static const model = 0x1F;
  static const paper = 0x1E;
  static const blockB = 0x1D;
  static const anon = 0x1C;
  static const anon2 = 0x1B;
  static const dimBlock = 0x1A;
  static const layoutObj = 0x19;
}

extension Tables on DwgBuild {
  void layer(
    int handle,
    String name, {
    int flags = 0,
    int color = 7,
    int? rgb,
    int colorNameFlags = 0,
    int ltype = H.continuous,
    List<int>? eed,
    int? dictionary,
  }) {
    final o = ObjWriter(
      version,
      DwgType.layer,
      handle,
      isEntity: false,
      eedBytes: eed,
    )..object(owner: 2, xdic: dictionary);
    o.tableName(name);
    if (version.isR13R14) {
      o.d.bit(flags & 1 != 0); // frozen
      o.d.bit(flags & 2 == 0); // on
      o.d.bit(false);
      o.d.bit(flags & 8 != 0); // locked
    } else {
      o.d.bs(flags);
    }
    o.d.bs(color);
    if (version.isR2004Plus) {
      o.d.bl(rgb ?? 0);
      o.d.rc(colorNameFlags);
      if (colorNameFlags & 1 != 0) o.tv('Name');
      if (colorNameFlags & 2 != 0) o.tv('Book');
    }
    o.ref(0); // xref block
    if (version.isR2000Plus) o.ref(0);
    if (version.isR2007Plus) o.ref(0);
    o.ref(ltype);
    add(o);
  }

  void dictionary(int handle, int owner, Map<String, int> entries) {
    final o = obj(DwgType.dictionary, handle)..object(owner: owner);
    o.d.bl(entries.length);
    o.d.bs(1);
    o.d.rc(1);
    entries.keys.forEach(o.tv);
    entries.values.forEach(o.ref);
    add(o);
  }

  void ltype(int handle, String name, List<double> dashes) {
    final o = obj(DwgType.ltype, handle)..object(owner: 3);
    o.tableName(name);
    o.tv('$name ---');
    o.d.bd(dashes.fold(0.0, (a, b) => a + b.abs()));
    o.d.rc(65);
    o.d.rc(dashes.length);
    for (final x in dashes) {
      o.d.bd(x);
      o.d.bs(0);
      o.d.rd(0);
      o.d.rd(0);
      o.d.bd(1);
      o.d.bd(0);
      o.d.bs(0);
    }
    add(o);
  }

  void style(
    int handle,
    String name, {
    double width = 1,
    String font = '',
    List<int>? eed,
  }) {
    final o = ObjWriter(
      version,
      DwgType.style,
      handle,
      isEntity: false,
      eedBytes: eed,
    )..object(owner: 4);
    o.tableName(name);
    o.d.bit(false);
    o.d.bit(false);
    o.d.bd(2.5);
    o.d.bd(width);
    o.d.bd(0.25);
    o.d.rc(0);
    o.d.bd(2.5);
    o.tv(font);
    o.tv('big.shx');
    add(o);
  }

  void blockHeader(
    int handle,
    String name, {
    int? dictionary,
    bool anonymous = false,
    bool xref = false,
    bool overlaid = false,
    CadVec3 base = CadVec3.zero,
    String xrefPath = '',
    List<int> owned = const [],
  }) {
    final o = obj(DwgType.blockHeader, handle)
      ..object(owner: 1, xdic: dictionary);
    o.tableName(name);
    o.d.bit(anonymous);
    o.d.bit(false);
    o.d.bit(xref);
    o.d.bit(overlaid);
    if (version.isR2000Plus) o.d.bit(true);
    if (version.isR2004Plus) o.d.bl(owned.length);
    o.d.bd3(base);
    o.tv(xrefPath);
    o.ref(0);
    o.ref(0);
    if (version.isR2004Plus) owned.forEach(o.ref);
    add(o);
  }

  void layout(
    int handle,
    String name,
    int tab,
    int block, {
    int? type,
    int paperUnits = 1,
    double paper = 1,
    double drawn = 1,
    double width = 297,
    int flags = 0,
    int rotation = 0,
    int plotType = 5,
    int standardScale = 16,
    CadVec3 offset = CadVec3.zero,
    (CadVec3, CadVec3) window = (CadVec3.zero, CadVec3.zero),
  }) {
    final o = obj(type ?? DwgType.layout, handle)..object(owner: 5);
    final d = o.d;
    o.tv('setup');
    o.tv('printer');
    d.bs(flags);
    for (var i = 0; i < 4; i++) {
      d.bd(i.toDouble());
    }
    d.bd(width);
    d.bd(210);
    o.tv('A4');
    d.bd2(offset);
    d.bs(paperUnits);
    d.bs(rotation);
    d.bs(plotType);
    d.bd2(window.$1);
    d.bd2(window.$2);
    if (!version.isR2004Plus) d.t('');
    d.bd(paper);
    d.bd(drawn);
    o.tv('style.ctb');
    d.bs(standardScale);
    d.bd(1);
    d.bd2(const CadVec3(0, 0));
    if (version.isR2004Plus) {
      d.bs(0);
      d.bs(0);
      d.bs(0);
    }
    o.tv(name);
    d.bl(tab);
    if (version.isR2004Plus) o.ref(0);
    if (version.isR2007Plus) o.ref(0);
    o.ref(block);
    add(o);
  }

  /// Layers, linetypes, styles and the model/paper space block headers.
  void standardTables({List<int> modelOwned = const []}) {
    layer(H.layer0, '0', ltype: H.continuous);
    layer(
      H.walls,
      'Walls',
      flags: 1 | 8 | 16 | (5 << 5),
      color: 3,
      ltype: H.dashed,
    );
    ltype(H.dashed, 'DASHED', [0.5, -0.25]);
    ltype(H.continuous, 'Continuous', []);
    style(H.standard, 'Standard');
    style(H.romans, 'Romans', width: 0, font: 'romans.shx');
    blockHeader(H.model, '*Model_Space', owned: modelOwned);
    blockHeader(H.paper, '*Paper_Space');
    blockHeader(H.blockB, 'B', base: const CadVec3(1, 2, 3));
  }

  /// Starts an entity object with common data [e].
  ObjWriter entity(
    int type,
    int handle, [
    Ent e = const Ent(),
    bool eed = false,
    List<int>? gfx,
  ]) => ent(type, handle, eed: eed, gfx: gfx)..entity(e);
}

extension Bodies on ObjWriter {
  /// Text and a handle as an XRECORD holds them.
  void xText(int code, String text) {
    d
      ..rs(code)
      ..rs(text.length);
    if (!version.isR2007Plus) d.rc(30);
    for (final c in text.codeUnits) {
      version.isR2007Plus ? d.rs(c) : d.rc(c);
    }
  }

  void xHandle(int code, int handle) => d
    ..rs(code)
    ..rl(handle)
    ..rl(0);

  void bt(double v) => version.isR2000Plus ? d.bt(v) : d.bd(v);
  void be(CadVec3 v) => version.isR2000Plus ? d.be(v) : d.bd3(v);

  void line(CadVec3 a, CadVec3 b) {
    if (version.isR13R14) {
      d.bd3(a);
      d.bd3(b);
    } else {
      final zZero = a.z == 0 && b.z == 0;
      d.bit(zZero);
      d.rd(a.x);
      d.dd(b.x, a.x);
      d.rd(a.y);
      d.dd(b.y, a.y);
      if (!zZero) {
        d.rd(a.z);
        d.dd(b.z, a.z);
      }
    }
    bt(0);
    be(CadVec3.unitZ);
  }

  void text(
    String s, {
    CadVec3 ins = const CadVec3(1, 2),
    CadVec3? align,
    double elevation = 0.5,
    double height = 2.5,
    double rotation = 0.3,
    double width = 0.8,
    double oblique = 0.1,
    int h = 1,
    int v = 2,
    int flags = 0,
    int style = H.standard,
  }) {
    if (version.isR13R14) {
      d.bd(elevation);
      d.rd2(ins);
      d.rd2(align ?? ins);
      d.bd3(CadVec3.unitZ);
      d.bd(0);
      d.bd(oblique);
      d.bd(rotation);
      d.bd(height);
      d.bd(width);
      tv(s);
      d.bs(0);
      d.bs(h);
      d.bs(v);
    } else {
      d.rc(flags);
      if (flags & 1 == 0) d.rd(elevation);
      d.rd2(ins);
      if (flags & 2 == 0) {
        final a = align ?? ins;
        d.dd(a.x, ins.x);
        d.dd(a.y, ins.y);
      }
      d.be(CadVec3.unitZ);
      d.bt(0);
      if (flags & 4 == 0) d.rd(oblique);
      if (flags & 8 == 0) d.rd(rotation);
      d.rd(height);
      if (flags & 0x10 == 0) d.rd(width);
      tv(s);
      if (flags & 0x20 == 0) d.bs(0);
      if (flags & 0x40 == 0) d.bs(h);
      if (flags & 0x80 == 0) d.bs(v);
    }
    ref(style);
  }

  /// ATTRIB fields after the text.
  void attribTail({bool invisible = false, int r2018Type = 1}) {
    if (version.isR2010Plus) d.rc(0);
    if (version.isR2018Plus) {
      d.rc(r2018Type);
      if (r2018Type == 2 || r2018Type == 4) return;
    }
    tv('TAG');
    d.bs(0);
    d.rc(invisible ? 1 : 0);
  }

  /// ATTDEF fields after the text.
  void attdefTail(String prompt) {
    attribTail();
    if (version.isR2007Plus) d.bit(false);
    if (version.isR2010Plus) d.rc(0);
    tv(prompt);
  }

  void insert({
    CadVec3 pos = const CadVec3(10, 20, 0),
    CadVec3 scale = const CadVec3(1, 1, 1),
    int scaleCode = -1,
    double rotation = 0.5,
    bool hasAttribs = false,
    (int, int, double, double)? array,
    int block = H.blockB,
  }) {
    d.bd3(pos);
    if (version.isR13R14) {
      d.bd3(scale);
    } else {
      var code = scaleCode;
      if (code < 0) {
        if (scale == const CadVec3(1, 1, 1)) {
          code = 3;
        } else if (scale.x == 1) {
          code = 1;
        } else if (scale.x == scale.y && scale.y == scale.z) {
          code = 2;
        } else {
          code = 0;
        }
      }
      d.bb(code);
      switch (code) {
        case 1:
          d.dd(scale.y, 1);
          d.dd(scale.z, 1);
        case 2:
          d.rd(scale.x);
        case 0:
          d.rd(scale.x);
          d.dd(scale.y, scale.x);
          d.dd(scale.z, scale.x);
      }
    }
    d.bd(rotation);
    d.bd3(CadVec3.unitZ);
    d.bit(hasAttribs);
    if (version.isR2004Plus && hasAttribs) d.bl(1);
    if (array != null) {
      d.bs(array.$1);
      d.bs(array.$2);
      d.bd(array.$3);
      d.bd(array.$4);
    }
    ref(block);
  }

  void lwpolyline(
    List<(double, double)> pts, {
    int flag = 0,
    double constWidth = 0,
    double elevation = 0,
    List<double> bulges = const [],
    List<int> ids = const [],
    List<(double, double)> widths = const [],
  }) {
    d.bs(flag);
    if (flag & 4 != 0) d.bd(constWidth);
    if (flag & 8 != 0) d.bd(elevation);
    if (flag & 2 != 0) d.bd(0.5);
    if (flag & 1 != 0) d.bd3(const CadVec3(0, 0, -1));
    d.bl(pts.length);
    if (flag & 16 != 0) d.bl(bulges.length);
    if (version.isR2010Plus && flag & 1024 != 0) d.bl(ids.length);
    if (flag & 32 != 0) d.bl(widths.length);
    for (var i = 0; i < pts.length; i++) {
      if (version.isR13R14 || i == 0) {
        d.rd(pts[i].$1);
        d.rd(pts[i].$2);
      } else {
        d.dd(pts[i].$1, pts[i - 1].$1);
        d.dd(pts[i].$2, pts[i - 1].$2);
      }
    }
    bulges.forEach(d.bd);
    if (version.isR2010Plus && flag & 1024 != 0) ids.forEach(d.bl);
    for (final (a, b) in widths) {
      d.bd(a);
      d.bd(b);
    }
  }
}
