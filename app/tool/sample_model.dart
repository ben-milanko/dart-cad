// Makes the model that opens when the app is used for the first time: DART CAD
// on a stand, each letter made in another way. Usage, in app:
// dart run tool/sample_model.dart [out.dxf.gz]
import 'dart:io';
import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';

/// How high the letters are, and how deep the solid ones.
const _tall = 30.0, _deep = 8.0;

/// The middle of each tread of the stand, from its front.
const _front = 18.0, _back = 53.0;

void main(List<String> args) {
  final out = File(args.firstOrNull ?? 'assets/sample.dxf.gz');
  out.parent.createSync(recursive: true);
  out.writeAsBytesSync(gzip.encode(encodeDxf(sampleModel())));
  stdout.writeln('${out.path}: ${out.lengthSync() ~/ 1024} KB');
}

CadDrawing sampleModel() {
  final d = CadDrawing(
    units: CadUnits.millimeters,
    layers: {
      for (final l in const [
        CadLayer('0'),
        CadLayer('STAND', color: CadTrueColor(0x7A8894)),
        CadLayer('DART', color: CadTrueColor(0x2BB7F6)),
        CadLayer('CAD', color: CadTrueColor(0xF59331)),
        CadLayer('HARDWARE', color: CadTrueColor(0xD5DADF)),
      ])
        l.name: l,
    },
  );
  void place(PartSource source, String name, String layer, Frame3 at) {
    final watch = Stopwatch()..start();
    final block = source.copyWith(name: name).block(name)!;
    stdout.writeln(
      '$name: ${block.entities.length} faces, ${watch.elapsedMilliseconds} ms',
    );
    d.blocks[name] = CadBlock(
      name,
      entities: [for (final e in block.entities) _short(e)],
      source: block.source,
    );
    d.modelSpace.add(insertAt(CadEntityProps(layer: layer), name, at));
  }

  final (stand, flat) = _stand();
  // How high its treads are.
  final lower = stand.sheetHistory!.build().part.thickness;
  final upper = stand.mesh()!.bounds.$2.z;

  /// A letter drawn in XY, its middle at [x], stood up on a tread facing the
  /// front.
  Frame3 upright(double x, {required bool top, double deep = _deep}) => Frame3(
    CadVec3(x, (top ? _back : _front) + deep / 2, top ? upper : lower),
    const CadVec3(1, 0),
    const CadVec3(0, 0, 1),
    const CadVec3(0, -1),
  );
  Frame3 standing(double x, {required bool top}) => Frame3(
    CadVec3(x, top ? _back : _front, top ? upper : lower),
    Frame3.world.x,
    Frame3.world.y,
    Frame3.world.z,
  );

  place(stand, 'Stand', 'STAND', Frame3.world);

  final depth = Parameters.none.typed('depth = $_deep').$2;
  place(
    PartSource.solids([_screwedD(depth)], parameters: depth),
    'D with rounded edges',
    'DART',
    upright(-63, top: true),
  );
  place(
    PartSource.sheetHistory(_foldedA()),
    'A folded from sheet metal',
    'DART',
    standing(-14, top: true),
  );
  place(
    PartSource.solids([_rod()]),
    'Rod',
    'HARDWARE',
    standing(-14, top: true),
  );
  place(
    PartSource.solids([_pipeR()]),
    'R bent from pipe',
    'DART',
    upright(12, top: true, deep: 0),
  );
  place(
    PartSource.solids([_turnedT()]),
    'T turned on a lathe',
    'DART',
    standing(52, top: true),
  );
  place(
    PartSource.solids([_spring()]),
    'Spring',
    'HARDWARE',
    standing(52, top: true),
  );

  place(
    PartSource.solids([_revolvedC()]),
    'C revolved',
    'CAD',
    Frame3(
      CadVec3(-34, _front, lower + _tall / 2),
      const CadVec3(1, 0, 1).normalized(),
      const CadVec3(0, -1),
      const CadVec3(1, 0, -1).normalized(),
    ),
  );
  place(
    PartSource.solids([_crossedA()]),
    'A from two shapes crossed',
    'CAD',
    upright(3, top: false, deep: 0),
  );
  place(
    PartSource.solids([_milledD(depth)], parameters: depth),
    'D with a pocket',
    'CAD',
    upright(25, top: false),
  );

  d.modelView = CadModelView.of(
    right: const CadVec3(0.91, 0.42).normalized(),
    back: const CadVec3(0.42, -0.91, 0.42).normalized(),
    target: const CadVec3(0, 35, 25),
    height: 130,
    style: CadViewStyle.shadedWithEdges,
  );
  _drawingSheet(d, stand, flat);
  return d;
}

