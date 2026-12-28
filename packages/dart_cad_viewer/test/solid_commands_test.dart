// EXTRUDE, REVOLVE, SWEEP and LOFT.
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

CadPolyline _square(double x, double y, double size, {double z = 0}) =>
    CadPolyline(
      _p,
      vertices: [
        CadPolylineVertex(x, y),
        CadPolylineVertex(x + size, y),
        CadPolylineVertex(x + size, y + size),
        CadPolylineVertex(x, y + size),
      ],
      closed: true,
      elevation: z,
    );

CadViewController _ctl(List<CadEntity> es) =>
    CadViewController(
        CadDrawing(
          layers: const {'0': CadLayer('0')},
          units: CadUnits.millimeters,
          modelSpace: es,
        ),
      )
      ..attachViewport(const Size(800, 800))
      ..osnapOn = false
      ..polarOn = false;

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

void _click(CadViewController c, double x, double y) =>
    c.tapAt(c.toScreen(Offset(x, y)));

/// The solid of the last insert and the box around its mesh in the drawing.
(SolidFeature, CadVec3, CadVec3) _last(CadViewController c) {
  final insert = c.entities.last as CadInsert;
  final source = PartSource.decode(c.drawing.block(insert.block)!.source)!;
  final f = source.solids!.single;
  final (lo, hi) = source.mesh()!.bounds;
  return (f, lo + insert.position, hi + insert.position);
}

void _box(CadViewController c, List<double> low, List<double> high) {
  final (_, lo, hi) = _last(c);
  for (final (i, v) in [lo.x, lo.y, lo.z].indexed) {
    expect(v, closeTo(low[i], 0.05), reason: 'low $i');
  }
  for (final (i, v) in [hi.x, hi.y, hi.z].indexed) {
    expect(v, closeTo(high[i], 0.05), reason: 'high $i');
  }
}

