import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// A tray 200 x 80 with a row of holes, two walls and one lip down.
final tray = SheetMetalPart(
  outline: rectangleLoop(0, 0, 200, 80),
  thickness: 2,
  radius: 3,
  holes: [
    for (var i = 0; i < 5; i++) circleLoop(20 + i * 40.0, 30, 6),
    circleLoop(100, 60, 4),
  ],
  flanges: const [
    SheetFlange(edge: 0, length: 30),
    SheetFlange(edge: 2, length: 30),
    SheetFlange(edge: 1, length: 15, down: true),
  ],
);

WorkshopSheet sheetOf(
  SheetMetalPart part, {
  bool flat = true,
  bool section = false,
  bool dimensions = true,
  double? thickness,
  double unitsPerMm = 1,
  double sheetUnitsPerMm = 1,
  double width = 420,
  double height = 297,
}) => WorkshopSheet(
  mesh: part.mesh(tolerance: 0.01 * unitsPerMm),
  flat: flat ? part.flatPattern() : null,
  thickness: thickness,
  unitsPerMm: unitsPerMm,
  sheetUnitsPerMm: sheetUnitsPerMm,
  width: width,
  height: height,
  section: section,
  dimensions: dimensions,
  titleBlock: const TitleBlock(title: 'Tray', number: 'D-1'),
);

/// What a view covers on its sheet.
CadBounds covered(PlacedView v) {
  final b = CadBounds();
  void add(double x, double y) =>
      b.add(v.position.x + x * v.scale, v.position.y + y * v.scale);
  for (final e in v.entities) {
    switch (e) {
      case CadLine():
        add(e.start.x, e.start.y);
        add(e.end.x, e.end.y);
      case CadPolyline():
        for (final p in flattenLoop(e.vertices)) {
          add(p.x, p.y);
        }
      default:
    }
  }
  return b;
}

/// The numbers dimensions of [s] show, as measured.
List<String> sizes(WorkshopSheet s, CadDimensionKind kind) => [
  for (final d in s.entities.whereType<CadDimension>())
    if (d.kind == kind)
      '${d.text}|${(d.measurement! * d.style.number(CadDimVar.lengthFactor)).toStringAsFixed(2)}',
];

List<String> texts(WorkshopSheet s) => [
  for (final t in [
    ...s.entities,
    for (final n in s.notes) ...n.entities,
  ].whereType<CadText>())
    t.text,
];

