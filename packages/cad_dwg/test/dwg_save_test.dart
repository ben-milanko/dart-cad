import 'dart:typed_data';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dwg/src/bit_reader.dart';
import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/objects.dart';
import 'package:cad_dwg/src/header_vars.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import '../tool/sample_drawings.dart';

void main() {
  test('empty drawing has both spaces, the standard tables and a sheet', () {
    final save = encodeDwg(CadDrawing());
    expect(save.unsaved, isEmpty);
    expect(save.simplified, isEmpty);
    final drawing = readDwg(save.bytes);
    expect(drawing.modelSpace, isEmpty);
    expect(drawing.layouts.single.block, '*Paper_Space');
    expect(drawing.layers.keys, ['0']);
    expect(
      drawing.linetypes.keys,
      containsAll(['ByLayer', 'ByBlock', 'Continuous']),
    );
    expect(drawing.textStyles.keys, ['Standard']);
    expect(drawing.dimStyles.keys, ['Standard']);
  });
  for (final family in families.entries) {
    test('${family.key} in model space, inside a block and on two sheets', () {
      final original = sampleDrawing(family.value, sheets: true, blocks: true);
      original.blocks['Symbols'] = CadBlock(
        'Symbols',
        basePoint: c,
        entities: family.value,
        source: '{"name":"翼"}',
      );
      for (final sheet in original.layouts) {
        original.block(sheet.block)!.entities.addAll(family.value);
      }
      final save = encodeDwg(original);
      expect(save.unsaved, isEmpty);
      expect(save.simplified, isEmpty);
      final copy = readDwg(save.bytes);
      expect(copy.omitted, isEmpty);
      expect(copy.simplified, isEmpty);
      expect(copy.units, original.units);
      expect(copy.linetypeScale, 1.25);
      expect(copy.block('Symbols')!.source, '{"name":"翼"}');
      expect(copy.block('Symbols')!.basePoint, c);
      expect(copy.textStyles['Labels']!.font, 'arial.ttf');
      expect(copy.linetypes['Dash']!.pattern, [4, -2]);
      expect(copy.dimStyle('Detail')!.textHeight, 1.5);
      final notes = copy.layers['Notes']!;
      expect(
        [notes.on, notes.frozen, notes.locked, notes.plottable],
        [false, true, true, false],
      );
      expect(copy.layers['Detail']!.lineweight, 25);
      expect(copy.layouts.map((l) => l.unitsPerMm), [1, 2]);
      for (final l in copy.layouts) {
        expect(l.page!.left, 5);
        expect(l.page!.width, 297);
        final vp = copy.block(l.block)!.entities[1] as CadViewport;
        expect(vp.locked, isTrue);
        expect(vp.frozenLayers, ['Notes']);
      }
      for (final space in [
        copy.modelSpace,
        copy.block('Symbols')!.entities,
        for (final l in copy.layouts) copy.block(l.block)!.entities.skip(3),
      ]) {
        expect(
          space.map((e) => e.runtimeType),
          family.value.map((e) => e.runtimeType),
        );
        for (final dim in space.whereType<CadDimension>()) {
          expect(dim.picture, isNotEmpty);
          expect(dim.style.name, 'Detail');
        }
        for (final h in space.whereType<CadHatch>()) {
          expect(h.loops.length, 2);
          expect(h.patternLines.length, h.solid ? 0 : 1);
        }
      }
    });
  }
  test('preserves the model view, escaped text, tilted normals, fit points and widths', () {
    const n = CadVec3(0, 1, 0);
    const text = r'沿線 😀 \U+3042';
    final original =
        sampleDrawing([
            const CadText(
              p,
              position: a,
              text: text,
              height: 2,
              normal: n,
              alignPoint: d,
              hAlign: CadTextHAlign.center,
            ),
            const CadCircle(p, center: c, radius: 4, normal: n),
            const CadArc(
              p,
              center: b,
              radius: 1,
              startAngle: 0,
              endAngle: 1,
              normal: n,
            ),
            const CadPolyline(
              p,
              normal: n,
              elevation: 4,
              vertices: [
                CadPolylineVertex(1, 2, startWidth: 1, endWidth: 3),
                CadPolylineVertex(3, 5),
              ],
            ),
            const CadSpline(
              p,
              degree: 3,
              fitPoints: [a, b, c, d],
              startTangent: n,
            ),
            const CadLeader(
              p,
              vertices: [a, b, c],
              arrowSize: 2,
              underlined: true,
              note: outline,
            ),
            const CadTolerance(p, position: a, text: 'test', gap: 2),
          ])
          ..modelView = const CadModelView(
            height: 77,
            aspect: 2,
            center: a,
            direction: n,
            target: c,
            twist: 0.5,
            perspective: true,
          );
    final save = encodeDwg(original);
    final copy = readDwg(save.bytes);
    expect(copy.modelView!.height, 77);
    expect(copy.modelView!.direction, n);
    expect((copy.modelSpace.first as CadText).text, text);
    expect((copy.modelSpace[3] as CadPolyline).vertices.first.endWidth, 3);
    expect(save.unsaved, {'ASSOCIATION': 1});
    expect(save.simplified, {'DIMSTYLE': 2, 'LEADER': 1});
  });
  test(
    'bad geometry is refused per object, including oversized TV strings',
    () {
      const props = CadEntityProps();
      final bad = CadDrawing(
        modelSpace: [
          const CadLine(props, start: a, end: CadVec3(double.infinity, 1)),
          const CadPoint(props, position: CadVec3(double.nan, 1)),
          const CadCircle(props, center: CadVec3(1e300, 1), radius: 4),
          const CadArc(
            props,
            center: a,
            radius: -1,
            startAngle: 0,
            endAngle: 2,
          ),
          const CadEllipse(props, center: a, majorAxis: b, ratio: 2),
          const CadSolid(props, corners: [a, b]),
          const CadFace(props, corners: [a, b, c, d], hiddenEdges: 44),
          const CadRay(props, start: a, direction: CadVec3.zero),
          const CadPolyline(props, vertices: []),
          const CadSpline(props, degree: 3, controlPoints: [a, b]),
          CadMText(props, text: '語' * 50000, position: a, height: 1),
          const CadText(props, text: 'x', position: a, height: double.infinity),
          const CadInsert(props, block: 'Missing', position: a),
          const CadHatch(props, loops: []),
          const CadDimension(props, kind: CadDimensionKind.linear, points: []),
          const CadPoint(props, position: b),
        ],
      );
      final save = encodeDwg(bad);
      expect(save.unsaved.length, 15);
      expect(readDwg(save.bytes).modelSpace, hasLength(1));
    },
  );
  test('DWG keeps coincident geometry and single vertex polylines', () {
    final drawing = sampleDrawing([
      const CadLine(p, start: a, end: a),
      const CadArc(p, center: b, radius: 4, startAngle: 1, endAngle: 1),
      for (final is3d in [false, true])
        for (final count in [1, 3])
          CadPolyline(
            p,
            is3d: is3d,
            vertices: List.filled(count, const CadPolylineVertex(1, 1)),
          ),
    ]);
    final save = encodeDwg(drawing);
    expect(save.unsaved, isEmpty);
    final es = readDwg(save.bytes).modelSpace;
    expect(es, hasLength(6));
    expect((es.first as CadLine).end, a);
    expect((es[1] as CadArc).endAngle, 1);
    expect(es.whereType<CadPolyline>().map((e) => e.vertices.length), [
      1,
      3,
      1,
      3,
    ]);
  });

  test(
    'a leader keeps its own colour when the named style would override it',
    () {
      const red = CadIndexColor(1);
      final drawing = CadDrawing(
        dimStyles: {
          'A': const CadDimStyle('A', {CadDimVar.lineColor: CadIndexColor(3)}),
        },
        modelSpace: [
          const CadLeader(
            CadEntityProps(color: red),
            style: 'A',
            vertices: [a, b],
          ),
        ],
      );
      final save = encodeDwg(drawing);
      expect(readDwg(save.bytes).modelSpace.single.props.color, red);
      expect(save.simplified, containsPair('DIMSTYLE', 1));
    },
  );

  test(
    'attached and overlaid xrefs keep paths and inserts without loaded data',
    () {
      final drawing = CadDrawing(
        blocks: {
          for (final n in ['Frame', 'Plan'])
            n: CadBlock(
              n,
              isXref: true,
              isOverlay: n == 'Plan',
              xrefPath: '$n.dwg',
              entities: [outline],
            ),
          'Frame|Symbol': CadBlock(
            'Frame|Symbol',
            entities: [outline],
            fromXref: true,
          ),
        },
        layers: {
          'frame|Grid': const CadLayer('frame|Grid'),
          'Plan|Hidden': const CadLayer('Plan|Hidden', fromXref: true),
        },
        textStyles: {'Plan|Letters': const CadTextStyle('Plan|Letters')},
        dimStyles: {'Frame|Dims': const CadDimStyle('Frame|Dims')},
        linetypes: {'Frame|Dash': const CadLinetype('Frame|Dash')},
        modelSpace: [
          for (final name in ['Frame', 'Plan'])
            CadInsert(
              const CadEntityProps(),
              block: name,
              position: name == 'Frame' ? a : b,
            ),
        ],
      );
      final save = encodeDwg(drawing);
      // Count host overrides, not objects loaded from the external file.
      expect(save.unsaved, {'LAYER': 1, 'STYLE': 1, 'LTYPE': 1, 'DIMSTYLE': 1});
      expect(save.simplified, isEmpty);
      checkContainer(save.bytes);
      final copy = readDwg(save.bytes);
      expect(
        copy.blocks.keys,
        unorderedEquals(['*Paper_Space', 'Frame', 'Plan']),
      );
      expect(copy.layers.keys, ['0']);
      expect(copy.modelSpace, hasLength(2));
      for (final e in copy.modelSpace.cast<CadInsert>()) {
        final ref = copy.block(e.block)!;
        expect(ref.isXref, isTrue);
        expect(ref.xrefPath, '${e.block}.dwg');
        expect(ref.isOverlay, e.block == 'Plan');
        expect(ref.entities, isEmpty);
        expect(e.position, e.block == 'Frame' ? a : b);
      }
      expect(encodeDwg(copy).unsaved, isEmpty);
    },
  );

  test('a viewport does not create a local copy of a frozen xref layer', () {
    final d = sampleDrawing([], sheets: true);
    d.blocks['Frame'] = CadBlock('Frame', isXref: true, xrefPath: 'Frame.dwg');
    d.layers['Frame|Grid'] = const CadLayer('Frame|Grid', fromXref: true);
    d
        .block('*Paper_Space')!
        .entities
        .add(
          const CadViewport(
            p,
            center: a,
            width: 10,
            height: 10,
            viewCenter: b,
            viewHeight: 10,
            frozenLayers: ['Notes', 'Frame|Grid'],
          ),
        );
    final save = encodeDwg(d);
    expect(save.unsaved, {'LAYER OVERRIDE': 1});
    final copy = readDwg(save.bytes);
    expect(
      copy.layers.keys,
      unorderedEquals(d.layers.keys.where((n) => n != 'Frame|Grid')),
    );
    expect(
      (copy.block('*Paper_Space')!.entities.last as CadViewport).frozenLayers,
      ['Notes'],
    );
  });

  test('an external path is kept verbatim in a nested block', () {
    const path = r'..\parts\面.dwg';
    final drawing = CadDrawing(
      blocks: {
        'Part': CadBlock(
          'Part',
          isXref: true,
          xrefPath: path,
          basePoint: c,
          source: 'cache',
          entities: [outline],
        ),
        'Pair': CadBlock(
          'Pair',
          entities: [
            const CadInsert(CadEntityProps(), block: 'Part', position: b),
          ],
        ),
      },
    );
    final save = encodeDwg(drawing);
    expect(save.unsaved, isEmpty);
    final copy = readDwg(save.bytes);
    final ref = copy.block('Part')!;
    expect(ref.xrefPath, path);
    expect(ref.source, isNull);
    expect(ref.basePoint, c);
    expect(ref.entities, isEmpty);
    expect((copy.block('Pair')!.entities.single as CadInsert).block, 'Part');
  });

  test('copy paths and view apply only to the output', () {
    final drawing = CadDrawing(
      blocks: {'Frame': CadBlock('Frame', isXref: true, xrefPath: 'Frame.dwg')},
    );
    const view = CadModelView(height: 25, center: a);
    final copy = readDwg(
      encodeDwg(
        drawing,
        modelView: view,
        xrefPaths: const {'Frame': r'..\Frame.dwg'},
      ).bytes,
    );
    expect(copy.block('Frame')!.xrefPath, r'..\Frame.dwg');
    expect(copy.modelView!.height, 25);
    expect(drawing.block('Frame')!.xrefPath, 'Frame.dwg');
    expect(drawing.modelView, isNull);
  });

  test('lists losses inside sheets, blocks and tables', () {
    const props = CadEntityProps(
      layer: 'Missing',
      linetype: CadLinetypeRef.named('Missing'),
      lineweight: 12,
      color: CadTrueColor(0xff0000),
      opacity: 30,
    );
    final d = sampleDrawing([const CadPoint(props, position: a)], sheets: true);
    d.layers['A/B'] = const CadLayer(
      'A/B',
      color: CadTrueColor(0xff0000),
      opacity: 10,
    );
    d.layers['a/b'] = const CadLayer('a/b');
    d.blocks['Part'] = CadBlock(
      'Part',
      source: '',
      readHistory: () => [],
      readSurfaces: () => [],
      entities: [
        const CadWipeout(p, boundary: [a, b, c, CadVec3(1, 12)]),
        const CadMLine(p, style: CadMLineStyle('M'), vertices: []),
      ],
    );
    d.blocks['Ref'] = CadBlock('Ref', isXref: true);
    d
        .block('*Paper_Space')!
        .entities
        .add(
          const CadImage(
            p,
            path: 'figure.png',
            position: a,
            u: b,
            v: CadVec3(1, 12),
            pixelWidth: 4,
            pixelHeight: 4,
          ),
        );
    final save = encodeDwg(d);
    expect(save.unsaved, {
      'DARTCAD': 1,
      'SURFACE': 1,
      'HISTORY': 1,
      'MLINE': 1,
      'WIPEOUT': 1,
      'XREF': 1,
      'IMAGE': 1,
    });
    expect(save.simplified, {
      'NAME': 2,
      'RGB': 2,
      'TRANSPARENCY': 2,
      'LAYER': 1,
      'LTYPE': 1,
      'LINEWEIGHT': 1,
    });
    final read = readDwg(save.bytes);
    expect(read.layers.keys, containsAll(['Missing', 'A_B', 'a_b_2']));
    expect(read.modelSpace.single.props.color, const CadIndexColor(1));
  });
  test(
    'thousands of blocks, a cycle, anonymous names and a multi-page map',
    () {
      final d = CadDrawing(
        blocks: {
          for (var i = 0; i < 2100; i++) 'B$i': CadBlock('B$i'),
          '*U1': CadBlock(
            '*U1',
            entities: [
              const CadInsert(CadEntityProps(), block: 'C', position: a),
            ],
          ),
          'C': CadBlock(
            'C',
            entities: [
              const CadInsert(CadEntityProps(), block: '*U1', position: b),
            ],
          ),
        },
      );
      final save = encodeDwg(d);
      expect(save.unsaved, {'INSERT': 1});
      expect(readDwg(save.bytes).blocks, hasLength(2103));
      checkContainer(save.bytes);
    },
  );
  test(
    'bad settings, linked tables, orphan sheets and invalid block bases',
    () {
      final drawing = CadDrawing(
        initialLayout: 'Missing',
        linetypeScale: double.nan,
        modelUnitsPerMm: 2,
        modelView: const CadModelView(height: 1, direction: CadVec3.zero),
        layers: {'ref': const CadLayer('ref', fromXref: true)},
        linetypes: {
          'ref': const CadLinetype('ref', fromXref: true),
          'Invalid': CadLinetype(
            'Invalid',
            pattern: const [double.nan],
            description: 'a' * 33000,
          ),
        },
        textStyles: {
          'ref': const CadTextStyle('ref', fromXref: true),
          'Face': const CadTextStyle('Face', height: -1, bold: true),
        },
        dimStyles: {
          'Broken': const CadDimStyle('Broken', {41: double.infinity}),
          'Arrow': const CadDimStyle('Arrow', {341: 'Gone', 271: 50000}),
        },
        blocks: {
          'Bad': CadBlock(
            'Bad',
            basePoint: const CadVec3(double.nan, 0),
            entities: [outline],
          ),
          'Page': CadBlock('Page'),
        },
        layouts: const [
          CadLayout(
            'A',
            block: 'Page',
            unitsPerMm: 1,
            page: CadPageSetup(width: -1, height: 1),
          ),
          CadLayout('A', block: 'Page'),
          CadLayout('B', block: 'Gone'),
        ],
      );
      final save = encodeDwg(drawing);
      expect(save.unsaved, {
        'MODEL SCALE': 1,
        'LTYPE': 1,
        'LAYER': 1,
        'STYLE': 1,
        'PAGE': 1,
        'LAYOUT': 2,
        'BLOCK': 1,
        'LINE': 1,
        'TEXT': 1,
      });
      expect(
        save.simplified.keys,
        containsAll([
          'LTSCALE',
          'CTAB',
          'PLOT SCALE',
          'LTYPE',
          'FONT',
          'STYLE',
          'DIMSTYLE',
          'ARROW',
          'VIEW',
        ]),
      );
      expect(readDwg(save.bytes).linetypes['Invalid']!.pattern, isEmpty);
    },
  );

  test(
    'keep a block with a bad attribute and drop only the overflowing reference',
    () {
      final drawing = CadDrawing(
        blocks: {
          'Symbol': CadBlock('Symbol', entities: [outline]),
        },
        modelSpace: [
          const CadInsert(
            p,
            block: 'Symbol',
            position: a,
            clip: [a, b, c],
            attributes: [CadText(p, position: a, text: 'untagged', height: 2)],
          ),
          const CadInsert(
            p,
            block: 'Symbol',
            position: b,
            scale: CadVec3(1e19, 1, 1),
          ),
          const CadText(
            p,
            position: a,
            text: 'abc',
            height: 2,
            style: 'Missing',
          ),
          const CadSpline(
            p,
            degree: 2,
            controlPoints: [a, b, c],
            fitPoints: [a, c],
            knots: [0, 0, 0, 1, 1, 1],
          ),
        ],
      );
      final save = encodeDwg(drawing);
      expect(save.unsaved, {'ATTRIB': 1, 'CLIP': 1, 'INSERT': 1});
      expect(save.simplified, containsPair('SPLINE', 1));
      expect(save.simplified, containsPair('STYLE', 1));
      final copy = readDwg(save.bytes);
      expect(copy.modelSpace, hasLength(3));
      expect((copy.modelSpace.first as CadInsert).attributes, isEmpty);
    },
  );

  test('a corrupt checksum warns without dropping readable geometry', () {
    final bytes = encodeDwg(sampleDrawing([outline])).bytes;
    final file = readR15Container(bytes, DwgVersion.r2000);
    final reader = DwgObjectReader(file);
    final line = file.objectMap.keys.singleWhere(
      (h) => reader.peekType(h) == DwgType.line,
    );
    final object = BitReader(bytes, bitPosition: file.objectMap[line]! * 8);
    final length = object.readMS();
    bytes[object.bitPosition ~/ 8 + length] ^= 1;
    final recovered = readDwg(bytes);
    expect(recovered.modelSpace.single, isA<CadLine>());
    expect(recovered.diagnostics.single.level, CadDiagnosticLevel.warning);
  });

  test('ODA chapters 3, 9–11, 20 and 23–26', () {
    final d = sampleDrawing(
      families.values.expand((es) => es).toList(),
      sheets: true,
      blocks: true,
    );
    d.blocks['Design'] = CadBlock('Design', source: 'A' * 30000);
    checkContainer(encodeDwg(d).bytes);
  });
}