void main() {
  group('EXTRUDE', () {
    test('raises the outline where it is, as a part', () {
      final c = _ctl([_square(20, 10, 40, z: 5)]);
      _type(c, ['EXT', 'ALL', '']);
      expect(c.command!.prompt, 'Specify height of extrusion <10.00 mm>');
      expect(c.command!.value(0), isFalse);
      _type(c, ['25']);
      expect(c.command, isNull);
      expect(c.entities, hasLength(2));
      expect(c.selection, isEmpty);
      _box(c, [20, 10, 5], [60, 50, 30]);
      expect((c.entities.last as CadInsert).block, 'PART1');
      c.undo();
      expect(c.entities, hasLength(1));
      expect(c.drawing.block('PART1'), isNull);
    });

    test('with a taper, and Enter for the last height', () {
      final c = _ctl([_square(0, 0, 40)])..extrudeHeight = 20;
      _type(c, ['EXTRUDE', 'ALL', '', 'T']);
      expect(c.command!.keywords, isEmpty);
      expect(c.command!.value(90), isFalse);
      _type(c, ['', 'T', '5']);
      _type(c, ['T']);
      expect(c.command!.prompt, contains('<5'));
      _type(c, ['', '']);
      final (f, _, hi) = _last(c);
      expect(hi.z, 20);
      expect(f.sizes[SolidSize.taper], closeTo(5 * math.pi / 180, 1e-12));
    });

    test('several outlines and a hole make a part each', () {
      final c = _ctl([
        _square(0, 0, 40),
        const CadCircle(_p, center: CadVec3(20, 20), radius: 5),
        const CadLine(_p, start: CadVec3(50, 0), end: CadVec3(90, 0)),
        const CadLine(_p, start: CadVec3(90, 0), end: CadVec3(50, 40)),
        const CadLine(_p, start: CadVec3(50, 40), end: CadVec3(50, 0)),
      ]);
      _type(c, ['EXT', 'ALL', '', '10']);
      expect(c.entities.whereType<CadInsert>().map((i) => i.block), [
        'PART1',
        'PART2',
      ]);
      final solids = [
        for (final (_, s) in partsOf(c.drawing)) s.solids!.single,
      ];
      expect(solids.map((s) => s.holes.length), unorderedEquals([1, 0]));
    });

    test('says what is wrong and can go on', () {
      final c = _ctl([
        const CadLine(_p, start: CadVec3(0, 0), end: CadVec3(40, 0)),
        _square(50, 0, 10),
      ]);
      _type(c, ['EXT']);
      _click(c, 20, 0);
      _type(c, ['']);
      expect(c.history.last, startsWith('A closed outline is needed'));
      expect(c.command!.selecting, isTrue);
      _click(c, 55, 0);
      // The sides meet before that height.
      _type(c, ['', 'T', '45', '20']);
      expect(c.history.last, startsWith("The solid can't be made"));
      expect(c.entities, hasLength(2));
      _type(c, ['T', '0', '20']);
      expect(c.command, isNull);
      expect(c.entities, hasLength(3));
    });
  });

  group('EXTRUDE at a slant', () {
    test('by how far sideways it goes', () {
      final c = _ctl([_square(20, 10, 10, z: 5)]);
      _type(c, ['EXT', 'ALL', '']);
      expect(c.command!.keywords, ['Taper', 'Direction', 'Path']);
      _type(c, ['D', '0,0']);
      expect(c.command!.base, Offset.zero);
      expect(c.command!.value(3), isFalse);
      // Enter goes back without a direction.
      _type(c, ['', 'D', '100,100', '@30,-5', '20']);
      expect(c.command, isNull, reason: c.history.last);
      _box(c, [20, 5, 5], [60, 20, 25]);
      final (f, _, _) = _last(c);
      expect(f.volume, closeTo(2000, 1e-9));
    });

    test('along a line in space, from the end nearer to the outline', () {
      final c = _ctl([
        _square(0, 0, 10),
        const CadLine(_p, start: CadVec3(80, 50, 40), end: CadVec3(60, 50)),
      ]);
      _type(c, ['EXT', '5,0', '', 'P', '90,90', '70,50']);
      expect(c.command, isNull, reason: c.history.last);
      _box(c, [0, 0, 0], [30, 10, 40]);
    });

    test('along a curve it is a sweep', () {
      final c = _ctl([
        _square(0, 0, 2),
        const CadCircle(_p, center: CadVec3(50, 50), radius: 20),
        CadPolyline(
          _p,
          is3d: true,
          vertices: const [
            CadPolylineVertex(0, 80),
            CadPolylineVertex(50, 80, z: 5),
            CadPolylineVertex(80, 80),
          ],
        ),
      ]);
      _type(c, ['EXT', '1,0', '', 'P', '25,80']);
      expect(c.history.last, startsWith('A path can be'));
      _type(c, ['70,50']);
      expect(c.command, isNull, reason: c.history.last);
      expect(_last(c).$1.kind, SolidKind.sweep);
    });
  });

  group('REVOLVE', () {
    test('about two points, all the way or part of it', () {
      final c = _ctl([_square(20, 0, 10)]);
      _type(c, ['REV', 'ALL', '', '0,0', '0,0', '0,10']);
      expect(c.command!.prompt, contains('<360'));
      expect(c.command!.value(400), isFalse);
      _type(c, ['']);
      _box(c, [-30, 0, -30], [30, 10, 30]);
      _type(c, ['REV']);
      c.command!.enter(); // nothing selected
      expect(c.command!.done, isTrue);
      c.undo();
      _type(c, ['REV', 'ALL', '', '0,0', '0,10', '90']);
      final (f, _, _) = _last(c);
      expect(f.sizes[SolidSize.angle], closeTo(math.pi / 2, 1e-12));
    });

    test('about a line', () {
      final c = _ctl([
        _square(20, 0, 10),
        const CadCircle(_p, center: CadVec3(60, 40), radius: 5),
        const CadLine(_p, start: CadVec3(10, 0), end: CadVec3(10, 40)),
      ]);
      _type(c, ['REV']);
      _click(c, 25, 0);
      _type(c, ['', 'O']);
      _click(c, 80, 80);
      _click(c, 65, 40);
      expect(c.history.last, 'Select a line as axis');
      _click(c, 10, 20);
      _type(c, ['']);
      _box(c, [-10, 0, -20], [30, 10, 20]);
    });
  });

  group('outlines with curves', () {
    const ellipse = CadEllipse(
      _p,
      center: CadVec3(50, 40, 3),
      majorAxis: CadVec3(20, 0),
      ratio: 0.5,
    );

    /// A half round lid: a line and a spline over it.
    const lid = [
      CadLine(_p, start: CadVec3(10, 0), end: CadVec3(50, 0)),
      CadSpline(
        _p,
        degree: 3,
        controlPoints: [
          CadVec3(50, 0),
          CadVec3(50, 20),
          CadVec3(10, 20),
          CadVec3(10, 0),
        ],
        knots: [0, 0, 0, 0, 1, 1, 1, 1],
      ),
    ];

    test('EXTRUDE an ellipse with a hole, at its height', () {
      final c = _ctl([
        const CadLine(_p, start: CadVec3(0, 0, 9), end: CadVec3(5, 0, 9)),
        ellipse,
        const CadCircle(_p, center: CadVec3(50, 40, 3), radius: 5),
      ]);
      _type(c, ['EXT', 'ALL', '', '10']);
      expect(c.command, isNull, reason: c.history.last);
      _box(c, [30, 30, 3], [70, 50, 13]);
      final (f, _, _) = _last(c);
      expect(f.volume, closeTo(math.pi * (200 - 25) * 10, 1e-6));
    });

    test('EXTRUDE lines and splines that meet', () {
      final c = _ctl([...lid]);
      _type(c, ['EXT', 'ALL', '', '4']);
      expect(c.command, isNull, reason: c.history.last);
      _box(c, [10, 0, 0], [50, 15, 4]);
    });

    test('a taper is refused with the reason', () {
      final c = _ctl([ellipse]);
      _type(c, ['EXT', 'ALL', '', 'T', '5', '10']);
      expect(c.history.last, startsWith("The solid can't be made"));
      expect(c.entities, hasLength(1));
    });

    test('REVOLVE and SWEEP', () {
      final c = _ctl([...lid]);
      _type(c, ['REV', 'ALL', '', '0,0', '0,10', '']);
      expect(c.command, isNull, reason: c.history.last);
      _box(c, [-50, 0, -50], [50, 15, 50]);

      final d = _ctl([
        ...lid,
        const CadLine(_p, start: CadVec3(0, 100), end: CadVec3(0, 200)),
      ]);
      _type(d, ['SWEEP', '30,0', '30,15', '', '0,150']);
      expect(d.command, isNull, reason: d.history.last);
      _box(d, [-20, 100, -7.5], [20, 200, 7.5]);
    });

    test('LOFT from an ellipse to a circle', () {
      final c = _ctl([
        ellipse,
        const CadCircle(_p, center: CadVec3(50, 40), radius: 5),
      ]);
      _type(c, ['LOFT', '70,40', '55,40', '', '30']);
      expect(c.command, isNull, reason: c.history.last);
      _box(c, [30, 30, 3], [70, 50, 33]);
    });
  });

  group('SWEEP', () {
    test('takes the middle of the outline along a line, upright', () {
      final c = _ctl([
        _square(0, 0, 10),
        const CadLine(_p, start: CadVec3(80, 30, 2), end: CadVec3(20, 30, 2)),
        const CadLine(_p, start: CadVec3(40, 60, 2), end: CadVec3(60, 60, 9)),
      ]);
      _type(c, ['SWEEP']);
      _click(c, 5, 0);
      _type(c, ['']);
      expect(c.command!.prompt, 'Select the path to sweep along');
      _click(c, 90, 90);
      _click(c, 50, 60);
      expect(c.history.last, startsWith('A path can be'));
      _click(c, 50, 30);
      expect(c.command, isNull);
      _box(c, [20, 25, -3], [80, 35, 7]);
      final (f, _, _) = _last(c);
      // From the end nearer to the outline.
      expect(f.path.last.x, 60);
    });

    test('with a base point, round a circle', () {
      final c = _ctl([
        _square(0, 0, 4),
        const CadCircle(_p, center: CadVec3(50, 50), radius: 20),
      ]);
      _type(c, ['SWEEP']);
      _click(c, 2, 0);
      _type(c, ['', 'B', '', 'B', '2,0']);
      _click(c, 70, 50);
      expect(c.command, isNull);
      _box(c, [28, 28, 0], [72, 72, 4]);
    });

    test('says when the outline is too wide for a bend', () {
      final c = _ctl([
        _square(0, 0, 20),
        const CadCircle(_p, center: CadVec3(60, 60), radius: 5),
      ]);
      _type(c, ['SWEEP']);
      _click(c, 10, 0);
      _type(c, ['']);
      _click(c, 65, 60);
      expect(c.history.last, startsWith("The solid can't be made"));
      _type(c, ['']);
      expect(c.command, isNull);
      expect(c.entities, hasLength(2));
    });
  });

  group('SWEEP along a curve', () {
    test('an ellipse, round without ends', () {
      final c = _ctl([
        _square(0, 0, 2),
        const CadEllipse(
          _p,
          center: CadVec3(50, 60, 4),
          majorAxis: CadVec3(20, 0),
          ratio: 0.75,
        ),
      ]);
      _type(c, ['SWEEP', '1,0', '', '70,60']);
      expect(c.command, isNull, reason: c.history.last);
      _box(c, [29, 44, 3], [71, 76, 5]);
      final (f, _, _) = _last(c);
      expect(f.pathClosed, isTrue);
      expect(f.build().problems(), isEmpty);
    });

    test('a level spline, from the end nearer to the outline', () {
      final c = _ctl([
        _square(0, 0, 2),
        const CadSpline(
          _p,
          degree: 3,
          fitPoints: [CadVec3(90, 40), CadVec3(60, 55), CadVec3(20, 20)],
        ),
      ]);
      _type(c, ['SWEEP', '1,0', '', '60,55']);
      expect(c.command, isNull, reason: c.history.last);
      final (f, lo, _) = _last(c);
      expect((f.rail, f.coil), (null, null));
      expect(lo.x, closeTo(20, 1.5));
      final insert = c.entities.last as CadInsert;
      expect(insert.position.x, closeTo(20, 1e-9));
    });

    test('a spline in space', () {
      final c = _ctl([
        _square(0, 0, 2),
        const CadSpline(
          _p,
          degree: 3,
          controlPoints: [
            CadVec3(90, 40, 30),
            CadVec3(60, 40, 30),
            CadVec3(50, 10, 5),
            CadVec3(20, 10, 5),
          ],
          knots: [0, 0, 0, 0, 1, 1, 1, 1],
        ),
      ]);
      _type(c, ['SWEEP', '1,0', '', '90,40']);
      expect(c.command, isNull, reason: c.history.last);
      final (f, lo, hi) = _last(c);
      expect(f.rail, isNotNull);
      expect((c.entities.last as CadInsert).position, const CadVec3(20, 10, 5));
      expect(lo.x, closeTo(20, 1e-6));
      expect(hi.x, closeTo(90, 1e-6));
      expect(lo.z, closeTo(4, 0.1));
      expect(hi.z, closeTo(31, 0.1));
    });
  });

  group('HELIX', () {
    /// The helix that was drawn last.
    (Coil, Frame3) helix(CadViewController c) =>
        Coil.of(BSpline.fromEntity(c.entities.last as CadSpline)!)!;

    test('asks for its sizes, and becomes a spring that keeps them', () {
      final c = _ctl([_square(0, 0, 2)]);
      _type(c, ['HELIX', '50,50']);
      expect(c.command!.keywords, ['Diameter']);
      _type(c, ['20', '']);
      expect(c.command!.prompt, 'Specify height of helix <40.00 mm>');
      _type(c, ['T']);
      expect(c.command!.prompt, 'Specify number of turns <3>');
      expect(c.command!.value(501), isFalse);
      _type(c, ['2.5', '30']);
      expect(c.command, isNull);
      final (coil, at) = helix(c);
      expect(coil.radius, closeTo(20, 1e-9));
      expect(coil.topRadius, closeTo(20, 1e-9));
      expect(coil.height, closeTo(30, 1e-9));
      expect(coil.turns, closeTo(2.5, 1e-9));
      expect(coil.leftHand, isFalse);
      expect((at.origin - const CadVec3(50, 50)).length, lessThan(1e-9));

      _type(c, ['SWEEP', '1,0', '', '70,50']);
      expect(c.command, isNull, reason: c.history.last);
      final (f, lo, hi) = _last(c);
      expect(f.numbers['coilTurns'], closeTo(2.5, 1e-9));
      expect(lo.x, closeTo(29, 0.1));
      expect(hi.x, closeTo(71, 0.1));
      expect(lo.z, closeTo(-1, 0.1));
      expect(hi.z, closeTo(31, 0.1));
      c.undo();
      c.undo();
      expect(c.entities, hasLength(1));
    });

    test('by points, a pitch and the left hand', () {
      final c = _ctl([]);
      _type(c, ['HELIX']);
      expect(c.command!.preview(Offset.zero), isEmpty);
      expect(c.command!.value(5), isFalse);
      _click(c, 50, 50);
      expect(c.command!.base, const Offset(50, 50));
      expect(c.command!.preview(const Offset(50, 70)), hasLength(1));
      _click(c, 50, 70);
      expect(c.command!.preview(const Offset(50, 60)), hasLength(2));
      _click(c, 50, 60);
      expect(c.command!.keywords, ['Turns', 'Pitch', 'Left-hand']);
      expect(c.command!.preview(Offset.zero).single, isA<CadSpline>());
      _click(c, 0, 0);
      _type(c, ['L']);
      expect(c.command!.keywords.last, 'Right-hand');
      _type(c, ['P', '4']);
      expect(c.command!.prompt, 'Specify height of helix <12.00 mm>');
      expect(c.command!.value(4000), isFalse);
      expect(c.history.last, 'A helix can have up to 500 turns.');
      _type(c, ['20']);
      final (coil, at) = helix(c);
      expect(coil.leftHand, isTrue);
      expect(coil.turns, closeTo(5, 1e-9));
      expect(coil.radius, closeTo(20, 0.3));
      expect(coil.topRadius, closeTo(10, 0.3));
      expect(at.x.y, closeTo(1, 1e-3));
    });

    test('by diameters, and flat', () {
      final c = _ctl([]);
      _type(c, ['HELIX', '0,0', 'D']);
      expect(c.command!.keywords, ['Radius']);
      _type(c, ['R', 'D', '20']);
      expect(c.command!.prompt, 'Specify top diameter <20.00 mm>');
      _type(c, ['30', 'T', '', 'P', '']);
      expect(c.command!.prompt, 'Specify height of helix <20.00 mm>');
      expect(c.command!.value(-1), isFalse);
      _type(c, ['0']);
      final (coil, _) = helix(c);
      expect(coil.radius, closeTo(10, 1e-9));
      expect(coil.topRadius, closeTo(15, 1e-9));
      expect(coil.height, closeTo(0, 1e-9));
      _type(c, ['HELIX', '']);
      expect(c.command, isNull);
    });
  });

  group('LOFT', () {
    test('asks for the heights of outlines in a flat drawing', () {
      final c = _ctl([
        _square(0, 0, 40),
        const CadCircle(_p, center: CadVec3(20, 20), radius: 10),
        _square(15, 15, 10),
        const CadLine(_p, start: CadVec3(60, 0), end: CadVec3(90, 0)),
      ]);
      _type(c, ['LOFT']);
      _click(c, 70, 0);
      expect(c.history.last, startsWith('A closed outline is needed'));
      _click(c, 20, 0);
      _click(c, 20, 0); // the same again
      _click(c, 30, 20);
      _click(c, 20, 15);
      _type(c, ['U']);
      expect(c.selection, hasLength(2));
      _click(c, 20, 15);
      _type(c, ['']);
      expect(c.command!.prompt, contains('outline 2'));
      expect(c.command!.value(0), isFalse);
      c.command!.point(Offset.zero);
      _type(c, ['30']);
      expect(c.command!.prompt, contains('outline 3 above the one before <30'));
      _type(c, ['']);
      expect(c.command, isNull);
      _box(c, [0, 0, 0], [40, 40, 60]);
    });

    test('takes the heights that were drawn', () {
      final c = _ctl([_square(0, 0, 40, z: 5), _square(50, 0, 20, z: 25)]);
      _type(c, ['LOFT']);
      _click(c, 20, 0);
      _click(c, 60, 0);
      _type(c, ['']);
      _box(c, [0, 0, 5], [70, 40, 25]);
    });

    test('to a point', () {
      final c = _ctl([_square(0, 0, 40)]);
      _type(c, ['LOFT']);
      _click(c, 20, 0);
      _type(c, ['P', '', 'P', '20,20', '30']);
      expect(c.command, isNull);
      _box(c, [0, 0, 0], [40, 40, 30]);
      final (f, _, _) = _last(c);
      expect(f.volume, closeTo(16000, 1));
      _type(c, ['LOFT', '']);
      expect(c.command, isNull);
    });

    test('with straight sides, smooth ones and square ends', () {
      SolidFeature loft(List<String> options) {
        final c = _ctl([
          for (final (i, size) in [10.0, 30.0, 12.0].indexed)
            _square(-size / 2, -size / 2, size, z: 20.0 * i),
        ]);
        _type(c, ['LOFT', ...options, '5,0', '15,0', '6,0', '']);
        expect(c.command, isNull, reason: c.history.last);
        return _last(c).$1;
      }

      final straight = loft(['S', 'S']);
      expect(straight.smooth, isFalse);
      final smooth = loft(['S']);
      expect((smooth.smooth, smooth.upright), (true, (false, false)));
      expect(smooth.volume, greaterThan(1.05 * straight.volume));
      expect(loft(['S', 'N', 'F']).upright, (false, false));
      final square = loft(['S', 'N']);
      expect(square.upright, (true, true));
      expect(square.volume, isNot(closeTo(smooth.volume, 1)));
      final c = _ctl([]);
      _type(c, ['LOFT']);
      expect(c.command!.keywords, ['Point', 'Smooth']);
      _type(c, ['S']);
      expect(c.command!.keywords, ['Point', 'Straight', 'Normal']);
    });

    test('says when it folds over', () {
      final c = _ctl([_square(0, 0, 40)]);
      _type(c, ['LOFT', 'P', '20,20', 'P', '20,20']);
      _type(c, ['30']);
      expect(c.history.last, startsWith("The solid can't be made"));
      expect(c.entities, hasLength(1));
    });
  });

  group('UNION, SUBTRACT and INTERSECT', () {
    /// Boxes 10 high, each a part. The first two overlap by half.
    CadViewController boxes() {
      final c = _ctl([
        _square(0, 0, 40),
        _square(20, 0, 40),
        _square(65, 0, 10),
      ]);
      for (var i = 0; i < 3; i++) {
        _type(c, ['EXT']);
        c.select([c.entities[i]]);
        _type(c, ['', '10']);
        expect(c.entities.last, isA<CadInsert>());
      }
      c.select(c.entities.take(3).toList());
      c.eraseSelection();
      return c;
    }

    double volume(CadViewController c, int i) => PartSource.decode(
      c.drawing.block((c.entities[i] as CadInsert).block)!.source,
    )!.solids!.single.volume;

    test('a union takes the place of the first', () {
      final c = boxes();
      final first = c.entities.first as CadInsert;
      final id = partsOf(c.drawing).first.$2.id;
      _type(c, ['UNI']);
      expect(c.command!.prompt, startsWith('Select solids to combine'));
      _type(c, ['ALL', '']);
      expect(c.command, isNull);
      expect(c.entities, [same(first)]);
      expect(c.selection, isEmpty);
      expect(partsOf(c.drawing).first.$2.id, id);
      expect(volume(c, 0), closeTo(24000 + 1000, 1));
      c.undo();
      expect(c.entities, hasLength(3));
      expect(volume(c, 0), closeTo(16000, 1e-6));
      c.redo();
      expect(c.entities, hasLength(1));
    });

    test('a subtraction asks twice', () {
      final c = boxes();
      final [a, b, _] = c.entities;
      _type(c, ['SU']);
      expect(c.command!.prompt, startsWith('Select solids or a sheet'));
      c.select([a]);
      _type(c, ['']);
      expect(c.command!.prompt, startsWith('Select solids to cut away'));
      expect(c.selection, isEmpty);
      c.select([a]); // what is cut can't be the tool too
      _type(c, ['']);
      expect(c.history.last, 'Not enough solids were selected.');
      c.select([a, b]);
      _type(c, ['']);
      expect(c.command, isNull);
      expect(c.entities, hasLength(2));
      expect(volume(c, 0), closeTo(8000, 1));
    });

    test('clicks pick the parts, not the outlines on their edges', () {
      final c = _ctl([_square(0, 0, 40), _square(40, 0, 40)]);
      _type(c, ['EXT', 'ALL', '', '10']);
      expect(c.entities, hasLength(4));
      _type(c, ['UNI']);
      _click(c, 0, 20);
      _click(c, 80, 20);
      expect(c.selection, everyElement(isA<CadInsert>()));
      _type(c, ['']);
      expect(c.entities, hasLength(3));
    });

    test('an intersection, and one that leaves nothing', () {
      final c = boxes();
      final [a, b, far] = c.entities;
      c.select([a, far]);
      _type(c, ['IN']);
      expect(c.history.last, startsWith("The solid can't be made"));
      expect(c.entities, hasLength(3));
      expect(c.command!.selecting, isTrue);
      c.select([a, b]);
      _type(c, ['']);
      expect(c.entities, hasLength(2));
      expect(volume(c, 0), closeTo(8000, 1));
    });

    test('a part that is placed twice stays where it is not picked', () {
      final c = boxes();
      final [a as CadInsert, b, _] = c.entities;
      final copy = CadInsert(
        a.props,
        block: a.block,
        position: const CadVec3(0, 500),
      );
      c.addEntities([copy]);
      c.select([a, b]);
      _type(c, ['UNION']);
      final made = c.entities.first as CadInsert;
      expect(made.block, isNot(a.block));
      expect(volume(c, 0), closeTo(24000, 1));
      expect(volume(c, 2), closeTo(16000, 1e-6));
      final ids = {
        for (final i in [made, copy])
          PartSource.decode(c.drawing.block(i.block)!.source)!.id,
      };
      expect(ids, hasLength(2));
    });

    test('the solids of a single part', () {
      final c = _ctl([]);
      SolidFeature box(double x) => SolidFeature(
        kind: SolidKind.box,
        sizes: const {
          SolidSize.length: 10,
          SolidSize.width: 10,
          SolidSize.height: 10,
        },
        position: CadVec3(x, 0),
      );
      final part = PartSource.solids([box(0), box(5)]).block('P')!;
      c.session.change(
        c.entities,
        add: const [
          CadInsert(_p, block: 'P', position: CadVec3.zero),
          CadLine(_p, start: CadVec3.zero, end: CadVec3(1, 1)),
        ],
        blocks: [part],
      );
      c.selectAll();
      _type(c, ['UNI']);
      expect(c.history.last, startsWith('Left out: 1. Sheet metal'));
      expect(c.command, isNull);
      expect(c.entities, hasLength(2));
      expect(volume(c, 0), closeTo(1500, 0.1));
      _type(c, ['UNI', 'ALL', '']);
      expect(c.history.last, 'Not enough solids were selected.');
      c.clearSelection();
      _type(c, ['']);
      expect(c.command, isNull);
    });

    test('a sheet metal part stays one when it is cut', () {
      final c = boxes();
      final sheet = PartSource.sheetMetal(
        SheetMetalPart(
          outline: rectangleLoop(-10, -10, 200, 100),
          thickness: 2,
        ),
      ).block('S')!;
      c.session.change(
        c.entities,
        add: const [CadInsert(_p, block: 'S', position: CadVec3(0, 0, 4))],
        blocks: [sheet],
      );
      final [a, b, far, plate] = c.entities;
      SheetMetalPart part() =>
          partsOf(c.drawing).firstWhere((p) => p.$1.name == 'S').$2.sheetMetal!;

      // Nothing else is cut with it.
      _type(c, ['SU']);
      c.select([a, plate]);
      _type(c, ['']);
      expect(c.history.last, startsWith('Sheet metal is cut one part'));
      c.select([a, far]);
      _type(c, ['']);
      expect(c.command, isNull);
      expect(c.entities, [b, plate]);
      expect(part().cuts, hasLength(2));
      expect(part().flatPattern().holes, hasLength(2));
      c.undo();
      expect(c.entities, hasLength(4));
      expect(part().cuts, isEmpty);

      // It can't cut others, or be what they have in common.
      c.select([a, plate]);
      _type(c, ['IN']);
      expect(c.history.last, 'Not enough solids were selected.');
      c.cancel();

      // Too wide.
      c.clearSelection();
      c.session.redefine([
        PartSource.sheetMetal(
          SheetMetalPart(outline: rectangleLoop(10, 10, 200, 20), thickness: 2),
        ).block('S')!,
      ]);
      _type(c, ['SU']);
      c.select([c.entities.last]);
      _type(c, ['']);
      c.select([c.entities[1]]);
      _type(c, ['']);
      expect(c.history.last, startsWith("The solid can't be made: The cut"));
      expect(c.entities, hasLength(4));
    });

    test('solids are joined to a sheet metal part', () {
      final c = boxes();
      CadBlock sheet(String name, double y) => PartSource.sheetMetal(
        SheetMetalPart(outline: rectangleLoop(-10, y, 200, 100), thickness: 2),
      ).block(name)!;
      c.session.change(
        c.entities,
        add: const [
          CadInsert(_p, block: 'S', position: CadVec3(0, 0, -2)),
          CadInsert(_p, block: 'T', position: CadVec3(0, 0, 90)),
        ],
        blocks: [sheet('S', -10), sheet('T', 500)],
      );
      final [a, b, far, plate, other] = c.entities;
      SheetMetalPart part() =>
          partsOf(c.drawing).firstWhere((p) => p.$1.name == 'S').$2.sheetMetal!;

      // Whatever was picked first.
      c.select([a, far, plate, other]);
      _type(c, ['UNION']);
      expect(c.history.last, startsWith('Solids are joined to one'));
      expect(c.command, isNull);
      expect(c.entities, [b, plate, other]);
      expect(part().bodies, hasLength(2));
      expect(part().flatPattern().holes, isEmpty);
      c.undo();
      expect(c.entities, hasLength(5));
      expect(part().bodies, isEmpty);

      c.clearSelection();
      c.select([a, other]);
      _type(c, ['UNION']);
      expect(c.history.last, contains("doesn't touch"));
      expect(c.entities, hasLength(5));
      expect(c.command!.selecting, isTrue);
    });
  });

  group('SMRULED', () {
    (SheetMetalPart, PartSource, CadInsert) made(CadViewController c) {
      final insert = c.entities.last as CadInsert;
      final source = PartSource.decode(c.drawing.block(insert.block)!.source)!;
      return (source.sheetMetal!, source, insert);
    }

    void stands(CadViewController c, double low, double high) {
      final (_, source, insert) = made(c);
      final (lo, hi) = source.mesh()!.bounds;
      expect(lo.z + insert.position.z, closeTo(low, 0.01));
      expect(hi.z + insert.position.z, closeTo(high, 2));
      expect(lo.x + insert.position.x, closeTo(0, 2.01));
    }

    test('asks how high in a flat drawing', () {
      final c = _ctl([
        _square(0, 0, 200),
        const CadCircle(_p, center: CadVec3(100, 100), radius: 60),
        const CadLine(_p, start: CadVec3(250, 0), end: CadVec3(300, 0)),
        const CadPoint(_p, position: CadVec3(250, 100)),
      ]);
      _type(c, ['SMRULED']);
      _click(c, 250, 100);
      expect(c.history.last, startsWith('Pick a circle'));
      _click(c, 100, 0);
      _click(c, 100, 0); // the same again
      expect(c.command!.prompt, contains('upper'));
      _click(c, 270, 0);
      expect(c.history.last, startsWith('Both outlines'));
      _type(c, ['U']);
      expect(c.command!.prompt, contains('lower'));
      _click(c, 100, 0);
      _click(c, 160, 100);
      expect(c.command!.prompt, contains('height'));
      c.command!.point(Offset.zero);
      expect(c.command!.keywords, isEmpty);
      expect(c.command!.value(0), isFalse);
      _type(c, ['150']);
      expect(c.command, isNull);
      expect(c.selection.single, isA<CadInsert>());
      final (part, _, _) = made(c);
      expect((part.thickness, part.radius), (2, 2));
      expect(part.shell!.height, 150);
      expect(part.flatPattern().bends, hasLength(16));
      stands(c, 0, 151);
      c.session.undo();
      expect(c.entities, hasLength(4));
    });

    test('takes the heights that were drawn, and its options', () {
      // The upper one first.
      final c = _ctl([_square(0, 0, 100, z: 45), _square(0, 0, 200, z: 5)]);
      _type(c, ['SMRULED', 'T', '']);
      expect(c.command!.value(5), isFalse);
      _type(c, ['T']);
      expect(c.command!.prompt, contains('thickness'));
      expect(c.command!.value(0), isFalse);
      _type(c, ['1.5', 'R']);
      expect(c.command!.prompt, contains('radius <1.5'));
      expect(c.command!.value(-1), isFalse);
      _type(c, ['3', 'O', 'I', 'O']);
      _click(c, 50, 100);
      _click(c, 150, 0);
      expect(c.command, isNull);
      final (part, _, insert) = made(c);
      expect((part.thickness, part.radius), (1.5, 3));
      expect(part.shell!.outside, isTrue);
      expect(part.shell!.height, 40);
      expect(insert.position.z, 5);
    });

    test('offers a height, and says what can\'t be made', () {
      final c = _ctl([
        const CadLine(_p, start: CadVec3(0, 0), end: CadVec3(100, 0)),
        const CadLine(_p, start: CadVec3(0, 50), end: CadVec3(100, 50)),
        const CadLine(_p, start: CadVec3(150, 0), end: CadVec3(150, 90)),
      ]);
      _type(c, ['SMRULED']);
      _click(c, 20, 0);
      _click(c, 150, 60);
      _type(c, ['30']);
      expect(c.history.last, contains('same directions'));
      expect(c.entities, hasLength(3));
      _type(c, ['SMRULED']);
      _click(c, 50, 0);
      _click(c, 50, 50);
      _type(c, ['']);
      final (part, _, _) = made(c);
      expect(part.shell!.height, 100);
      expect(part.shell!.closed, isFalse);
      _type(c, ['SMRULED', '']);
      expect(c.command, isNull);
    });
  });
}