void main() {
  group('a view', () {
    test('puts its lines on layers by kind', () {
      final mesh = tray.mesh();
      Set<String> layers(DrawingView v) => {
        for (final e in v.draw(mesh)) e.props.layer,
      };
      expect(layers(const DrawingView(ViewDirection.front)), {
        DrawingView.visibleLayer,
        DrawingView.hiddenLayer,
        DrawingView.tangentLayer,
      });
      expect(
        layers(
          const DrawingView(ViewDirection.front, hidden: false, tangent: false),
        ),
        {DrawingView.visibleLayer},
      );
      final known = {for (final l in DrawingView.layers) l.name};
      expect(
        known,
        containsAll(layers(const DrawingView(ViewDirection.isoSouthWest))),
      );
      expect(DrawingView.dashes(2).pattern, [6, -3]);
    });

    test('cuts halfway or at a depth, and hatches there', () {
      final mesh = tray.mesh();
      const half = DrawingView(ViewDirection.right, section: true, hatch: 1);
      final (lo, hi) = mesh.bounds;
      expect(half.plane(mesh)!.origin.x, closeTo((lo.x + hi.x) / 2, 1e-9));
      const near = DrawingView(ViewDirection.right, section: true, depth: 20);
      expect(near.plane(mesh)!.origin.x, closeTo(hi.x - 20, 1e-9));
      expect(const DrawingView(ViewDirection.right).plane(mesh), isNull);
      final hatches = half.draw(mesh).whereType<CadHatch>();
      expect(hatches, isNotEmpty);
      expect(hatches.first.patternLines.single.offset.length, closeTo(1, 1e-9));
    });

    test('is written and read', () {
      for (final v in const [
        DrawingView(ViewDirection.top, hidden: false),
        DrawingView(ViewDirection.left, section: true, depth: 4.5, hatch: 2),
      ]) {
        final json = jsonDecode(jsonEncode(v.toJson()));
        final back = DrawingView.fromJson(json);
        expect(back.toJson(), v.toJson());
      }
      const good = DrawingView(ViewDirection.top);
      for (final bad in <Object?>[
        null,
        {...good.toJson(), 'direction': 'sideways'},
        {...good.toJson(), 'depth': 'deep'},
        {...good.toJson(), 'hatch': 0},
      ]) {
        expect(() => DrawingView.fromJson(bad), throwsFormatException);
      }
    });

    test('draws every kind of line', () {
      final cone = meshSolid(coneSolid(20, 30, topRadius: 10));
      final kinds = {
        for (final e in const DrawingView(
          ViewDirection.isoSouthWest,
        ).draw(cone))
          e.runtimeType,
      };
      expect(kinds, contains(CadEllipse));
    });
  });

  test('bends are numbered on the flat pattern', () {
    final flat = tray.flatPattern();
    final marks = drawFlatPattern(flat, text: 3).whereType<CadText>().toList();
    expect([for (final m in marks) m.text], ['B1', 'B2', 'B3']);
    for (final (i, m) in marks.indexed) {
      expect(
        m.props.layer,
        flat.bends[i].down
            ? FlatPattern.bendDownLayer
            : FlatPattern.bendUpLayer,
      );
      // Never upside down.
      expect(m.rotation, inInclusiveRange(-math.pi / 2 + 1e-6, math.pi / 2));
    }
  });

  group('a sheet', () {
    test('lines the views up inside the frame, clear of each other', () {
      for (final section in [false, true]) {
        final s = sheetOf(tray, section: section);
        final at = {for (final v in s.views) v.name: covered(v)};
        expect(at.keys, [
          'Front',
          'Top',
          'Right',
          if (section) 'Section A',
          'Isometric',
          'Flat pattern',
        ]);
        expect(at['Front']!.minX, closeTo(at['Top']!.minX, 1e-6));
        expect(at['Front']!.minY, closeTo(at['Right']!.minY, 1e-6));
        expect(at['Top']!.minY, greaterThan(at['Front']!.maxY));
        expect(at['Right']!.minX, greaterThan(at['Front']!.maxX));
        final all = at.values.toList();
        for (final (i, a) in all.indexed) {
          expect(a.minX, greaterThan(10));
          expect(a.minY, greaterThan(42));
          expect(a.maxX, lessThan(410));
          expect(a.maxY, lessThan(287));
          for (final b in all.skip(i + 1)) {
            expect(
              a.maxX < b.minX ||
                  b.maxX < a.minX ||
                  a.maxY < b.minY ||
                  b.maxY < a.minY,
              isTrue,
            );
          }
        }
        expect(texts(s).where((t) => t == 'A').length, section ? 2 : 0);
      }
    });

    test('gives sizes in the units of the part, whatever the scale', () {
      final s = sheetOf(tray);
      expect(s.scale, lessThan(1));
      final (lo, hi) = tray.mesh().bounds;
      final linear = sizes(s, CadDimensionKind.linear);
      for (final v in [hi.x - lo.x, hi.y - lo.y, hi.z - lo.z]) {
        expect(linear, contains('|${v.toStringAsFixed(2)}'));
      }
      // The row of holes, once for all of them.
      expect(linear, contains('|20.00'));
      expect(sizes(s, CadDimensionKind.diameter), ['5x <>|12.00', '|8.00']);
      expect(sizes(s, CadDimensionKind.radius).toSet(), {'|3.00'});
    });

    test('groups equal steps', () {
      final rail = SheetMetalPart(
        outline: rectangleLoop(0, 0, 300, 40),
        thickness: 2,
        holes: [for (var i = 0; i < 6; i++) circleLoop(15 + i * 50.0, 20, 5)],
      );
      final s = sheetOf(rail, flat: false);
      expect(sizes(s, CadDimensionKind.linear), contains('5x <>|50.00'));
    });

    test('sizes and places holes that aren\'t round', () {
      final panel = SheetMetalPart(
        outline: rectangleLoop(0, 0, 200, 120),
        thickness: 2,
        holes: [
          const [
            CadPolylineVertex(80, 45),
            CadPolylineVertex(90, 45, bulge: 1),
            CadPolylineVertex(90, 51),
            CadPolylineVertex(80, 51, bulge: 1),
          ],
          rectangleLoop(20, 20, 40, 25),
          rectangleLoop(120, 20, 10, 11),
          rectangleLoop(150, 20, 10, 11),
          circleLoop(150, 90, 6),
        ],
      );
      final s = sheetOf(panel, flat: false);
      final linear = sizes(s, CadDimensionKind.linear);
      for (final t in ['|40.00', '|25.00', '|16.00', '|6.00']) {
        expect(linear, contains(t));
      }
      expect(linear, containsAll(['2x <>|10.00', '2x <>|11.00']));
      // The round one is a diameter only.
      expect(sizes(s, CadDimensionKind.diameter), ['|12.00']);
      // From the left edge to the first middle, and on to the slot's.
      expect(linear.where((t) => t == '|45.00'), hasLength(1));

      // Texts of a row don't touch, though some gaps are narrow.
      for (final upright in [false, true]) {
        final boxes = <(CadVec3, double)>[
          for (final d in s.entities.whereType<CadDimension>())
            if (d.kind == CadDimensionKind.linear &&
                (d.angle != 0) == upright &&
                d.text.isEmpty)
              (
                () {
                  final p = d.textPosition ?? (d.points[0] + d.points[1]) * 0.5;
                  final line = d.points[2];
                  final at = d.textPosition == null
                      ? (upright
                            ? CadVec3(line.x - 2, p.y)
                            : CadVec3(p.x, line.y + 2))
                      : p;
                  return upright ? CadVec3(at.y, at.x) : at;
                }(),
                approximateTextWidth(d.measurement!.toStringAsFixed(0)) * 2.5,
              ),
        ];
        for (final (i, (p, w)) in boxes.indexed) {
          for (final (q, v) in boxes.skip(i + 1)) {
            expect(
              (p.x - q.x).abs() > (w + v) / 2 || (p.y - q.y).abs() > 2.5,
              isTrue,
              reason: '$p $q',
            );
          }
        }
      }
    });

    test('leaves out holes behind something, and what isn\'t a hole', () {
      final hidden = SheetMetalPart(
        outline: rectangleLoop(0, 0, 100, 70),
        thickness: 2,
        flanges: [
          SheetFlange(edge: 1, length: 30),
          SheetFlange(
            edge: 3,
            length: 30,
            holes: [rectangleLoop(20, 10, 12, 9)],
          ),
        ],
      );
      expect(
        sizes(sheetOf(hidden, flat: false), CadDimensionKind.linear),
        isNot(contains('|12.00')),
      );

      Solid box(double x, double y, double z, double a, double b, double c) =>
          boxSolid(a, b, c, frame: frameAt(CadVec3(x, y, z), CadVec3.unitZ));
      final block = box(0, 0, 0, 60, 40, 5);
      List<String> of(Solid solid) =>
          sizes(WorkshopSheet(mesh: meshSolid(solid)), CadDimensionKind.linear);
      final stud = of(uniteSolids(block, box(20, 10, 5, 13, 11, 8)));
      expect(stud, isNot(contains('|11.00')));
      final pocket = of(subtractSolids(block, box(20, 10, 2, 13, 11, 8)));
      expect(pocket, containsAll(['|13.00', '|11.00']));
    });

    test('has a bend table when there are bends', () {
      final t = texts(sheetOf(tray));
      expect(t, containsAll(['BEND', 'B1', 'B2', 'B3', '90°', 'UP', 'DOWN']));
      final plate = SheetMetalPart(
        outline: rectangleLoop(0, 0, 60, 90),
        thickness: 3,
      );
      expect(texts(sheetOf(plate)), isNot(contains('BEND')));
      final bare = sheetOf(plate, flat: false, thickness: 3);
      expect(bare.views.map((v) => v.name), isNot(contains('Flat pattern')));
      expect(texts(bare), containsAll(['THICKNESS', '3', 'Tray', 'D-1']));
    });

    test('works in other units, of the part and of the sheet', () {
      const inch = 1 / 25.4;
      final small = SheetMetalPart(
        outline: rectangleLoop(0, 0, 200 * inch, 80 * inch),
        thickness: 2 * inch,
        radius: 3 * inch,
        holes: [circleLoop(50 * inch, 40 * inch, 6 * inch)],
        flanges: const [SheetFlange(edge: 0, length: 30 * inch)],
      );
      final s = sheetOf(small, unitsPerMm: inch, section: true);
      final t = sheetOf(
        small,
        unitsPerMm: inch,
        sheetUnitsPerMm: inch,
        section: true,
      );
      expect(sizes(s, CadDimensionKind.diameter), ['|0.47']);
      expect(sizes(t, CadDimensionKind.diameter), ['|0.47']);
      expect(t.scale, s.scale);
      for (final (i, v) in s.views.indexed) {
        expect(t.views[i].position.x, closeTo(v.position.x * inch, 1e-9));
        expect(t.views[i].scale, closeTo(v.scale * inch, 1e-9));
      }
      for (final (i, e) in s.entities.indexed) {
        final o = t.entities[i];
        expect(o.runtimeType, e.runtimeType);
        if (e is CadText) {
          expect((o as CadText).height, closeTo(e.height * inch, 1e-9));
          expect(o.position.x, closeTo(e.position.x * inch, 1e-9));
        }
      }
    });

    test('can go without dimensions, and never fails for want of room', () {
      final plain = sheetOf(tray, dimensions: false, section: true);
      expect(plain.entities.whereType<CadDimension>(), isEmpty);
      final tiny = sheetOf(tray, width: 100, height: 80);
      expect(tiny.scale, 1 / 1000);
      expect(tiny.views, hasLength(5));
    });

    test('uses only the layers it names', () {
      final known = {for (final l in WorkshopSheet.layers) l.name};
      final s = sheetOf(tray, section: true);
      for (final e in [...s.entities, for (final v in s.views) ...v.entities]) {
        expect(known, contains(e.props.layer));
      }
      expect(s.dimStyle.name, 'Workshop');
    });
  });

  test('scales read as on a drawing', () {
    expect(scaleName(0.2), '1:5');
    expect(scaleName(1), '1:1');
    expect(scaleName(2), '2:1');
  });
}