/// [e] with corners to a ten-thousandth, which halves the file. What the part
/// is made from stays exact.
CadEntity _short(CadEntity e) {
  double cut(double v) => (v * 1e4).round() / 1e4;
  return e is CadFace
      ? CadFace(
          e.props,
          corners: [
            for (final c in e.corners) CadVec3(cut(c.x), cut(c.y), cut(c.z)),
          ],
          hiddenEdges: e.hiddenEdges,
        )
      : e;
}

CadPolylineVertex _at(double x, double y, [double bulge = 0]) =>
    CadPolylineVertex(x, y, bulge: bulge);

/// Two treads, folded from one sheet, with what can be pressed and cut into
/// it.
(PartSource, FlatPattern) _stand() {
  const wide = 165.0, sheet = 1.0;
  final steps = <SheetStep>[];
  int add(SheetShape shape, String name, {int? on}) {
    steps.add(SheetStep(id: steps.length, shape: shape, on: on, name: name));
    return steps.length - 1;
  }

  final base = add(
    BaseShape(
      SheetMetalPart(
        outline: rectangleLoop(-wide / 2, 0, wide, 35),
        thickness: sheet,
        radius: 1.5,
        rule: const KFactorRule(0.4),
      ),
    ),
    'Lower tread',
  );
  add(
    FlangeShape(
      const SheetFlange(
        edge: 0,
        length: 7,
        down: true,
        position: FlangePosition.materialInside,
        cornerRadius: 2.5,
      ),
    ),
    'Front lip',
    on: base,
  );
  final riser = add(
    FlangeShape(
      const SheetFlange(
        edge: 2,
        length: 37,
        position: FlangePosition.materialInside,
      ),
    ),
    'Riser',
    on: base,
  );
  final upper = add(
    FlangeShape(const SheetFlange(edge: 2, length: 35, down: true)),
    'Upper tread',
    on: riser,
  );
  final leg = add(
    FlangeShape(
      const SheetFlange(edge: 2, length: 43, down: true, cornerRadius: 2.5),
    ),
    'Back leg',
    on: upper,
  );
  for (final x in [-69.0, 69.0]) {
    add(
      FormShape(
        SheetStamp(
          outline: circleLoop(x, 18, 6.5),
          depth: 2,
          angle: math.pi / 3,
          radius: 0.75,
          down: true,
        ),
      ),
      'Dish',
      on: base,
    );
    for (final y in [6.0, 30.0]) {
      add(
        HoleShape(circleLoop(x + 9 * x.sign, y, 1.25)),
        'Screw hole',
        on: base,
      );
    }
  }
  // On the riser and what follows X runs back from the right.
  for (final x in [20.0, wide - 20]) {
    for (var i = 0; i < 2; i++) {
      add(
        FormShape(
          SheetLouvre(
            x: x,
            y: 10.0 + 8 * i,
            length: 22,
            width: 5.5,
            depth: 2.5,
            radius: 0.5,
            cornerRadius: 3,
          ),
        ),
        'Louvre',
        on: riser,
      );
    }
  }
  for (final x in [62.0, 97.0]) {
    add(
      StiffenerShape(SheetStiffener(position: x, width: 5, length: 7)),
      'Stiffener',
      on: riser,
    );
  }
  for (final x in [35.0, wide - 35]) {
    add(
      FormShape(
        SheetBead.straight(x: x, y: 21, length: 50, width: 8, depth: 1.5),
      ),
      'Bead',
      on: leg,
    );
  }
  for (final x in [wide / 2 - 12, wide / 2, wide / 2 + 12]) {
    add(
      HoleShape([
        _at(x - 2.5, 12, 1),
        _at(x + 2.5, 12),
        _at(x + 2.5, 30, 1),
        _at(x - 2.5, 30),
      ]),
      'Slot',
      on: leg,
    );
  }
  final history = SheetHistory(steps);
  final built = history.build();
  if (built.errors.isNotEmpty) throw StateError('${built.errors}');
  return (PartSource.sheetHistory(history), built.part.flatPattern());
}

