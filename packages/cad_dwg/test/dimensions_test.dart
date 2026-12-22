import 'dart:math' as math;

import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart';
import 'package:cad_dwg/src/objects.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';

CadDrawing build(DwgBuild b) => DwgDrawingBuilder(b.toFile()).build();

const _style = 0x80;

extension on DwgBuild {
  /// A whole DIMSTYLE called Site: sizes 3, 4 ... in the order of
  /// [CadDimVar], text above the line, 1 decimal, a comma, red text and
  /// block B as the arrowhead.
  void dimStyle() {
    final o = obj(DwgType.dimStyle, _style)..object(owner: 2);
    o.tableName('Site');
    final d = o.d;
    void bits(int n, [Set<int> on = const {}]) {
      for (var i = 0; i < n; i++) {
        d.bit(on.contains(i));
      }
    }

    void cmc(int aci) {
      if (version.isR2004Plus) {
        d
          ..bs(0)
          ..bl(aci == 0 ? 0xC1000000 : 0xC3000000 | aci)
          ..rc(0);
      } else {
        d.bs(aci);
      }
    }

    void sizes() {
      d.bd(2); // DIMSCALE
      for (var i = 0; i < 8; i++) {
        d.bd(i < 4 ? 3.0 + i : 0); // DIMASZ to DIMEXE, DIMRND ... DIMTM
      }
    }

    void more() {
      d
        ..bd(5) // DIMTXT
        ..bd(0.09)
        ..bd(0) // DIMTSZ
        ..bd(25.4)
        ..bd(10) // DIMLFAC
        ..bd(0)
        ..bd(1)
        ..bd(0.5); // DIMGAP
    }

    if (version.isR13R14) {
      bits(11, {7}); // DIMTOFL
      d
        ..rc(2)
        ..rc(8); // DIMZIN
      bits(2);
      d
        ..rc(0)
        ..rc(0)
        ..rc(3); // DIMFIT
      bits(1);
      d
        ..rc(0)
        ..rc(0)
        ..rc(0)
        ..rc(1) // DIMTAD
        ..bs(2) // DIMUNIT
        ..bs(0)
        ..bs(1) // DIMDEC
        ..bs(1)
        ..bs(2)
        ..bs(2);
      sizes();
      more();
      o
        ..tv('<> mm')
        ..tv('')
        ..tv('B')
        ..tv('')
        ..tv('');
      cmc(0);
      cmc(0);
      cmc(1);
      add(o);
      return;
    }
    o
      ..tv('<> mm')
      ..tv('');
    sizes();
    if (version.isR2007Plus) {
      d
        ..bd(1)
        ..bd(1)
        ..bs(0);
      cmc(0);
    }
    bits(6);
    d
      ..bs(1) // DIMTAD
      ..bs(8) // DIMZIN
      ..bs(0);
    if (version.isR2007Plus) d.bs(0);
    more();
    d.bd(0);
    bits(1);
    d.bs(2);
    bits(4, {0}); // DIMTOFL
    cmc(0);
    cmc(0);
    cmc(1);
    for (final v in [0, 1, 1, 2, 2, 0, 0, 2, 44, 0, 0]) {
      d.bs(v); // DIMADEC to DIMJUST
    }
    bits(2);
    for (var i = 0; i < 4; i++) {
      d.bs(0);
    }
    bits(1);
    d.bs(3); // DIMATFIT
    if (version.isR2007Plus) bits(1);
    if (version.isR2010Plus) {
      bits(1);
      d.bd(1);
      o.tv('');
      d.bd(1);
      o.tv('');
    }
    d
      ..bs(25) // DIMLWD
      ..bs(-2 & 0xFFFF);
    o
      ..ref(0)
      ..ref(H.romans)
      ..ref(0)
      ..ref(H.blockB)
      ..ref(0)
      ..ref(0);
    add(o);
  }

  /// A dimension whose own fields [body] writes.
  ObjWriter dimension(
    int type,
    int handle,
    void Function(BitWriter d) body, {
    String text = '',
    int flags = 1,
    int block = 0x777,
    CadVec3 middle = const CadVec3(50, 60, 0),
  }) {
    final o = entity(type, handle);
    final d = o.d;
    if (version.isR2010Plus) d.rc(0);
    d
      ..bd3(CadVec3.unitZ)
      ..rd2(middle)
      ..bd(middle.z)
      ..rc(flags);
    o.tv(text);
    d
      ..bd(0.25)
      ..bd(-0.5)
      ..bd3(const CadVec3(1, 1, 1))
      ..bd(0);
    if (version.isR2000Plus) {
      d
        ..bs(5)
        ..bs(1)
        ..bd(1)
        ..bd(100);
    }
    if (version.isR2007Plus) {
      d
        ..bit(false)
        ..bit(false)
        ..bit(false);
    }
    d.rd2(CadVec3.zero);
    body(d);
    o
      ..ref(_style)
      ..ref(block);
    add(o);
    return o;
  }
}

