import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

CadEntityProps on(String layer, [String? linetype]) => CadEntityProps(
  layer: layer,
  linetype: linetype == null
      ? CadLinetypeRef.byLayer
      : CadLinetypeRef.named(linetype),
);

CadLine line(String layer, [String? linetype]) =>
    CadLine(on(layer, linetype), start: CadVec3.zero, end: const CadVec3(1, 0));

CadInsert insert(String block) =>
    CadInsert(on('0'), block: block, position: CadVec3.zero);

CadDrawing drawing() {
  final blocks = [
    CadBlock(
      '*Paper_Space',
      entities: [
        CadViewport(
          on('0'),
          center: CadVec3.zero,
          width: 1,
          height: 1,
          viewCenter: CadVec3.zero,
          viewHeight: 1,
          frozenLayers: const ['Frozen'],
          layerLooks: const {'Recolored': CadLayerLook(linetype: 'InView')},
        ),
      ],
    ),
    CadBlock('Used', entities: [line('InUsed'), insert('Nested')]),
    CadBlock('Nested', entities: [line('0', 'InNested')]),
    CadBlock('Loose', entities: [line('InLoose'), insert('Inner')]),
    CadBlock(
      'Inner',
      entities: [
        CadText(
          on('0'),
          text: 'x',
          position: CadVec3.zero,
          height: 1,
          style: 'InInner',
        ),
      ],
    ),
    CadBlock('Arrow'),
    CadBlock('LooseArrow'),
    CadBlock('View', viewOf: 'Viewed', hiddenLayers: {'Hidden'}),
    CadBlock('Viewed'),
    CadBlock('Other', isXref: true, xrefPath: 'other.dwg'),
    CadBlock('Other|Part', fromXref: true),
  ];
  return CadDrawing(
    blocks: {for (final b in blocks) b.name: b},
    layers: {
      for (final l in [
        const CadLayer('0'),
        const CadLayer('InUsed', linetype: 'OfLayer'),
        const CadLayer('InLoose', linetype: 'OfLoose'),
        const CadLayer('Frozen'),
        const CadLayer('Hidden'),
        const CadLayer('Current'),
        const CadLayer('Empty'),
        const CadLayer('Other|L', fromXref: true),
      ])
        l.name: l,
    },
    linetypes: {
      for (final l in const [
        CadLinetype('Continuous'),
        CadLinetype('OfLayer'),
        CadLinetype('OfLoose'),
        CadLinetype('InNested'),
        CadLinetype('OfMline'),
        CadLinetype('Spare'),
      ])
        l.name: l,
    },
    textStyles: {
      for (final s in const [
        CadTextStyle('Standard'),
        CadTextStyle('InInner'),
        CadTextStyle('OfDims'),
        CadTextStyle('OfSpareDims'),
        CadTextStyle('OfTolerance'),
      ])
        s.name: s,
    },
    dimStyles: {
      for (final s in const [
        CadDimStyle('Standard'),
        CadDimStyle('Dims', {
          CadDimVar.textStyle: 'OfDims',
          CadDimVar.block: 'Arrow',
        }),
        CadDimStyle('SpareDims', {
          CadDimVar.textStyle: 'OfSpareDims',
          CadDimVar.block: 'LooseArrow',
        }),
      ])
        s.name: s,
    },
    layouts: const [CadLayout('Sheet', block: '*Paper_Space')],
    modelSpace: [
      insert('used'), // names don't mind case
      insert('View'),
      insert('Missing'),
      CadLeader(
        on('0'),
        vertices: const [CadVec3.zero, CadVec3(1, 1)],
        style: 'DIMS',
      ),
      CadLeader(
        on('0'),
        vertices: const [CadVec3.zero, CadVec3(1, 1)],
        style: 'Undefined',
      ),
      CadTolerance(
        on('0'),
        text: '',
        position: CadVec3.zero,
        textStyle: 'OfTolerance',
      ),
    ],
  );
}

