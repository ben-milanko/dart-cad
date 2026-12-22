// PEDIT through the controller.
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A polyline with three corners, a line from its end, an arc on that, and
/// a circle apart.
CadViewController _ctl() {
  final c = CadViewController(
    CadDrawing(
      layers: const {'0': CadLayer('0')},
      modelSpace: [
        const CadPolyline(
          CadEntityProps(),
          vertices: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(0, 40),
            CadPolylineVertex(40, 40),
            CadPolylineVertex(40, 0),
          ],
          constantWidth: 1,
        ),
        const CadLine(
          CadEntityProps(),
          start: CadVec3(80, 0),
          end: CadVec3(40, 0),
        ),
        const CadArc(
          CadEntityProps(),
          center: CadVec3(80, 10),
          radius: 10,
          startAngle: -math.pi / 2,
          endAngle: 0,
        ),
        const CadCircle(CadEntityProps(), center: CadVec3(20, 80), radius: 10),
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

CadPolyline _pl(CadViewController c, [int i = 0]) =>
    c.entities[i] as CadPolyline;

void main() {
  test('nothing stays selected for the next command', () {
    final c = _ctl();
    _type(c, ['PE']);
    _click(c, 0, 20);
    expect(c.selection, hasLength(1));
    _type(c, ['']);
    expect(c.command, isNull);
    expect(c.selection, isEmpty);
  });

  test('changes follow each other until Enter, and Undo steps back', () {
    final c = _ctl();
    _type(c, ['PE']);
    _click(c, 0, 20);
    expect(c.command!.keywords, isNot(contains('Undo')));
    _type(c, ['C']);
    expect(_pl(c).closed, isTrue);
    expect(c.command!.keywords, isNot(contains('Close')));
    _type(c, ['W', '3']);
    expect(_pl(c).constantWidth, 3);
    _type(c, ['O', 'R']);
    expect(_pl(c).closed, isFalse);
    expect(_pl(c).vertices.first.x, 40);
    _type(c, ['U', 'U', 'U']);
    expect(_pl(c).constantWidth, 1);
    expect(_pl(c).closed, isTrue);
    c.enter();
    expect(c.command, isNull);
    c.undo();
    expect(_pl(c).closed, isFalse);
  });

  test('Fit and Spline start from the corners, Decurve goes back', () {
    final c = _ctl();
    c.select([c.entities.first]);
    _type(c, ['PE', 'F']);
    expect(_pl(c).vertices, hasLength(7));
    expect(_pl(c).vertices.first.bulge, isNot(0));
    _type(c, ['S']);
    expect(_pl(c).vertices.length, greaterThan(20));
    _type(c, ['W', '2', 'C', 'D']);
    expect(_pl(c).vertices, hasLength(4));
    expect(_pl(c).constantWidth, 2);
    expect(_pl(c).closed, isTrue);
  });

  test('a line becomes a polyline once it is changed', () {
    final c = _ctl();
    _type(c, ['PE']);
    _click(c, 60, 0);
    expect(c.entities[1], isA<CadLine>());
    _type(c, ['F']);
    expect(c.history.last, 'A curve needs at least three points');
    expect(c.entities[1], isA<CadLine>());
    _type(c, ['W', '2']);
    expect(_pl(c, 1).constantWidth, 2);
  });

  test('Join takes what meets end to end', () {
    final c = _ctl();
    _type(c, ['PE']);
    _click(c, 0, 20);
    _type(c, ['J']);
    c.enter(); // nothing selected
    expect(c.command!.keywords, contains('Join'));
    _type(c, ['J']);
    _click(c, 20, 90);
    c.enter();
    expect(c.history.last, contains('connects end to end'));
    _type(c, ['J']);
    _click(c, 60, 0);
    _click(c, 87.07, 2.93);
    c.enter();
    expect(c.entities, hasLength(2));
    expect(_pl(c).vertices, hasLength(6));
    expect(_pl(c).constantWidth, 1);
    expect(_pl(c).vertices[4].bulge, closeTo(math.tan(math.pi / 8), 1e-9));
    _type(c, ['U']);
    expect(c.entities, hasLength(4));
    _type(c, ['W', '5']);
    expect(_pl(c).constantWidth, 5);
  });

  test('Multiple changes all, and joins what it can', () {
    final c = _ctl();
    _type(c, ['PE', 'M', 'ALL']);
    c.enter();
    _type(c, ['W', '2']);
    expect([for (var i = 0; i < 3; i++) _pl(c, i).constantWidth], [2, 2, 2]);
    expect(c.entities[3], isA<CadCircle>());
    _type(c, ['J']);
    expect(c.entities, hasLength(2));
    _type(c, ['U', 'W', '4']);
    expect([for (var i = 0; i < 3; i++) _pl(c, i).constantWidth], [4, 4, 4]);
    c.enter();
    expect(c.command, isNull);
  });

  test('vertices can be added and removed', () {
    final c = _ctl();
    _type(c, ['PE']);
    _click(c, 0, 20);
    _type(c, ['A']);
    _click(c, 20, 40);
    expect(c.command!.preview(const Offset(20, 60)), hasLength(1));
    _click(c, 20, 60);
    expect(_pl(c).vertices[2].y, closeTo(60, 1e-6));
    _click(c, 0, 20);
    c.enter(); // stays there
    expect(_pl(c).vertices, hasLength(6));
    c.enter();
    _type(c, ['REM']);
    expect(c.command!.preview(const Offset(20, 60)), hasLength(1));
    _click(c, 20, 60);
    _click(c, 0, 20);
    _click(c, 0, 0);
    _click(c, 0, 40);
    expect(_pl(c).vertices, hasLength(2));
    _click(c, 40, 0);
    expect(c.history.last, 'The polyline needs its remaining vertices');
    c.enter();
    c.enter();
    expect(c.command, isNull);
  });

  test('says so when an object is no polyline', () {
    final c = _ctl();
    _type(c, ['PE']);
    _click(c, 20, 90);
    expect(
      c.history.last,
      'Only polylines, lines and arcs can be edited this way',
    );
    expect(c.command!.prompt, 'Select a polyline, line or arc');
    c.enter();
    expect(c.command, isNull);
  });
}