const _a = CadVec3(1, 2, 0), _b = CadVec3(11, 2, 0), _c = CadVec3(11, 12, 0);
const _d = CadVec3(1, 12, 0);

ObjWriter _line(DwgVersion v, int handle) =>
    ObjWriter(v, DwgType.line, handle, isEntity: true)..entity(const Ent());

void main() {
  for (final v in DwgVersion.all) {
    group('${v.tag} dimensions', () {
      DwgBuild start() => DwgBuild(v)
        ..standardTables()
        ..dimStyle();

      test('of every kind, with their points', () {
        final b = start()
          ..dimension(
            DwgType.dimLinear,
            0x40,
            (d) => d
              ..bd3(_a)
              ..bd3(_b)
              ..bd3(_c)
              ..bd(0.75)
              ..bd(math.pi),
            text: '<> TYP',
          )
          ..dimension(
            DwgType.dimAligned,
            0x41,
            (d) => d
              ..bd3(_a)
              ..bd3(_c)
              ..bd3(_d)
              ..bd(0),
            flags: 0,
          )
          ..dimension(
            DwgType.dimOrdinate,
            0x42,
            (d) => d
              ..bd3(CadVec3.zero)
              ..bd3(_b)
              ..bd3(_c)
              ..rc(1),
          )
          ..dimension(
            DwgType.dimAng3pt,
            0x43,
            (d) => d
              ..bd3(const CadVec3(9, 9))
              ..bd3(_b)
              ..bd3(_d)
              ..bd3(_a),
          )
          ..dimension(
            DwgType.dimAng2ln,
            0x44,
            (d) => d
              ..rd2(const CadVec3(9, 9))
              ..bd3(_a)
              ..bd3(_b)
              ..bd3(_a)
              ..bd3(_d),
          )
          ..dimension(
            DwgType.dimRadius,
            0x45,
            (d) => d
              ..bd3(_a)
              ..bd3(_b)
              ..bd(4),
          )
          ..dimension(
            DwgType.dimDiameter,
            0x46,
            (d) => d
              ..bd3(_a)
              ..bd3(_b)
              ..bd(5),
          );
        final d = build(b);
        expect(d.diagnostics, isEmpty);
        final all = d.modelSpace.cast<CadDimension>();
        expect(
          [for (final e in all) e.kind],
          [
            CadDimensionKind.linear,
            CadDimensionKind.aligned,
            CadDimensionKind.ordinate,
            CadDimensionKind.angularPoints,
            CadDimensionKind.angularLines,
            CadDimensionKind.radius,
            CadDimensionKind.diameter,
          ],
        );
        final linear = all.first;
        expect(linear.points, [_a, _b, _c]);
        expect((linear.angle, linear.oblique), (math.pi, 0.75));
        expect((linear.textRotation, linear.horizontal), (0.25, 0.5));
        expect(linear.text, '<> TYP');
        expect(all[1].textPosition, const CadVec3(50, 60));
        expect(
          [for (final e in all) e.textMoved],
          [false, true, false, false, false, false, false],
        );
        expect(all[2].alongX, isTrue);
        expect(all[5].leaderLength, 4);
        // Without a block they are drawn from their points.
        final comma = v.isR13R14 ? '.' : ',';
        expect(
          [for (final e in all) e.label],
          [
            '100 mm TYP',
            '141${comma}4 mm',
            '106${comma}1 mm', // along the axis it is turned to
            startsWith('90'),
            startsWith('90'),
            'R100 mm',
            'Ø100 mm',
          ],
        );
        expect(all.every((e) => e.picture.isNotEmpty), isTrue);
      });

      test('their style', () {
        final b = start()
          ..dimension(
            DwgType.dimAligned,
            0x40,
            (d) => d
              ..bd3(_a)
              ..bd3(_b)
              ..bd3(_c)
              ..bd(0),
          );
        final d = build(b);
        final s = d.dimStyle('SITE')!;
        expect((d.modelSpace.single as CadDimension).style.values, s.values);
        expect((s.scale, s.arrowSize, s.textHeight, s.gap), (2, 3, 5, 0.5));
        expect(s.number(CadDimVar.extensionPast), 6);
        expect(s.number(CadDimVar.lengthFactor), 10);
        expect(s.flag(CadDimVar.textAbove), isTrue);
        expect(s.flag(CadDimVar.lineInside), isTrue);
        expect(s.color(CadDimVar.textColor), const CadIndexColor(1));
        expect(s.color(CadDimVar.lineColor), CadColor.byBlock);
        expect(s.arrowBlock(second: true), 'B');
        expect(s.integer(CadDimVar.fit), 3);
        if (!v.isR13R14) {
          expect(s.textStyle, 'Romans');
          expect(s.integer(CadDimVar.lineWeight), 25);
          expect(s.integer(CadDimVar.extensionWeight), -2);
        }
      });

      test('show what is in their block, which then goes', () {
        final b = start()
          ..blockHeader(H.dimBlock, '*D', anonymous: true)
          ..dimension(
            DwgType.dimAligned,
            0x40,
            (d) => d
              ..bd3(_a)
              ..bd3(_b)
              ..bd3(_c)
              ..bd(0),
            block: H.dimBlock,
          )
          // Too short for its points, but its block still shows it.
          ..dimension(DwgType.dimRadius, 0x41, (_) {}, block: H.dimBlock)
          ..add(
            ObjWriter(v, DwgType.point, 0x50, isEntity: true)
              ..entity(const Ent(entmode: 0, owner: H.dimBlock))
              ..d.bd3(const CadVec3(7, 8)),
          );
        final d = build(b);
        final all = d.modelSpace.whereType<CadDimension>().toList();
        expect(all, isNotEmpty);
        for (final e in all) {
          expect((e.picture.single as CadPoint).position, const CadVec3(7, 8));
        }
        expect(d.block('*D1'), isNull);
      });
    });
  }

  for (final v in DwgVersion.all.where((v) => v.isR2000Plus)) {
    test('${v.tag} dimensions follow the objects they are attached to', () {
      final b = DwgBuild(v)
        ..classes.add(const ClassDef(500, 'DIMASSOC'))
        ..standardTables()
        ..blockHeader(H.dimBlock, '*D', anonymous: true)
        ..add(_line(v, 0x51)..line(_a, _b))
        ..add(_line(v, 0x52)..line(_b, _c));
      for (final h in [0x40, 0x41, 0x42]) {
        b.dimension(
          DwgType.dimAligned,
          h,
          (d) => d
            ..bd3(_a)
            ..bd3(_c)
            // Where its line goes, which is on both lines.
            ..bd3(_b)
            ..bd(0),
          block: h == 0x40 ? H.dimBlock : 0x777,
        );
      }
      b.add(
        ObjWriter(v, DwgType.point, 0x50, isEntity: true)
          ..entity(const Ent(entmode: 0, owner: H.dimBlock))
          ..d.bd3(const CadVec3(7, 8)),
      );
      void attach(int handle, List<int> refs) {
        final o = b.obj(500, handle)..object(owner: 1);
        refs.forEach(o.ref);
        b.add(o);
      }

      attach(0x60, [0x40, 0x51, 0x52]);
      attach(0x61, [0x41, 0x999]); // to an object that is gone
      attach(0x62, [0x51]); // to no dimension
      final d = build(b);
      expect(d.diagnostics, isEmpty);
      final lines = d.modelSpace.whereType<CadLine>().toList();
      final [on, off, never] = d.modelSpace.whereType<CadDimension>().toList();
      expect(
        [for (final l in on.links) l?.object],
        [same(lines[0]), same(lines[1]), isNull],
      );
      expect(
        [for (final l in on.links) l?.at],
        [CadLinkPoint.start, CadLinkPoint.end, null],
      );
      expect((on.picture.single as CadPoint).position, const CadVec3(7, 8));
      expect(off.links, isEmpty);
      expect(never.links, isEmpty);
    });
  }

  test('one with neither block nor fields is counted', () {
    final b = DwgBuild(DwgVersion.r2018)..standardTables();
    b.add(
      b.entity(DwgType.dimRadius, 0x80)
        ..ref(0x99)
        ..ref(0x777),
    );
    expect(
      build(b).diagnostics.join(),
      contains('entity types not drawn yet: DIMENSION_RADIUS x1'),
    );
  });
}