/// A D [_tall] high with its stem at zero, [inset] all round.
Loop _d(double inset) => [
  _at(inset, inset),
  _at(9, inset, 1),
  _at(9, _tall - inset),
  _at(inset, _tall - inset),
];

SolidFeature _extrusion(
  Loop outline, {
  List<Loop> holes = const [],
  required double height,
  double z = 0,
  String name = '',
  Map<String, String> formulas = const {},
}) => SolidFeature(
  kind: SolidKind.extrusion,
  sizes: {SolidSize.height: height, SolidSize.taper: 0},
  outline: outline,
  holes: holes,
  position: CadVec3(0, 0, z),
  name: name,
  formulas: formulas,
);

SolidFeature _cylinder(
  double x,
  double y,
  double z,
  double radius,
  double height, {
  CadVec3 rotation = CadVec3.zero,
  String name = '',
}) => SolidFeature(
  kind: SolidKind.cylinder,
  sizes: {SolidSize.radius: radius, SolidSize.height: height},
  position: CadVec3(x, y, z),
  rotation: rotation,
  name: name,
);

SolidFeature _combined(SolidKind how, List<SolidFeature> parts) =>
    SolidFeature(kind: how, sizes: const {}, parts: parts);

/// [part] with the edges that lie at [z] rounded or cut off.
SolidFeature _blended(
  SolidFeature part,
  SolidKind how,
  double size, {
  required double z,
  bool Function(SolidEdge)? where,
}) {
  final solid = part.build();
  bool level(SolidEdge e) => (e.middle.z - z).abs() < 1e-3;
  return SolidFeature(
    kind: how,
    sizes: {
      how == SolidKind.fillet ? SolidSize.radius : SolidSize.distance: size,
    },
    parts: [part],
    edges: [
      for (final e in solid.edges)
        if (level(e) && (where?.call(e) ?? true)) EdgeMark.of(solid, e),
    ],
  );
}

SolidFeature _screwedD(Parameters names) {
  final body = _blended(
    _extrusion(
      _d(0),
      holes: [_d(6.5)],
      height: _deep,
      name: 'Letter',
      formulas: const {'height': 'depth'},
    ),
    SolidKind.fillet,
    1.5,
    z: _deep,
  );
  return _combined(SolidKind.subtraction, [
    body,
    for (final y in [3.25, _tall / 2, _tall - 3.25]) ...[
      _cylinder(3.25, y, -0.5, 0.8, _deep + 1, name: 'Screw hole'),
      _cylinder(3.25, y, _deep - 2, 1.6, 2.5, name: 'Counterbore'),
    ],
  ]);
}

/// A strip bent into feet, legs and top, drilled through both legs at once.
SheetHistory _foldedA() {
  const lean = 72 * math.pi / 180, wide = 12.0;
  const foot = 4.5;
  const flange = SheetFlange(
    edge: 1,
    length: 0,
    angle: lean,
    radius: 1.5,
    measure: FlangeLength.tangent,
  );
  final steps = [
    SheetStep(
      id: 0,
      name: 'Left foot',
      shape: BaseShape(
        SheetMetalPart(
          outline: rectangleLoop(0, -wide / 2, foot, wide),
          thickness: 1.5,
          radius: 1.5,
          rule: const KFactorRule(0.4),
        ),
      ),
    ),
    SheetStep(
      id: 1,
      on: 0,
      name: 'Left leg',
      shape: FlangeShape(flange.copyWith(length: 25.5)),
    ),
    SheetStep(
      id: 2,
      on: 1,
      name: 'Right leg',
      shape: FlangeShape(
        flange.copyWith(edge: 2, length: 25.5, angle: 2 * lean, down: true),
      ),
    ),
    SheetStep(
      id: 3,
      on: 2,
      name: 'Right foot',
      shape: FlangeShape(flange.copyWith(edge: 2, length: foot)),
    ),
  ];
  // Its middle at zero.
  final (lo, hi) = SheetHistory(steps).build().part.mesh().bounds;
  final middle = (lo.x + hi.x) / 2;
  steps[0] = steps[0].copyWith(
    shape: BaseShape(
      SheetMetalPart(
        outline: rectangleLoop(-middle, -wide / 2, foot, wide),
        thickness: 1.5,
        radius: 1.5,
        rule: const KFactorRule(0.4),
      ),
    ),
  );
  steps.add(
    SheetStep(
      id: 4,
      on: 0,
      name: 'Hole through both legs',
      shape: CutShape(
        SheetCut(
          _cylinder(
            -30,
            0,
            11,
            2.1,
            60,
            rotation: const CadVec3(0, math.pi / 2),
          ),
        ),
      ),
    ),
  );
  final history = SheetHistory(steps);
  final errors = history.build().errors;
  if (errors.isNotEmpty) throw StateError('$errors');
  return history;
}

