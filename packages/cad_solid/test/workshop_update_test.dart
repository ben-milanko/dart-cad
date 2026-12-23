import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

SheetMetalPart tray({
  double long = 200,
  double wide = 80,
  double wall = 30,
  double radius = 3,
  double hole = 6,
  int holes = 5,
  double step = 40,
  double thickness = 2,
}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, long, wide),
  thickness: thickness,
  radius: radius,
  holes: [
    for (var i = 0; i < holes; i++) circleLoop(20 + i * step, 30, hole),
    circleLoop(100, 60, 4),
  ],
  flanges: [SheetFlange(edge: 0, length: wall)],
);

/// A drawing with [part] and a sheet of it, as the app makes it.
class Sheet {
  Sheet(SheetMetalPart part, {bool section = false})
    : source = PartSource.sheetMetal(part) {
    final sheet = WorkshopSheet(
      mesh: source.mesh()!,
      flat: part.flatPattern(),
      section: section,
    );
    d.blocks['PART1'] = source.block('PART1')!;
    d.modelSpace.add(
      const CadInsert(CadEntityProps(), block: 'PART1', position: CadVec3.zero),
    );
    paper.addAll(sheet.entities);
    for (final v in [...sheet.views, ...sheet.notes]) {
      d.blocks[v.name] = CadBlock(
        v.name,
        entities: v.entities,
        source: v.source(source.id, CadUnits.millimeters).encode(),
      );
      paper.add(
        CadInsert(
          const CadEntityProps(),
          block: v.name,
          position: v.position,
          scale: CadVec3(v.scale, v.scale, v.scale),
        ),
      );
    }
    d.blocks['*Paper_Space'] = CadBlock('*Paper_Space', entities: paper);
    d.layouts.add(
      const CadLayout('Sheet', block: '*Paper_Space', unitsPerMm: 1),
    );
  }

  final d = CadDrawing(units: CadUnits.millimeters);
  final paper = <CadEntity>[];
  PartSource source;

  /// Changes the part, and gives how many entities were swapped.
  int change(SheetMetalPart part) {
    final next = source.copyWith(data: part.toJson());
    final made = changePart(d, next, builders: workshopBuilders(d));
    for (final b in made.blocks) {
      d.blocks[b.name] = b;
    }
    var n = 0;
    for (final MapEntry(key: list, value: swaps) in made.replace.entries) {
      for (final (i, e) in list.indexed) {
        if (swaps[e] case final to?) {
          list[i] = to;
          n++;
        }
      }
    }
    source = next;
    d.invalidateIndexes();
    return n;
  }

  Iterable<CadDimension> get dimensions => paper.whereType<CadDimension>();

  /// What the dimensions say, sorted.
  List<String> get sizes => [
    for (final e in dimensions)
      '${e.kind.name} ${e.text} '
          '${(e.measurement! * e.style.number(CadDimVar.lengthFactor)).toStringAsFixed(3)}',
  ]..sort();

  List<String> textOf(String block) => [
    for (final t in d.blocks[block]!.entities.whereType<CadText>()) t.text,
  ];
}

