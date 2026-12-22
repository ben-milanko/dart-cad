// XLINE, RAY, SPLINE, DONUT, ID and LIST through the controller.
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadViewController _ctl() {
  final c = CadViewController(
    CadDrawing(
      layers: const {'0': CadLayer('0')},
      modelSpace: [
        const CadLine(
          CadEntityProps(),
          start: CadVec3(0, 0),
          end: CadVec3(100, 100),
        ),
        const CadCircle(CadEntityProps(), center: CadVec3(20, 60), radius: 10),
      ],
    ),
  );
  c.attachViewport(const Size(800, 800));
  c.osnapOn = false;
  c.polarOn = false;
  return c;
}

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

void _click(CadViewController c, double x, double y) =>
    c.tapAt(c.toScreen(Offset(x, y)));

/// What was added after the two objects of the drawing.
List<T> _added<T>(CadViewController c) => c.entities.skip(2).cast<T>().toList();

void _expectRay(CadRay r, double x, double y, double degrees) {
  expect(r.start.x, closeTo(x, 1e-6));
  expect(r.start.y, closeTo(y, 1e-6));
  expect(r.direction.x, closeTo(math.cos(degrees * math.pi / 180), 1e-6));
  expect(r.direction.y, closeTo(math.sin(degrees * math.pi / 180), 1e-6));
}