/// Goes through the folded A, as the bar across it.
SolidFeature _rod() {
  SolidFeature along(double x, double radius, double length, String name) =>
      _cylinder(
        x,
        0,
        11,
        radius,
        length,
        rotation: const CadVec3(0, math.pi / 2),
        name: name,
      );
  return _combined(SolidKind.union, [
    along(-12, 2, 24, 'Rod'),
    along(-13.5, 3, 1.5, 'Head'),
    along(12, 3, 1.5, 'Head'),
  ]);
}

/// A sweep of a round pipe, and a leg let into it.
SolidFeature _pipeR() {
  SolidFeature pipe(Loop path, double radius, String name) => SolidFeature(
    kind: SolidKind.sweep,
    sizes: const {},
    outline: circleLoop(0, 0, radius),
    path: path,
    name: name,
  );
  final quarter = math.tan(math.pi / 8);
  return _combined(SolidKind.subtraction, [
    _combined(SolidKind.union, [
      pipe(
        [
          _at(2.5, 0),
          _at(2.5, _tall - 7.5, -quarter),
          _at(7.5, _tall - 2.5),
          _at(13, _tall - 2.5, -1),
          _at(13, 13.5),
          _at(7, 13.5),
        ],
        2.5,
        'Bent pipe',
      ),
      pipe([_at(2.5, 13.5), _at(9, 13.5)], 2.5, 'Joint'),
      pipe([_at(10, 13.5), _at(19, -3)], 2.3, 'Leg'),
    ]),
    _extrusion(
      rectangleLoop(-5, -10, 35, 10),
      height: 10,
      z: -5,
      name: 'Cut level',
    ),
  ]);
}

SolidFeature _turnedT() => SolidFeature(
  kind: SolidKind.revolution,
  sizes: const {SolidSize.angle: 2 * math.pi},
  // Half of what is seen from the front: X out from the axis, Y up.
  outline: [
    _at(0, 0),
    _at(6.5, 0),
    _at(7, 0.5),
    _at(7, 2),
    _at(6.5, 2.5),
    _at(2.75, 2.5),
    _at(2.75, 24),
    _at(10, 24),
    _at(11, 25),
    _at(11, 26),
    _at(10.2, 26),
    _at(10.2, 27.5),
    _at(11, 27.5),
    _at(11, 29),
    _at(10, _tall),
    _at(0, _tall),
  ],
  axis: (CadVec3.zero, const CadVec3(0, 1)),
  rotation: const CadVec3(math.pi / 2, 0),
  name: 'Turned',
);

SolidFeature _spring() => SolidFeature(
  kind: SolidKind.sweep,
  sizes: const {},
  outline: circleLoop(0, 0, 0.75),
  coil: const Coil(radius: 4.25, height: 19.5, turns: 4),
  position: const CadVec3(0, 0, 3.5),
  name: 'Spring',
);

/// Three quarters of a turn of a grooved section.
SolidFeature _revolvedC() => const SolidFeature(
  kind: SolidKind.revolution,
  sizes: {SolidSize.angle: 1.5 * math.pi},
  outline: [
    CadPolylineVertex(8.5, -4),
    CadPolylineVertex(14, -4),
    CadPolylineVertex(15, -3),
    // The groove for a rope.
    CadPolylineVertex(15, -2, bulge: -1),
    CadPolylineVertex(15, 2),
    CadPolylineVertex(15, 3),
    CadPolylineVertex(14, 4),
    CadPolylineVertex(8.5, 4),
  ],
  name: 'Revolved',
);

