import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  group('CadVec3', () {
    test('arithmetic', () {
      const a = CadVec3(1, 2, 3);
      const b = CadVec3(4, 5, 6);
      expect(a + b, const CadVec3(5, 7, 9));
      expect(b - a, const CadVec3(3, 3, 3));
      expect(a * 2, const CadVec3(2, 4, 6));
      expect(a.dot(b), 32);
      expect(
        const CadVec3(1, 0, 0).cross(const CadVec3(0, 1, 0)),
        CadVec3.unitZ,
      );
      expect(const CadVec3(3, 4).length, 5);
      expect(const CadVec3(1, 2).z, 0);
    });

    test('normalized keeps zero vector and scales others', () {
      expect(CadVec3.zero.normalized(), CadVec3.zero);
      final n = const CadVec3(0, 3, 4).normalized();
      expect(n.length, closeTo(1, 1e-12));
      expect(n.y, closeTo(0.6, 1e-12));
    });

    test('isUnitZ', () {
      expect(CadVec3.unitZ.isUnitZ, isTrue);
      expect(const CadVec3(0, 0, 1 + 1e-14).isUnitZ, isTrue);
      expect(const CadVec3(0, 0, -1).isUnitZ, isFalse);
      expect(const CadVec3(0.1, 0, 1).isUnitZ, isFalse);
      expect(const CadVec3(0, 0.1, 1).isUnitZ, isFalse);
    });

    test('equality, hash and toString', () {
      expect(const CadVec3(1, 2, 3) == const CadVec3(1, 2, 3), isTrue);
      expect(const CadVec3(1, 2, 3) == const CadVec3(1, 2, 4), isFalse);
      // ignore: unrelated_type_equality_checks
      expect(const CadVec3(1, 2, 3) == 'x', isFalse);
      expect(const CadVec3(1, 2, 3).hashCode, const CadVec3(1, 2, 3).hashCode);
      expect(const CadVec3(1, 2, 3).toString(), '(1.0, 2.0, 3.0)');
    });
  });

  group('CadBounds', () {
    test('starts empty', () {
      final b = CadBounds();
      expect(b.isEmpty, isTrue);
      expect(b.width, 0);
      expect(b.height, 0);
      expect(b.toString(), 'CadBounds.empty');
    });

    test('grows with points and ignores non-finite ones', () {
      final b = CadBounds()
        ..add(1, 2)
        ..add(-3, 5)
        ..add(double.nan, 100)
        ..add(100, double.infinity);
      expect(b.isEmpty, isFalse);
      expect([b.minX, b.minY, b.maxX, b.maxY], [-3, 2, 1, 5]);
      expect(b.width, 4);
      expect(b.height, 3);
      expect(b.toString(), 'CadBounds(-3.0, 2.0, 1.0, 5.0)');
    });

    test('addBounds unions and skips empty', () {
      final a = CadBounds()..add(0, 0);
      a.addBounds(CadBounds());
      expect(a.width, 0);
      a.addBounds(
        CadBounds()
          ..add(10, -1)
          ..add(11, 1),
      );
      expect([a.minX, a.minY, a.maxX, a.maxY], [0, -1, 11, 1]);
    });

    test('a single point is not empty', () {
      final b = CadBounds()..add(2, 2);
      expect(b.isEmpty, isFalse);
      expect(b.width, 0);
    });
  });

  group('colours', () {
    test('logical colours have no rgb', () {
      expect(CadColor.byLayer.rgb, isNull);
      expect(CadColor.byBlock.rgb, isNull);
      expect(CadColor.byLayer.toString(), 'ByLayer');
      expect(CadColor.byBlock.toString(), 'ByBlock');
      expect(CadColor.byLayer, isA<CadByLayer>());
      expect(CadColor.byBlock, isA<CadByBlock>());
    });

    test('index colours', () {
      const c = CadIndexColor(3);
      expect(c.rgb, 0x00FF00);
      expect(c, const CadIndexColor(3));
      expect(c == const CadIndexColor(4), isFalse);
      expect(c.hashCode, 3);
      expect(c.toString(), 'ACI(3)');
    });

    test('true colours', () {
      const c = CadTrueColor(0x00AB01);
      expect(c.rgb, 0x00AB01);
      expect(c, const CadTrueColor(0x00AB01));
      expect(c == const CadTrueColor(1), isFalse);
      expect(c.hashCode, 0x00AB01);
      expect(c.toString(), 'RGB(0x00ab01)');
    });

    test('ACI table covers every hue sector and clamps', () {
      // Out-of-range indexes clamp.
      expect(aciToRgb(-5), aciToRgb(0));
      expect(aciToRgb(999), aciToRgb(255));
      // One sample per 60-degree HSV sector.
      expect(aciToRgb(50), 0xFFFF00); // 60 deg yellow
      expect(aciToRgb(90), 0x00FF00); // 120 deg green
      expect(aciToRgb(130), 0x00FFFF); // 180 deg cyan
      expect(aciToRgb(170), 0x0000FF); // 240 deg blue
      expect(aciToRgb(210), 0xFF00FF); // 300 deg magenta
      expect(aciToRgb(240) >> 16, 0xFF); // 345 deg, last sector
      expect(aciToRgb(240) & 0xFF00, 0);
      // Every entry is a 24-bit value.
      for (var i = 0; i < 256; i++) {
        expect(aciToRgb(i), inInclusiveRange(0, 0xFFFFFF));
      }
      // Odd rows are half saturation: brighter non-dominant channels.
      expect(aciToRgb(51), 0xFFFF7F);
      // Fixed entries.
      expect(aciToRgb(8), 0x808080);
      expect(aciToRgb(9), 0xC0C0C0);
      expect(aciToRgb(0), 0);
    });
  });

  group('linetype refs and lineweights', () {
    test('kinds', () {
      expect(CadLinetypeRef.byLayer.isByLayer, isTrue);
      expect(CadLinetypeRef.byLayer.isByBlock, isFalse);
      expect(CadLinetypeRef.byBlock.isByBlock, isTrue);
      const named = CadLinetypeRef.named('DASHED');
      expect(named.isByLayer || named.isByBlock, isFalse);
      expect(named.name, 'DASHED');
      expect(CadLinetypeRef.byLayer.toString(), 'ByLayer');
      expect(CadLinetypeRef.byBlock.toString(), 'ByBlock');
      expect(named.toString(), 'DASHED');
    });

    test('logical lineweights are negative', () {
      expect(CadLineweight.byLayer, -1);
      expect(CadLineweight.byBlock, -2);
      expect(CadLineweight.byDefault, -3);
    });
  });

  group('tables', () {
    test('layer defaults and visibility', () {
      const l = CadLayer('A');
      expect(l.color, const CadIndexColor(7));
      expect(l.linetype, 'Continuous');
      expect(l.lineweight, CadLineweight.byDefault);
      expect(l.visible, isTrue);
      expect(const CadLayer('B', on: false).visible, isFalse);
      expect(const CadLayer('C', frozen: true).visible, isFalse);
      expect(const CadLayer('D', locked: true, plottable: false).visible, true);
    });

    test('linetype pattern length sums absolute dashes', () {
      expect(const CadLinetype('C').patternLength, 0);
      const lt = CadLinetype('D', description: '__ .', pattern: [2, -1, 0, -1]);
      expect(lt.patternLength, 4);
      expect(lt.description, '__ .');
    });

    test('text style defaults', () {
      const s = CadTextStyle('S', font: 'txt', bigFont: 'big');
      expect(s.height, 0);
      expect(s.widthFactor, 1);
      expect(s.oblique, 0);
      expect(s.font, 'txt');
      expect(s.bigFont, 'big');
    });

    test('blocks', () {
      final b = CadBlock('*U1');
      expect(b.isAnonymous, isTrue);
      expect(b.entities, isEmpty);
      expect(b.basePoint, CadVec3.zero);
      expect(b.isXref, isFalse);
      final x = CadBlock('X', isXref: true, xrefPath: 'x.dwg');
      expect(x.isAnonymous, isFalse);
      expect(x.xrefPath, 'x.dwg');
    });

    test('layouts', () {
      const l = CadLayout('Sheet', block: '*Paper_Space', unitsPerMm: 1);
      expect(l.tabOrder, 0);
      expect(l.unitsPerMm, 1);
      expect(const CadLayout('L', block: 'b').unitsPerMm, isNull);
    });

    test('diagnostics', () {
      const d = CadDiagnostic(CadDiagnosticLevel.warning, 'bad crc');
      expect(d.toString(), 'warning: bad crc');
    });
  });

  group('drawing', () {
    test('defaults are empty and mutable', () {
      final d = CadDrawing();
      expect(d.format, CadFormat.unknown);
      expect(d.version, '');
      expect(d.layers, isEmpty);
      expect(d.linetypes, isEmpty);
      expect(d.textStyles, isEmpty);
      expect(d.blocks, isEmpty);
      expect(d.modelSpace, isEmpty);
      expect(d.layouts, isEmpty);
      expect(d.diagnostics, isEmpty);
      expect(d.units, CadUnits.unitless);
      expect(d.initialLayout, isNull);
      expect(d.modelUnitsPerMm, isNull);
      d.units = CadUnits.meters;
      expect(d.units, CadUnits.meters);
      d.modelSpace.add(
        const CadPoint(CadEntityProps(), position: CadVec3.zero),
      );
      expect(d.modelSpace, hasLength(1));
    });

    test('layer and block lookup is case-insensitive', () {
      final d = CadDrawing(
        format: CadFormat.dwg,
        version: 'AC1015',
        layers: {'Walls': const CadLayer('Walls')},
        blocks: {'Door': CadBlock('Door')},
        linetypes: {'DASHED': const CadLinetype('DASHED')},
        textStyles: {'Standard': const CadTextStyle('Standard')},
        layouts: [const CadLayout('Layout1', block: '*Paper_Space')],
        diagnostics: [const CadDiagnostic(CadDiagnosticLevel.info, 'x')],
        initialLayout: 'Layout1',
        modelUnitsPerMm: 0.001,
      );
      expect(d.layer('Walls')!.name, 'Walls');
      expect(d.layer('WALLS')!.name, 'Walls');
      expect(d.layer('walls')!.name, 'Walls');
      expect(d.layer('nope'), isNull);
      expect(d.block('door')!.name, 'Door');
      expect(d.block('Door')!.name, 'Door');
      expect(d.block('nope'), isNull);
      expect(d.initialLayout, 'Layout1');
      expect(d.modelUnitsPerMm, 0.001);
      expect(d.version, 'AC1015');
    });
  });

  group('entities', () {
    const p = CadEntityProps();

    test('props defaults', () {
      expect(p.layer, '0');
      expect(p.color, CadColor.byLayer);
      expect(p.linetype.isByLayer, isTrue);
      expect(p.linetypeScale, 1);
      expect(p.lineweight, CadLineweight.byLayer);
      expect(p.visible, isTrue);
    });

    test('constructors keep their fields', () {
      final entities = <CadEntity>[
        const CadLine(p, start: CadVec3.zero, end: CadVec3(1, 1)),
        const CadPoint(p, position: CadVec3(1, 2)),
        const CadCircle(p, center: CadVec3.zero, radius: 2),
        const CadArc(
          p,
          center: CadVec3.zero,
          radius: 1,
          startAngle: 0,
          endAngle: math.pi,
        ),
        const CadEllipse(
          p,
          center: CadVec3.zero,
          majorAxis: CadVec3(2, 0),
          ratio: 0.5,
        ),
        const CadPolyline(p, vertices: [CadPolylineVertex(0, 0, bulge: 1)]),
        const CadSolid(
          p,
          corners: [CadVec3.zero, CadVec3(1, 0), CadVec3(0, 1), CadVec3(0, 1)],
        ),
        const CadFace(
          p,
          corners: [CadVec3.zero, CadVec3(1, 0), CadVec3(1, 1), CadVec3(0, 1)],
          hiddenEdges: 2,
        ),
        const CadSpline(p, degree: 3),
        const CadText(p, text: 'T', position: CadVec3.zero, height: 1),
        const CadMText(p, text: 'M', position: CadVec3.zero, height: 1),
        const CadInsert(p, block: 'B', position: CadVec3.zero),
        const CadViewport(
          p,
          center: CadVec3.zero,
          width: 10,
          height: 10,
          viewCenter: CadVec3.zero,
          viewHeight: 100,
        ),
        const CadHatch(p, loops: []),
      ];
      expect(entities.every((e) => identical(e.props, p)), isTrue);

      const e = CadEllipse(
        p,
        center: CadVec3.zero,
        majorAxis: CadVec3(1, 0),
        ratio: 1,
      );
      expect(e.startParam, 0);
      expect(e.endParam, closeTo(2 * math.pi, 1e-15));
      expect(e.normal, CadVec3.unitZ);

      const v = CadPolylineVertex(1, 2);
      expect([v.z, v.bulge, v.startWidth, v.endWidth], [0, 0, 0, 0]);

      const pl = CadPolyline(p, vertices: []);
      expect(pl.closed, isFalse);
      expect(pl.is3d, isFalse);
      expect(pl.constantWidth, 0);

      const t = CadText(p, text: 'T', position: CadVec3.zero, height: 1);
      expect(t.hAlign, CadTextHAlign.left);
      expect(t.vAlign, CadTextVAlign.baseline);
      expect(t.style, 'Standard');
      expect(t.alignPoint, isNull);

      const m = CadMText(p, text: 'M', position: CadVec3.zero, height: 1);
      expect(m.attachment, 1);
      expect(m.xAxis, const CadVec3(1, 0, 0));

      const ins = CadInsert(p, block: 'B', position: CadVec3.zero);
      expect(ins.scale, const CadVec3(1, 1, 1));
      expect(ins.columns, 1);
      expect(ins.rows, 1);
      expect(ins.clip, isEmpty);
      expect(ins.attributes, isEmpty);

      const h = CadHatch(p, loops: []);
      expect(h.solid, isFalse);
      expect(h.patternLines, isEmpty);

      const hl = CadHatchLine(
        angle: 0,
        base: CadVec3.zero,
        offset: CadVec3(0, 1),
      );
      expect(hl.dashes, isEmpty);
    });

    test('the skin of a solid is read when it is asked for, once', () {
      var reads = 0;
      final block = CadBlock(
        'PART',
        readSurfaces: () {
          reads++;
          return const [CadSurface(p, points: [], faces: [])];
        },
      );
      expect(block.hasSurfaces, isTrue);
      expect(reads, 0);
      expect(block.surfaces, hasLength(1));
      expect(block.surfaces, hasLength(1));
      expect(reads, 1);
      expect(CadBlock('FLAT').hasSurfaces, isFalse);
      expect(CadBlock('FLAT').surfaces, isEmpty);
    });

    test('the history of a solid is read when it is asked for, once', () {
      var reads = 0;
      final block = CadBlock(
        'PART',
        readHistory: () {
          reads++;
          return const [
            CadFeature(
              name: 'Bend',
              kind: CadFeatureKind.bend,
              sizes: [CadFeatureSize('Length', 30, expression: '2*15')],
            ),
          ];
        },
      );
      expect(reads, 0);
      expect(block.history.single.size('Length'), 30);
      expect(block.history.single.size('Radius'), isNull);
      expect('${block.history}', '[Bend [Length=30.0]]');
      expect(reads, 1);
      expect(CadBlock('FLAT').history, isEmpty);
    });

    test('viewport scale', () {
      const vp = CadViewport(
        p,
        center: CadVec3.zero,
        width: 10,
        height: 20,
        viewCenter: CadVec3.zero,
        viewHeight: 200,
      );
      expect(vp.scale, 0.1);
      expect(vp.on, isTrue);
      expect(vp.frozenLayers, isEmpty);
      expect(vp.twist, 0);
      expect(vp.style, CadViewStyle.wireframe);
      const flat = CadViewport(
        p,
        center: CadVec3.zero,
        width: 10,
        height: 20,
        viewCenter: CadVec3.zero,
        viewHeight: 0,
      );
      expect(flat.scale, 1);
    });
  });
}