Map<String, List<String>> names(CadDefinitions d) => {
  'blocks': [for (final b in d.blocks) b.name],
  'layers': [for (final b in d.layers) b.name],
  'linetypes': [for (final b in d.linetypes) b.name],
  'textStyles': [for (final b in d.textStyles) b.name],
  'dimStyles': [for (final b in d.dimStyles) b.name],
};

void main() {
  test('finds what nothing uses, also what only that uses', () {
    expect(names(unusedDefinitions(drawing(), currentLayer: 'CURRENT')), {
      'blocks': ['Loose', 'Inner', 'LooseArrow'],
      'layers': ['InLoose', 'Empty'],
      'linetypes': ['OfLoose', 'OfMline', 'Spare'],
      'textStyles': ['InInner', 'OfSpareDims'],
      'dimStyles': ['SpareDims'],
    });
  });

  test('the current dimension style stays, with what it uses', () {
    final found = names(
      unusedDefinitions(drawing(), currentDimStyle: 'spareDIMS'),
    );
    expect(found['dimStyles'], isEmpty);
    expect(found['textStyles'], ['InInner']);
    expect(found['blocks'], ['Loose', 'Inner']);
  });

  test('one kind alone keeps what the others use', () {
    List<String> only(CadDefinitionKind k, String of) =>
        names(unusedDefinitions(drawing(), kinds: {k}))[of]!;
    expect(only(CadDefinitionKind.blocks, 'blocks'), ['Loose', 'Inner']);
    expect(only(CadDefinitionKind.blocks, 'layers'), isEmpty);
    expect(only(CadDefinitionKind.layers, 'layers'), ['Current', 'Empty']);
    expect(only(CadDefinitionKind.linetypes, 'linetypes'), [
      'OfMline',
      'Spare',
    ]);
    expect(only(CadDefinitionKind.textStyles, 'textStyles'), isEmpty);
    expect(only(CadDefinitionKind.dimStyles, 'dimStyles'), ['SpareDims']);
  });

  test('dimensions and multilines use things too', () {
    final d = drawing();
    d.modelSpace.addAll([
      CadDimension(
        on('Empty'),
        kind: CadDimensionKind.aligned,
        style: d.dimStyles['SpareDims']!,
        points: const [CadVec3.zero, CadVec3.zero, CadVec3.zero],
        picture: [line('InLoose')],
      ),
      CadMLine(
        on('0'),
        style: const CadMLineStyle(
          'M',
          elements: [
            CadMLineElement(linetype: CadLinetypeRef.named('OfMline')),
          ],
        ),
        vertices: const [],
      ),
    ]);
    expect(names(unusedDefinitions(d)), {
      'blocks': ['Loose', 'Inner'],
      'layers': ['Current'],
      'linetypes': ['Spare'],
      'textStyles': ['InInner'],
      'dimStyles': isEmpty,
    });
  });

  test('taking them out is one step that undo reverses in order', () {
    final d = drawing(), session = CadEditSession(d);
    final before = names(
      CadDefinitions(
        blocks: [...d.blocks.values],
        layers: [...d.layers.values],
        linetypes: [...d.linetypes.values],
        textStyles: [...d.textStyles.values],
        dimStyles: [...d.dimStyles.values],
      ),
    );
    session.removeDefinitions(unusedDefinitions(d));
    expect(d.blocks.containsKey('Loose'), isFalse);
    expect(d.block('loose'), isNull);
    expect(d.layers.keys, isNot(contains('Empty')));
    final left = unusedDefinitions(d);
    expect(names(left).values.every((l) => l.isEmpty), isTrue);
    session.undo();
    expect([...d.blocks.keys], before['blocks']);
    expect([...d.layers.keys], before['layers']);
    expect([...d.linetypes.keys], before['linetypes']);
    expect([...d.textStyles.keys], before['textStyles']);
    expect([...d.dimStyles.keys], before['dimStyles']);
    session.redo();
    expect(d.dimStyles.keys, isNot(contains('SpareDims')));
  });
}