/// An A seen from the front and a wedge from the side: what both have in
/// common.
SolidFeature _crossedA() {
  const half = 13.0, top = 3.0;
  double edge(double y) => half - (half - top) * y / _tall;
  final front = _extrusion(
    [
      _at(-half, 0),
      _at(-half + 6, 0),
      _at(-edge(6.5) + 6, 6.5),
      _at(edge(6.5) - 6, 6.5),
      _at(half - 6, 0),
      _at(half, 0),
      _at(top, _tall),
      _at(-top, _tall),
    ],
    holes: [
      [
        _at(-edge(12) + 6, 12),
        _at(edge(12) - 6, 12),
        _at(0.3, 21),
        _at(-0.3, 21),
      ],
    ],
    height: 20,
    z: -10,
    name: 'Seen from the front',
  );
  // Its X is into the screen, so it is turned to face the side.
  final side = SolidFeature(
    kind: SolidKind.extrusion,
    sizes: const {SolidSize.height: 40, SolidSize.taper: 0},
    outline: [_at(-8.5, 0), _at(8.5, 0), _at(2.5, _tall), _at(-2.5, _tall)],
    position: const CadVec3(-20, 0),
    rotation: const CadVec3(0, math.pi / 2),
    name: 'Seen from the side',
  );
  return _combined(SolidKind.intersection, [front, side]);
}

/// A D hollowed out from the front, with bosses left in it.
SolidFeature _milledD(Parameters names) {
  const wall = 1.25, floor = 2.0;
  final body = _blended(
    _extrusion(
      _d(0),
      holes: [_d(7)],
      height: _deep,
      name: 'Letter',
      formulas: const {'height': 'depth'},
    ),
    SolidKind.chamfer,
    0.6,
    z: 0,
  );
  final pocket = _combined(SolidKind.subtraction, [
    body,
    _extrusion(
      _d(wall),
      holes: [_d(7 - wall)],
      height: _deep,
      z: floor,
      name: 'Pocket',
    ),
  ]);
  const bosses = [(3.5, 3.5), (3.5, _tall - 3.5), (20.5, _tall / 2)];
  return _combined(SolidKind.subtraction, [
    _combined(SolidKind.union, [
      pocket,
      for (final (x, y) in bosses)
        _cylinder(x, y, floor - 0.5, 1.7, _deep - floor - 1, name: 'Boss'),
    ]),
    for (final (x, y) in bosses)
      _cylinder(x, y, floor, 0.85, _deep, name: 'Tapped hole'),
  ]);
}

/// A sheet with views, sizes, flat pattern and bend table of the stand, which
/// follow it.
void _drawingSheet(CadDrawing d, PartSource stand, FlatPattern flat) {
  const width = 420.0, height = 297.0;
  final sheet = WorkshopSheet(
    mesh: stand.mesh()!,
    flat: flat,
    width: width,
    height: height,
    titleBlock: const TitleBlock(title: 'Stand'),
  );
  final blocks = [...sheet.views, ...sheet.notes];
  final (made, _) = makeLayout(
    d,
    CadBounds()
      ..add(0, 0)
      ..add(1, 1),
    name: 'Stand',
  );
  final layout = copyLayout(
    made,
    page: const CadPageSetup(width: width, height: height),
    unitsPerMm: 1,
  );
  for (final l in WorkshopSheet.layers) {
    d.layers.putIfAbsent(l.name, () => l);
  }
  for (final t in [FlatPattern.dashed(), DrawingView.dashes()]) {
    d.linetypes.putIfAbsent(t.name, () => t);
  }
  d.dimStyles[sheet.dimStyle.name] = sheet.dimStyle;
  for (final v in blocks) {
    final name = 'Stand - ${v.name}';
    d.blocks[name] = CadBlock(
      name,
      entities: v.entities,
      source: v.source(stand.id, stand.units).encode(),
    );
  }
  d.layouts.add(layout);
  d.blocks[layout.block] = CadBlock(
    layout.block,
    entities: [
      sheetViewport(
        CadBounds()
          ..add(0, 0)
          ..add(width, height),
      ),
      ...sheet.entities,
      for (final v in blocks)
        CadInsert(
          const CadEntityProps(),
          block: 'Stand - ${v.name}',
          position: v.position,
          scale: CadVec3(v.scale, v.scale, v.scale),
        ),
    ],
  );
}
