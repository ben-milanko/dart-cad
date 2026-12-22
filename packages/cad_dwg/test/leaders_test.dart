import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart';
import 'package:cad_dwg/src/objects.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';

CadDrawing build(DwgBuild b) => DwgDrawingBuilder(b.toFile()).build();

const _style = 0x80, _imageDef = 0x81, _attdef = 0x82, _note = 0x83;
const _mleader = 500, _table = 501, _image = 502, _imageDefType = 503;
const _byBlock = 0xC1000000, _red = 0xC3000001, _green = 0xC3000003;

extension on ObjWriter {
  void cmc(int packed) {
    d.bs(0);
    if (version.isR2004Plus) {
      d.bl(packed);
      d.rc(0);
    }
  }

  void bd3s(int n) {
    for (var i = 0; i < n; i++) {
      d.bd3(CadVec3.zero);
    }
  }
}

extension on DwgBuild {
  void leaderClasses() => classes.addAll(const [
    ClassDef(_mleader, 'MULTILEADER', isEntity: true),
    ClassDef(_table, 'ACAD_TABLE', isEntity: true),
    ClassDef(_image, 'IMAGE', isEntity: true),
    ClassDef(_imageDefType, 'IMAGEDEF'),
  ]);

  /// DIMSCALE 2, DIMASZ 3, DIMGAP 0.5, notes above the line, red lines,
  /// block B as the leader arrowhead (R2000+).
  void dimStyle({double scale = 2}) {
    final o = obj(DwgType.dimStyle, _style)..object(owner: 2);
    o.tableName('Notes');
    final d = o.d;
    void bits(int n) => List.filled(n, false).forEach(d.bit);
    void bds(int n) => List.filled(n, 7.5).forEach(d.bd);
    if (version.isR13R14) {
      bits(11);
      d
        ..rc(2)
        ..rc(0);
      bits(2);
      d
        ..rc(0)
        ..rc(0)
        ..rc(0);
      bits(1);
      d
        ..rc(0)
        ..rc(0)
        ..rc(0)
        ..rc(1); // DIMTAD
      List.filled(6, 2).forEach(d.bs);
      d
        ..bd(scale)
        ..bd(3);
      bds(14);
      d.bd(0.5);
      add(o);
      return;
    }
    o
      ..tv('')
      ..tv('');
    d
      ..bd(scale)
      ..bd(3);
    bds(7);
    if (version.isR2007Plus) {
      bds(2);
      d.bs(0);
      o.cmc(_byBlock);
    }
    bits(6);
    d
      ..bs(1) // DIMTAD
      ..bs(0)
      ..bs(0);
    if (version.isR2007Plus) d.bs(0);
    bds(7);
    d
      ..bd(0.5)
      ..bd(0);
    bits(1);
    d.bs(2);
    bits(4);
    if (version.isR2004Plus) {
      o
        ..cmc(_red)
        ..cmc(_byBlock)
        ..cmc(_green);
    } else {
      d
        ..bs(1)
        ..bs(0)
        ..bs(3);
    }
    o
      ..ref(0)
      ..ref(H.standard)
      ..ref(H.blockB);
    add(o);
  }

  void leader(
    ObjWriter o, {
    int annotation = 3,
    int note = 0,
    double width = 0,
    bool splined = false,
  }) {
    o.d
      ..bit(false)
      ..bs(annotation)
      ..bs(splined ? 1 : 0)
      ..bl(3)
      ..bd3(const CadVec3(0, 0))
      ..bd3(const CadVec3(20, 20))
      ..bd3(const CadVec3(24, 20))
      ..bd3(CadVec3.zero)
      ..bd3(CadVec3.unitZ)
      ..bd3(const CadVec3(1, 0))
      ..bd3(CadVec3.zero);
    if (version != DwgVersion.r13) o.d.bd3(CadVec3.zero);
    if (version.isR13R14) o.d.bd(0.5);
    if (!version.isR2010Plus) {
      o.d
        ..bd(2)
        ..bd(width);
    }
    o.d
      ..bit(true)
      ..bit(true);
    o
      ..ref(note)
      ..ref(_style);
    add(o);
  }

  void note(double width) {
    final o = entity(DwgType.mtext, _note);
    o.d
      ..bd3(const CadVec3(25, 20.5))
      ..bd3(CadVec3.unitZ)
      ..bd3(const CadVec3(1, 0))
      ..bd(0);
    if (version.isR2007Plus) o.d.bd(0);
    o.d
      ..bd(2)
      ..bs(7)
      ..bs(1)
      ..bd(2)
      ..bd(width);
    o
      ..tv('Note')
      ..ref(H.standard);
    add(o);
  }

