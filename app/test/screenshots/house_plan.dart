import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';

/// A small, entirely made-up single-storey house, built in code for the
/// store screenshots: walls, doors and windows, furniture (some of it as
/// block inserts), a tiled bathroom hatch, room labels, overall dimensions,
/// a dashed roof line, and an A3 sheet layout with a title block and a
/// viewport. Millimetres; the plan is 12 x 8 m with its lower-left outer
/// corner at the origin.
///
/// Nothing here comes from a real drawing.
CadDrawing housePlan() {
  final model = <CadEntity>[];
  final blocks = <String, CadBlock>{};

  CadEntityProps on(String layer) => CadEntityProps(layer: layer);

  CadPolyline rect(String layer, double x0, double y0, double x1, double y1) =>
      CadPolyline(
        on(layer),
        closed: true,
        vertices: [
          CadPolylineVertex(x0, y0),
          CadPolylineVertex(x1, y0),
          CadPolylineVertex(x1, y1),
          CadPolylineVertex(x0, y1),
        ],
      );

  CadLine line(String layer, double x0, double y0, double x1, double y1) =>
      CadLine(on(layer), start: CadVec3(x0, y0), end: CadVec3(x1, y1));

  // --- walls: exterior 250, interior 100, as closed outlines with gaps
  // for doors and windows.
  const ext = 250.0, w = 12000.0, h = 8000.0;
  void wallsX(double y0, double y1, List<(double, double)> spans) {
    for (final (a, b) in spans) {
      model.add(rect('A-WALL', a, y0, b, y1));
    }
  }

  void wallsY(double x0, double x1, List<(double, double)> spans) {
    for (final (a, b) in spans) {
      model.add(rect('A-WALL', x0, a, x1, b));
    }
  }

  wallsX(0, ext, [(0, 1500), (3500, 8000), (9000, w)]);
  wallsX(h - ext, h, [(0, 1200), (2700, 8500), (10000, w)]);
  wallsY(0, ext, [(ext, 1500), (3000, h - ext)]);
  wallsY(w - ext, w, [(ext, 2000), (3500, h - ext)]);
  // Living | kitchen and hall | bed 2.
  wallsY(6950, 7050, [(ext, 1500), (2400, 5200), (6100, h - ext)]);
  // Living | bed 1 and hall.
  wallsX(3950, 4050, [(ext, 1500), (2400, 6950)]);
  // Bed 1 | hall and bath.
  wallsY(3950, 4050, [(4050, 4700), (5600, h - ext)]);
  // Hall | bath.
  wallsX(5750, 5850, [(4050, 5000), (5900, 6950)]);
  // Kitchen | bed 2.
  wallsX(4450, 4550, [(7050, 9000), (9900, w - ext)]);

  // --- windows: frame lines across each exterior opening.
  void windowX(double x0, double x1, double y0) {
    for (final t in [0.0, ext / 2, ext]) {
      model.add(line('A-GLAZ', x0, y0 + t, x1, y0 + t));
    }
  }

  void windowY(double y0, double y1, double x0) {
    for (final t in [0.0, ext / 2, ext]) {
      model.add(line('A-GLAZ', x0 + t, y0, x0 + t, y1));
    }
  }

  windowX(1500, 3500, 0);
  windowX(1200, 2700, h - ext);
  windowX(8500, 10000, h - ext);
  windowY(1500, 3000, 0);
  windowY(2000, 3500, w - ext);

  // --- doors: a leaf at 90 degrees and its swing arc.
  void door(
    double hx,
    double hy,
    double ux,
    double uy,
    double vx,
    double vy,
    double width,
  ) {
    model.add(line('A-DOOR', hx, hy, hx + vx * width, hy + vy * width));
    var a0 = math.atan2(uy, ux), a1 = math.atan2(vy, vx);
    // Arcs run counter-clockwise; take the quarter, not three quarters.
    var sweep = (a1 - a0) % (2 * math.pi);
    if (sweep > math.pi) (a0, a1) = (a1, a0);
    model.add(
      CadArc(
        on('A-DOOR'),
        center: CadVec3(hx, hy),
        radius: width,
        startAngle: a0,
        endAngle: a1,
      ),
    );
  }

  door(8000, ext, 1, 0, 0, 1, 1000); // entry
  door(7000, 1500, 0, 1, 1, 0, 900); // living -> kitchen
  door(7000, 5200, 0, 1, -1, 0, 900); // hall -> bed 2
  door(1500, 4000, 1, 0, 0, -1, 900); // living -> bed 1 corridor
  door(4000, 5600, 0, -1, -1, 0, 900); // hall -> bed 1
  door(5900, 5800, -1, 0, 0, 1, 900); // hall -> bath
  door(9000, 4500, 1, 0, 0, 1, 900); // kitchen -> bed 2

  // --- furniture.
  blocks['CHAIR'] = CadBlock(
    'CHAIR',
    entities: [rect('0', -225, -225, 225, 225), line('0', -225, 160, 225, 160)],
  );
  blocks['BED-DBL'] = CadBlock(
    'BED-DBL',
    entities: [
      rect('0', 0, 0, 1530, 2030),
      rect('0', 120, 1700, 700, 1950),
      rect('0', 830, 1700, 1410, 1950),
      line('0', 0, 1450, 1530, 1450),
    ],
  );
  CadInsert insert(String block, double x, double y, [double rot = 0]) =>
      CadInsert(
        on('A-FURN'),
        block: block,
        position: CadVec3(x, y),
        rotation: rot,
      );
  model
    ..add(insert('BED-DBL', 1200, 5500))
    ..add(insert('BED-DBL', 9500, 7500, math.pi))
    // Dining table and chairs in the living room.
    ..add(
      CadCircle(on('A-FURN'), center: const CadVec3(5000, 2300), radius: 550),
    )
    ..add(insert('CHAIR', 5000, 1450))
    ..add(insert('CHAIR', 5000, 3150, math.pi))
    ..add(insert('CHAIR', 4150, 2300, -math.pi / 2))
    ..add(insert('CHAIR', 5850, 2300, math.pi / 2))
    // Sofa against the west wall.
    ..add(
      CadPolyline(
        on('A-FURN'),
        closed: true,
        vertices: const [
          CadPolylineVertex(400, 900),
          CadPolylineVertex(1300, 900),
          CadPolylineVertex(1300, 3300),
          CadPolylineVertex(400, 3300),
        ],
      ),
    )
    ..add(rect('A-FURN', 400, 1100, 650, 3100))
    // Kitchen bench, sink and cooktop.
    ..add(rect('A-FURN', 7050, ext, 11750, 850))
    ..add(rect('A-FURN', 9200, 400, 9900, 750))
    ..add(
      CadCircle(on('A-FURN'), center: const CadVec3(10700, 550), radius: 120),
    )
    ..add(
      CadCircle(on('A-FURN'), center: const CadVec3(11200, 550), radius: 120),
    )
    ..add(rect('A-FURN', 7900, 2000, 9900, 3000)) // island
    // Bath: tub, basin, toilet.
    ..add(rect('A-FURN', 4150, 6000, 4850, 7650))
    ..add(
      CadEllipse(
        on('A-FURN'),
        center: const CadVec3(6400, 7350),
        majorAxis: const CadVec3(280, 0),
        ratio: 0.7,
      ),
    )
    ..add(
      CadEllipse(
        on('A-FURN'),
        center: const CadVec3(6550, 6300),
        majorAxis: const CadVec3(0, 300),
        ratio: 0.7,
      ),
    )
    ..add(rect('A-FURN', 6700, 6050, 6900, 6550));

  // --- bathroom floor tiles.
  model.add(
    hatchFor(
      on('A-FLOR-PATT'),
      const [
        CadPolylineVertex(4050, 5850),
        CadPolylineVertex(6950, 5850),
        CadPolylineVertex(6950, 7750),
        CadPolylineVertex(4050, 7750),
      ],
      CadHatchPattern.cross,
      300,
    ),
  );

  // --- roof line, dashed.
  model.add(rect('A-ROOF', -600, -600, w + 600, h + 600));

  // --- room labels.
  CadText label(String text, double x, double y, double height) => CadText(
    on('A-ANNO-TEXT'),
    text: text,
    position: CadVec3(x, y),
    alignPoint: CadVec3(x, y),
    height: height,
    hAlign: CadTextHAlign.center,
    vAlign: CadTextVAlign.middle,
  );
  for (final (name, area, x, y) in [
    ('LIVING', '25.0 m²', 3300, 3500),
    ('KITCHEN', '20.4 m²', 9400, 3700),
    ('BED 1', '13.6 m²', 2000, 4600),
    ('BED 2', '15.7 m²', 9400, 5050),
    ('BATH', '5.5 m²', 5600, 6900),
    ('HALL', '4.9 m²', 5500, 4900),
  ]) {
    model
      ..add(label(name, x.toDouble(), y.toDouble(), 220))
      ..add(label(area, x.toDouble(), y - 320.0, 150));
  }
  model.add(
    CadText(
      on('A-ANNO-TEXT'),
      text: 'GROUND FLOOR PLAN  1:100',
      position: const CadVec3(0, -2300),
      height: 300,
    ),
  );

  // --- dimensions, as AutoCAD stores them: anonymous *D blocks.
  var dims = 0;
  void dim(CadVec3 p1, CadVec3 p2, CadVec3 at, double direction) {
    final name = '*D${dims++}';
    blocks[name] = CadBlock(
      name,
      entities: linearDimensionGeometry(
        on('A-ANNO-DIMS'),
        p1: p1,
        p2: p2,
        at: at,
        direction: direction,
        textHeight: 180,
      ),
    );
    model.add(
      CadInsert(on('A-ANNO-DIMS'), block: name, position: CadVec3.zero),
    );
  }

  dim(const CadVec3(0, 0), const CadVec3(w, 0), const CadVec3(0, -1200), 0);
  dim(const CadVec3(0, 0), const CadVec3(7000, 0), const CadVec3(0, -800), 0);
  dim(
    const CadVec3(w, 0),
    const CadVec3(w, h),
    const CadVec3(w + 1200, 0),
    math.pi / 2,
  );

  // --- the A3 sheet: border, title block and a viewport onto the plan.
  final sheet = <CadEntity>[
    rect('A-ANNO-TTLB', 0, 0, 420, 297),
    rect('A-ANNO-TTLB', 10, 10, 410, 287),
    rect('A-ANNO-TTLB', 290, 10, 410, 50),
    line('A-ANNO-TTLB', 290, 30, 410, 30),
    CadText(
      on('A-ANNO-TTLB'),
      text: 'EXAMPLE HOUSE',
      position: const CadVec3(295, 37),
      height: 5,
    ),
    CadText(
      on('A-ANNO-TTLB'),
      text: 'GROUND FLOOR  A-101',
      position: const CadVec3(295, 17),
      height: 4,
    ),
    // The first viewport of a layout is the sheet itself.
    CadViewport(
      on('A-ANNO-TTLB'),
      center: const CadVec3(210, 148.5),
      width: 420,
      height: 297,
      viewCenter: const CadVec3(210, 148.5),
      viewHeight: 297,
    ),
    CadViewport(
      on('A-ANNO-TTLB'),
      center: const CadVec3(205, 160),
      width: 380,
      height: 210,
      viewCenter: const CadVec3(6200, 3300),
      viewHeight: 13000,
    ),
  ];
  blocks['*Paper_Space'] = CadBlock('*Paper_Space', entities: sheet);

  return CadDrawing(
    units: CadUnits.millimeters,
    layers: {
      '0': const CadLayer('0'),
      'A-WALL': const CadLayer('A-WALL', lineweight: 50),
      'A-DOOR': const CadLayer('A-DOOR', color: CadIndexColor(3)),
      'A-GLAZ': const CadLayer('A-GLAZ', color: CadIndexColor(150)),
      'A-FURN': const CadLayer('A-FURN', color: CadIndexColor(8)),
      'A-FLOR-PATT': const CadLayer('A-FLOR-PATT', color: CadIndexColor(9)),
      'A-ROOF': const CadLayer(
        'A-ROOF',
        color: CadIndexColor(6),
        linetype: 'DASHED',
      ),
      'A-ANNO-TEXT': const CadLayer('A-ANNO-TEXT', color: CadIndexColor(30)),
      'A-ANNO-DIMS': const CadLayer('A-ANNO-DIMS', color: CadIndexColor(1)),
      'A-ANNO-TTLB': const CadLayer('A-ANNO-TTLB'),
    },
    linetypes: {
      'DASHED': const CadLinetype(
        'DASHED',
        description: '__ __ __',
        pattern: [400, -200],
      ),
    },
    blocks: blocks,
    modelSpace: model,
    layouts: [const CadLayout('A3 Sheet', block: '*Paper_Space', tabOrder: 1)],
  );
}
