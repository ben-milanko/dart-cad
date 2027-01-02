import 'package:cad_model/cad_model.dart';

const p = CadEntityProps(
  layer: 'Detail',
  linetype: CadLinetypeRef.named('Dash'),
  lineweight: 35,
);
const a = CadVec3(1, 2),
    b = CadVec3(21, 2),
    c = CadVec3(21, 12),
    d = CadVec3(1, 12);
const style = CadDimStyle('Detail', {140: 1.5, 41: 1.2, 271: 2});
const outline = CadLine(p, start: a, end: b);
const windows = [
  CadViewport(
    p,
    center: CadVec3(148, 105),
    width: 297,
    height: 210,
    viewCenter: CadVec3(148, 105),
    viewHeight: 210,
  ),
  CadViewport(
    p,
    center: CadVec3(80, 70),
    width: 140,
    height: 120,
    viewCenter: CadVec3(12, 10),
    viewHeight: 60,
    locked: true,
    frozenLayers: ['Notes'],
  ),
];
final families = <String, List<CadEntity>>{
  'curves': const [
    outline,
    CadPoint(p, position: c),
    CadCircle(p, center: CadVec3(40, 10), radius: 7),
    CadArc(
      p,
      center: CadVec3(60, 10),
      radius: 6,
      startAngle: 0.3,
      endAngle: 2.5,
    ),
    CadEllipse(
      p,
      center: CadVec3(85, 10),
      majorAxis: CadVec3(10, 0),
      ratio: 0.5,
    ),
    CadRay(p, start: CadVec3(2, 0), direction: CadVec3(1, 0)),
    CadRay(p, start: CadVec3(0, 1), direction: CadVec3(0, 1), bothWays: true),
  ],
  'multilines': [
    CadMLine(
      p,
      style: const CadMLineStyle(
        'Rails',
        flags: CadMLineStyle.startLine,
        elements: [
          CadMLineElement(offset: 1, linetype: CadLinetypeRef.named('Dash')),
          CadMLineElement(offset: -1, color: CadIndexColor(5)),
        ],
      ),
      vertices: [
        for (final point in [const CadVec3(30, 135), const CadVec3(90, 135)])
          CadMLineVertex(
            point,
            direction: const CadVec3(1, 0),
            miter: const CadVec3(0, 1),
            params: const [
              [1, 0],
              [-1, 0],
            ],
          ),
      ],
    ),
  ],
  'polylines': const [
    CadPolyline(
      p,
      closed: true,
      vertices: [
        CadPolylineVertex(5, 20),
        CadPolylineVertex(25, 20, bulge: 1),
        CadPolylineVertex(25, 30),
      ],
    ),
    CadPolyline(
      p,
      is3d: true,
      vertices: [
        CadPolylineVertex(45, 20),
        CadPolylineVertex(50, 25, z: 6),
        CadPolylineVertex(58, 23, z: 3),
      ],
    ),
    CadSpline(
      p,
      degree: 2,
      controlPoints: [CadVec3(70, 20), CadVec3(80, 40), CadVec3(90, 20)],
      knots: [0, 0, 0, 1, 1, 1],
      weights: [1, 2, 1],
    ),
  ],
  'faces': const [
    CadSolid(p, corners: [a, b, d, c]),
    CadFace(
      p,
      corners: [
        CadVec3(30, 0),
        CadVec3(40, 0),
        CadVec3(40, 10, 5),
        CadVec3(30, 10, 5),
      ],
      hiddenEdges: 2,
    ),
  ],
  'text': const [
    CadText(
      p,
      text: 'Plate Ω 角',
      position: CadVec3(2, 45),
      height: 3,
      style: 'Labels',
    ),
    CadMText(
      p,
      text: r'First\PSecond',
      position: CadVec3(50, 45),
      height: 3,
      width: 35,
    ),
  ],
  'blocks': const [
    CadInsert(
      p,
      block: 'Mark',
      position: CadVec3(5, 60),
      attributes: [
        CadAttribute(
          p,
          tag: 'ID',
          text: 'P4',
          position: CadVec3(6, 61),
          height: 1,
        ),
      ],
    ),
    CadInsert(
      p,
      block: 'Pair',
      position: CadVec3(35, 60),
      rows: 2,
      columns: 2,
      columnSpacing: 25,
      rowSpacing: 15,
    ),
  ],
  'hatches': [
    for (final dx in [0.0, 35.0])
      CadHatch(
        p,
        solid: dx == 0,
        pattern: dx == 0 ? 'SOLID' : 'ANSI31',
        patternLines: dx == 0
            ? const []
            : const [
                CadHatchLine(
                  angle: 0,
                  base: CadVec3.zero,
                  offset: CadVec3(0, 2),
                ),
              ],
        loops: [
          for (final r in [0.0, 6.0])
            [
              CadPolylineVertex(dx + r, 95 + r),
              CadPolylineVertex(dx + 24 - r, 95 + r),
              CadPolylineVertex(dx + 24 - r, 115 - r),
              CadPolylineVertex(dx + r, 115 - r),
            ],
        ],
      ),
  ],
  'dimensions': [
    for (final k in CadDimensionKind.values)
      CadDimension(
        p,
        kind: k,
        style: style,
        points: switch (k) {
          CadDimensionKind.angularPoints => [a, b, d, const CadVec3(7, 8)],
          CadDimensionKind.angularLines => [a, b, a, d, const CadVec3(7, 8)],
          CadDimensionKind.diameter || CadDimensionKind.radius => [a, b],
          _ => [a, b, c],
        },
      ).redrawn()!,
    const CadLeader(p, vertices: [a, c, d]),
    const CadTolerance(p, text: '0.1', position: CadVec3(5, 130)),
  ],
};