  /// A multileader with one line of its own colour where the version has
  /// that, and a text or a block as its note.
  void multiLeader(int handle, {bool block = false, bool none = false}) {
    final v = version;
    final o = entity(_mleader, handle);
    final d = o.d;
    if (v.isR2010Plus) d.bs(2);
    d
      ..bl(1)
      ..bit(true)
      ..bit(true)
      ..bd3(const CadVec3(10, 10))
      ..bd3(const CadVec3(1, 0))
      ..bl(1) // a break in the landing
      ..bd3(CadVec3.zero)
      ..bd3(CadVec3.zero)
      ..bl(0)
      ..bd(4)
      ..bl(1)
      ..bl(1)
      ..bd3(CadVec3.zero)
      ..bl(1) // a break in the line
      ..bl(0)
      ..bl(1)
      ..bd3(CadVec3.zero)
      ..bd3(CadVec3.zero)
      ..bl(0);
    if (v.isR2010Plus) {
      d.bs(1);
      o
        ..cmc(_green)
        ..ref(0);
      d
        ..bl(0)
        ..bd(0);
      o.ref(0);
      d
        ..bl(2)
        ..bs(0);
    }
    d
      ..bd(2)
      ..bd3(CadVec3.zero)
      ..bd(2.5)
      ..bd(3)
      ..bd(1);
    List.filled(4, 1).forEach(d.bs);
    d.bit(!block && !none);
    if (none) {
      d.bit(false);
    } else if (block) {
      d.bit(true);
      o.ref(H.blockB);
      d
        ..bd3(CadVec3.unitZ)
        ..bd3(const CadVec3(16, 10))
        ..bd3(const CadVec3(2, 2, 2))
        ..bd(0);
      o.cmc(_byBlock);
      List.filled(16, 0.0).forEach(d.bd);
    } else {
      o.tv('Hello');
      d.bd3(CadVec3.unitZ);
      o.ref(H.romans);
      d
        ..bd3(const CadVec3(15, 11))
        ..bd3(const CadVec3(1, 0))
        ..bd(0)
        ..bd(20)
        ..bd(0)
        ..bd(1)
        ..bs(1);
      o.cmc(_red);
      d
        ..bs(2)
        ..bs(1);
      o.cmc(_byBlock);
      d
        ..bd(1.5)
        ..bl(0)
        ..bit(false)
        ..bit(false)
        ..bs(1)
        ..bit(false)
        ..bd(0)
        ..bd(0)
        ..bit(false)
        ..bl(1)
        ..bd(5)
        ..bit(true)
        ..bit(false);
    }
    o.bd3s(3);
    d.bit(false);
    if (v.isR2010Plus) {
      d
        ..bs(9)
        ..bs(9);
    }

    o.ref(0);
    d
      ..bl(0)
      ..bs(1);
    o
      ..cmc(_byBlock)
      ..ref(H.dashed);
    d
      ..bl(-2)
      ..bit(true)
      ..bit(true)
      ..bd(4);
    o.ref(0);
    d
      ..bd(3)
      ..bs(2);
    o.ref(H.romans);
    List.filled(4, 1).forEach(d.bs);
    o.cmc(_byBlock);
    d.bit(false);
    o
      ..ref(0)
      ..cmc(_byBlock);
    d
      ..bd3(CadVec3.zero)
      ..bd(0)
      ..bs(0)
      ..bit(false);
    if (!v.isR2010Plus) {
      d
        ..bl(1)
        ..bit(true);
      o.ref(0);
    }
    if (block) {
      d.bl(2);
      for (final target in [_attdef, _style]) {
        o
          ..ref(target)
          ..tv('42');
        d
          ..bs(1)
          ..bd(0);
      }
    } else {
      d.bl(0);
    }
    add(o);
  }
}