void main() {
  test('everything on a sheet follows a change of sizes', () {
    for (final next in [
      tray(long: 230),
      tray(wide: 95),
      tray(wall: 36),
      tray(radius: 4),
      tray(hole: 7),
      tray(thickness: 3),
      tray(long: 230, wide: 95, wall: 36, radius: 5, hole: 7, thickness: 3),
    ]) {
      final s = Sheet(tray());
      final before = s.sizes;
      expect(s.change(next), greaterThan(0));
      // As if drawn from the start.
      expect(s.sizes, Sheet(next).sizes);
      expect(s.sizes, isNot(before));
      // And back.
      s.change(tray());
      expect(s.sizes, before);
      expect(s.change(tray()), 0);
    }
  });

  test('a part that lies askew in its drawing is seen as on its page', () {
    final s = Sheet(tray());
    s.source = s.source.copyWith(
      frame: frameAt(
        const CadVec3(500, 20, 7),
        const CadVec3(0, 0.6, 0.8),
        const CadVec3(1, 0, 0),
      ),
    );
    s.d.blocks['PART1'] = s.source.block('PART1')!;
    s.change(tray(long: 230, wall: 36));
    expect(s.sizes, Sheet(tray(long: 230, wall: 36)).sizes);
  });

  test('views, bend table and thickness are drawn again', () {
    final s = Sheet(tray(), section: true);
    final ids = {for (final (b, p) in partsOf(s.d)) b.name: p.id};
    expect(s.textOf('Thickness'), ['2']);
    expect(s.textOf('Bend table'), containsAll(['B1', '3', '200']));
    s.change(tray(long: 230, thickness: 2.5, radius: 4));
    expect(s.textOf('Thickness'), ['2.5']);
    expect(s.textOf('Bend table'), containsAll(['B1', '4', '230']));
    expect({for (final (b, p) in partsOf(s.d)) b.name: p.id}, ids);
    final top = CadBounds();
    for (final e in s.d.blocks['Top']!.entities.whereType<CadLine>()) {
      top
        ..add(e.start.x, e.start.y)
        ..add(e.end.x, e.end.y);
    }
    expect(top.width, closeTo(230, 1e-6));
    expect(s.d.blocks['Section A']!.entities.whereType<CadHatch>(), isNotEmpty);
  });

  test('names and the cutting line stay beside their view', () {
    final s = Sheet(tray(), section: true);
    CadText label() =>
        s.paper.whereType<CadText>().firstWhere((t) => t.text == 'FRONT VIEW');
    CadLine cut() => s.paper.whereType<CadLine>().firstWhere(
      (l) => l.props.layer == WorkshopSheet.textLayer,
    );
    final scale = s.paper.whereType<CadInsert>().first.scale.x;
    final was = label().alignPoint!, line = cut().start;
    s.change(tray(long: 240));
    // The part grows to the right, so its middle moves half as far.
    expect(label().alignPoint!.y, was.y);
    expect(cut().start.x - line.x, closeTo(20 * scale, 1e-6));
    expect(label().alignPoint!.x, greaterThan(was.x));
    // The title block stays put.
    final title = s.paper.whereType<CadText>().firstWhere(
      (t) => t.text == 'TITLE',
    );
    expect(
      title.position,
      Sheet(tray(), section: true).paper
          .whereType<CadText>()
          .firstWhere((t) => t.text == 'TITLE')
          .position,
    );
  });

  test('the row of holes gets another step', () {
    final s = Sheet(tray());
    expect(s.sizes, contains('linear 4x <> 40.000'));
    s.change(tray(step: 41));
    expect(s.sizes, contains('linear 4x <> 41.000'));
  });

  test('counts of holes follow', () {
    final s = Sheet(tray());
    expect(s.sizes, contains('diameter 5x <> 12.000'));
    expect(s.sizes, contains('linear 4x <> 40.000'));
    s.change(tray(holes: 4));
    expect(s.sizes, contains('diameter 4x <> 12.000'));
    expect(s.sizes, contains('linear 3x <> 40.000'));
  });

  test('holes that aren\'t round follow, with their count', () {
    SheetMetalPart panel(
      List<(double, double)> at, {
      double wide = 12,
      double high = 9,
      double long = 200,
    }) => SheetMetalPart(
      outline: rectangleLoop(0, 0, long, 100),
      thickness: 2,
      holes: [for (final (x, y) in at) rectangleLoop(x, y, wide, high)],
    );
    const two = [(20.0, 30.0), (90.0, 30.0)];
    for (final next in [
      panel(two, wide: 14),
      panel(two, high: 13),
      panel(two, long: 220),
      panel([(25, 30), (100, 30)]),
      panel([(20, 34), (90, 34)], wide: 15, high: 8),
    ]) {
      final s = Sheet(panel(two));
      expect(s.sizes, contains('linear 2x <> 12.000'));
      expect(s.sizes, contains('linear 2x <> 9.000'));
      s.change(next);
      expect(s.sizes, Sheet(next).sizes);
    }
    final s = Sheet(panel(two))..change(panel([...two, (150, 60)]));
    expect(s.sizes, contains('linear 3x <> 12.000'));
    expect(s.sizes, contains('linear 3x <> 9.000'));
    s.change(panel([(20, 30)]));
    expect(s.sizes, contains('linear  12.000'));
  });

  test('holes that stay keep their dimensions when others come', () {
    final s = Sheet(tray(holes: 2));
    final before = s.sizes;
    s.change(tray(holes: 3));
    expect(
      s.sizes.where((t) => t.startsWith('linear')),
      before.where((t) => t.startsWith('linear')),
    );
    expect(s.sizes, contains('diameter 3x <> 12.000'));
  });

  test('a dimension put on by hand follows too', () {
    final s = Sheet(tray());
    final v = s.paper.whereType<CadInsert>().firstWhere(
      (i) => i.block == 'Top',
    );
    CadVec3 at(double x, double y) => v.position + CadVec3(x, y) * v.scale.x;
    final style = CadDimStyle('Workshop', {
      CadDimVar.lengthFactor: 1 / v.scale.x,
    });
    CadDimension add(CadDimensionKind kind, List<CadVec3> points) {
      final e = CadDimension(
        const CadEntityProps(),
        kind: kind,
        points: points,
        style: style,
      ).redrawn()!;
      s.paper.add(e);
      return e;
    }

    // Between two holes at an angle, and from a hole to nothing at all.
    add(CadDimensionKind.aligned, [at(20, 30), at(100, 60), at(60, 60)]);
    final free = add(CadDimensionKind.aligned, [
      at(20, 30),
      at(33, 41),
      at(30, 50),
    ]);
    // A radius of no hole, with its text put somewhere.
    final round = CadDimension(
      const CadEntityProps(),
      kind: CadDimensionKind.radius,
      points: [at(150, 60), at(152, 60)],
      textPosition: at(210, 60),
      textMoved: true,
      style: style,
    );
    // Off every view: it isn't about the part.
    final off = add(CadDimensionKind.aligned, [
      const CadVec3(-50, -50),
      const CadVec3(-40, -50),
      const CadVec3(-45, -45),
    ]);
    s.paper.add(round);
    s.change(tray(long: 220, step: 40));
    expect(s.paper, contains(off));
    expect(
      s.sizes,
      contains('aligned  ${math.sqrt(80 * 80 + 30 * 30).toStringAsFixed(3)}'),
    );
    expect(s.paper, isNot(contains(free)));
    expect(s.paper, isNot(contains(round)));
    final text = s.dimensions.last.textPosition!;
    expect(text.x, closeTo(at(230, 60).x, 1e-6));
  });

  test('a dimension stays on a notch that moves past another', () {
    SheetMetalPart plate(double low) => SheetMetalPart(
      outline: [
        for (final (x, y) in [
          (0.0, 0.0), (low, 0.0), (low, 8.0), (low + 10, 8.0), //
          (low + 10, 0.0), (100.0, 0.0), (100.0, 60.0), (70.0, 60.0),
          (70.0, 50.0), (60.0, 50.0), (60.0, 60.0), (0.0, 60.0),
        ])
          CadPolylineVertex(x, y),
      ],
      thickness: 2,
      radius: 2,
    );
    final s = Sheet(plate(20));
    final v = s.paper.whereType<CadInsert>().firstWhere(
      (i) => i.block == 'Top',
    );
    CadVec3 at(double x, double y) => v.position + CadVec3(x, y) * v.scale.x;
    s.paper.add(
      CadDimension(
        const CadEntityProps(),
        kind: CadDimensionKind.aligned,
        points: [at(0, 0), at(20, 8), at(10, 20)],
        style: CadDimStyle('Workshop', {CadDimVar.lengthFactor: 1 / v.scale.x}),
      ).redrawn()!,
    );
    s.change(plate(80));
    expect(
      s.sizes,
      contains('aligned  ${math.sqrt(80 * 80 + 8 * 8).toStringAsFixed(3)}'),
    );
  });

  test('works on a view that was turned and scaled', () {
    final s = Sheet(tray());
    final i = s.paper.indexWhere((e) => e is CadInsert && e.block == 'Top');
    s.paper[i] = const CadInsert(
      CadEntityProps(),
      block: 'Top',
      position: CadVec3(1000, 500),
      rotation: math.pi / 2,
      scale: CadVec3(0.5, 0.5, 0.5),
    );
    // Its length, which now runs up the sheet, and a radius of a hole.
    s.paper.addAll([
      CadDimension(
        const CadEntityProps(),
        kind: CadDimensionKind.linear,
        angle: math.pi / 2,
        points: const [
          CadVec3(1000, 500),
          CadVec3(1000, 600),
          CadVec3(1010, 500),
        ],
        style: const CadDimStyle('S', {CadDimVar.lengthFactor: 2.0}),
      ).redrawn()!,
      CadDimension(
        const CadEntityProps(),
        kind: CadDimensionKind.radius,
        points: const [CadVec3(985, 510), CadVec3(988, 510)],
        style: const CadDimStyle('S', {CadDimVar.lengthFactor: 2.0}),
      ).redrawn()!,
    ]);
    s.change(tray(long: 230, hole: 7));
    expect(s.sizes, contains('linear  230.000'));
    expect(s.sizes, contains('radius  7.000'));
  });

  test('solids have views too, but no flat pattern', () {
    final d = CadDrawing(units: CadUnits.millimeters);
    PartSource box(double length, [String? id]) => PartSource.solids([
      SolidFeature(
        kind: SolidKind.box,
        sizes: {
          SolidSize.length: length,
          SolidSize.width: 20,
          SolidSize.height: 10,
        },
      ),
    ], id: id);
    final part = box(40);
    final sheet = WorkshopSheet(mesh: part.mesh()!);
    expect(sheet.notes, isEmpty);
    d.blocks['PART1'] = part.block('PART1')!;
    for (final v in sheet.views) {
      d.blocks[v.name] = CadBlock(
        v.name,
        entities: v.entities,
        source: v.source(part.id, CadUnits.millimeters).encode(),
      );
    }
    // Something of a flat pattern that no longer is one, and a view of a
    // part that is gone.
    const flat = PlacedView(
      'Flat',
      null,
      [],
      position: CadVec3.zero,
      scale: 1,
      data: {'show': 'thickness'},
    );
    d.blocks['Flat'] = CadBlock(
      'Flat',
      source: flat.source(part.id, CadUnits.millimeters).encode(),
    );
    d.blocks['Lost'] = CadBlock(
      'Lost',
      source: flat.source('gone', CadUnits.millimeters).encode(),
    );
    for (final name in ['Flat', 'Lost', 'Top']) {
      d.modelSpace.add(
        CadInsert(const CadEntityProps(), block: name, position: CadVec3.zero),
      );
    }
    final made = changePart(d, box(50, part.id), builders: workshopBuilders(d));
    expect([for (final b in made.blocks) b.name]..sort(), [
      'Front',
      'Isometric',
      'PART1',
      'Right',
      'Top',
    ]);
  });

  test('a view it can\'t read stops the change', () {
    final d = CadDrawing(units: CadUnits.millimeters);
    final part = PartSource.sheetMetal(tray());
    d.blocks['PART1'] = part.block('PART1')!;
    const bad = PlacedView(
      'Bad',
      DrawingView(ViewDirection.top),
      [],
      position: CadVec3.zero,
      scale: 1,
      data: {'direction': 'sideways'},
    );
    d.blocks['Bad'] = CadBlock(
      'Bad',
      source: bad.source(part.id, CadUnits.millimeters).encode(),
    );
    d.modelSpace.add(
      const CadInsert(CadEntityProps(), block: 'Bad', position: CadVec3.zero),
    );
    expect(
      () => changePart(
        d,
        part.copyWith(data: tray(long: 210).toJson()),
        builders: workshopBuilders(d),
      ),
      throwsFormatException,
    );
    expect(
      () => drawFlatNote(tray().flatPattern(), const {'show': 'nothing'}),
      throwsFormatException,
    );
  });
}
