import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_dwg/src/bit_reader.dart';
import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/dwg_reader.dart';
import 'package:cad_dwg/src/objects.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';

CadDrawing build(DwgBuild b) => DwgDrawingBuilder(b.toFile()).build();

T only<T>(List<CadEntity> es) => es.whereType<T>().single;

List<String> messages(CadDrawing d) => [
  for (final m in d.diagnostics) m.message,
];

void main() {
  for (final v in DwgVersion.all) {
    group('$v', () {
      test('tables: layers, linetypes, styles, blocks, layouts', () {
        final b = DwgBuild(v)..standardTables();
        b.layout(H.layoutObj, 'Sheet 1', 1, H.paper);
        b.layout(0x18, 'Model', 0, H.model);
        final d = build(b);

        expect(d.version, v.tag);
        expect(d.layers.keys, containsAll(['0', 'Walls']));
        final walls = d.layers['Walls']!;
        expect(walls.linetype, 'DASHED');
        expect(walls.frozen, isTrue);
        expect(walls.locked, isTrue);
        expect(walls.color, const CadIndexColor(3));
        if (v.isR2000Plus) {
          expect(walls.plottable, isTrue);
          expect(walls.lineweight, 18);
        }
        expect(d.layers['0']!.linetype, 'Continuous');
        expect(d.linetypes['DASHED']!.pattern, [0.5, -0.25]);
        expect(d.linetypes['DASHED']!.description, 'DASHED ---');
        expect(d.textStyles['Standard']!.height, 2.5);
        expect(d.textStyles['Romans']!.widthFactor, 1);
        expect(d.textStyles['Romans']!.font, 'romans.shx');
        expect(d.blocks['B']!.basePoint, const CadVec3(1, 2, 3));
        expect(d.blocks.containsKey('*Paper_Space'), isTrue);
        expect(d.layouts.map((l) => l.name), ['Sheet 1']);
        expect(d.layouts.single.block, '*Paper_Space');
        expect(d.diagnostics, isEmpty);
      });

      test('every drawn entity type decodes', () {
        final b = DwgBuild(v)..standardTables();
        var hd = 0x40;
        // LINE in 3D, with linetype by handle.
        b.add(
          b.entity(
            DwgType.line,
            hd++,
            const Ent(layer: H.walls, ltypeFlags: 3, ltype: H.dashed),
          )..line(const CadVec3(1, 2, 3), const CadVec3(4, 5, 6)),
        );
        // LINE flat, linetype by block / continuous.
        b.add(
          b.entity(DwgType.line, hd++, Ent(ltypeFlags: v.isR13R14 ? 0 : 1))
            ..line(const CadVec3(1, 2), const CadVec3(1, 7)),
        );
        b.add(
          b.entity(DwgType.circle, hd++, Ent(ltypeFlags: v.isR13R14 ? 0 : 2))
            ..d.bd3(const CadVec3(5, 5))
            ..d.bd(2)
            ..bt(0.5)
            ..be(const CadVec3(0, 0, -1)),
        );
        b.add(
          b.entity(DwgType.arc, hd++)
            ..d.bd3(const CadVec3(1, 1))
            ..d.bd(3)
            ..bt(0)
            ..be(CadVec3.unitZ)
            ..d.bd(0.25)
            ..d.bd(1.5),
        );
        b.add(b.entity(DwgType.point, hd++)..d.bd3(const CadVec3(9, 8, 7)));
        b.add(
          b.entity(DwgType.ellipse, hd++)
            ..d.bd3(const CadVec3(0, 0))
            ..d.bd3(const CadVec3(4, 0))
            ..d.bd3(CadVec3.unitZ)
            ..d.bd(0.5)
            ..d.bd(0)
            ..d.bd(math.pi),
        );
        for (final t in [DwgType.solid, DwgType.trace]) {
          final o = b.entity(t, hd++)
            ..bt(0)
            ..d.bd(2);
          for (var i = 0; i < 4; i++) {
            o.d.rd2(CadVec3(i.toDouble(), i * 2.0));
          }
          o.be(CadVec3.unitZ);
          b.add(o);
        }
        b.add(
          b.entity(DwgType.text, hd++)
            ..text('Hello', align: const CadVec3(5, 6), style: H.romans),
        );
        final mo = b.entity(DwgType.mtext, hd++)
          ..d.bd3(const CadVec3(1, 1))
          ..d.bd3(CadVec3.unitZ)
          ..d.bd3(const CadVec3(1, 0))
          ..d.bd(30);
        if (v.isR2007Plus) mo.d.bd(5);
        b.add(
          mo
            ..d.bd(2)
            ..d.bs(5)
            ..d.bs(1)
            ..d.bd(1)
            ..d.bd(0)
            ..tv(r'Multi\Pline')
            ..ref(H.standard),
        );
        b.add(
          b.entity(DwgType.viewport, hd++, const Ent(entmode: 1))
            ..d.bd3(const CadVec3(100, 100))
            ..d.bd(50)
            ..d.bd(40)
            ..vpTail(v),
        );
        b.add(
          b.entity(DwgType.lwpolyline, hd++)..lwpolyline(
            [(0, 0), (10, 0), (10, 10)],
            flag: 512 | 16 | 32 | 4 | 8 | 2 | 1 | 1024,
            constWidth: 0.5,
            elevation: 3,
            bulges: [0.5, 0, 0],
            ids: [1, 2, 3],
            widths: [(0.1, 0.2)],
          ),
        );
        final d = build(b);
        expect(d.diagnostics, isEmpty, reason: messages(d).join('\n'));
        final ms = d.modelSpace;

        final lines = ms.whereType<CadLine>().toList();
        expect(lines, hasLength(2));
        if (v.isR13R14) {
          expect(lines[0].start, const CadVec3(1, 2, 3));
        } else {
          expect(lines[0].end, const CadVec3(4, 5, 6));
        }
        expect(lines[0].props.layer, 'Walls');
        expect(lines[0].props.linetype.name, 'DASHED');
        expect(lines[1].end, const CadVec3(1, 7));
        if (!v.isR13R14) expect(lines[1].props.linetype.isByBlock, isTrue);

        final circle = only<CadCircle>(ms);
        expect(circle.radius, 2);
        expect(circle.normal, const CadVec3(0, 0, -1));
        if (!v.isR13R14) expect(circle.props.linetype.name, 'Continuous');
        expect(only<CadArc>(ms).endAngle, 1.5);
        expect(only<CadPoint>(ms).position, const CadVec3(9, 8, 7));
        expect(only<CadEllipse>(ms).ratio, 0.5);
        final solids = ms.whereType<CadSolid>().toList();
        expect(solids, hasLength(2));
        expect(solids[0].corners[3], const CadVec3(3, 6, 2));

        final text = only<CadText>(ms);
        expect(text.text, 'Hello');
        expect(text.style, 'Romans');
        expect(text.height, 2.5);
        expect(text.hAlign, CadTextHAlign.center);
        expect(text.vAlign, CadTextVAlign.middle);
        expect(text.alignPoint!.x, 5);
        expect(text.position.z, 0.5);

        final mt = only<CadMText>(ms);
        expect(mt.text, r'Multi\Pline');
        expect(mt.attachment, 5);
        expect(mt.width, 30);

        final vp = d.blocks['*Paper_Space']!.entities.single as CadViewport;
        expect(vp.width, 50);
        if (v.isR2000Plus) {
          expect(vp.viewHeight, 25);
          expect(vp.viewCenter, const CadVec3(7, 8));
          expect(vp.frozenLayers, ['Walls']);
          expect((vp.on, vp.locked), (false, true));
        } else {
          expect(vp.viewHeight, 40);
        }

        final pl = only<CadPolyline>(ms);
        expect(pl.closed, isTrue);
        expect(pl.vertices.map((p) => p.x), [0, 10, 10]);
        expect(pl.vertices.first.bulge, 0.5);
        expect(pl.vertices.first.startWidth, 0.1);
        expect(pl.vertices.last.startWidth, 0.5);
        expect(pl.elevation, 3);
        expect(pl.normal, const CadVec3(0, 0, -1));
      });

      test('layers that a viewport shows in its own way', () {
        if (!v.isR2000Plus) return;
        final b = DwgBuild(v)..standardTables();
        const dict = 0x70;
        b.layer(0x12, 'Doors', dictionary: dict);
        // One whose dictionary is something else, and one without any.
        b.layer(0x13, 'Odd', dictionary: 0x7A);
        b.layer(0x18, 'Lost', dictionary: 0x7F);
        b.dictionary(dict, 0x12, {
          'ADSK_XREC_LAYER_ALPHA_OVR': 0x71,
          'ADSK_XREC_LAYER_COLOR_OVR': 0x72,
          'ADSK_XREC_LAYER_LINETYPE_OVR': 0x73,
          'ADSK_XREC_LAYER_LINEWT_OVR': 0x74,
          'OTHER': 0x75,
          'NOT_THERE': 0x76,
        });
        void record(int handle, void Function(ObjWriter o) groups) {
          final body = ObjWriter(v, 0, 0, isEntity: false);
          final before = body.d.length;
          groups(body);
          final bytes = (body.d.length - before) ~/ 8;
          final o = b.obj(DwgType.xrecord, handle)
            ..object(owner: dict, reactors: [dict]);
          o.d.bl(bytes);
          groups(o);
          o.d.bs(1);
          b.add(o);
        }

        void group(ObjWriter o, String name, int code, void Function() value) {
          for (final view in [0x61, 0x62]) {
            o
              ..xText(102, '{ADSK_LYR_${name}_OVERRIDE')
              ..xHandle(335, view)
              ..d.rs(code);
            value();
            o.xText(102, '}');
          }
        }

        record(0x71, (o) => group(o, 'ALPHA', 440, () => o.d.rl(0x020000E5)));
        record(0x72, (o) {
          group(o, 'COLOR', 420, () => o.d.rl(0xC30000FB));
          // By block is no colour for a layer.
          o
            ..xHandle(335, 0x62)
            ..d.rs(420)
            ..d.rl(0xC1000000);
        });
        record(0x73, (o) {
          group(o, 'LINETYPE', 343, () {
            o.d
              ..rl(H.dashed)
              ..rl(0);
          });
        });
        record(0x74, (o) => group(o, 'LINEWT', 91, () => o.d.rl(13)));
        record(0x75, (o) {
          o.d
            ..rs(420)
            ..rl(0xC3000001)
            ..rs(70)
            ..rs(1);
        });
        for (final h in [0x61, 0x62]) {
          b.add(
            b.entity(DwgType.viewport, h, const Ent(entmode: 1))
              ..d.bd3(const CadVec3(100, 100))
              ..d.bd(50)
              ..d.bd(50)
              ..vpTail(v),
          );
        }
        final d = build(b);
        expect(d.diagnostics, isEmpty, reason: messages(d).join('\n'));
        final views = d.blocks['*Paper_Space']!.entities.cast<CadViewport>();
        expect(views, hasLength(2));
        for (final view in views) {
          final look = view.layerLooks['Doors']!;
          expect(view.layerLooks, hasLength(1));
          expect(look.color, const CadIndexColor(251));
          expect(look.linetype, 'DASHED');
          expect(look.lineweight, 13);
          expect(look.opacity, 0xE5);
        }
      });

      test('viewports cut to an object', () {
        if (!v.isR2000Plus) return;
        final b = DwgBuild(v)..standardTables();
        const paper = Ent(entmode: 1);
        void view(int handle, int shape) => b.add(
          b.entity(DwgType.viewport, handle, paper)
            ..d.bd3(const CadVec3(100, 100))
            ..d.bd(50)
            ..d.bd(50)
            ..vpTail(v, status: 0x10000, shape: shape),
        );
        void circle(int handle, double radius) => b.add(
          b.entity(DwgType.circle, handle, paper)
            ..d.bd3(const CadVec3(100, 100))
            ..d.bd(radius)
            ..bt(0)
            ..be(CadVec3.unitZ),
        );
        circle(0x60, 25);
        view(0x61, 0x60);
        // One object can't be the edge of two, nor can one that isn't there
        // or encloses nothing.
        view(0x62, 0x60);
        view(0x63, 0x70);
        b.add(
          b.entity(DwgType.point, 0x64, paper)
            ..d.bd3(CadVec3.zero)
            ..bt(0)
            ..be(CadVec3.unitZ)
            ..d.bd(0),
        );
        view(0x65, 0x64);
        final d = build(b);
        expect(d.diagnostics, isEmpty, reason: messages(d).join('\n'));
        final es = d.blocks['*Paper_Space']!.entities;
        expect(es.whereType<CadCircle>(), isEmpty);
        expect(es.whereType<CadPoint>(), hasLength(1));
        final views = es.whereType<CadViewport>().toList();
        expect(
          [for (final v in views) (v.boundary as CadCircle?)?.radius],
          [25, null, null, null],
        );
      });

      test('inserts, attributes, minsert arrays and block contents', () {
        final b = DwgBuild(v)
          ..standardTables()
          ..blockHeader(H.anon, '*U', anonymous: true)
          ..blockHeader(H.anon2, '*U', anonymous: true)
          ..blockHeader(0x30, 'B') // duplicate name gets numbered
          ..blockHeader(0x31, '', anonymous: true)
          ..blockHeader(0x32, 'XR', xref: true, xrefPath: 'other.dwg')
          ..blockHeader(0x33, 'OV', overlaid: true);
        // An entity inside block B.
        b.add(
          b.entity(DwgType.circle, 0x40, const Ent(entmode: 0, owner: H.blockB))
            ..d.bd3(CadVec3.zero)
            ..d.bd(1)
            ..bt(0)
            ..be(CadVec3.unitZ),
        );
        // INSERT with two attributes (one invisible) and a SEQEND.
        b.add(
          b.entity(DwgType.insert, 0x41)
            ..insert(scale: const CadVec3(2, 3, 4), hasAttribs: true),
        );
        b.add(
          b.entity(DwgType.attrib, 0x42, const Ent(entmode: 0, owner: 0x41))
            ..text('VAL', flags: 0xFF)
            ..attribTail(),
        );
        b.add(
          b.entity(DwgType.attrib, 0x43, const Ent(entmode: 0, owner: 0x41))
            ..text('HIDDEN')
            ..attribTail(invisible: true),
        );
        b.add(
          b.entity(DwgType.seqend, 0x44, const Ent(entmode: 0, owner: 0x41)),
        );
        b.add(
          b.entity(DwgType.minsert, 0x45)
            ..insert(scale: const CadVec3(2, 2, 2), array: (3, 2, 5.0, 6.0)),
        );
        b.add(
          b.entity(DwgType.insert, 0x46)..insert(scale: const CadVec3(1, 2, 3)),
        );
        b.add(b.entity(DwgType.insert, 0x47)..insert(scaleCode: 3));
        // INSERT of an unknown block draws nothing.
        b.add(b.entity(DwgType.insert, 0x48)..insert(block: 0x777));
        b.add(
          b.entity(DwgType.attdef, 0x53, const Ent(entmode: 0, owner: H.blockB))
            ..text('DEFAULT')
            ..attdefTail('Which?'),
        );
        for (final t in [DwgType.block, DwgType.endblk]) {
          b.add(b.entity(t, 0x50 + t, const Ent(entmode: 0, owner: H.blockB)));
        }
        final d = build(b);
        expect(d.diagnostics, isEmpty, reason: messages(d).join('\n'));

        expect(
          d.blocks.keys,
          containsAll(['B', '*U1', '*U2', 'B1', '*U3', 'XR', 'OV']),
        );
        expect(d.blocks['XR']!.isXref, isTrue);
        expect(d.blocks['XR']!.xrefPath, 'other.dwg');
        expect(d.blocks['XR']!.isOverlay, isFalse);
        expect(d.blocks['OV']!.isXref, isTrue);
        expect(d.blocks['OV']!.isOverlay, isTrue);
        final [circle, definition] = d.blocks['B']!.entities;
        expect(circle, isA<CadCircle>());
        final def = definition as CadAttributeDefinition;
        expect((def.tag, def.text, def.prompt), ('TAG', 'DEFAULT', 'Which?'));

        final inserts = d.modelSpace.whereType<CadInsert>().toList();
        expect(inserts, hasLength(4));
        final i0 = inserts[0];
        expect(i0.block, 'B');
        expect(i0.position, const CadVec3(10, 20, 0));
        expect(i0.rotation, 0.5);
        expect(i0.scale, const CadVec3(2, 3, 4));
        expect(i0.shownAttributes.map((t) => t.text), ['VAL']);
        final hidden = i0.attributes[1] as CadAttribute;
        expect(
          (hidden.text, hidden.tag, hidden.hidden),
          ('HIDDEN', 'TAG', true),
        );
        final a = i0.attributes.first as CadAttribute;
        expect((a.tag, a.hidden), ('TAG', false));
        // R2000+ flags 0xFF: no elevation, rotation or width stored.
        expect(a.position.z, v.isR13R14 ? 0.5 : 0);
        expect(a.rotation, v.isR13R14 ? 0.3 : 0);
        expect(a.widthFactor, v.isR13R14 ? 0.8 : 1);
        final mi = inserts[1];
        expect(mi.scale, const CadVec3(2, 2, 2));
        expect(mi.columns, 3);
        expect(mi.rows, 2);
        expect(mi.columnSpacing, 5);
        expect(mi.rowSpacing, 6);
        expect(inserts[2].scale, const CadVec3(1, 2, 3));
        expect(inserts[3].scale, const CadVec3(1, 1, 1));
      });

      test('old-style polylines, vertices, faces and meshes', () {
        final b = DwgBuild(v)..standardTables();
        void vertex2d(int h, int owner, double x, {int flags = 0}) {
          final o = b.entity(
            DwgType.vertex2d,
            h,
            Ent(entmode: 0, owner: owner),
          );
          o.d.rc(flags);
          o.d.bd3(CadVec3(x, x * 2));
          if (x == 1) {
            o.d.bd(-0.5); // negative: both widths
          } else {
            o.d.bd(0);
            o.d.bd(0);
          }
          o.d.bd(x == 2 ? 0.25 : 0);
          b.add(o);
        }

        void vertex3d(int type, int h, int owner, CadVec3 p, {int flags = 0}) {
          final o = b.entity(type, h, Ent(entmode: 0, owner: owner));
          o.d.rc(flags);
          o.d.bd3(p);
          b.add(o);
        }

        // POLYLINE_2D, closed, with a spline frame vertex that is skipped.
        b.add(
          b.entity(DwgType.polyline2d, 0x40)
            ..d.bs(1)
            ..d.bs(0)
            ..d.bd(0.3)
            ..d.bd(0.4)
            ..bt(0)
            ..d.bd(7)
            ..be(CadVec3.unitZ),
        );
        vertex2d(0x41, 0x40, 1);
        vertex2d(0x42, 0x40, 2);
        vertex2d(0x43, 0x40, 3, flags: 16);
        b.add(
          b.entity(DwgType.seqend, 0x44, const Ent(entmode: 0, owner: 0x40)),
        );

        // Splined POLYLINE_2D keeps only flag-8 vertices.
        b.add(
          b.entity(DwgType.polyline2d, 0x45)
            ..d.bs(4)
            ..d.bs(6)
            ..d.bd(0)
            ..d.bd(0)
            ..bt(0)
            ..d.bd(0)
            ..be(CadVec3.unitZ),
        );
        vertex2d(0x46, 0x45, 4, flags: 8);
        vertex2d(0x47, 0x45, 5);

        // POLYLINE_3D.
        b.add(
          b.entity(DwgType.polyline3d, 0x48)
            ..d.rc(0)
            ..d.rc(1),
        );
        vertex3d(DwgType.vertex3d, 0x49, 0x48, const CadVec3(1, 2, 3));
        vertex3d(DwgType.vertex3d, 0x4A, 0x48, const CadVec3(4, 5, 6));
        // Splined POLYLINE_3D.
        b.add(
          b.entity(DwgType.polyline3d, 0x4B)
            ..d.rc(1)
            ..d.rc(0),
        );
        vertex3d(
          DwgType.vertex3d,
          0x4C,
          0x4B,
          const CadVec3(1, 1, 1),
          flags: 8,
        );
        vertex3d(DwgType.vertex3d, 0x4D, 0x4B, const CadVec3(2, 2, 2));

        // POLYLINE_PFACE: 4 vertices, a quad with a hidden edge, a
        // triangle, a degenerate face and one with a bad index.
        b.add(b.entity(DwgType.polylinePface, 0x50));
        for (var i = 0; i < 4; i++) {
          vertex3d(
            DwgType.vertexPface,
            0x51 + i,
            0x50,
            CadVec3(i.toDouble(), 0),
          );
        }
        void face(int h, List<int> idx) {
          final o = b.entity(
            DwgType.vertexPfaceFace,
            h,
            const Ent(entmode: 0, owner: 0x50),
          );
          idx.forEach(o.d.bs);
          b.add(o);
        }

        face(0x55, [1, -2, 3, 4]);
        face(0x56, [1, 2, 3, 0]);
        face(0x57, [1, 2, 0, 0]);
        face(0x58, [1, 2, 9, 0]);

        // POLYLINE_MESH 2x2, closed in both directions.
        b.add(
          b.entity(DwgType.polylineMesh, 0x60)
            ..d.bs(1 | 32)
            ..d.bs(0)
            ..d.bs(2)
            ..d.bs(2),
        );
        for (var i = 0; i < 4; i++) {
          vertex3d(
            DwgType.vertexMesh,
            0x61 + i,
            0x60,
            CadVec3(i.toDouble(), i.toDouble()),
          );
        }
        // A mesh with too few vertices draws nothing.
        b.add(
          b.entity(DwgType.polylineMesh, 0x70)
            ..d.bs(0)
            ..d.bs(0)
            ..d.bs(3)
            ..d.bs(3),
        );

        final d = build(b);
        expect(d.diagnostics, isEmpty, reason: messages(d).join('\n'));
        final pls = d.modelSpace.whereType<CadPolyline>().toList();
        // 2D, splined 2D, 3D, splined 3D, mesh 2 rows + 2 columns.
        expect(pls, hasLength(8));
        final p2 = pls[0];
        expect(p2.closed, isTrue);
        expect(p2.elevation, 7);
        expect(p2.vertices, hasLength(2));
        expect(p2.vertices[0].startWidth, 0.5);
        expect(p2.vertices[0].endWidth, 0.5);
        expect(p2.vertices[1].startWidth, 0.3);
        expect(p2.vertices[1].endWidth, 0.4);
        expect(p2.vertices[1].bulge, 0.25);
        expect(pls[1].vertices.single.x, 4);
        expect(pls[2].is3d, isTrue);
        expect(pls[2].closed, isTrue);
        expect(pls[2].vertices[1].z, 6);
        expect(pls[3].vertices.single.z, 1);
        expect(pls[4].closed, isTrue);
        expect(pls[4].vertices.map((p) => p.x), [0, 1]);
        expect(pls[6].vertices.map((p) => p.x), [0, 2]);

        final faces = d.modelSpace.whereType<CadFace>().toList();
        expect(faces, hasLength(2));
        expect(faces[0].hiddenEdges, 2);
        expect(faces[1].corners[3], faces[1].corners[2]);
      });

      test('splines in both scenarios', () {
        final b = DwgBuild(v)..standardTables();
        // Control points, weighted.
        final o = b.entity(DwgType.spline, 0x40);
        o.d.bl(1);
        if (v.isR2013Plus) {
          o.d.bl(0);
          o.d.bl(0);
        }
        o.d.bl(2);
        o.d.bit(true);
        o.d.bit(true);
        o.d.bit(false);
        o.d.bd(0);
        o.d.bd(0);
        o.d.bl(6);
        o.d.bl(3);
        o.d.bit(true);
        for (final k in [0.0, 0, 0, 1, 1, 1]) {
          o.d.bd(k.toDouble());
        }
        for (var i = 0; i < 3; i++) {
          o.d.bd3(CadVec3(i.toDouble(), 1));
          o.d.bd(i == 1 ? 2 : 1);
        }
        b.add(o);
        // Fit points.
        final f = b.entity(DwgType.spline, 0x41);
        f.d.bl(2);
        if (v.isR2013Plus) {
          f.d.bl(1 | 4);
          f.d.bl(1);
        }
        f.d.bl(3);
        f.d.bd(0.001);
        f.d.bd3(const CadVec3(1, 0));
        f.d.bd3(CadVec3.zero);
        f.d.bl(2);
        f.d.bd3(const CadVec3(0, 0));
        f.d.bd3(const CadVec3(5, 5));
        b.add(f);
        final d = build(b);
        expect(d.diagnostics, isEmpty, reason: messages(d).join('\n'));
        final s = d.modelSpace.whereType<CadSpline>().toList();
        expect(s[0].degree, 2);
        expect(s[0].closed, isTrue);
        expect(s[0].knots, hasLength(6));
        expect(s[0].weights, [1, 2, 1]);
        expect(s[1].fitPoints.last, const CadVec3(5, 5));
        expect(s[1].controlPoints, isEmpty);
        expect(s[1].startTangent, const CadVec3(1, 0));
        expect(s[1].endTangent, isNull);
        expect(s[1].closed, v.isR2013Plus);
        expect(
          s[1].spacing,
          v.isR2013Plus ? CadSplineSpacing.squareRoot : CadSplineSpacing.chord,
        );
      });

      test('hatches that follow objects', () {
        final b = DwgBuild(v)..standardTables();
        const corners = [(0.0, 0.0), (9.0, 0.0), (9.0, 9.0)];
        // A solid hatch of two loops, following [counts] objects each.
        void hatch(
          int handle,
          List<int> counts,
          List<int> follows, {
          bool associative = true,
          CadVec3 normal = CadVec3.unitZ,
          int seeds = 2,
        }) {
          final o = b.entity(DwgType.hatch, handle);
          final d = o.d;
          if (v.isR2004Plus) {
            for (var i = 0; i < 7; i++) {
              d.bl(0);
            }
            o.tv('');
          }
          d.bd(0);
          d.bd3(normal);
          o.tv('SOLID');
          d.bit(true);
          d.bit(associative);
          d.bl(counts.length);
          for (final n in counts) {
            d.bl(2);
            d.bit(false);
            d.bit(true);
            d.bl(corners.length);
            for (final (x, y) in corners) {
              d.rd2(CadVec3(x, y));
            }
            d.bl(n);
          }
          d.bs(0);
          d.bs(1);
          d.bl(seeds);
          d.rd2(const CadVec3(5, 1));
          d.rd2(const CadVec3(6, 1));
          follows.forEach(o.ref);
          b.add(o);
        }

        hatch(0x40, [2, 2], [0x43, 0x41, 0x43, 0x42]);
        for (final (i, (x, y)) in corners.indexed) {
          final (x1, y1) = corners[(i + 1) % 3];
          b.add(
            b.entity(DwgType.line, 0x41 + i)
              ..line(CadVec3(x, y), CadVec3(x1, y1)),
          );
        }
        // Nothing to follow, and one object that isn't there.
        hatch(0x44, [0], []);
        hatch(0x45, [2], [0x41, 0x99]);
        hatch(0x46, [1], [0x41], associative: false);
        hatch(0x47, [1], [0x41], normal: const CadVec3(0, 0, -1));
        // Counts that run past the end.
        hatch(0x48, [100000], [0x41]);
        hatch(0x49, [1], [0x41], seeds: 100000);

        final d = build(b);
        final [h, ...plain] = [...d.modelSpace.whereType<CadHatch>()];
        final lines = [...d.modelSpace.whereType<CadLine>()];
        expect(h.boundary, [same(lines[2]), same(lines[0]), same(lines[1])]);
        expect(h.loopSources, [
          [0, 1],
          [0, 2],
        ]);
        expect(h.seed, const CadVec3(5, 1));
        expect(plain, hasLength(6));
        for (final p in plain) {
          expect(p.boundary, isEmpty);
          expect(p.loops.single, hasLength(3));
        }
        expect(d.diagnostics, isEmpty);
      });

      test('hatches: polyline and edge loops, pattern lines', () {
        final b = DwgBuild(v)..standardTables();
        final o = b.entity(DwgType.hatch, 0x40);
        final d = o.d;
        if (v.isR2004Plus) {
          d.bl(1);
          d.bl(0);
          d.bd(0);
          d.bd(0);
          d.bl(0);
          d.bd(0);
          d.bl(2);
          for (var i = 0; i < 2; i++) {
            d.bd(i.toDouble());
            d.bs(0);
            d.bl(0xFF0000);
            d.rc(0);
          }
          o.tv('LINEAR');
        }
        d.bd(1.5);
        d.bd3(CadVec3.unitZ);
        o.tv('ANSI31');
        d.bit(false);
        d.bit(true);
        d.bl(3);
        // Polyline loop with bulges.
        d.bl(2 | 4);
        d.bit(true);
        d.bit(true);
        d.bl(3);
        for (final (x, y) in [(0.0, 0.0), (10.0, 0.0), (10.0, 10.0)]) {
          d.rd2(CadVec3(x, y));
          d.bd(x == 10 && y == 0 ? 0.5 : 0);
        }
        d.bl(0);
        // Edge loop: line, CCW arc, CW ellipse arc, spline.
        d.bl(1);
        d.bl(5);
        d.rc(1);
        d.rd2(const CadVec3(0, 0));
        d.rd2(const CadVec3(10, 0));
        d.rc(2);
        d.rd2(const CadVec3(10, 5));
        d.bd(5);
        d.bd(-math.pi / 2);
        d.bd(math.pi / 2);
        d.bit(true);
        d.rc(3);
        d.rd2(const CadVec3(5, 10));
        d.rd2(const CadVec3(5, 0));
        d.bd(0.5);
        d.bd(0);
        d.bd(math.pi);
        d.bit(false);
        d.rc(4);
        d.bl(2);
        d.bit(true);
        d.bit(false);
        d.bl(6);
        d.bl(3);
        for (final k in [0.0, 0, 0, 1, 1, 1]) {
          d.bd(k.toDouble());
        }
        for (var i = 0; i < 3; i++) {
          d.rd2(CadVec3(0, 10 - i * 5.0));
          d.bd(1);
        }
        if (v.isR2010Plus) {
          d.bl(1);
          d.rd2(const CadVec3(0, 0));
          d.rd2(const CadVec3(0, 1));
          d.rd2(const CadVec3(0, 1));
        }
        // Spline with bad knot count: falls back to fit or control points.
        d.rc(4);
        d.bl(3);
        d.bit(false);
        d.bit(false);
        d.bl(1);
        d.bl(2);
        d.bd(0);
        d.rd2(const CadVec3(1, 1));
        d.rd2(const CadVec3(2, 2));
        if (v.isR2010Plus) d.bl(0);
        d.bl(1);
        // A loop with one full-circle arc edge, CW.
        d.bl(1);
        d.bl(1);
        d.rc(2);
        d.rd2(const CadVec3(0, 0));
        d.bd(1);
        d.bd(0);
        d.bd(4 * math.pi);
        d.bit(false);
        d.bl(0);
        // Style, pattern type, then the pattern definition.
        d.bs(0);
        d.bs(1);
        d.bd(math.pi / 4);
        d.bd(1);
        d.bit(false);
        d.bs(2);
        for (var i = 0; i < 2; i++) {
          d.bd(math.pi / 4);
          d.bd2(const CadVec3(0, 0));
          d.bd2(const CadVec3(-0.1, 0.1));
          d.bs(i);
          for (var k = 0; k < i; k++) {
            d.bd(0.5);
          }
        }
        d.bd(0.01); // pixel size
        b.add(o);

        // A solid hatch with an unknown edge type fails to decode.
        final bad = b.entity(DwgType.hatch, 0x41);
        if (v.isR2004Plus) {
          for (var i = 0; i < 6; i++) {
            bad.d.bl(0);
          }
          bad.d.bl(0);
          bad.tv('');
        }
        bad.d.bd(0);
        bad.d.bd3(CadVec3.unitZ);
        bad.tv('SOLID');
        bad.d.bit(true);
        bad.d.bit(false);
        bad.d.bl(1);
        bad.d.bl(0);
        bad.d.bl(1);
        bad.d.rc(9);
        b.add(bad);

        final dr = build(b);
        final h = only<CadHatch>(dr.modelSpace);
        expect(h.pattern, 'ANSI31');
        expect(h.solid, isFalse);
        expect(h.elevation, 1.5);
        expect(h.loops, hasLength(3));
        expect(h.loops[0][1].bulge, 0.5);
        expect(h.loops[1].first.x, 0);
        expect(h.loops[1].length, greaterThan(20));
        // A clockwise circle, as three arcs.
        expect(h.loops[2], hasLength(4));
        expect(h.loops[2].first.bulge, closeTo(-math.tan(math.pi / 6), 1e-9));
        expect(h.patternLines, hasLength(2));
        expect(h.patternLines[1].dashes, [0.5]);
        expect(h.patternLines[0].dashes, isEmpty);
        expect(
          messages(dr),
          contains(startsWith('objects that failed to decode: HATCH x1')),
        );
        expect(dr.omitted, containsPair('HATCH', 1));
        expect(messages(dr), contains(contains('unknown hatch edge type')));
      });

      test('3D faces', () {
        final b = DwgBuild(v)..standardTables();
        final o = b.entity(DwgType.face3d, 0x40);
        final pts = const [
          CadVec3(0, 0, 1),
          CadVec3(1, 0, 1),
          CadVec3(1, 1, 1),
          CadVec3(0, 1, 2),
        ];
        if (v.isR13R14) {
          pts.forEach(o.d.bd3);
          o.d.bs(5);
        } else {
          o.d.bit(false);
          o.d.bit(false);
          o.d.rd(0);
          o.d.rd(0);
          o.d.rd(1);
          for (var i = 1; i < 4; i++) {
            o.d.dd(pts[i].x, pts[i - 1].x);
            o.d.dd(pts[i].y, pts[i - 1].y);
            o.d.dd(pts[i].z, pts[i - 1].z);
          }
          o.d.bs(5);
        }
        b.add(o);
        if (!v.isR13R14) {
          final f = b.entity(DwgType.face3d, 0x41);
          f.d.bit(true);
          f.d.bit(true);
          f.d.rd(3);
          f.d.rd(4);
          for (var i = 0; i < 9; i++) {
            f.d.bb(0);
          }
          b.add(f);
        }
        final d = build(b);
        expect(d.diagnostics, isEmpty, reason: messages(d).join('\n'));
        final faces = d.modelSpace.whereType<CadFace>().toList();
        expect(faces[0].corners, pts);
        expect(faces[0].hiddenEdges, 5);
        if (!v.isR13R14) {
          expect(faces[1].corners.toSet(), {const CadVec3(3, 4)});
          expect(faces[1].hiddenEdges, 0);
        }
      });

      test('unsupported types are skipped and counted', () {
        final b = DwgBuild(v)..standardTables();
        b.add(b.entity(DwgType.shape, 0x81));
        b.add(b.entity(DwgType.shape, 0x82));
        b.add(b.entity(DwgType.region, 0x83));
        final d = build(b);
        expect(d.modelSpace, isEmpty);
        expect(d.omitted, containsPair('SHAPE', 2));
        expect(d.omitted, containsPair('REGION', 1));
        expect(
          messages(d),
          contains('entity types not drawn yet: SHAPE x2, REGION x1'),
        );
      });
    });
  }

  group('entity common data', () {
    test('colours, lineweight, invisibility, reactors, xdictionary', () {
      for (final v in DwgVersion.all) {
        final b = DwgBuild(v)..standardTables();
        if (v.isR2004Plus) {
          b.classes.add(const ClassDef(500, 'DBCOLOR'));
          b.add(
            b.obj(500, 0x88)
              ..object(owner: 1)
              ..d.bs(0)
              ..d.bl(0xC2123456)
              ..d.rc(3)
              ..tv('Name')
              ..tv('Book'),
          );
        }
        b.add(
          b.entity(
            DwgType.point,
            0x40,
            Ent(
              color: v.isR2004Plus ? 0 : 1,
              rgb: v.isR2004Plus ? 0xC2000000 : null,
              colorBook: v.isR2004Plus ? 0x88 : null,
              transparency: v.isR2004Plus ? 0x02000080 : null,
              reactors: const [0x90, 0x91],
              xdic: 0x92,
              invisible: true,
              lineweight: 9,
              ltScale: 2.5,
              plotStyle: 0x93,
              material: 0x94,
              visualStyles: const [true, false, true],
              links: (0x95, 0x96),
            ),
            true,
            const [9, 9, 9],
          )..d.bd3(CadVec3.zero),
        );
        final d = build(b);
        expect(d.diagnostics, isEmpty, reason: '$v ${messages(d)}');
        final p = d.modelSpace.single.props;
        expect(
          p.color,
          v.isR2004Plus ? const CadTrueColor(0x123456) : const CadIndexColor(1),
        );
        expect(p.visible, isFalse);
        expect(p.linetypeScale, 2.5);
        if (v.isR2000Plus) expect(p.lineweight, 35);
        expect(p.opacity, v.isR2004Plus ? 0x80 : CadOpacity.byLayer);
      }
    });

    test('a colour book that is missing leaves the colour ByLayer', () {
      final b = DwgBuild(DwgVersion.r2018)..standardTables();
      b.add(
        b.entity(DwgType.point, 0x40, const Ent(color: 0, colorBook: 0x88))
          ..d.bd3(CadVec3.zero),
      );
      expect(build(b).modelSpace.single.props.color, CadColor.byLayer);
    });

    test('opacity', () {
      expect(opacityFrom(0), CadOpacity.byLayer);
      expect(opacityFrom(0x01000000), CadOpacity.byBlock);
      expect(opacityFrom(0x02000026), 0x26);
    });

    test('opacity of a layer', () {
      final b = DwgBuild(DwgVersion.r2018)..standardTables();
      b
        ..layer(0x60, 'Faint', eed: [71, 0x40, 0, 0, 2])
        // Other data of the same size.
        ..layer(0x61, 'Number', eed: [71, 0x40, 0, 0, 0])
        ..layer(0x62, 'Other', eed: [70, 1, 0, 70, 1]);
      final d = build(b);
      expect(d.layers['Faint']!.opacity, 0x40);
      expect(d.layers['Number']!.opacity, CadOpacity.opaque);
      expect(d.layers['Other']!.opacity, CadOpacity.opaque);
    });

    test('typeface of a text style', () {
      const face = [71, 0x22, 0, 0, 3]; // bold and italic
      List<int> data(String name, DwgVersion version) => version.isR2007Plus
          ? [
              0,
              ...[name.length, 0],
              for (final c in name.codeUnits) ...[c, 0],
            ]
          : [0, name.length, 0, 30, ...name.codeUnits];
      for (final v in [DwgVersion.r2000, DwgVersion.r2018]) {
        final b = DwgBuild(v)..standardTables();
        b
          ..style(
            0x60,
            'A',
            font: 'a.ttf',
            eed: [...data('Corbel', v), ...face],
          )
          ..style(
            0x61,
            'B',
            font: 'b.shx',
            eed: [...data('Corbel', v), ...face],
          )
          ..style(0x62, 'C', font: 'c.ttf', eed: data('Corbel', v))
          ..style(0x63, 'D', font: 'd.ttf', eed: [...data('', v), ...face])
          ..style(0x64, 'E', font: 'e.ttf', eed: [0, 200]);
        final styles = build(b).textStyles;
        final a = styles['A']!;
        expect((a.typeface, a.bold, a.italic), ('Corbel', true, true));
        for (final n in ['B', 'C', 'D', 'E']) {
          final s = styles[n]!;
          expect((s.typeface, s.bold, s.italic), ('', false, false));
        }
      }
    });

    test('colour methods', () {
      expect(colorFrom(5, 0xC0000000), CadColor.byLayer);
      expect(colorFrom(5, 0xC1000000), CadColor.byBlock);
      expect(colorFrom(5, 0xC3000000), CadColor.byBlock);
      expect(colorFrom(5, 0xC3000004), const CadIndexColor(4));
      expect(colorFrom(5, 0), const CadIndexColor(5));
      expect(colorFrom(0, null), CadColor.byBlock);
      expect(colorFrom(256, null), CadColor.byLayer);
      expect(colorFrom(-3, null), const CadIndexColor(3));
    });

    test('lineweight indices', () {
      expect(lineweightFromIndex(0), 0);
      expect(lineweightFromIndex(23), 211);
      expect(lineweightFromIndex(29), CadLineweight.byLayer);
      expect(lineweightFromIndex(30), CadLineweight.byBlock);
      expect(lineweightFromIndex(31), CadLineweight.byDefault);
      expect(lineweightFromIndex(-1), CadLineweight.byDefault);
    });

    test('type names and entity classification', () {
      expect(DwgType.fixedName(DwgType.line), 'LINE');
      expect(DwgType.fixedName(0x99), isNull);
      expect(DwgType.isDimension(0x16), isTrue);
      expect(DwgType.isFixedEntity(9), isFalse);
      expect(DwgType.isFixedEntity(0x4A), isTrue);
      expect(DwgType.isFixedEntity(DwgType.layer), isFalse);
      final r = DwgObjectReader(DwgBuild(DwgVersion.r2000).toFile());
      expect(r.typeName(600), 'UNKNOWN_600');
      expect(r.isEntityType(600), isFalse);
      expect(r.canonicalType(600), 600);
    });
  });

  group('layer details', () {
    test('negative colour turns a layer off; true colour and names', () {
      for (final v in DwgVersion.all) {
        final b = DwgBuild(v)
          ..layer(0x10, 'Off', color: -5 & 0xFFFF, flags: 2)
          ..layer(
            0x11,
            'True',
            color: 1,
            rgb: v.isR2004Plus ? 0xC2FF8000 : null,
            colorNameFlags: v.isR2004Plus ? 3 : 0,
          )
          ..layer(0x12, 'ByLayer', color: 256);
        final d = build(b);
        expect(d.diagnostics, isEmpty, reason: '$v ${messages(d)}');
        expect(d.layers['Off']!.on, isFalse);
        expect(d.layers['Off']!.color, const CadIndexColor(5));
        expect(
          d.layers['True']!.color,
          v.isR2004Plus ? const CadTrueColor(0xFF8000) : const CadIndexColor(1),
        );
        // A ByLayer colour on a layer falls back to white.
        expect(d.layers['ByLayer']!.color, const CadIndexColor(7));
        // No linetype record: the default name stays.
        expect(d.layers['Off']!.linetype, 'Continuous');
      }
    });
  });

  group('how model space was last looked at', () {
    for (final v in DwgVersion.all) {
      DwgBuild views(List<(String, double)> all, {int style = 0x70}) {
        final b = DwgBuild(v)..standardTables();
        b.classes.add(const ClassDef(501, 'VISUALSTYLE'));
        for (final (i, (name, height)) in all.indexed) {
          final o = b.obj(DwgType.vport, 0x40 + i)
            ..object()
            ..tableName(name);
          o.d
            ..bd(height)
            ..bd(200)
            ..rd2(const CadVec3(1, 2))
            ..bd3(const CadVec3(3, 4, 5))
            ..bd3(const CadVec3(0, -1, 0))
            ..bd(0.5)
            ..bd(50)
            ..bd(0)
            ..bd(0)
            ..bits(8, 4);
          if (v.isR2000Plus) o.d.rc(2);
          if (v.isR2007Plus) {
            o
              ..ref(0)
              ..ref(0)
              ..ref(style);
          }
          b.add(o);
        }
        b.add(
          b.obj(501, 0x70)
            ..object()
            ..tv('Style')
            ..d.bl(25),
        );
        return b;
      }

      test('$v', () {
        final d = build(
          views([('Saved', 7), ('*Active', 100), ('*Active', 9)]),
        );
        final view = d.modelView!;
        expect(view.height, 100);
        expect(view.aspect, 2);
        expect(view.center, const CadVec3(1, 2));
        expect(view.target, const CadVec3(3, 4, 5));
        expect(view.direction, const CadVec3(0, -1, 0));
        expect(view.twist, 0.5);
        expect(view.perspective, isTrue);
        expect(
          view.style,
          v.isR2007Plus
              ? CadViewStyle.xRay
              : v.isR2000Plus
              ? CadViewStyle.hidden
              : CadViewStyle.wireframe,
        );
        expect(d.diagnostics, isEmpty);
        // One of no height shows nothing, and a style may be missing.
        expect(build(views([('*Active', 0)])).modelView, isNull);
        expect(
          build(views([('*Active', 1)], style: 0)).modelView!.style,
          v.isR2000Plus ? CadViewStyle.hidden : CadViewStyle.wireframe,
        );
      });
    }
  });

  group('viewports of a sheet', () {
    const visualStyle = 501, sortEnts = 500;
    DwgBuild sheet(DwgVersion v, List<int> styles, {List<int>? order}) {
      final b = DwgBuild(v)..standardTables();
      b.classes.addAll(const [
        ClassDef(sortEnts, 'SORTENTSTABLE'),
        ClassDef(visualStyle, 'VISUALSTYLE'),
      ]);
      for (final (i, handle) in styles.indexed) {
        b.add(
          b.entity(DwgType.viewport, 0x40 + i, const Ent(entmode: 1))
            ..d.bd3(const CadVec3(100, 100))
            ..d.bd(50.0 + i)
            ..d.bd(40)
            ..vpTail(v, visualStyle: handle),
        );
      }
      if (order != null) {
        final o = b.obj(sortEnts, 0x60)..object();
        o.d.bl(order.length);
        for (var i = 0; i < order.length; i++) {
          o.d.handle(0, 0x40 + i);
        }
        o.ref(H.paper);
        order.forEach(o.ref);
        b.add(o);
      }
      return b;
    }

    List<CadViewport> read(DwgBuild b) => [
      ...build(b).blocks['*Paper_Space']!.entities.whereType<CadViewport>(),
    ];

    for (final v in [DwgVersion.r2007, DwgVersion.r2018]) {
      test('$v: a shaded one can be cut to a shape', () {
        final b = sheet(v, []);
        b
          ..add(
            b.entity(DwgType.circle, 0x50, const Ent(entmode: 1))
              ..d.bd3(const CadVec3(100, 100))
              ..d.bd(20)
              ..bt(0)
              ..be(CadVec3.unitZ),
          )
          ..add(
            b.entity(DwgType.viewport, 0x51, const Ent(entmode: 1))
              ..d.bd3(const CadVec3(100, 100))
              ..d.bd(40)
              ..d.bd(40)
              ..vpTail(v, status: 0x10000, shape: 0x50, visualStyle: 0x70),
          )
          ..add(
            b.obj(visualStyle, 0x70)
              ..object()
              ..tv('Style')
              ..d.bl(0),
          );
        final view = read(b).single;
        expect((view.boundary! as CadCircle).radius, 20);
        expect(view.style, CadViewStyle.shaded);
      });

      test('$v: say how they show parts', () {
        const types = [0, 1, 4, 6, 26, 27, 8, 9, 23, 24, 25];
        final b = sheet(v, [
          for (var i = 0; i < types.length; i++) 0x70 + i,
          0, // none
          H.walls, // not a style
          0x99, // not there
        ]);
        for (final (i, type) in types.indexed) {
          b.add(
            b.obj(visualStyle, 0x70 + i)
              ..object()
              ..tv('Style')
              ..d.bl(type),
          );
        }
        expect(
          [for (final v in read(b)) v.style],
          [
            CadViewStyle.shaded,
            CadViewStyle.shadedWithEdges,
            CadViewStyle.wireframe,
            CadViewStyle.hidden,
            CadViewStyle.shadedWithEdges,
            CadViewStyle.shaded,
            CadViewStyle.realistic,
            CadViewStyle.conceptual,
            CadViewStyle.shadesOfGray,
            CadViewStyle.sketchy,
            CadViewStyle.xRay,
            CadViewStyle.wireframe,
            CadViewStyle.wireframe,
            CadViewStyle.wireframe,
          ],
        );
      });
    }

    test('the one of the sheet itself stays first in any draw order', () {
      final b = sheet(DwgVersion.r2000, [0, 0, 0], order: [0x42, 0x41, 0x40]);
      expect([for (final v in read(b)) v.width], [50, 52, 51]);
    });
  });

  group('class-based types', () {
    for (final v in [DwgVersion.r2000, DwgVersion.r2010, DwgVersion.r2018]) {
      test('$v: LWPOLYLINE, HATCH, LAYOUT and unknown classes', () {
        final b = DwgBuild(v)..standardTables();
        b.classes.addAll(const [
          ClassDef(500, 'LWPOLYLINE', isEntity: true),
          ClassDef(501, 'HATCH', isEntity: true),
          ClassDef(502, 'LAYOUT'),
          ClassDef(503, 'OLEFRAME', isEntity: true),
          ClassDef(504, 'DICTIONARYVAR'),
          ClassDef(0x2F5, 'BIGCLASS', isEntity: true),
        ]);
        b.add(b.entity(500, 0x40)..lwpolyline([(0, 0), (1, 1)]));
        b.add(b.entity(503, 0x41));
        b.add(b.entity(0x2F5, 0x42));
        b.add(b.obj(504, 0x43)..object(owner: 1, reactors: [1], xdic: 2));
        b.layout(0x44, 'Layout1', 2, H.paper, type: 502);
        // A layout whose block isn't known is dropped.
        b.layout(0x45, 'Ghost', 3, 0x777, type: 502);
        final d = build(b);
        expect(d.modelSpace.single, isA<CadPolyline>());
        expect(d.layouts.single.name, 'Layout1');
        expect(
          messages(d),
          contains('entity types not drawn yet: OLEFRAME x1, BIGCLASS x1'),
        );
      });
    }
  });

  group('odds and ends', () {
    test('anonymous names skip ones already taken', () {
      final b = DwgBuild(DwgVersion.r2000)
        ..blockHeader(0x30, '*U1')
        ..blockHeader(0x31, '*U', anonymous: true);
      expect(build(b).blocks.keys, containsAll(['*U1', '*U2']));
    });

    test('table records with reactors and an xdictionary', () {
      for (final v in [DwgVersion.r2000, DwgVersion.r2004]) {
        final b = DwgBuild(v);
        final o = b.obj(DwgType.ltype, 0x20)
          ..object(owner: 3, reactors: [5, 6], xdic: 7)
          ..tableName('DOT');
        o.tv('');
        o.d
          ..bd(0)
          ..rc(65)
          ..rc(0);
        b.add(o);
        expect(build(b).linetypes.keys, ['DOT']);
      }
    });

    test('CMC colours on non-entity objects', () {
      for (final v in [DwgVersion.r2000, DwgVersion.r2004, DwgVersion.r2007]) {
        final b = DwgBuild(v);
        final o = b.obj(0x48, 0x20)..object(owner: 1);
        o.d.bs(5);
        if (v.isR2004Plus) {
          o.d.bl(0xC2010203);
          o.d.rc(3);
          o.tv('name');
          o.tv('book');
        }
        b.add(o);
        final (obj, header) = DwgObjectReader(b.toFile()).open(0x20)!;
        expect(header, isNull);
        expect(obj.isEntity, isFalse);
        expect(obj.typeName, 'GROUP');
        expect(
          obj.readCmc(),
          v.isR2004Plus ? const CadTrueColor(0x010203) : const CadIndexColor(5),
        );
      }
    });

    test('hatch arcs of zero sweep and multi-span spline edges', () {
      final b = DwgBuild(DwgVersion.r2000)..standardTables();
      final o = b.entity(DwgType.hatch, 0x40);
      final d = o.d
        ..bd(0)
        ..bd3(CadVec3.unitZ);
      o.tv('SOLID');
      d
        ..bit(true)
        ..bit(false)
        ..bl(1)
        ..bl(1)
        ..bl(2)
        // A CCW arc whose end equals its start: a full circle.
        ..rc(2)
        ..rd2(const CadVec3(0, 0))
        ..bd(1)
        ..bd(1)
        ..bd(1)
        ..bit(true)
        // A degree-2 spline over two knot spans.
        ..rc(4)
        ..bl(2)
        ..bit(false)
        ..bit(false)
        ..bl(7)
        ..bl(4);
      for (final k in [0.0, 0, 0, 0.5, 1, 1, 1]) {
        d.bd(k.toDouble());
      }
      for (var i = 0; i < 4; i++) {
        d.rd2(CadVec3(i.toDouble(), (i % 2).toDouble()));
      }
      d
        ..bl(0)
        ..bs(0)
        ..bs(1);
      b.add(o);
      final h = only<CadHatch>(build(b).modelSpace);
      expect(h.solid, isTrue);
      final loop = h.loops.single;
      // Three arcs for the circle, then the spline.
      expect(loop, hasLength(4 + 33));
      expect(loop.last.x, closeTo(3, 1e-9));
    });
  });

  group('R2004+ block entity order', () {
    test('model space follows the owned-entity list', () {
      final b = DwgBuild(DwgVersion.r2004)
        ..standardTables(modelOwned: [0x42, 0x40]);
      for (var i = 0; i < 3; i++) {
        b.add(
          b.entity(DwgType.point, 0x40 + i)..d.bd3(CadVec3(i.toDouble(), 0)),
        );
      }
      final d = build(b);
      expect(
        [for (final p in d.modelSpace.cast<CadPoint>()) p.position.x],
        [2, 0, 1],
      );
    });
  });

  group('R2007+ strings', () {
    test('text falls back to the data stream without a string stream', () {
      final b = DwgBuild(DwgVersion.r2007)..standardTables();
      final o = b.entity(DwgType.text, 0x40)..noStringStream = true;
      o.text('inline');
      b.add(o);
      final d = build(b);
      expect(only<CadText>(d.modelSpace).text, 'inline');
    });

    test('a string stream over 32767 bits uses the extended size', () {
      final b = DwgBuild(DwgVersion.r2010)..standardTables();
      final long = 'x' * 2100;
      b.add(b.entity(DwgType.text, 0x40)..text(long));
      final d = build(b);
      expect(only<CadText>(d.modelSpace).text, long);
    });

    test('R2018 multi-line attributes draw their text', () {
      final b = DwgBuild(DwgVersion.r2018)..standardTables();
      b.add(b.entity(DwgType.insert, 0x40)..insert(hasAttribs: true));
      b.add(
        b.entity(DwgType.attrib, 0x41, const Ent(entmode: 0, owner: 0x40))
          ..text('ML')
          ..attribTail(r2018Type: 2),
      );
      final d = build(b);
      expect(only<CadInsert>(d.modelSpace).attributes.single.text, 'ML');
    });
  });

  group('lenient decoding', () {
    test('truncated entities and objects become diagnostics', () {
      final b = DwgBuild(DwgVersion.r2000)..standardTables();
      // A LINE with no body.
      b.add(b.entity(DwgType.line, 0x40));
      // A LAYER with no body.
      b.add(b.obj(DwgType.layer, 0x41)..object(owner: 2));
      // An LWPOLYLINE with a negative point count.
      b.add(
        b.entity(DwgType.lwpolyline, 0x42)
          ..d.bs(0)
          ..d.bl(-2),
      );
      final d = build(b);
      final m = messages(d);
      expect(m, contains(startsWith('objects that failed to decode:')));
      expect(m.join('\n'), contains('LINE x1'));
      expect(m.join('\n'), contains('LAYER x1'));
      expect(m.join('\n'), contains('LWPOLYLINE x1'));
      expect(m, contains(startsWith('first LINE error:')));
      expect(m, contains(contains('(handle 0x40)')));
    });

    test('bad object map entries are skipped or reported', () {
      final b = DwgBuild(DwgVersion.r2000)..standardTables();
      b.add(b.entity(DwgType.point, 0x40)..d.bd3(CadVec3.zero));
      final f = b.toFile(warnings: ['container warning']);
      final data = f.objectData;
      // An object whose size runs past the data, one past the end and
      // one at a negative offset.
      final over = Uint8List.fromList([...data, 0xFF, 0x7F, 0x44, 0xC0]);
      final map = {
        ...f.objectMap,
        0x50: data.length,
        0x51: over.length + 10,
        0x52: -1,
      };
      final file = DwgFile(
        version: f.version,
        codepage: 0,
        classes: const {},
        objectMap: map,
        objectData: over,
        headerVars: null,
        warnings: f.warnings,
      );
      final r = DwgObjectReader(file);
      expect(r.peekType(0x51), isNull);
      expect(r.peekType(0x52), isNull);
      expect(r.open(0x999), isNull);
      expect(() => r.open(0x50), throwsA(isA<DwgFormatException>()));
      final d = DwgDrawingBuilder(file).build();
      final m = messages(d);
      expect(m.first, 'container warning');
      expect(m.join('\n'), contains('LINE x1'));
      expect(m.join('\n'), contains('overruns'));
      expect(d.modelSpace.single, isA<CadPoint>());
    });

    test('peekType reports truncated headers as unknown', () {
      final f = DwgFile(
        version: DwgVersion.r2010,
        codepage: 0,
        classes: const {},
        objectMap: const {1: 0},
        objectData: Uint8List.fromList([0x05]),
        headerVars: null,
      );
      expect(DwgObjectReader(f).peekType(1), isNull);
    });
  });
}

extension on ObjWriter {
  void vpTail(
    DwgVersion v, {
    int status = 0x24000,
    int? shape,
    int? visualStyle,
  }) {
    if (!v.isR2000Plus) return;
    d.bd3(const CadVec3(1, 1));
    d.bd3(const CadVec3(0, 0, 0));
    d.bd(0.1);
    d.bd(25);
    d.bd(50);
    d.bd(0);
    d.bd(0);
    d.bd(0);
    d.rd2(const CadVec3(7, 8));
    d.rd2(CadVec3.zero);
    d.rd2(const CadVec3(1, 1));
    d.rd2(const CadVec3(1, 1));
    d.bs(100);
    if (v.isR2007Plus) d.bs(0);
    d.bl(1);
    d.bl(status); // off and locked, unless given
    ref(H.walls);
    if (visualStyle == null) {
      if (shape != null) ref(shape);
      return;
    }
    ref(shape ?? 0);
    for (var i = 0; i < 3; i++) {
      ref(0); // coordinate systems and background
    }
    ref(visualStyle);
  }
}
