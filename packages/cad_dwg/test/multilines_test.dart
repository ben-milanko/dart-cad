// Wipeouts, multilines, construction lines, tolerances and the draw order.
import 'dart:math' as math;

import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart';
import 'package:cad_dwg/src/objects.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';

CadDrawing _build(DwgBuild b) => DwgDrawingBuilder(b.toFile()).build();

const _mlStyle = 0x90, _center = 0x91, _ltypes = 0x92, _dimStyle = 0x93;
const _wipeout = 500, _frames = 501, _sortEnts = 502;
const _x = CadVec3(1, 0), _y = CadVec3(0, 1);

extension on ObjWriter {
  void color(int aci) {
    if (version.isR2004Plus) {
      d
        ..bs(0)
        ..bl(aci == 0 ? 0xC1000000 : 0xC3000000 | aci)
        ..rc(0);
    } else {
      d.bs(aci);
    }
  }
}

extension on DwgBuild {
  void classTypes() => classes.addAll(const [
    ClassDef(_wipeout, 'WIPEOUT', isEntity: true),
    ClassDef(_frames, 'WIPEOUTVARIABLES'),
    ClassDef(_sortEnts, 'SORTENTSTABLE'),
  ]);

  /// A filled style with joints, a line cap and inner arcs at the start, a
  /// round one at the end, a ByBlock element and one in Center.
  void mlineStyle() {
    ltype(_center, 'Center', [1, -1]);
    final order = obj(DwgType.ltypeControl, _ltypes)..object();
    order.d.bl(2);
    order
      ..ref(H.dashed)
      ..ref(_center);
    add(order);
    final o = obj(DwgType.mlineStyle, _mlStyle)..object();
    o
      ..tv('WALL')
      ..tv('outer wall');
    o.d.bs(1 | 2 | 16 | 64 | 512);
    o.color(8);
    o.d
      ..bd(math.pi / 2)
      ..bd(math.pi / 4)
      ..rc(3);
    for (final (offset, aci, index, handle) in [
      (1.0, 1, 1, _center),
      (0.0, 0, 0x7FFE, 0),
      (-1.0, 3, 0x7FFF, 0),
    ]) {
      o.d.bd(offset);
      o.color(aci);
      version.isR2018Plus ? o.ref(handle) : o.d.bs(index);
    }
    add(o);
  }

  void mline(int handle, int style, {int flags = 1, int count = 2}) {
    final o = entity(DwgType.mline, handle);
    o.d
      ..bd(2)
      ..rc(1)
      ..bd3(CadVec3.zero)
      ..bd3(CadVec3.unitZ)
      ..bs(flags)
      ..rc(3)
      ..bs(count);
    for (var i = 0; i < 2; i++) {
      o.d
        ..bd3(CadVec3(i * 10, 0))
        ..bd3(_x)
        ..bd3(_y);
      for (final at in [2.0, 0.0, -2.0]) {
        o.d
          ..bs(2)
          ..bd(at)
          ..bd(0)
          ..bs(1)
          ..bd(7); // a cut in the fill
      }
    }
    o.ref(style);
    add(o);
  }

  /// A mask over (0, 0) to (10, 5).
  void wipeout(int handle, {bool clipped = true}) {
    final o = entity(_wipeout, handle);
    o.d
      ..bl(0)
      ..bd3(CadVec3.zero)
      ..bd3(const CadVec3(10, 0))
      ..bd3(const CadVec3(0, 5))
      ..rd2(const CadVec3(1, 1))
      ..bs(7)
      ..bit(clipped)
      ..rc(50)
      ..rc(50)
      ..rc(0);
    if (version.isR2010Plus) o.d.bit(false);
    const clip = [
      CadVec3(-0.5, 0.5),
      CadVec3(0.5, 0.5),
      CadVec3(-0.5, -0.5),
      CadVec3(-0.5, 0.5),
    ];
    o.d
      ..bs(2)
      ..bl(clip.length);
    clip.forEach(o.d.rd2);
    o
      ..ref(0) // no image definition
      ..ref(0);
    add(o);
  }
}

