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

  group('SWEEP', () {
    test('takes the middle of the outline along a line, upright', () {
      final c = _ctl([
        _square(0, 0, 10),
        const CadLine(_p, start: CadVec3(80, 30, 2), end: CadVec3(20, 30, 2)),
        const CadEllipse(
          _p,
          center: CadVec3(50, 60),
          majorAxis: CadVec3(10, 0),
          ratio: 0.5,
        ),
      ]);
      _type(c, ['SWEEP']);
      _click(c, 5, 0);
      _type(c, ['']);
      expect(c.command!.prompt, 'Select the path to sweep along');
      _click(c, 90, 90);
      _click(c, 60, 60);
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

    test('says when it folds over', () {
      final c = _ctl([_square(0, 0, 40)]);
      _type(c, ['LOFT', 'P', '20,20', 'P', '20,20']);
      _type(c, ['30']);
      expect(c.history.last, startsWith("The solid can't be made"));
      expect(c.entities, hasLength(1));
    });
  });
}
