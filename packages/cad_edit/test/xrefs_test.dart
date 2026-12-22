import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps();

CadLine line(CadEntityProps p, [double x = 0]) =>
    CadLine(p, start: CadVec3(x, 0), end: CadVec3(x + 1, 0));

CadInsert insert(
  String block, {
  double x = 0,
  List<CadText> attributes = const [],
}) => CadInsert(
  p0,
  block: block,
  position: CadVec3(x, 0),
  attributes: attributes,
);

CadBlock xref(String name, String path, {bool overlay = false}) =>
    CadBlock(name, isXref: true, isOverlay: overlay, xrefPath: path);

CadDrawing drawing(
  List<CadEntity> entities, {
  List<CadBlock> blocks = const [],
  List<CadLayer> layers = const [],
}) => CadDrawing(
  modelSpace: entities,
  blocks: {for (final b in blocks) b.name: b},
  layers: {for (final l in layers) l.name: l},
);

void main() {
  test('file names from stored paths', () {
    expect(xrefFileName(r'..\refs\Site Plan.dwg'), 'Site Plan.dwg');
    expect(xrefFileName('/a/b/site.dxf'), 'site.dxf');
    expect(xrefFileName(r'C:\a.b\site'), 'site.dwg');
    expect(xrefFileName(''), '');
    final d = drawing(
      [],
      blocks: [
        xref('A', r'x\site.dwg'),
        xref('B', 'SITE.DWG'),
        xref('C', ''),
        xref('D', 'grid'),
        CadBlock('E'),
      ],
    );
    expect(xrefFiles(d), ['site.dwg', 'grid.dwg']);
  });

  test('draws the referenced drawing with its own layers and blocks', () {
    final site = CadDrawing(
      layers: {
        '0': const CadLayer('0', color: CadIndexColor(5)),
        'Walls': const CadLayer(
          'Walls',
          color: CadIndexColor(1),
          linetype: 'Dashed',
        ),
        'Grid': const CadLayer('Grid', on: false, linetype: 'Continuous'),
      },
      linetypes: {
        'Continuous': const CadLinetype('Continuous'),
        'Dashed': const CadLinetype('Dashed', pattern: [2, -1]),
      },
      textStyles: {'Notes': const CadTextStyle('Notes', font: 'romans')},
      modelSpace: [
        line(const CadEntityProps(layer: 'Walls')),
        line(p0),
        line(const CadEntityProps(linetype: CadLinetypeRef.named('Dashed'))),
        const CadText(
          p0,
          text: 'T',
          position: CadVec3.zero,
          height: 1,
          style: 'Notes',
        ),
        const CadMText(
          p0,
          text: 'M',
          position: CadVec3.zero,
          height: 1,
          style: 'Notes',
        ),
        insert(
          'Door',
          attributes: const [
            CadAttribute(
              CadEntityProps(layer: 'Walls'),
              tag: 'NO',
              text: '7',
              position: CadVec3.zero,
              height: 1,
              style: 'Notes',
            ),
          ],
        ),
        const CadViewport(
          p0,
          center: CadVec3.zero,
          width: 1,
          height: 1,
          viewCenter: CadVec3.zero,
          viewHeight: 1,
        ),
      ],
      blocks: {
        'Door': CadBlock(
          'Door',
          entities: [line(const CadEntityProps(layer: 'Walls'), 5)],
        ),
        '*Paper_Space': CadBlock('*Paper_Space', entities: [line(p0)]),
      },
    );
    final host = drawing(
      [
        const CadInsert(
          CadEntityProps(layer: 'Refs'),
          block: 'SITE',
          position: CadVec3(100, 0),
        ),
      ],
      blocks: [
        xref('SITE', 'site.dwg'),
        // What some files keep of an xref's own blocks.
        CadBlock('SITE|DOOR'),
        // A block of the host's with the same name stays apart.
        CadBlock('Door', entities: [line(p0, 50)]),
      ],
      layers: [
        const CadLayer('Refs', color: CadIndexColor(3)),
        const CadLayer('SITE|GRID', color: CadIndexColor(2)),
      ],
    );
    final asked = <String>[];
    attachXrefs(host, (f) {
      asked.add(f);
      return site;
    });
    expect(asked, ['site.dwg']);
    expect(host.diagnostics, isEmpty);

    final es = host.block('SITE')!.entities;
    expect(es.map((e) => e.props.layer), [
      'SITE|Walls',
      '0',
      '0',
      '0',
      '0',
      '0',
    ]);
    expect(es[2].props.linetype.name, 'SITE|Dashed');
    expect((es[3] as CadText).style, 'SITE|Notes');
    expect((es[4] as CadMText).style, 'SITE|Notes');
    final door = es[5] as CadInsert;
    expect(door.block, 'SITE|Door');
    expect(door.attributes.single.props.layer, 'SITE|Walls');
    expect(door.attributes.single.style, 'SITE|Notes');
    expect((door.attributes.single as CadAttribute).tag, 'NO');

    final walls = host.layers['SITE|Walls']!;
    expect(walls.fromXref, isTrue);
    expect(walls.linetype, 'SITE|Dashed');
    expect(walls.color, const CadIndexColor(1));
    // The host's own word on a layer wins.
    expect(host.layer('SITE|Grid')!.color, const CadIndexColor(2));
    expect(host.layer('SITE|Grid')!.fromXref, isFalse);
    expect(host.layer('0'), isNull);
    expect(host.linetypes.keys, ['SITE|Dashed']);
    expect(host.linetypes.values.single.fromXref, isTrue);
    expect(host.textStyles['SITE|Notes']!.font, 'romans');
    expect(host.textStyles['SITE|Notes']!.fromXref, isTrue);
    expect(host.blocks.keys, ['SITE', 'Door', 'SITE|Door']);
    expect(host.block('SITE|Door')!.fromXref, isTrue);
    expect(host.block('SITE')!.fromXref, isFalse);
    expect(site.modelSpace, hasLength(7), reason: 'the source is untouched');

    final strokes = CadDisplayListBuilder(host)
        .buildModel()
        .primitives
        .where((p) => p.layer == 'SITE|Walls');
    expect(strokes, isNotEmpty);
    // Layer 0 content takes the layer it is inserted on.
    expect(
      CadDisplayListBuilder(host).buildModel().layers,
      containsAll(['Refs', 'SITE|Walls']),
    );
  });

  test('nested xrefs load once under their own names, overlays do not', () {
    final files = {
      'site.dwg': drawing(
        [insert('GRID'), insert('OVER'), insert('Shared')],
        blocks: [
          xref('GRID', r'refs\grid.dwg'),
          xref('OVER', 'over.dwg', overlay: true),
          xref('Shared', 'shared.dwg'),
        ],
        layers: [
          const CadLayer('GRID|Lines', color: CadIndexColor(4)),
          const CadLayer('OVER|Lines'),
        ],
      ),
      'grid.dwg': drawing(
        [line(const CadEntityProps(layer: 'Lines')), insert('BACK')],
        blocks: [xref('BACK', 'SITE.dwg')],
        layers: [const CadLayer('Lines', color: CadIndexColor(6))],
      ),
      'shared.dwg': drawing([line(p0)]),
      'over.dwg': drawing([line(p0)]),
    };
    final host = drawing(
      [insert('SITE')],
      blocks: [
        xref('SITE', 'site.dwg'),
        xref('Top', 'over.dwg', overlay: true),
        // Takes the name a nested xref wants.
        CadBlock('Shared', entities: [line(p0, 9)]),
      ],
    );
    attachXrefs(host, (f) => files[f.toLowerCase()]);
    expect(host.diagnostics, isEmpty);
    expect(host.block('SITE')!.entities.map((e) => (e as CadInsert).block), [
      'GRID',
      'SITE|Shared',
    ]);
    expect(host.block('Top')!.entities, hasLength(1));
    expect(host.block('GRID')!.entities, hasLength(2));
    expect(host.block('GRID')!.fromXref, isTrue);
    expect(host.block('SITE|Shared')!.entities, hasLength(1));
    expect(host.block('OVER'), isNull);
    expect(host.layer('OVER|Lines'), isNull);
    // The drawing in between has its say on the nested layer.
    expect(host.layer('GRID|Lines')!.color, const CadIndexColor(4));
    // GRID references SITE again: not followed.
    expect(host.block('BACK')!.entities, isEmpty);
    expect(CadDisplayListBuilder(host).buildModel().primitives, isNotEmpty);
  });

  test('an xref the host shares with its reference is one block', () {
    final host = drawing(
      [insert('A'), insert('B')],
      blocks: [xref('A', 'a.dwg'), xref('B', 'b.dwg')],
    );
    attachXrefs(
      host,
      (f) => f == 'a.dwg'
          ? drawing([insert('B')], blocks: [xref('B', 'b.dwg')])
          : drawing([line(p0)]),
    );
    expect(host.blocks.keys, ['A', 'B']);
    expect(host.block('B')!.fromXref, isFalse);
    expect(host.block('B')!.entities, hasLength(1));
  });

  test('missing and broken files leave the xref empty and are reported', () {
    final host = drawing(
      [insert('A')],
      blocks: [
        xref('A', 'a.dwg'),
        xref('A2', 'A.dwg'),
        xref('B', 'b.dwg'),
        xref('C', 'c.dwg'),
        xref('NONE', ''),
      ],
    );
    attachXrefs(
      host,
      (f) => switch (f) {
        'b.dwg' => throw const FormatException('bad'),
        'c.dwg' => CadDrawing(
          modelSpace: [line(p0)],
          diagnostics: const [
            CadDiagnostic(CadDiagnosticLevel.info, 'chatter'),
            CadDiagnostic(CadDiagnosticLevel.error, 'half gone'),
          ],
        ),
        _ => null,
      },
    );
    expect(host.block('A')!.entities, isEmpty);
    expect(host.block('C')!.entities, hasLength(1));
    expect(
      host.diagnostics.map((d) => '$d'),
      unorderedEquals([
        'error: c.dwg: half gone',
        'warning: reference b.dwg not drawn: FormatException: bad',
        matches(RegExp(r'^info: referenced files not supplied: [aA]\.dwg$')),
      ]),
    );
  });

  test('an xref does not explode, and pastes as an xref', () {
    final host = drawing(
      [insert('A')],
      blocks: [xref('A', 'a.dwg', overlay: true)],
    );
    attachXrefs(
      host,
      (_) => drawing(
        [insert('B')],
        blocks: [
          CadBlock('B', entities: [line(const CadEntityProps(layer: 'L'))]),
        ],
        layers: [const CadLayer('L')],
      ),
    );
    expect(explodeEntity(host.modelSpace.single, host), isNull);

    final (_, define) = CadClipboard(
      host,
      host.modelSpace,
    ).pasteInto(drawing([]));
    final byName = {for (final b in define.blocks) b.name: b};
    expect(byName['A']!.isXref, isTrue);
    expect(byName['A']!.isOverlay, isTrue);
    expect(byName['A']!.fromXref, isFalse);
    expect(byName['A|B']!.fromXref, isTrue);
    expect(define.layers.single.fromXref, isTrue);
  });
}