void main() {
  for (final v in DwgVersion.all) {
    group('$v', () {
      test('leaders take their arrowhead and colour from the style', () {
        final b = DwgBuild(v)
          ..standardTables()
          ..dimStyle();
        b.leader(b.entity(DwgType.leader, 0x40));
        b.leader(b.entity(DwgType.leader, 0x41, const Ent()), splined: true);
        final d = build(b);
        expect(d.diagnostics, isEmpty);
        final [l, s] = d.modelSpace.cast<CadLeader>();
        expect(l.vertices, const [
          CadVec3(0, 0),
          CadVec3(20, 20),
          CadVec3(24, 20),
        ]);
        expect((l.style, l.arrow, l.arrowSize), ('Notes', true, 6));
        expect(l.arrowBlock, v.isR13R14 ? '' : 'B');
        expect(
          l.props.color,
          v.isR13R14 ? CadColor.byLayer : const CadIndexColor(1),
        );
        expect((l.splined, s.splined), (false, true));
      });

      test('a leader runs on under a note above it', () {
        final b = DwgBuild(v)
          ..standardTables()
          ..dimStyle(scale: 0)
          ..note(12);
        b.leader(
          b.entity(DwgType.leader, 0x40),
          annotation: 0,
          note: _note,
          width: 12,
        );
        b.leader(b.entity(DwgType.leader, 0x41), annotation: 0, note: 0x40);
        final d = build(b);
        final [l, other] = d.modelSpace.whereType<CadLeader>().toList();
        expect(l.vertices.last, const CadVec3(36.5, 20));
        expect(l.note, same(d.modelSpace.whereType<CadMText>().single));
        expect((l.underlined, l.end), (true, const CadVec3(24, 20)));
        expect(other.note, isNull); // a leader can't be a note
        // A DIMSCALE of 0 counts as 1.
        expect(l.arrowSize, 3);
      });

      if (!v.isR2000Plus) return;

      test('a multileader becomes its leader and its note', () {
        final b = DwgBuild(v)
          ..standardTables()
          ..leaderClasses();
        b.multiLeader(0x40);
        b.multiLeader(0x41, none: true);
        final d = build(b);
        expect(d.diagnostics, isEmpty);
        expect(d.modelSpace, hasLength(3));
        final l = d.modelSpace[0] as CadLeader, t = d.modelSpace[1] as CadMText;
        expect(l.vertices, const [
          CadVec3.zero,
          CadVec3(10, 10),
          CadVec3(14, 10),
        ]);
        expect(l.arrowSize, 3);
        expect(l.note, same(t));
        expect(l.props.linetype.name, 'DASHED');
        expect(l.props.lineweight, CadLineweight.byLayer);
        expect(
          l.props.color,
          v.isR2010Plus ? const CadIndexColor(3) : CadColor.byLayer,
        );
        expect((t.text, t.position), ('Hello', const CadVec3(15, 11)));
        expect((t.height, t.width, t.attachment), (2.5, 40, 2));
        expect(t.style, 'Romans');
        if (v.isR2004Plus) expect(t.props.color, const CadIndexColor(1));
      });

      test('a multileader with a block fills in its attributes', () {
        final b = DwgBuild(v)
          ..standardTables()
          ..leaderClasses();
        b.multiLeader(0x40, block: true);
        final a = b.entity(DwgType.attdef, _attdef)
          ..text('x', ins: const CadVec3(2, 3), height: 1.5);
        if (v.isR2010Plus) a.d.rc(0);
        if (v.isR2018Plus) a.d.rc(1);
        a.tv('NO');
        a.d
          ..bs(0)
          ..rc(0);
        if (v.isR2007Plus) a.d.bit(false);
        if (v.isR2010Plus) a.d.rc(0);
        a.tv('Number?');
        b.add(a);
        final d = build(b);
        expect(d.diagnostics, isEmpty);
        final ins = d.modelSpace.whereType<CadInsert>().single;
        expect((ins.block, ins.position), ('B', const CadVec3(16, 10)));
        final t = ins.attributes.single as CadAttribute;
        expect((t.tag, t.text, t.height), ('NO', '42', 3));
        // B has its base point at (1, 2).
        expect((t.position.x, t.position.y), (18, 12));
      });

      test('a table is a reference to its block', () {
        final b = DwgBuild(v)
          ..standardTables()
          ..leaderClasses();
        final o = b.entity(_table, 0x40);
        o.d
          ..bd3(const CadVec3(5, 6))
          ..bb(3)
          ..bd(0.5)
          ..bd3(CadVec3.unitZ)
          ..bit(false)
          ..bs(6);
        o.ref(H.blockB);
        b.add(o);
        final t = build(b).modelSpace.single as CadInsert;
        expect((t.block, t.position), ('B', const CadVec3(5, 6)));
        expect(t.rotation, 0.5);
      });

      test('images name their file through a definition', () {
        final b = DwgBuild(v)
          ..standardTables()
          ..leaderClasses();
        void image(int handle, int def, List<CadVec3> clip) {
          final o = b.entity(_image, handle);
          o.d
            ..bl(0)
            ..bd3(const CadVec3(1, 2))
            ..bd3(const CadVec3(0.5, 0))
            ..bd3(const CadVec3(0, 0.5))
            ..rd2(const CadVec3(640, 480))
            ..bs(7)
            ..bit(true)
            ..rc(60)
            ..rc(40)
            ..rc(20);
          if (v.isR2010Plus) o.d.bit(false);
          o.d.bs(clip.length == 2 ? 1 : 2);
          if (clip.length != 2) o.d.bl(clip.length);
          clip.forEach(o.d.rd2);
          o.ref(def);
          b.add(o);
        }

        const box = [CadVec3(0, 0), CadVec3(9, 9)];
        image(0x40, _imageDef, box);
        image(0x41, H.layer0, const [...box, CadVec3(0, 9)]);
        final def = b.obj(_imageDefType, _imageDef)..object(owner: 2);
        def.d
          ..bl(0)
          ..rd2(const CadVec3(640, 480));
        def.tv(r'photos\site.png');
        b.add(def);
        final [i, j] = build(b).modelSpace.cast<CadImage>();
        expect((i.path, j.path), (r'photos\site.png', ''));
        expect(
          (i.position, i.u, i.v),
          const (CadVec3(1, 2), CadVec3(0.5, 0), CadVec3(0, 0.5)),
        );
        expect((i.pixelWidth, i.pixelHeight, i.clipped), (640, 480, true));
        expect((i.brightness, i.contrast, i.fade), (60, 40, 20));
        expect(i.clip, box);
        expect(j.clip, hasLength(3));
      });

      test('style overrides in extended data win', () {
        final e = BitWriter()..rc(0);
        if (v.isR2007Plus) {
          e.rs(6);
          'DSTYLE'.codeUnits.forEach(e.rs);
        } else {
          e
            ..rc(6)
            ..rs(30)
            ..bytes('DSTYLE'.codeUnits);
        }
        void code(int c) => e
          ..rc(70)
          ..rs(c);
        e
          ..rc(2)
          ..rc(0);
        code(41);
        e
          ..rc(40)
          ..rd(1.25);
        code(176);
        e
          ..rc(70)
          ..rs(3);
        code(40);
        e
          ..rc(71)
          ..rl(1);
        code(341);
        e
          ..rc(5)
          ..bytes([0, 0, 0, 0, 0, 0, 0, H.paper]);
        e
          ..rc(2)
          ..rc(1);
        final b = DwgBuild(v)
          ..standardTables()
          ..dimStyle();
        ObjWriter with_(int handle, List<int> eed) =>
            ObjWriter(v, DwgType.leader, handle, isEntity: true, eedBytes: eed)
              ..entity(const Ent(layer: H.layer0));
        b.leader(with_(0x40, e.toBytes()));
        // Not a dimension style, cut short, and with a string value.
        b.leader(with_(0x41, [70, 1, 0]));
        b.leader(with_(0x42, [0, 40, 0, 0]));
        b.leader(
          with_(0x43, [...e.toBytes().take(v.isR2007Plus ? 20 : 15), 0, 0, 0]),
        );
        final all = build(b).modelSpace.cast<CadLeader>();
        expect(all.first.arrowSize, 1.25);
        expect(all.first.props.color, const CadIndexColor(3));
        expect(all.first.arrowBlock, '*Paper_Space');
        expect(all.skip(1).map((l) => l.arrowSize), everyElement(6));
      });
    });
  }

  test('counts that overrun the object are reported', () {
    final b = DwgBuild(DwgVersion.r2000)..standardTables();
    final o = b.entity(DwgType.leader, 0x40);
    o.d
      ..bit(false)
      ..bs(0)
      ..bs(0)
      ..bl(1 << 20);
    b.add(o);
    final d = build(b);
    expect(d.modelSpace, isEmpty);
    expect(d.diagnostics.join(), contains('count 1048576 overruns'));
  });

  test('a leader without a dimension style uses the defaults', () {
    final b = DwgBuild(DwgVersion.r2018)..standardTables();
    b.leader(b.entity(DwgType.leader, 0x40), annotation: 0, note: H.layer0);
    final l = build(b).modelSpace.single as CadLeader;
    expect((l.style, l.arrowSize), ('Standard', CadLeader.defaultArrowSize));
    expect(l.vertices, hasLength(3));
  });
}