void main() {
  for (final v in [
    DwgVersion.r13,
    DwgVersion.r14,
    DwgVersion.r2000,
    DwgVersion.r2004,
    DwgVersion.r2007,
    DwgVersion.r2010,
    DwgVersion.r2013,
    DwgVersion.r2018,
  ]) {
    group('$v:', () {
      test('rays and construction lines', () {
        final b = DwgBuild(v)..standardTables();
        for (final (type, handle) in [
          (DwgType.ray, 0x40),
          (DwgType.xline, 0x41),
        ]) {
          final o = b.entity(type, handle);
          o.d
            ..bd3(const CadVec3(1, 2, 3))
            ..bd3(_y);
          b.add(o);
        }
        final [ray, line] = _build(b).modelSpace.cast<CadRay>();
        expect((ray.start, ray.direction), (const CadVec3(1, 2, 3), _y));
        expect((ray.bothWays, line.bothWays), (false, true));
      });

      test('multilines with their style', () {
        final b = DwgBuild(v)
          ..standardTables()
          ..mlineStyle()
          ..mline(0x40, _mlStyle)
          ..mline(0x41, _mlStyle, flags: 3 | 4 | 8)
          ..mline(0x42, H.layer0);
        final d = _build(b);
        expect(d.diagnostics, isEmpty);
        final [m, closed, plain] = d.modelSpace.cast<CadMLine>();
        expect((m.scale, m.justification), (2, 1));
        expect((m.closed, m.startCap, m.endCap), (false, true, true));
        expect(
          (closed.closed, closed.startCap, closed.endCap),
          (true, false, false),
        );
        expect(m.vertices.last.point, const CadVec3(10, 0));
        expect(m.vertices.last.params, [
          [2, 0],
          [0, 0],
          [-2, 0],
        ]);
        final s = m.style;
        expect((s.name, s.description), ('WALL', 'outer wall'));
        expect(
          s.flags,
          CadMLineStyle.filled |
              CadMLineStyle.joints |
              CadMLineStyle.startLine |
              CadMLineStyle.startInnerArcs |
              CadMLineStyle.endArc,
        );
        expect(s.fillColor, const CadIndexColor(8));
        expect((s.startAngle, s.endAngle), (math.pi / 2, math.pi / 4));
        expect(
          [for (final e in s.elements) e.color],
          [const CadIndexColor(1), CadColor.byBlock, const CadIndexColor(3)],
        );
        expect(s.elements.first.linetype.name, 'Center');
        // The same style is read once.
        expect(closed.style, same(s));
        expect(plain.style.name, 'Standard');
        // Two lines, a fill, and a cap at each end.
        expect(m.toEntities().whereType<CadSolid>(), hasLength(1));
      });

      test('tolerances', () {
        final b = DwgBuild(v)..standardTables();
        final o = b.entity(DwgType.tolerance, 0x40);
        if (v.isR13R14) {
          o.d
            ..bs(0)
            ..bd(3)
            ..bd(1);
        }
        o.d
          ..bd3(const CadVec3(5, 6))
          ..bd3(_y)
          ..bd3(CadVec3.unitZ);
        o
          ..tv(r'{\Fgdt;j}%%v0.1')
          ..ref(_dimStyle);
        b.add(o);
        final t = _build(b).modelSpace.single as CadTolerance;
        expect(t.text, r'{\Fgdt;j}%%v0.1');
        expect((t.position, t.xAxis), (const CadVec3(5, 6), _y));
        expect((t.textHeight, t.gap), (0.18, 0.09));
      });

      test('damaged counts are refused', () {
        final b = DwgBuild(v)
          ..standardTables()
          ..mline(0x40, H.layer0, count: 0x7000);
        final d = _build(b);
        expect(d.modelSpace, isEmpty);
        expect(d.diagnostics.join('\n'), contains('MLINE x1'));
      });
    });
  }

  for (final v in [DwgVersion.r2000, DwgVersion.r2007, DwgVersion.r2018]) {
    group('$v:', () {
      List<CadEntity> masked({bool? frames, bool clipped = true}) {
        final b = DwgBuild(v)
          ..standardTables()
          ..classTypes()
          ..wipeout(0x40, clipped: clipped);
        if (frames != null) {
          b.add(
            b.obj(_frames, 0x50)
              ..object()
              ..d.bs(frames ? 1 : 0),
          );
        }
        final d = _build(b);
        expect(d.diagnostics, isEmpty);
        return d.modelSpace;
      }

      test('wipeouts', () {
        final w = masked().single as CadWipeout;
        expect(w.frame, isTrue);
        expect(w.boundary, const [
          CadVec3(0, 0),
          CadVec3(10, 0),
          CadVec3(0, 5),
        ]);
        expect((masked(frames: false).single as CadWipeout).frame, isFalse);
        expect((masked(frames: true).single as CadWipeout).frame, isTrue);
        expect(
          (masked(clipped: false).single as CadWipeout).boundary,
          hasLength(4),
        );
      });

      /// Three points drawn in the order [table] gives, as their x.
      List<double> order(void Function(ObjWriter table) table) {
        final b = DwgBuild(v)
          ..standardTables(modelOwned: [0x40, 0x41, 0x42])
          ..classTypes();
        for (var i = 0; i < 3; i++) {
          final o = b.entity(DwgType.point, 0x40 + i);
          o.d
            ..bd(i.toDouble())
            ..bd(0)
            ..bd(0);
          o
            ..bt(0)
            ..be(CadVec3.unitZ);
          o.d.bd(0);
          b.add(o);
        }
        final o = b.obj(_sortEnts, 0x50)..object();
        table(o);
        b.add(o);
        return [
          for (final e in _build(b).modelSpace.cast<CadPoint>()) e.position.x,
        ];
      }

      test('the draw order', () {
        // The first and the last swapped, and an entity that is gone.
        expect(
          order(
            (o) => o
              ..d.bl(3)
              ..d.handle(0, 0x42)
              ..d.handle(0, 0x40)
              ..d.handle(0, 0x01)
              ..ref(H.model)
              ..ref(0x40)
              ..ref(0x42)
              ..ref(0x777),
          ),
          [2, 1, 0],
        );
        // One that names nothing that is there.
        expect(
          order(
            (o) => o
              ..d.bl(1)
              ..d.handle(0, 0x01)
              ..ref(H.model)
              ..ref(0x777),
          ),
          [0, 1, 2],
        );
      });
    });
  }
}
