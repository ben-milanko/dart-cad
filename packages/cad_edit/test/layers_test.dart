// Layer edits: visibility, renaming and deleting, with undo.
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

CadEntityProps _on(String layer) => CadEntityProps(layer: layer);

CadAttribute _attribute(String layer) => CadAttribute(
  _on(layer),
  tag: 'NO',
  text: '1',
  position: CadVec3.zero,
  height: 1,
);

/// Something on `Walls` in every place a layer name can be.
CadDrawing _drawing() => CadDrawing(
  layers: {
    '0': const CadLayer('0'),
    'Walls': const CadLayer('Walls', color: CadIndexColor(1), lineweight: 50),
    'Doors': const CadLayer('Doors'),
    'Empty': const CadLayer('Empty'),
  },
  modelSpace: [
    CadLine(_on('Walls'), start: CadVec3.zero, end: const CadVec3(1, 0)),
    CadLine(_on('WALLS'), start: CadVec3.zero, end: const CadVec3(2, 0)),
    CadLine(_on('Doors'), start: CadVec3.zero, end: const CadVec3(3, 0)),
    CadInsert(
      _on('Doors'),
      block: 'B',
      position: CadVec3.zero,
      attributes: [_attribute('Walls'), _attribute('0')],
    ),
  ],
  blocks: {
    'B': CadBlock(
      'B',
      entities: [
        CadPoint(_on('Walls'), position: CadVec3.zero),
        CadAttributeDefinition.of(_attribute('Walls'), prompt: 'Number?'),
        CadAttributeDefinition.of(_attribute('0')),
      ],
    ),
    'Sheet': CadBlock(
      'Sheet',
      entities: [
        CadViewport(
          _on('0'),
          center: CadVec3.zero,
          width: 10,
          height: 10,
          viewCenter: CadVec3.zero,
          viewHeight: 10,
          frozenLayers: const ['walls', 'Empty'],
          layerLooks: const {
            'WALLS': CadLayerLook(color: CadIndexColor(1)),
            'Empty': CadLayerLook(lineweight: 5),
          },
        ),
      ],
    ),
  },
);

/// Every layer name in the drawing, in order.
List<String> _names(CadDrawing d) => [
  for (final l in d.layers.entries) '${l.key}=${l.value.name}',
  for (final list in [
    d.modelSpace,
    for (final b in d.blocks.values) b.entities,
  ])
    for (final e in list) ...[
      ...layersOf(e),
      if (e is CadViewport) ...[...e.frozenLayers, ...e.layerLooks.keys],
    ],
  for (final b in d.blocks.values)
    for (final a in b.attributeDefinitions) a.props.layer,
];

void main() {
  test('combined definitions carry the previous choice through undo', () {
    final d = _drawing(), view = Object();
    final s = CadEditSession(d);
    const layer = CadLayer('Outline', locked: true);
    s.defineLayer(
      layer,
      from: 'Walls',
      label: 'Set',
      previous: (view: view, name: 'Doors'),
    );
    expect(d.modelSpace.first.props.layer, 'Outline');
    expect(s.lastLayerChange!.current, (view: view, name: 'Outline'));
    s.undo();
    expect(d.modelSpace.first.props.layer, 'Walls');
    expect(s.lastLayerChange!.current, (view: view, name: 'Doors'));
    s.redo();
    expect(d.layer('Outline'), same(layer));
    s.defineLayer(const CadLayer('New'), label: 'Add');
    expect(s.lastLayerChange!.renamed, isNull);
    s.undo();
    expect(d.layer('New'), isNull);
  });

  test('putLayers is one step, and says whether to redraw', () {
    final d = _drawing();
    final s = CadEditSession(d);
    s.putLayers([
      for (final n in ['Walls', 'doors']) d.layer(n)!.copyWith(on: false),
    ]);
    expect(d.layers['Walls']!.on, isFalse);
    expect(d.layers['Walls']!.lineweight, 50);
    expect(d.layers['Doors']!.on, isFalse);
    expect(d.layers, hasLength(4));
    expect(s.dirty, isTrue);
    expect(s.lastLayerChange!.redraw, isFalse);
    s.undo();
    expect(d.layers['Walls']!.on, isTrue);
    expect(d.layers['Doors']!.on, isTrue);
    expect(s.dirty, isFalse);

    s.putLayer(d.layer('Walls')!.copyWith(frozen: true));
    expect(s.lastLayerChange!.redraw, isTrue);
    s.putLayer(const CadLayer('New', on: false));
    expect(s.lastLayerChange!.redraw, isFalse);
    s.undo();
    expect(d.layer('New'), isNull);

    final revision = s.revision;
    s.putLayers([]);
    expect(s.revision, revision);

    s.change(d.modelSpace, remove: [d.modelSpace.first]);
    expect(s.lastLayerChange, isNull);
  });

  test('renameLayer takes everything on the layer along', () {
    final d = _drawing();
    final s = CadEditSession(d);
    final before = _names(d);
    final entities = [...d.modelSpace];
    final list = d.blocks['B']!.entities;

    s.renameLayer('Walls', 'A-WALL');
    final after = _names(d);
    expect(after, [
      for (final n in before)
        n == 'Walls=Walls'
            ? 'A-WALL=A-WALL'
            : (n.toUpperCase() == 'WALLS' ? 'A-WALL' : n),
    ]);
    expect(d.layer('A-WALL')!.color, const CadIndexColor(1));
    expect(d.layer('Walls'), isNull);
    expect(d.modelSpace[2], same(entities[2]));
    final insert = d.modelSpace[3] as CadInsert;
    expect((insert.attributes.first as CadAttribute).tag, 'NO');
    expect(d.blocks['B']!.attributeDefinitions.first.prompt, 'Number?');
    // Earlier undo steps hold this list.
    expect(d.blocks['B']!.entities, same(list));
    expect(s.lastLayerChange!.renamed, ('Walls', 'A-WALL'));
    expect(s.lastLayerChange!.replaced[entities[0]], same(d.modelSpace[0]));

    s.undo();
    expect(_names(d), before);
    expect(d.modelSpace[0], same(entities[0]));
    expect(s.lastLayerChange!.renamed, ('A-WALL', 'Walls'));
    s.redo();
    expect(_names(d), after);
  });

  test('renaming a layer that objects use but nothing defines', () {
    final d = CadDrawing(
      modelSpace: [CadPoint(_on('X'), position: CadVec3.zero)],
    );
    final s = CadEditSession(d)..renameLayer('X', 'Y');
    expect(d.modelSpace.single.props.layer, 'Y');
    expect(d.layers.keys, ['Y']);
    s.undo();
    expect(d.modelSpace.single.props.layer, 'X');
    expect(d.layers, isEmpty);
  });

  test('removeLayer, and which layers are in use', () {
    final d = _drawing();
    final s = CadEditSession(d);
    expect(s.layersInUse(), {'0', 'WALLS', 'DOORS'});
    final before = _names(d);
    s.removeLayer('empty');
    expect(d.layers.keys, ['0', 'Walls', 'Doors']);
    // A viewport that still named it would bring it back on saving.
    final viewport = d.blocks['Sheet']!.entities.single as CadViewport;
    expect(viewport.frozenLayers, ['walls']);
    s.undo();
    expect(_names(d), before);
    s.removeLayer('nothing');
    expect(s.canUndo, isFalse);
  });
}