CadDrawing sampleDrawing(
  List<CadEntity> entities, {
  bool sheets = false,
  bool blocks = false,
}) => CadDrawing(
  units: CadUnits.millimeters,
  linetypeScale: 1.25,
  modelSpace: entities,
  layers: {
    '0': const CadLayer('0'),
    'Detail': const CadLayer(
      'Detail',
      color: CadIndexColor(3),
      linetype: 'Dash',
      lineweight: 25,
    ),
    'Notes': const CadLayer(
      'Notes',
      locked: true,
      frozen: true,
      on: false,
      plottable: false,
    ),
  },
  linetypes: {
    'Dash': const CadLinetype('Dash', pattern: [4, -2]),
  },
  textStyles: {
    'Labels': const CadTextStyle('Labels', font: 'arial.ttf', widthFactor: 0.8),
  },
  dimStyles: {'Detail': style},
  blocks: {
    if (blocks) ...{
      'Mark': CadBlock(
        'Mark',
        entities: [
          outline,
          const CadAttributeDefinition(
            p,
            tag: 'ID',
            text: 'P0',
            position: a,
            height: 1,
            prompt: 'Number',
          ),
        ],
      ),
      'Pair': CadBlock(
        'Pair',
        entities: [
          const CadInsert(p, block: 'Mark', position: a),
          const CadInsert(p, block: 'Mark', position: d),
        ],
      ),
    },
    if (sheets)
      for (final name in ['*Paper_Space', '*Paper_Space0'])
        name: CadBlock(name, entities: [...windows, outline]),
  },
  layouts: [
    if (sheets)
      for (var i = 0; i < 2; i++)
        CadLayout(
          'Sheet ${i + 1}',
          block: i == 0 ? '*Paper_Space' : '*Paper_Space0',
          tabOrder: i + 1,
          unitsPerMm: i + 1.0,
          page: const CadPageSetup(width: 297, height: 210, left: 5),
        ),
  ],
);

Map<String, CadDrawing> samples() => {
  for (final e in families.entries)
    e.key: sampleDrawing(e.value, blocks: e.key == 'blocks'),
  'Frame': sampleDrawing([outline]),
  'Plan': sampleDrawing([const CadCircle(p, center: c, radius: 3)]),
  'xrefs':
      sampleDrawing([
          outline,
          const CadInsert(p, block: 'Frame', position: CadVec3(10, 20)),
          const CadInsert(p, block: 'Plan', position: CadVec3(1, 2)),
        ])
        ..blocks.addAll({
          for (final name in ['Frame', 'Plan'])
            name: CadBlock(
              name,
              isXref: true,
              isOverlay: name == 'Plan',
              xrefPath: '$name.dwg',
            ),
        }),
  'sheets': sampleDrawing([outline], sheets: true),
  'everything': sampleDrawing(
    families.values.expand((l) => l).toList(),
    sheets: true,
    blocks: true,
  ),
  'large': sampleDrawing([
    for (var i = 0; i < 100000; i++)
      CadLine(
        p,
        start: CadVec3(i % 500 * 2.0, i ~/ 500 * 2.0),
        end: CadVec3(i % 500 * 2.0 + 1, i ~/ 500 * 2.0 + 1),
      ),
  ]),
};
