// The options nanoCAD and AutoCAD users type from habit: arcs and widths
// in PLINE, circles by points or diameter, ROTATE and SCALE by reference.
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
        CadLine(CadEntityProps(), start: CadVec3(0, 0), end: CadVec3(100, 0)),
      ],
    ),
  );
  c.attachViewport(const Size(400, 400));
  c.osnapOn = false;
  c.polarOn = false;
  return c;
}

/// Types [inputs] one after the other; each must be taken.
void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

CadPolyline _pline(CadViewController c, List<String> inputs) {
  _type(c, ['PL', ...inputs]);
  if (c.command != null) c.enter();
  expect(c.command, isNull);
  return c.entities.last as CadPolyline;
}

void _at(CadPolyline p, int i, double x, double y) {
  expect(p.vertices[i].x, closeTo(x, 1e-9), reason: 'x of vertex $i');
  expect(p.vertices[i].y, closeTo(y, 1e-9), reason: 'y of vertex $i');
}

double _degrees(CadPolylineVertex v) => 4 * math.atan(v.bulge) * 180 / math.pi;

void main() {
  group('PLINE arcs', () {
    test('carry on from the line before, and lines from the arc', () {
      final c = _ctl();
      final p = _pline(c, ['0,0', '10,0', 'A', '10,10', 'L', '0,10', 'C']);
      expect(p.closed, isTrue);
      expect(p.vertices, hasLength(4));
      expect(p.vertices.map((v) => v.bulge), [0, closeTo(1, 1e-9), 0, 0]);
    });

    test('follow the arc before them', () {
      // Two half circles in a row make an S.
      final p = _pline(_ctl(), ['0,0', '10,0', 'a', '10,10', '10,20']);
      expect(p.vertices[1].bulge, closeTo(1, 1e-9));
      expect(p.vertices[2].bulge, closeTo(-1, 1e-9));
    });

    test('close with an arc, and C closes while CE is the centre', () {
      final c = _ctl();
      final p = _pline(c, ['0,0', 'A', '0,10', 'C']);
      expect(p.closed, isTrue);
      expect(p.vertices, hasLength(2));
      expect(p.vertices.map((v) => v.bulge), everyElement(closeTo(1, 1e-9)));

      final q = _pline(c, ['0,0', 'A', 'CE', '0,10', '10,10']);
      expect(q.closed, isFalse);
      _at(q, 1, 10, 10);
      expect(_degrees(q.vertices.first), closeTo(90, 1e-9));
    });

    test('a point straight behind has no arc', () {
      final c = _ctl();
      _type(c, ['PL', '0,0', '10,0', 'A']);
      expect(c.command!.keywords, isNot(contains('Close')));
      expect(c.commandInput('C'), isFalse);
      _type(c, ['5,0']);
      expect(c.command!.base, const Offset(10, 0));
      // Straight ahead is a straight segment.
      _type(c, ['20,0', '']);
      expect((c.entities.last as CadPolyline).vertices[1].bulge, 0);
    });

    test('by angle, with an end, a centre or a radius', () {
      final c = _ctl();
      final p = _pline(c, ['0,0', 'A', 'A', '-90', '10,0']);
      expect(_degrees(p.vertices.first), closeTo(-90, 1e-9));
      final q = _pline(c, ['0,0', 'A', 'A', '90', 'CE', '0,10']);
      _at(q, 1, 10, 10);
      final r = _pline(c, ['0,0', 'A', 'A', '180', 'R', '5', '90']);
      _at(r, 1, 0, 10);
      expect(r.vertices.first.bulge, closeTo(1, 1e-9));
      // A whole turn or none is no arc.
      _type(c, ['PL', '0,0', 'A', 'A']);
      expect(c.commandInput('360'), isFalse);
      expect(c.commandInput('0'), isFalse);
      _type(c, ['0,5', '10,0', '']);
      expect(
        _degrees((c.entities.last as CadPolyline).vertices.first),
        closeTo(90, 1e-9),
      );
    });

    test('by centre, with an angle or a chord', () {
      final c = _ctl();
      final p = _pline(c, ['0,0', 'A', 'CE', '0,10', 'A', '-90']);
      _at(p, 1, -10, 10);
      final q = _pline(c, ['0,0', 'A', 'CE', '0,10', 'L', '20']);
      _at(q, 1, 0, 20);
      final chord = '${10 * math.sqrt2}';
      final r = _pline(c, ['0,0', 'A', 'CE', '0,10', 'L', '-$chord']);
      _at(r, 1, -10, 10);
      expect(_degrees(r.vertices.first), closeTo(270, 1e-6));
      _type(c, ['PL', '0,0', 'A', 'CE', '0,0', '0,10', '0,10', 'L']);
      expect(c.commandInput('21'), isFalse);
      expect(c.command!.prompt, 'Specify length of chord');
    });

    test('by radius, with an end or an angle', () {
      final c = _ctl();
      final p = _pline(c, ['0,0', 'A', 'R', '5', '10,0']);
      expect(p.vertices.first.bulge, closeTo(1, 1e-6));
      // Turns the way the polyline is headed.
      final q = _pline(c, ['0,0', '10,0', 'A', 'R', '10', '20,-10']);
      expect(_degrees(q.vertices[1]), closeTo(-90, 1e-6));
      final r = _pline(c, ['0,0', 'A', 'R', '5', 'A', '180', '0,3']);
      _at(r, 1, 0, 10);
      _type(c, ['PL', '0,0', 'A', 'R']);
      expect(c.commandInput('0'), isFalse);
      // Too far for the radius.
      _type(c, ['5', '11,0']);
      expect(c.command!.base, Offset.zero);
    });

    test('by direction and by a second point', () {
      final c = _ctl();
      for (final way in ['90', '0,1']) {
        final p = _pline(c, ['0,0', 'A', 'D', way, '10,0']);
        expect(p.vertices.first.bulge, closeTo(-1, 1e-9));
      }
      final q = _pline(c, ['0,0', 'A', 'S', '5,5', '10,0']);
      expect(q.vertices.first.bulge, closeTo(-1, 1e-9));
      // The long way round.
      final r = _pline(c, ['0,0', 'A', 'S', '10,10', '0,10']);
      expect(_degrees(r.vertices.first), closeTo(270, 1e-9));
      // On the way there it is straight; past the end there is none.
      expect(
        _pline(c, ['0,0', 'A', 'S', '5,0', '10,0']).vertices.first.bulge,
        0,
      );
      _type(c, ['PL', '0,0', 'A', 'S', '5,0', '3,0', '5,0']);
      expect(c.command!.base, Offset.zero);
    });

    test('Enter leaves an option, then finishes', () {
      final c = _ctl();
      _type(c, ['PL', '0,0', '10,0', 'A', 'CE', '']);
      expect(c.command!.prompt, 'Specify end point of arc');
      _type(c, ['S', '20,20', '']);
      expect(c.command!.keywords, contains('Second'));
      _type(c, ['']);
      expect(c.command, isNull);
      expect((c.entities.last as CadPolyline).vertices, hasLength(2));
    });

    test('an option that is not offered is refused', () {
      final c = _ctl();
      _type(c, ['PL']);
      expect(c.commandInput('A'), isFalse);
      _type(c, ['0,0', 'A']);
      expect(c.commandInput('U'), isFalse);
      _type(c, ['CE', '0,10']);
      expect(c.command!.keywords, ['Angle', 'Length']);
      expect(c.commandInput('W'), isFalse);
      expect(c.command, isA<PolylineCommand>());
    });

    test('preview shows what a click would add', () {
      final c = _ctl();
      _type(c, ['PL', '0,0', '10,0', 'A']);
      final cmd = c.command!;
      final p = cmd.preview(const Offset(10, 10)).single as CadPolyline;
      expect(p.vertices, hasLength(3));
      expect(p.vertices[1].bulge, closeTo(1, 1e-9));
      // No arc there: what is drawn, and a line to the cursor.
      expect(cmd.preview(const Offset(5, 0)), hasLength(2));
      _type(c, ['A']);
      expect(cmd.preview(const Offset(5, 5)).last, isA<CadLine>());
    });
  });

  group('PLINE widths and lengths', () {
    test('Width tapers a segment and carries its end on', () {
      final c = _ctl();
      final p = _pline(c, ['0,0', '10,0', 'W', '4', '0', '20,0', '30,0']);
      expect(p.constantWidth, 0);
      expect(
        [for (final v in p.vertices) (v.startWidth, v.endWidth)],
        [(0, 0), (4, 0), (0, 0), (0, 0)],
      );
    });

    test('one width throughout is the polyline width', () {
      final c = _ctl();
      final p = _pline(c, ['0,0', 'H', '1.5', '', '10,0', 'A', '10,10', 'C']);
      expect(p.constantWidth, 3);
      expect(p.vertices.map((v) => v.startWidth), everyElement(3));
    });

    test('the next polyline starts with the last width, and says so', () {
      final c = _ctl();
      _pline(c, ['0,0', 'W', '2', '', '10,0']);
      expect(_pline(c, ['0,5', '10,5']).constantWidth, 2);
      expect(c.history.last, startsWith('Current line width is 2'));
      _type(c, ['PL', '0,0', 'W']);
      expect(c.command!.prompt, startsWith('Specify starting width <2'));
      _type(c, ['0']);
      expect(c.command!.prompt, startsWith('Specify ending width <0'));
      expect(c.commandInput('-1'), isFalse);
      _type(c, ['', '10,0', '']);
      expect((c.entities.last as CadPolyline).constantWidth, 0);
    });

    test('Enter keeps the widths offered; picks measure them', () {
      final c = _ctl();
      final p = _pline(c, ['0,0', 'W', '0,3', '4,0', 'W', '', '', '10,0']);
      expect(p.vertices.first.startWidth, 3);
      expect(p.vertices.first.endWidth, 3);
    });

    test('Undo gives back the widths of the segment', () {
      final c = _ctl();
      final p = _pline(c, ['0,0', 'W', '4', '0', '10,0', 'U', '20,0']);
      expect(p.vertices, hasLength(2));
      expect(p.vertices.first.startWidth, 4);
      expect(p.vertices.first.endWidth, 0);
    });

    test('Length goes straight ahead, also from an arc', () {
      final c = _ctl();
      final p = _pline(c, ['0,0', '3,4', 'L', '5']);
      _at(p, 2, 6, 8);
      final q = _pline(c, ['0,0', 'A', '0,10', 'L', 'L', '5']);
      _at(q, 2, -5, 10);
      _type(c, ['PL', '0,0', '1,0', 'L']);
      expect(c.commandInput('0'), isFalse);
      _type(c, ['1,7', '']);
      _at(c.entities.last as CadPolyline, 2, 8, 0);
    });

    test('closing at the start adds no second point there', () {
      final p = _pline(_ctl(), ['0,0', '10,0', '10,10', '0,0', 'C']);
      expect(p.closed, isTrue);
      expect(p.vertices, hasLength(3));
    });
  });

  group('CIRCLE', () {
    test('2P, 3P and Diameter', () {
      final c = _ctl();
      _type(c, ['C', '2p', '0,0', '10,0']);
      var made = c.entities.last as CadCircle;
      expect((made.center.x, made.center.y, made.radius), (5, 0, 5));
      _type(c, ['C', '3P', '0,0', '10,0', '5,5']);
      made = c.entities.last as CadCircle;
      expect(made.center.x, closeTo(5, 1e-9));
      expect(made.center.y, closeTo(0, 1e-9));
      expect(made.radius, closeTo(5, 1e-9));
      _type(c, ['C', '0,0', 'D', '10']);
      expect((c.entities.last as CadCircle).radius, 5);
      _type(c, ['C', '0,0', 'D', '0,8']);
      expect((c.entities.last as CadCircle).radius, 4);
      expect(c.command, isNull);
    });

    test('prompts, readouts and points that give no circle', () {
      final c = _ctl();
      _type(c, ['C']);
      final cmd = c.command!;
      expect(cmd.keywords, ['3P', '2P', 'Ttr', '3T']);
      // A digit isn't an option.
      expect(c.commandInput('3'), isFalse);
      _type(c, ['3P']);
      expect(cmd.prompt, 'Specify first point on circle');
      _type(c, ['0,0', '0,0']);
      expect(cmd.prompt, 'Specify second point on circle');
      expect(cmd.preview(const Offset(3, 0)), hasLength(1));
      expect(cmd.readout(const Offset(3, 0)), contains('<'));
      _type(c, ['10,0', '20,0']);
      expect(cmd.prompt, 'Specify third point on circle');
      expect(cmd.preview(const Offset(5, 5)), hasLength(2));
      expect(cmd.readout(const Offset(5, 5)), startsWith('R 5'));
      c.cancel();

      _type(c, ['C', '2P']);
      expect(c.command!.prompt, 'Specify first endpoint of diameter');
      _type(c, ['0,0', '0,0']);
      expect(c.command!.prompt, 'Specify second endpoint of diameter');
      expect(c.command!.readout(const Offset(6, 0)), startsWith('Ø 6'));
      c.cancel();

      _type(c, ['C', '0,0', 'D']);
      expect(c.command!.keywords, isEmpty);
      expect(c.command!.prompt, startsWith('Specify diameter'));
    });
  });

  group('by reference', () {
    CadLine line(CadViewController c) => c.entities.first as CadLine;

    test('ROTATE: typed, picked and by points', () {
      for (final (inputs, x, y) in [
        (['30', '120'], 0.0, 100.0),
        (['0,0', '10,10', '45'], 100.0, 0.0),
        // @ is the base point.
        (['@', '10,0', '0,5'], 0.0, 100.0),
        (['', '180'], -100.0, 0.0),
        (['90', 'P', '5,5', '5,9'], 100.0, 0.0),
        (['0', 'P', '90'], 0.0, 100.0),
      ]) {
        final c = _ctl();
        c.select([c.entities.first]);
        _type(c, ['RO', '0,0', 'R', ...inputs]);
        expect(c.command, isNull);
        expect(line(c).end.x, closeTo(x, 1e-9), reason: '$inputs');
        expect(line(c).end.y, closeTo(y, 1e-9), reason: '$inputs');
      }
    });

    test('SCALE: typed, picked and by points', () {
      for (final (inputs, x) in [
        (['50', '25'], 50.0),
        (['0,0', '100,0', '30'], 30.0),
        (['@', '100,0', '0,70'], 70.0),
        (['', '2'], 200.0),
        (['10', 'P', '5,5', '5,10'], 50.0),
      ]) {
        final c = _ctl();
        c.select([c.entities.first]);
        _type(c, ['SC', '0,0', 'R', ...inputs]);
        expect(c.command, isNull);
        expect(line(c).end.x, closeTo(x, 1e-9), reason: '$inputs');
      }
    });

    test('Copy leaves the original', () {
      final c = _ctl();
      c.select([c.entities.first]);
      _type(c, ['RO', '0,0', 'C']);
      expect(c.command!.keywords, ['Reference']);
      _type(c, ['90']);
      expect(c.entities, hasLength(2));
      expect(line(c).end.x, 100);
      expect((c.entities.last as CadLine).end.y, closeTo(100, 1e-9));
      _type(c, ['SC', '0,0', 'C', 'R', '1', '2']);
      expect(c.entities, hasLength(3));
      expect((c.entities.last as CadLine).end.x, closeTo(200, 1e-9));
    });

    test('prompts, previews and refusals', () {
      final c = _ctl();
      c.select([c.entities.first]);
      _type(c, ['SC']);
      final cmd = c.command!;
      expect(cmd.keywords, isEmpty);
      _type(c, ['0,0']);
      expect(cmd.keywords, ['Copy', 'Reference']);
      _type(c, ['R']);
      expect(cmd.prompt, 'Specify reference length <1>');
      expect(cmd.base, isNull);
      expect(cmd.previewMatrix(const Offset(5, 5)), isNull);
      expect(c.commandInput('0'), isFalse);
      _type(c, ['0,0']);
      expect(cmd.prompt, 'Specify second point');
      expect(cmd.readout(const Offset(10, 0)), contains('<'));
      _type(c, ['0,0', '50,0']);
      expect(cmd.prompt, 'Specify new length');
      expect(cmd.keywords, ['Points']);
      expect(cmd.readout(const Offset(100, 0)), '× 2.000');
      _type(c, ['P']);
      expect(cmd.prompt, 'Specify first point');
      expect(cmd.preview(const Offset(1, 1)), isEmpty);
      _type(c, ['7,7', '7,7']);
      expect(c.command, same(cmd));
      c.cancel();

      _type(c, ['RO', '0,0', 'R']);
      expect(c.command!.prompt, 'Specify reference angle <0>');
      _type(c, ['350']);
      expect(c.command!.prompt, 'Specify new angle');
      expect(c.command!.readout(const Offset(1, 0)), '10.0°');
    });
  });

  test('options offered together have different names in every language', () {
    const together = [
      ['Arc', 'Close', 'Halfwidth', 'Length', 'Undo', 'Width'],
      [
        'Angle',
        'Center',
        'Close',
        'Direction',
        'Halfwidth',
        'Line',
        'Radius',
        'Second',
        'Undo',
        'Width',
      ],
      ['Copy', 'Reference'],
      ['Angle', 'Length'],
    ];
    for (final locale in DartCadViewerLocalizations.supportedLocales) {
      final s = lookupDartCadViewerLocalizations(locale);
      for (final names in together) {
        final labels = {for (final n in names) keywordLabel(n, s)};
        expect(labels, hasLength(names.length), reason: '$locale $labels');
      }
    }
  });
}
