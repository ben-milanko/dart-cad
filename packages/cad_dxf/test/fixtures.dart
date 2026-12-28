import 'package:cad_model/cad_model.dart';

/// A drawing using every entity type and table property the writer
/// supports, with values that exercise the non-default paths.
CadDrawing richDrawing() {
  const red = CadEntityProps(layer: 'Walls', color: CadIndexColor(1));
  const tc = CadEntityProps(
    layer: 'Walls',
    color: CadTrueColor(0x3366CC),
    linetype: CadLinetypeRef.named('DASHED'),
    linetypeScale: 2.5,
    lineweight: 35,
    visible: false,
  );
  const byBlock = CadEntityProps(
    color: CadColor.byBlock,
    linetype: CadLinetypeRef.byBlock,
    lineweight: CadLineweight.byBlock,
  );
  const tilted = CadVec3(0, 0.6, 0.8);

  final model = <CadEntity>[
    const CadLine(red, start: CadVec3(0, 0, 0), end: CadVec3(10, 5, 1.5)),
    const CadLine(tc, start: CadVec3(-1, -2), end: CadVec3(3, 4)),
    const CadPoint(byBlock, position: CadVec3(1, 2, 3)),
    const CadCircle(red, center: CadVec3(5, 5), radius: 2.5),
    const CadCircle(
      CadEntityProps(),
      center: CadVec3(1, 1, 2),
      radius: 1,
      normal: tilted,
    ),
    const CadArc(
      red,
      center: CadVec3(1, 2),
      radius: 3,
      startAngle: 0.25,
      endAngle: 2.5,
    ),
    const CadArc(
      CadEntityProps(),
      center: CadVec3(1, 2, 0.5),
      radius: 3,
      startAngle: 1,
      endAngle: 4,
      normal: tilted,
    ),
    const CadEllipse(
      CadEntityProps(),
      center: CadVec3(10, 10, 0),
      majorAxis: CadVec3(4, 1, 0),
      ratio: 0.5,
      startParam: 0.5,
      endParam: 5,
    ),
    const CadPolyline(
      red,
      vertices: [
        CadPolylineVertex(0, 0, bulge: 0.5),
        CadPolylineVertex(10, 0),
        CadPolylineVertex(10, 10, bulge: -1),
      ],
      closed: true,
      elevation: 2,
      normal: tilted,
    ),
    const CadPolyline(
      CadEntityProps(),
      vertices: [
        CadPolylineVertex(0, 0, startWidth: 1, endWidth: 2),
        CadPolylineVertex(5, 0, startWidth: 2, endWidth: 0.5),
        CadPolylineVertex(5, 5, startWidth: 3, endWidth: 3),
      ],
      constantWidth: 3,
    ),
    const CadPolyline(
      CadEntityProps(),
      vertices: [
        CadPolylineVertex(0, 0, startWidth: 0.25, endWidth: 0.25),
        CadPolylineVertex(1, 1, startWidth: 0.25, endWidth: 0.25),
      ],
      constantWidth: 0.25,
    ),
    const CadPolyline(
      CadEntityProps(),
      vertices: [
        CadPolylineVertex(0, 0, z: 1),
        CadPolylineVertex(1, 2, z: 3),
        CadPolylineVertex(4, 5, z: 6),
      ],
      is3d: true,
      closed: true,
    ),
    const CadSolid(
      red,
      corners: [
        CadVec3(0, 0, 1),
        CadVec3(1, 0, 1),
        CadVec3(0, 1, 1),
        CadVec3(1, 1, 1),
      ],
      normal: tilted,
    ),
    const CadFace(
      CadEntityProps(),
      corners: [
        CadVec3(0, 0, 0),
        CadVec3(1, 0, 1),
        CadVec3(1, 1, 2),
        CadVec3(0, 1, 3),
      ],
      hiddenEdges: 5,
    ),
    const CadSpline(
      CadEntityProps(),
      degree: 3,
      knots: [0, 0, 0, 0, 1, 1, 1, 1],
      controlPoints: [
        CadVec3(0, 0),
        CadVec3(1, 2),
        CadVec3(3, 2),
        CadVec3(4, 0),
      ],
      weights: [1, 0.5, 0.5, 1],
      closed: true,
    ),
    const CadSpline(
      CadEntityProps(),
      degree: 3,
      fitPoints: [CadVec3(0, 0, 1), CadVec3(2, 3, 1), CadVec3(5, 1, 1)],
    ),
    const CadSpline(
      CadEntityProps(),
      degree: 3,
      fitPoints: [CadVec3(0, 0), CadVec3(2, 3), CadVec3(5, 1)],
      startTangent: CadVec3(0, 1),
      endTangent: CadVec3(1, 0),
    ),
    const CadText(
      CadEntityProps(layer: 'Text'),
      text: 'Hello Wörld ✓ 漢字 😀 ^J a^b \\U+0041',
      position: CadVec3(1, 2, 0),
      height: 2.5,
      rotation: 0.5,
      widthFactor: 0.8,
      oblique: 0.2,
      style: 'Romans',
    ),
    const CadText(
      CadEntityProps(layer: 'Text'),
      text: 'centred',
      position: CadVec3(1, 2, 0),
      alignPoint: CadVec3(5, 2, 0),
      height: 1,
      hAlign: CadTextHAlign.center,
      vAlign: CadTextVAlign.middle,
      normal: tilted,
    ),
    const CadText(
      CadEntityProps(layer: 'Text'),
      text: 'left aligned with align point',
      position: CadVec3(1, 2, 0),
      alignPoint: CadVec3(1, 2, 0),
      height: 1,
    ),
    CadMText(
      const CadEntityProps(layer: 'Text'),
      text: '{\\fArial|b1;Bold} line\\Pnext ü ${'x' * 300}é${'y' * 260}',
      position: const CadVec3(3, 4, 0),
      height: 1.8,
      xAxis: const CadVec3(0.6, 0.8, 0),
      width: 40,
      attachment: 5,
      style: 'Romans',
    ),
    const CadInsert(
      CadEntityProps(layer: 'Blocks'),
      block: 'Door',
      position: CadVec3(20, 0, 0),
      scale: CadVec3(2, -1, 0.5),
      rotation: 1.25,
      normal: tilted,
      attributes: [
        CadText(
          CadEntityProps(layer: 'Text'),
          text: 'D-01',
          position: CadVec3(20, 1),
          alignPoint: CadVec3(21, 1),
          height: 0.5,
          hAlign: CadTextHAlign.right,
          vAlign: CadTextVAlign.top,
        ),
        CadText(
          CadEntityProps(layer: 'Text', visible: false),
          text: 'hidden but kept',
          position: CadVec3(20, 2),
          height: 0.5,
        ),
      ],
    ),
    const CadInsert(
      CadEntityProps(layer: 'Blocks'),
      block: 'Door',
      position: CadVec3(0, 30, 0),
      columns: 3,
      rows: 2,
      columnSpacing: 5,
      rowSpacing: 7.5,
    ),
    const CadInsert(CadEntityProps(), block: '*D1', position: CadVec3.zero),
    const CadHatch(
      CadEntityProps(layer: 'Hatch', color: CadIndexColor(3)),
      loops: [
        [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 0, bulge: 0.4),
          CadPolylineVertex(10, 10),
          CadPolylineVertex(0, 10),
        ],
        [
          CadPolylineVertex(2, 2),
          CadPolylineVertex(4, 2),
          CadPolylineVertex(4, 4),
        ],
      ],
      solid: true,
      pattern: 'SOLID',
      elevation: 1.5,
    ),
    const CadHatch(
      CadEntityProps(layer: 'Hatch'),
      loops: [
        [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(5, 0),
          CadPolylineVertex(5, 5),
        ],
      ],
      pattern: 'ANSI31',
      patternLines: [
        CadHatchLine(
          angle: 0.7853981633974483,
          base: CadVec3(0, 0),
          offset: CadVec3(-2.25, 2.25),
        ),
        CadHatchLine(
          angle: 0,
          base: CadVec3(1, 0.5),
          offset: CadVec3(0, 3),
          dashes: [2, -1, 0, -1],
        ),
      ],
      normal: tilted,
    ),
  ];

  final paper = <CadEntity>[
    const CadViewport(
      CadEntityProps(),
      center: CadVec3(210, 148.5),
      width: 420,
      height: 297,
      viewCenter: CadVec3(210, 148.5),
      viewHeight: 297,
    ),
    const CadViewport(
      CadEntityProps(layer: 'Viewports'),
      center: CadVec3(100, 100),
      width: 150,
      height: 100,
      viewCenter: CadVec3(5, 5),
      viewHeight: 20,
      viewTarget: CadVec3(1, 2, 3),
      viewDirection: CadVec3(1, 1, 1),
      twist: 0.3,
      frozenLayers: ['Hatch', 'Text'],
      layerLooks: {
        'Title': CadLayerLook(
          color: CadIndexColor(251),
          linetype: 'DASHED',
          lineweight: 13,
          opacity: 0xE5,
        ),
        'Hatch': CadLayerLook(color: CadTrueColor(0x102030)),
      },
      style: CadViewStyle.shaded,
    ),
    const CadViewport(
      CadEntityProps(layer: 'Viewports'),
      center: CadVec3(300, 100),
      width: 50,
      height: 50,
      viewCenter: CadVec3(0, 0),
      viewHeight: 10,
      on: false,
      style: CadViewStyle.xRay,
    ),
    const CadViewport(
      CadEntityProps(layer: 'Viewports'),
      center: CadVec3(300, 200),
      width: 60,
      height: 60,
      viewCenter: CadVec3(0, 0),
      viewHeight: 30,
      boundary: CadCircle(
        CadEntityProps(layer: 'Title', lineweight: 50),
        center: CadVec3(300, 200),
        radius: 30,
      ),
    ),
    const CadLine(
      CadEntityProps(),
      start: CadVec3(0, 0),
      end: CadVec3(420, 297),
    ),
  ];

  final sheet2 = <CadEntity>[
    const CadCircle(
      CadEntityProps(layer: 'Title'),
      center: CadVec3(1, 1),
      radius: 1,
    ),
  ];

  return CadDrawing(
    version: 'AC1015',
    units: CadUnits.millimeters,
    layers: {
      '0': const CadLayer('0'),
      'Walls': const CadLayer(
        'Walls',
        color: CadIndexColor(1),
        linetype: 'DASHED',
        lineweight: 50,
      ),
      'Hatch': const CadLayer(
        'Hatch',
        color: CadTrueColor(0x123456),
        on: false,
        frozen: true,
        locked: true,
        plottable: false,
        lineweight: CadLineweight.byDefault,
      ),
      'Text': const CadLayer('Text', color: CadIndexColor(2), lineweight: 18),
      'Blocks': const CadLayer('Blocks'),
      'Viewports': const CadLayer('Viewports', plottable: false),
      'Title': const CadLayer('Title', color: CadIndexColor(250)),
      'Ünïcode Läyer': const CadLayer(
        'Ünïcode Läyer',
        color: CadIndexColor(30),
      ),
    },
    linetypes: {
      'ByBlock': const CadLinetype('ByBlock'),
      'ByLayer': const CadLinetype('ByLayer'),
      'Continuous': const CadLinetype('Continuous', description: 'Solid line'),
      'DASHED': const CadLinetype(
        'DASHED',
        description: '__ __ __',
        pattern: [0.5, -0.25],
      ),
      'DASHDOT': const CadLinetype(
        'DASHDOT',
        description: '__ . __',
        pattern: [0.5, -0.25, 0, -0.25],
      ),
    },
    textStyles: {
      'Standard': const CadTextStyle('Standard', font: 'txt'),
      'Romans': const CadTextStyle(
        'Romans',
        font: 'romans.shx',
        bigFont: 'bigfont.shx',
        height: 2.5,
        widthFactor: 0.9,
        oblique: 0.25,
      ),
    },
    blocks: {
      'Door': CadBlock(
        'Door',
        basePoint: const CadVec3(1, 2, 0),
        entities: [
          const CadLine(byBlock, start: CadVec3(0, 0), end: CadVec3(1, 0)),
          const CadArc(
            byBlock,
            center: CadVec3(0, 0),
            radius: 1,
            startAngle: 0,
            endAngle: 1.5707963267948966,
          ),
        ],
      ),
      '*D1': CadBlock(
        '*D1',
        entities: [
          const CadLine(
            CadEntityProps(),
            start: CadVec3(0, 0),
            end: CadVec3(10, 0),
          ),
          const CadText(
            CadEntityProps(),
            text: '10',
            position: CadVec3(5, 1),
            height: 1,
          ),
        ],
      ),
      'Site': CadBlock('Site', isXref: true, xrefPath: 'C:\\xrefs\\site.dwg'),
      'Grid': CadBlock(
        'Grid',
        isXref: true,
        isOverlay: true,
        xrefPath: 'grid.dwg',
      ),
      '*Paper_Space': CadBlock('*Paper_Space', entities: paper),
      '*Paper_Space0': CadBlock('*Paper_Space0', entities: sheet2),
    },
    modelSpace: model,
    layouts: [
      const CadLayout(
        'Sheet A',
        block: '*Paper_Space',
        tabOrder: 1,
        unitsPerMm: 1,
      ),
      const CadLayout(
        'Sheet B',
        block: '*Paper_Space0',
        tabOrder: 2,
        unitsPerMm: 0.5,
      ),
    ],
    initialLayout: 'Sheet A',
  );
}