void main() {
  test('XLINE and RAY draw from one start until Enter', () {
    for (final (name, both) in [('XL', true), ('RAY', false)]) {
      final c = _ctl();
      _type(c, [name, '10,10', '20,10', '10,30']);
      c.enter();
      expect(c.command, isNull);
      final rays = _added<CadRay>(c);
      expect(rays, hasLength(2));
      _expectRay(rays[0], 10, 10, 0);
      _expectRay(rays[1], 10, 10, 90);
      expect(rays.every((r) => r.bothWays == both), isTrue);
    }
  });

  test('RAY has none of the options of XLINE', () {
    final c = _ctl();
    _type(c, ['RAY']);
    expect(c.commandInput('H'), isFalse);
  });

  test('XLINE Horizontal, Vertical and Angle', () {
    final c = _ctl();
    _type(c, ['XL', 'H', '5,6']);
    c.enter();
    _type(c, ['XL', 'V', '7,8']);
    c.enter();
    _type(c, ['XL', 'A', '30', '1,2', '3,4']);
    c.enter();
    final rays = _added<CadRay>(c);
    _expectRay(rays[0], 5, 6, 0);
    _expectRay(rays[1], 7, 8, 90);
    _expectRay(rays[2], 1, 2, 30);
    _expectRay(rays[3], 3, 4, 30);
  });

  test('XLINE Angle Reference turns from a line', () {
    final c = _ctl();
    _type(c, ['XL', 'A', 'R']);
    _click(c, 20, 70); // the circle
    expect(c.history.last, "That object isn't a straight line");
    _click(c, 50, 50);
    _type(c, ['45', '10,0']);
    c.enter();
    _expectRay(_added<CadRay>(c).single, 10, 0, 90);
  });

  test('XLINE Bisect halves the angle counter-clockwise', () {
    final c = _ctl();
    _type(c, ['XL', 'B', '10,10', '20,10', '10,20', '0,10']);
    c.enter();
    final rays = _added<CadRay>(c);
    _expectRay(rays[0], 10, 10, 45);
    _expectRay(rays[1], 10, 10, 90);
  });

  test('XLINE Offset keeps a distance, or goes through a point', () {
    final c = _ctl();
    _type(c, ['XL', 'O', '10']);
    _click(c, 50, 50);
    _click(c, 0, 80);
    _click(c, 50, 50);
    _click(c, 80, 0);
    c.enter();
    _type(c, ['XL', 'O']);
    c.enter(); // Through
    _click(c, 50, 50);
    _type(c, ['30,0']);
    c.enter();
    final rays = _added<CadRay>(c);
    final s = 10 * math.sqrt1_2;
    _expectRay(rays[0], -s, s, 45);
    _expectRay(rays[1], s, -s, 45);
    _expectRay(rays[2], 30, 0, 45);
  });

  test('SPLINE goes through its points, with directions at the ends', () {
    final c = _ctl();
    _type(c, ['SPL', '0,0', '10,10', '99,99', 'U', '20,0']);
    c.enter();
    _type(c, ['0,5', '0']);
    expect(c.command, isNull);
    final s = _added<CadSpline>(c).single;
    expect(s.fitPoints, const [CadVec3(0, 0), CadVec3(10, 10), CadVec3(20, 0)]);
    expect(s.startTangent, const CadVec3(0, 5));
    expect(s.endTangent, const CadVec3(1, 0));
  });

  test('SPLINE: Enter leaves the ends to the curve, one Undo takes it', () {
    final c = _ctl();
    _type(c, ['SPL', '0,0', '10,10']);
    c.enter();
    c.enter();
    c.enter();
    expect(c.command, isNull);
    final s = _added<CadSpline>(c).single;
    expect(s.startTangent, isNull);
    expect(s.endTangent, isNull);
    c.undo();
    expect(_added<CadSpline>(c), isEmpty);
  });

  test('SPLINE Close', () {
    final c = _ctl();
    _type(c, ['SPL', '0,0', '10,10', '20,0', 'C']);
    c.enter();
    expect(c.command, isNull);
    expect(_added<CadSpline>(c).single.closed, isTrue);
  });

  test('SPLINE by control points, remembered for the next', () {
    final c = _ctl();
    _type(c, ['SPL', 'M', 'C', '0,0', '10,10', '20,0', '30,10']);
    c.enter();
    expect(c.command, isNull);
    _type(c, ['SPL', '0,0', '10,10', '20,0', 'C']);
    expect(c.command, isNull);
    final [open, closed] = _added<CadSpline>(c);
    expect(open.controlPoints, hasLength(4));
    expect(open.fitPoints, isEmpty);
    expect(closed.closed, isTrue);
    _type(c, ['SPL', 'M', 'F']);
    expect(c.splineByControls, isFalse);
  });

  test('DONUT repeats, and remembers its diameters', () {
    final c = _ctl();
    _type(c, ['DO', '10', '4', '0,0', '50,0']);
    c.enter();
    expect(c.donutDiameters, (4, 10));
    _type(c, ['DO']);
    c.enter();
    c.enter();
    _type(c, ['80,0']);
    c.enter();
    expect(c.command, isNull);
    final rings = _added<CadPolyline>(c);
    expect([for (final r in rings) r.vertices.first.x], [-3.5, 46.5, 76.5]);
    expect(rings.every((r) => r.constantWidth == 3), isTrue);
  });

  test('ID tells where a point is', () {
    final c = _ctl();
    _type(c, ['ID', '12.5,-3']);
    expect(c.command, isNull);
    expect(c.history.last, 'X = 12.5000   Y = -3.0000');
  });

  test('LIST tells about each object and the total', () {
    final c = _ctl();
    c.selectAll();
    _type(c, ['LI']);
    expect(c.command, isNull);
    final said = c.history.skip(c.history.length - 3).toList();
    expect(said[0], startsWith('Line · 0 · '));
    expect(said[0], contains('Length 141.4'));
    expect(said[1], startsWith('Circle · 0 · R 10'));
    expect(said[1], contains('Area 314.'));
    expect(said[2], startsWith('Objects: 2, total length 204.'));
  });

  test('every step can be previewed', () {
    for (final typed in [
      ['XL', '0,0'],
      ['XL', 'H'],
      ['XL', 'A', '30'],
      ['XL', 'B', '0,0', '10,0'],
      ['RAY', '0,0'],
      ['SPL', '0,0', '5,5'],
      ['SPL', '0,0', '5,5', ''],
      ['SPL', '0,0', '5,5', '', ''],
      ['SPL', '0,0', '5,5', '9,0', 'C'],
      ['SPL', 'M', 'C', '0,0', '5,5'],
      ['DO', '1', '2'],
    ]) {
      final c = _ctl();
      for (final t in typed) {
        t.isEmpty ? c.enter() : _type(c, [t]);
      }
      expect(
        c.command!.preview(const Offset(30, 40)),
        isNotEmpty,
        reason: '$typed',
      );
      expect(c.command!.prompt, isNotEmpty);
    }
  });
}