void checkContainer(Uint8List bytes) {
  final r = ByteData.sublistView(bytes);
  int u16(int i) => r.getUint16(i, Endian.little);
  int u32(int i) => r.getUint32(i, Endian.little);
  int crc(int start, int end) => dwgCrc16(bytes, 0xc0c1, start, end);
  String hex(int start) => bytes
      .sublist(start, start + 16)
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
  void section(int start, int length, String marker) {
    expect(hex(start), marker);
    for (var i = 0; i < 16; i++) {
      expect(bytes[start + i] ^ bytes[start + length - 16 + i], 255);
    }
  }

  expect(String.fromCharCodes(bytes.take(6)), 'AC1015');
  expect(u32(21), 6);
  expect(u16(79), dwgCrc16(bytes, 0, 0, 79) ^ 0x8461);
  expect(hex(81), '95a04e2899821ae55e41e05f9d3a4d00');
  int pos(int i) => u32(26 + 9 * i);
  int len(int i) => u32(30 + 9 * i);
  for (var i = 0; i < 2; i++) {
    section(
      pos(i),
      len(i),
      i == 0
          ? 'cf7b1f23fdde38a95f7c68b84e6d335f'
          : '8da1c4b8c4a9f8c5c0dcf45fe7cfb68a',
    );
    expect(u32(pos(i) + 16), len(i) - 38);
    final last = pos(i) + len(i) - 18;
    expect(u16(last), crc(pos(i) + 16, last));
  }
  final file = readR15Container(bytes, DwgVersion.r2000);
  final map = file.objectMap;
  expect(file.classes.values.map((c) => c.dxfName), [
    'ACDBDICTIONARYWDFLT',
    'ACDBPLACEHOLDER',
    'LAYOUT',
  ]);
  // Walk the variables, independently of the section size. A locator
  // CRC alone cannot catch a missing field before the checksum.
  final vars = readHeaderVars(file.headerVars!, file.version);
  expect(vars.problem, isNull);
  final tail = BitReader(
    bytes,
    bitPosition: (pos(0) + 20) * 8 + vars.afterPlotStyleType!,
  );
  // The writer uses CEPSNTYPE 0, so CPSNID is absent.
  expect(tail.readT(), isEmpty);
  expect(tail.readT(), isEmpty);
  for (var i = 0; i < 5; i++) {
    final ref = tail.readHandle();
    expect(ref.code, 5);
    expect(map, contains(ref.value));
  }
  expect([for (var i = 0; i < 4; i++) tail.readBS()], [-1, -1, -1, -1]);
  expect((tail.bitPosition + 7) ~/ 8, pos(0) + len(0) - 18);
  final aux = pos(5);
  expect(aux, 97);
  expect(len(5), 123);
  expect(bytes.sublist(aux, aux + 3), [255, 119, 1]);
  for (final i in [3, 23, 27]) {
    expect(u16(aux + i), 23);
    expect(u16(aux + i + 2), 6);
  }
  expect(u32(aux + 7), 1);
  expect(u32(aux + 79), map.keys.last + 1);
  expect(u32(aux + 103), 1);
  expect(u32(13), aux + 123);
  expect(pos(0), u32(13) + 37);
  expect(len(4), 4);
  expect(u16(pos(4)), 0);
  expect(u16(pos(4) + 2), anyOf(0, 1));
  expect(pos(1) + len(1) + 512, map.values.first);
  expect(len(3), 53);
  expect(u32(pos(3) + 4), map.length + 3);
  expect(u32(pos(3) + 16), map.values.first);
  var page = pos(2);
  do {
    final size = r.getUint16(page);
    expect(size, inInclusiveRange(2, 2032));
    expect(r.getUint16(page + size), crc(page, page + size));
    page += size + 2;
    if (size == 2) break;
  } while (page < pos(3));
  expect(page, pos(3));
  final second = pos(3) + len(3), size = u32(second + 16);
  section(second, size + 32, 'd47b21ce28939fbf53244009123caa01');
  final stop = second + 16 + size - 10;
  expect(u16(stop), crc(second + 16, stop));
  final hdr = BitReader(bytes, bitPosition: (second + 20) * 8);
  expect(hdr.readBL(), second);
  expect(hdr.readBytes(13), bytes.take(13));
  expect(hdr.readBS(), 23 | (6 << 8));
  expect(hdr.readRS(), 30);
  expect(hdr.readBS(), 6);
  for (var i = 0; i < 6; i++) {
    expect(hdr.readRC(), i);
    expect(hdr.readBL(), i == 4 ? 0 : pos(i));
    expect(hdr.readBL(), i == 4 ? 0 : len(i));
  }
  expect(hdr.readBS(), 14);
  for (var i = 0; i < 14; i++) {
    final n = hdr.readRC();
    expect(hdr.readRC(), i);
    var id = 0;
    for (var j = 0; j < n; j++) {
      id = id * 256 + hdr.readRC();
    }
    if (i == 0) {
      expect(id, map.keys.last + 1);
    } else {
      expect(map.containsKey(id), isTrue);
    }
  }
  expect(pos(4), second + size + 32);
  expect(pos(4) + len(4), bytes.length);
  section(u32(13), 37, '1f256d07d43628289d57ca3f9d44102b');
  final reader = DwgObjectReader(file);
  final refs = <int, List<DwgHandleRef>>{};
  final owners = <int, int>{}, byMode = <int, int>{};
  var end = map.values.first;
  for (final entry in map.entries) {
    final h = entry.key, at = entry.value;
    expect(at, end);
    final o = BitReader(bytes, bitPosition: at * 8);
    final size = o.readMS(), start = o.bitPosition;
    end = start ~/ 8 + size + 2;
    expect(u16(end - 2), crc(at, end - 2));
    final type = o.readBS();
    final bits = o.readRL();
    expect(o.readHandle().value, h);
    o
      ..bitPosition = start + bits
      ..bitLimit = (end - 2) * 8;
    final list = refs[h] = [];
    while (o.bitsRemaining >= 8) {
      final ref = o.readHandle();
      if (ref.value == 0) continue;
      expect(map.containsKey(ref.value), isTrue, reason: '$h to ${ref.value}');
      list.add(ref);
    }
    final (obj, entity) = reader.open(h)!;
    if (type == DwgType.blockHeader) {
      final name = obj.readTV().toUpperCase();
      if (name == '*MODEL_SPACE') byMode[2] = h;
      if (name == '*PAPER_SPACE') byMode[1] = h;
    }
    final owner = entity == null
        ? obj.owner
        : byMode[entity.entmode] ?? entity.owner;
    if (owner != 0) owners[h] = owner;
  }
  expect(end, pos(2));
  for (final entry in owners.entries) {
    final h = entry.key, owner = entry.value;
    // The block (or polyline/insert) names its ends. Interiors are
    // doubly linked to the other children of this same owner.
    final direct = refs[owner]!.any((r) => r.value == h);
    if (!direct) {
      final links = refs[h]!.where((r) => r.code == 4 && r.value != owner);
      expect(links.length, greaterThanOrEqualTo(2));
      for (final link in links.take(2)) {
        expect(owners[link.value], owner);
        expect(refs[link.value]!.any((r) => r.value == h), isTrue);
      }
    }
  }
}
