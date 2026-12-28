// Command branches driven straight through the controller (no widgets):
// keywords, invalid input, Enter defaults, previews and readouts.
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadLine _line(double x0, double y0, double x1, double y1, [String l = 'A']) =>
    CadLine(
      CadEntityProps(layer: l),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );

CadDrawing _drawing() => CadDrawing(
  units: CadUnits.millimeters,
  layers: {'0': const CadLayer('0'), 'A': const CadLayer('A')},
  modelSpace: [
    _line(0, 0, 100, 0),
    _line(100, 0, 100, 50),
    const CadCircle(
      CadEntityProps(layer: 'A'),
      center: CadVec3(50, 25),
      radius: 10,
    ),
  ],
);

CadViewController _ctl([CadDrawing? d]) {
  final c = CadViewController(d ?? _drawing());
  c.attachViewport(const Size(400, 300));
  return c;
}

/// Puts the pointer over world point [w] so cursor-relative input works.
void _cursor(CadViewController c, Offset w) => c.hover(c.toScreen(w));

void main() {
  test('commandFor knows every alias in commandHelp', () {
    final c = _ctl();
    for (final (name, alias, _) in commandHelp) {
      if (const {
        'UNDO',
        'REDO',
        'ZOOM',
        'DIST',
        'FIND',
        'MSPACE',
        'PSPACE',
      }.contains(name)) {
        continue;
      }
      expect(commandFor(name, c), isNotNull, reason: name);
      if (alias.isNotEmpty) expect(commandFor(alias, c), isNotNull);
    }
    expect(commandFor('NOPE', c), isNull);
    for (final n in [
      'POLYLINE',
      'RECTANGLE',
      'DT',
      'DTEXT',
      'CP',
      'DEL',
      'DELETE',
      'ARRAYRECT',
    ]) {
      expect(commandFor(n, c), isNotNull, reason: n);
    }
  });

  test('base command defaults', () {
    final c = _ctl();
    final cmd = PointCommand(c);
    expect(cmd.keywords, isEmpty);
    expect(cmd.base, isNull);
    expect(cmd.selecting, isFalse);
    expect(cmd.acceptsText, isFalse);
    expect(cmd.picksObjects, isFalse);
    expect(cmd.keyword('X'), isFalse);
    cmd.text('ignored');
    expect(cmd.preview(Offset.zero), isEmpty);
    expect(cmd.previewMatrix(Offset.zero), isNull);
    expect(cmd.readout(Offset.zero), isNull);
    // No base point: a bare number isn't a distance.
    expect(cmd.value(3), isFalse);
    cmd.enter();
    expect(cmd.done, isTrue);
  });

  test('ERASE and EXPLODE have no second prompt and take no points', () {
    final c = _ctl();
    for (final cmd in [EraseCommand(c), ExplodeCommand(c)]) {
      expect(cmd.selectedPrompt, '');
      cmd.point(Offset.zero);
      expect(cmd.done, isFalse);
    }
  });

  test('direct distance entry needs a cursor away from the base', () {
    final c = _ctl();
    c.runCommand('LINE');
    c.commandInput('0,0');
    // No pointer yet.
    expect(c.command!.value(10), isFalse);
    _cursor(c, Offset.zero);
    // Cursor on the base point: no direction.
    expect(c.commandInput('10'), isFalse);
    expect(c.history.last, contains('Invalid input'));
    c.osnapOn = false;
    c.polarOn = false;
    _cursor(c, const Offset(30, 40));
    expect(c.commandInput('10'), isTrue);
    final made = c.entities.last as CadLine;
    expect(made.end.x, closeTo(6, 1e-9));
    expect(made.end.y, closeTo(8, 1e-9));
  });

  test('LINE readout, Undo and Close keywords', () {
    final c = _ctl();
    final n = c.entities.length;
    c.runCommand('L');
    final cmd = c.command as LineCommand;
    expect(cmd.prompt, 'Specify first point');
    expect(cmd.preview(Offset.zero), isEmpty);
    expect(cmd.readout(Offset.zero), isNull);
    c.commandInput('0,0');
    expect(cmd.prompt, 'Specify next point');
    expect(cmd.readout(const Offset(0, 10)), '10.00 mm < 90.0°');
    expect(cmd.preview(const Offset(5, 5)), hasLength(1));
    expect(cmd.keywords, isEmpty);
    // Keywords not on offer yet.
    expect(cmd.keyword('C'), isFalse);
    expect(cmd.keyword('U'), isFalse);
    c.commandInput('@10,0');
    expect(cmd.keywords, ['Undo']);
    expect(c.commandInput('U'), isTrue);
    expect(c.entities, hasLength(n));

    c.runCommand('LINE');
    final again = c.command as LineCommand;
    c.commandInput('0,0');
    c.commandInput('10,0');
    c.commandInput('10,10');
    expect(again.keywords, ['Close', 'Undo']);
    expect(c.commandInput('close'), isTrue);
    expect(c.command, isNull);
    expect(c.entities, hasLength(n + 3));
  });

  test('LINE Undo keeps the command running', () {
    final c = _ctl();
    c.runCommand('LINE');
    c.commandInput('0,0');
    c.commandInput('10,0');
    c.commandInput('U');
    // AutoCAD keeps LINE going from the previous point after Undo, and
    // LineCommand.keyword expects to (it pops its point list). But
    // CadViewController.undo() cancels the running command, so LINE
    // ends here and the next typed point is an unknown command.
    expect(c.command, isA<LineCommand>());
  });

  test('PLINE: Undo, Close, Enter and a short line', () {
    final c = _ctl();
    final n = c.entities.length;
    c.runCommand('PL');
    final cmd = c.command as PolylineCommand;
    expect(cmd.prompt, 'Specify start point');
    expect(cmd.preview(Offset.zero), isEmpty);
    expect(cmd.keywords, isEmpty);
    c.commandInput('0,0');
    expect(cmd.prompt, 'Specify next point');
    expect(cmd.preview(const Offset(1, 1)).single, isA<CadPolyline>());
    expect(cmd.keyword('U'), isFalse);
    c.commandInput('10,0');
    expect(cmd.keywords, ['Arc', 'Halfwidth', 'Length', 'Undo', 'Width']);
    expect(cmd.keyword('C'), isFalse);
    c.commandInput('U');
    c.commandInput('10,0');
    c.commandInput('10,10');
    expect(cmd.keywords, [
      'Arc',
      'Close',
      'Halfwidth',
      'Length',
      'Undo',
      'Width',
    ]);
    c.commandInput('C');
    expect((c.entities.last as CadPolyline).closed, isTrue);

    c.runCommand('PL');
    c.commandInput('0,0');
    c.commandInput('5,5');
    c.enter();
    expect(c.entities, hasLength(n + 2));
    expect((c.entities.last as CadPolyline).closed, isFalse);

    // Enter with one point makes nothing.
    c.runCommand('PL');
    c.commandInput('0,0');
    c.enter();
    expect(c.entities, hasLength(n + 2));
  });

  test('CIRCLE by value, by point, zero radius, readout', () {
    final c = _ctl();
    final n = c.entities.length;
    c.runCommand('C');
    final cmd = c.command as CircleCommand;
    expect(cmd.value(5), isFalse); // no centre yet
    expect(cmd.preview(Offset.zero), isEmpty);
    expect(cmd.readout(Offset.zero), isNull);
    c.commandInput('0,0');
    expect(cmd.prompt, contains('radius'));
    expect(cmd.readout(const Offset(3, 4)), 'R 5.000 mm');
    // Cursor on the centre: only the radius line.
    expect(cmd.preview(Offset.zero), hasLength(1));
    expect(cmd.preview(const Offset(1, 0)), hasLength(2));
    // A zero radius is ignored.
    c.commandInput('0,0');
    expect(c.command, same(cmd));
    c.commandInput('7');
    expect((c.entities.last as CadCircle).radius, 7);
    c.runCommand('CIRCLE');
    c.commandInput('0,0');
    c.commandInput('3,4');
    expect((c.entities.last as CadCircle).radius, 5);
    expect(c.entities, hasLength(n + 2));
  });

  test('ARC through three points, collinear rejected, previews', () {
    final c = _ctl();
    c.runCommand('A');
    final cmd = c.command as ArcCommand;
    expect(cmd.prompt, 'Specify start point of arc');
    expect(cmd.preview(Offset.zero), isEmpty);
    c.commandInput('0,0');
    expect(cmd.prompt, 'Specify second point of arc');
    expect(cmd.preview(const Offset(1, 1)).single, isA<CadLine>());
    c.commandInput('10,10');
    expect(cmd.prompt, 'Specify end point of arc');
    expect(cmd.preview(const Offset(20, 0)).single, isA<CadArc>());
    expect(cmd.preview(const Offset(20, 20)), isEmpty); // collinear
    c.commandInput('20,20');
    expect(c.command, same(cmd));
    c.commandInput('20,0');
    expect(c.entities.last, isA<CadArc>());
    expect(c.command, isNull);
  });

  test('arcThrough picks the side the middle point is on', () {
    const p = CadEntityProps();
    final ccw = arcThrough(
      p,
      const Offset(10, 0),
      const Offset(0, 10),
      const Offset(-10, 0),
    )!;
    expect(ccw.startAngle, closeTo(0, 1e-9));
    final cw = arcThrough(
      p,
      const Offset(-10, 0),
      const Offset(0, 10),
      const Offset(10, 0),
    )!;
    expect(cw.startAngle, closeTo(0, 1e-9));
    expect(cw.endAngle, closeTo(math.pi, 1e-9));
  });

  test('RECTANG ignores degenerate corners and numbers; readout', () {
    final c = _ctl();
    c.runCommand('REC');
    final cmd = c.command as RectangleCommand;
    expect(cmd.prompt, 'Specify first corner');
    expect(cmd.preview(Offset.zero), isEmpty);
    expect(cmd.readout(Offset.zero), isNull);
    c.commandInput('0,0');
    expect(cmd.prompt, contains('other corner'));
    expect(cmd.readout(const Offset(3, 4)), '3.000 mm × 4.000 mm');
    expect(cmd.preview(const Offset(3, 4)).single, isA<CadPolyline>());
    expect(cmd.value(5), isFalse);
    c.commandInput('0,10'); // zero width
    expect(c.command, same(cmd));
    c.commandInput('@20,10');
    expect(c.command, isNull);
    expect((c.entities.last as CadPolyline).vertices, hasLength(4));
  });

  test('POINT repeats until Enter', () {
    final c = _ctl();
    final n = c.entities.length;
    c.runCommand('PO');
    expect(c.command!.prompt, 'Specify a point');
    c.commandInput('1,1');
    c.commandInput('2,2');
    c.enter();
    expect(c.command, isNull);
    expect(c.entities, hasLength(n + 2));
  });

  test('TEXT: picked height and angle, typed values, Enter defaults', () {
    final c = _ctl();
    final n = c.entities.length;
    c.runCommand('T');
    final cmd = c.command as TextCommand;
    expect(cmd.prompt, 'Specify start point of text');
    expect(cmd.preview(Offset.zero), isEmpty);
    expect(cmd.value(3), isFalse); // no start point
    c.commandInput('0,0');
    expect(cmd.prompt, startsWith('Specify height <'));
    expect(cmd.base, Offset.zero);
    expect(cmd.preview(Offset.zero).single, isA<CadText>());
    expect(cmd.value(-1), isFalse);
    // Picking the start point again is no height.
    cmd.point(Offset.zero);
    expect(cmd.prompt, startsWith('Specify height'));
    c.commandInput('0,4'); // picked height 4
    expect(c.textHeight, 4);
    expect(cmd.prompt, 'Specify rotation angle of text <0>');
    c.commandInput('0,10'); // picked angle 90°
    expect(cmd.acceptsText, isTrue);
    expect(cmd.prompt, 'Enter text');
    expect(cmd.base, isNull);
    expect(cmd.value(1), isFalse);
    c.commandInput('Hello');
    final t = c.entities.last as CadText;
    expect(t.rotation, closeTo(math.pi / 2, 1e-9));
    expect(t.height, 4);
    c.commandInput('');
    expect(c.command, isNull);
    expect(c.entities, hasLength(n + 1));

    // Typed height and angle.
    c.runCommand('TEXT');
    c.commandInput('0,0');
    c.commandInput('2.5');
    c.commandInput('45');
    c.commandInput('A');
    expect((c.entities.last as CadText).rotation, closeTo(math.pi / 4, 1e-9));
    c.commandInput('');

    // Enter takes the default height and angle; Enter at the start ends.
    c.runCommand('DT');
    c.commandInput('0,0');
    c.enter();
    c.enter();
    expect((c.command! as TextCommand).acceptsText, isTrue);
    c.commandInput('B');
    expect((c.entities.last as CadText).rotation, 0);
    c.commandInput('');
    c.runCommand('DTEXT');
    c.enter();
    expect(c.command, isNull);
  });

  test('selection commands: select stage, Enter with nothing, prompts', () {
    final c = _ctl();
    c.runCommand('M');
    final cmd = c.command!;
    expect(cmd.selecting, isTrue);
    expect(cmd.prompt, 'Select objects');
    expect(cmd.base, isNull);
    // Points typed while selecting are where to pick, here the corner of a
    // window, and other command names don't interrupt.
    expect(c.commandInput('5,5'), isTrue);
    expect(cmd.prompt, contains('corner'));
    expect(c.commandInput('LINE'), isFalse);
    c.enter(); // drops the window
    expect(cmd.prompt, 'Select objects');
    c.enter(); // nothing selected: ends
    expect(c.command, isNull);

    c.runCommand('ERASE');
    c.select([c.entities.first]);
    c.enter();
    expect(c.command, isNull);
    expect(c.entities, hasLength(2));
  });

  test('MOVE previews and finishes; COPY repeats', () {
    final c = _ctl();
    c.select([c.entities.first]);
    c.runCommand('MOVE');
    final cmd = c.command as MoveCommand;
    expect(cmd.prompt, 'Specify base point');
    expect(cmd.previewMatrix(Offset.zero), isNull);
    expect(cmd.preview(Offset.zero), isEmpty);
    c.commandInput('0,0');
    expect(cmd.prompt, 'Specify second point');
    expect(cmd.previewMatrix(const Offset(1, 0)), isNotNull);
    expect(cmd.preview(const Offset(1, 0)), hasLength(1));
    c.commandInput('0,5');
    expect(c.command, isNull);
    expect((c.entities.first as CadLine).start.y, 5);

    c.select([c.entities.first]);
    c.runCommand('CO');
    final copy = c.command as MoveCommand;
    c.commandInput('0,0');
    expect(copy.prompt, contains('Enter to finish'));
    c.commandInput('0,1');
    c.commandInput('0,2');
    expect(c.command, same(copy));
    c.enter();
    expect(c.entities, hasLength(5));
  });

  test('ROTATE by angle, point and preview', () {
    final c = _ctl();
    c.select([c.entities.first]);
    c.runCommand('RO');
    final cmd = c.command as RotateCommand;
    expect(cmd.value(90), isFalse);
    expect(cmd.previewMatrix(Offset.zero), isNull);
    expect(cmd.preview(Offset.zero), isEmpty);
    expect(cmd.readout(Offset.zero), isNull);
    c.commandInput('0,0');
    expect(cmd.prompt, 'Specify rotation angle');
    expect(cmd.readout(const Offset(0, 1)), '90.0°');
    expect(cmd.previewMatrix(const Offset(0, 1)), isNotNull);
    expect(cmd.preview(const Offset(0, 1)), hasLength(1));
    c.commandInput('90');
    final l = c.entities.first as CadLine;
    expect(l.end.y, closeTo(100, 1e-9));

    c.select([c.entities.first]);
    c.runCommand('ROTATE');
    c.commandInput('0,0');
    c.commandInput('-1,0');
    expect((c.entities.first as CadLine).end.x, closeTo(0, 1e-9));
  });

  test('SCALE by factor and point; zero factor ignored', () {
    final c = _ctl();
    c.select([c.entities.first]);
    c.runCommand('SC');
    final cmd = c.command as ScaleCommand;
    expect(cmd.value(2), isFalse);
    expect(cmd.previewMatrix(Offset.zero), isNull);
    expect(cmd.readout(Offset.zero), isNull);
    c.commandInput('0,0');
    expect(cmd.prompt, 'Specify scale factor');
    expect(cmd.previewMatrix(Offset.zero), isNull); // factor 0
    expect(cmd.previewMatrix(const Offset(2, 0)), isNotNull);
    expect(cmd.readout(const Offset(2, 0)), '× 2.000');
    expect(cmd.value(0), isTrue); // accepted but ignored
    expect(c.command, same(cmd));
    c.commandInput('0,0.5');
    expect((c.entities.first as CadLine).end.x, closeTo(50, 1e-9));
  });

  test('MIRROR: keywords, Enter keeps the source, prompts', () {
    final c = _ctl();
    c.select([c.entities.first]);
    c.runCommand('MI');
    final cmd = c.command as MirrorCommand;
    expect(cmd.keyword('Y'), isFalse);
    expect(cmd.previewMatrix(Offset.zero), isNull);
    expect(cmd.preview(Offset.zero), isEmpty);
    c.commandInput('0,10');
    expect(cmd.prompt, 'Specify second point of mirror line');
    expect(cmd.base, const Offset(0, 10));
    expect(cmd.previewMatrix(const Offset(0, 10)), isNull);
    expect(cmd.previewMatrix(const Offset(10, 10)), isNotNull);
    expect(cmd.preview(const Offset(10, 10)), hasLength(1));
    // The same point again isn't a line.
    c.commandInput('0,10');
    expect(cmd.keywords, isEmpty);
    c.commandInput('10,10');
    expect(cmd.prompt, 'Erase source objects? <No>');
    expect(cmd.keywords, ['Yes', 'No']);
    expect(cmd.base, isNull);
    expect(cmd.keyword('Q'), isFalse);
    c.enter();
    expect(c.entities, hasLength(4));

    c.select([c.entities.first]);
    c.runCommand('MIRROR');
    c.commandInput('0,10');
    c.commandInput('10,10');
    c.commandInput('Yes');
    expect(c.entities, hasLength(4));

    // Enter before the line is picked ends.
    c.select([c.entities.first]);
    c.runCommand('MIRROR');
    c.enter();
    expect(c.command, isNull);
  });

  test('OFFSET distance default, invalid picks and Enter', () {
    final c = _ctl();
    c.runCommand('O');
    final cmd = c.command as OffsetCommand;
    expect(cmd.prompt, 'Specify offset distance');
    expect(cmd.picksObjects, isFalse);
    cmd.point(Offset.zero); // no distance yet
    expect(cmd.preview(Offset.zero), isEmpty);
    expect(cmd.readout(Offset.zero), isNull);
    expect(cmd.value(-1), isFalse);
    c.enter(); // no remembered distance: ends
    expect(c.command, isNull);

    c.runCommand('OFFSET');
    c.commandInput('5');
    expect(c.offsetDistance, 5);
    expect(c.command!.value(6), isFalse);
    // Empty space picks nothing.
    c.commandInput('500,500');
    expect(c.command!.prompt, startsWith('Select object'));
    c.commandInput('50,0');
    expect(c.command!.prompt, 'Specify point on side to offset');
    expect(c.command!.preview(const Offset(50, 10)).single, isA<CadLine>());
    c.commandInput('50,10');
    c.enter();
    expect(c.command, isNull);

    // The remembered distance is the Enter default.
    c.runCommand('O');
    expect(c.command!.prompt, contains('<5.000 mm>'));
    c.enter();
    expect(c.command!.picksObjects, isTrue);
    c.enter();
  });

  test('parsePoint relative with no last point and junk', () {
    expect(parsePoint('@3,4', null), const Offset(3, 4));
    expect(parsePoint('a,b', null), isNull);
    expect(parsePoint('x<y', null), isNull);
    expect(parsePoint('@10<90', const Offset(1, 1))!.dy, closeTo(11, 1e-9));
  });

  test('TRIM and EXTEND notes when nothing happens', () {
    final c = _ctl(
      CadDrawing(
        units: CadUnits.millimeters,
        modelSpace: [
          _line(0, 0, 10, 0),
          _line(20, -5, 20, 5),
          _line(0, 50, 10, 50),
        ],
      ),
    );
    c.zoomExtents();
    c.runCommand('TR');
    expect(c.command!.picksObjects, isTrue);
    expect(c.command!.prompt, contains('trim'));
    c.commandInput('300,300'); // nothing there
    c.commandInput('5,50'); // crosses nothing
    expect(c.history.last, contains('cutting edge'));
    c.enter();

    c.runCommand('EX');
    expect(c.command!.prompt, contains('extend'));
    c.commandInput('9,50'); // no boundary
    expect(c.history.last, contains('No boundary'));
    c.commandInput('9,0');
    expect((c.entities.first as CadLine).end.x, closeTo(20, 1e-9));
    c.enter();
  });

  test('TRIM splits a line in two', () {
    final c = _ctl(
      CadDrawing(
        units: CadUnits.millimeters,
        modelSpace: [
          _line(-5, 0, 15, 0),
          _line(0, -5, 0, 5),
          _line(10, -5, 10, 5),
        ],
      ),
    );
    c.zoomExtents();
    c.runCommand('TRIM');
    // The middle goes, leaving two pieces.
    c.commandInput('5,0');
    expect(c.entities, hasLength(4));
    c.enter();
  });

  test('TRIM opens a closed polyline, and undo closes it', () {
    final c = _ctl(
      CadDrawing(
        units: CadUnits.millimeters,
        modelSpace: [
          const CadPolyline(
            CadEntityProps(layer: 'A'),
            vertices: [
              CadPolylineVertex(0, 0),
              CadPolylineVertex(10, 0),
              CadPolylineVertex(10, 10),
              CadPolylineVertex(0, 10),
            ],
            closed: true,
          ),
          _line(4, -5, 4, 5),
          _line(6, -5, 6, 5),
        ],
      ),
    );
    c.zoomExtents();
    c.runCommand('TRIM');
    c.commandInput('5,0');
    c.enter();
    final open = c.entities.first as CadPolyline;
    expect(open.closed, isFalse);
    expect(open.vertices, hasLength(6));
    c.undo();
    expect((c.entities.first as CadPolyline).closed, isTrue);
  });

  test('FILLET: radius keyword, points, same line, parallel', () {
    final c = _ctl(
      CadDrawing(
        units: CadUnits.millimeters,
        modelSpace: [
          _line(0, 0, 10, 0),
          _line(0, 5, 10, 5),
          _line(20, -10, 20, 10),
          const CadPoint(CadEntityProps(layer: 'A'), position: CadVec3(50, 50)),
        ],
      ),
    );
    c.zoomExtents();
    c.runCommand('F');
    final cmd = c.command as FilletCommand;
    expect(cmd.keywords, ['Polyline', 'Radius', 'Multiple']);
    expect(cmd.value(1), isFalse); // not asking
    c.commandInput('R');
    expect(cmd.prompt, startsWith('Specify fillet radius'));
    expect(cmd.picksObjects, isFalse);
    expect(cmd.keywords, isEmpty);
    cmd.point(Offset.zero); // ignored while asking
    expect(cmd.value(-1), isFalse);
    c.enter(); // keeps the radius
    expect(cmd.prompt, startsWith('Select first object'));
    c.commandInput('R');
    c.commandInput('2');
    expect(c.filletRadius, 2);
    c.commandInput('300,300'); // nothing
    c.commandInput('50,50'); // a point
    expect(c.history.last, contains('works on lines'));
    c.commandInput('5,0');
    expect(cmd.prompt, 'Select second object');
    expect(cmd.keyword('R'), isFalse);
    c.commandInput('5,0'); // same line
    c.commandInput('5,5'); // parallel
    expect(c.history.last, contains('No fillet'));
    c.commandInput('20,0');
    expect(c.command, isNull);
    expect(c.entities.whereType<CadArc>(), hasLength(1));

    c.runCommand('F');
    c.enter();
    expect(c.command, isNull);
  });

  CadViewController plan(List<CadEntity> es) =>
      _ctl(CadDrawing(units: CadUnits.millimeters, modelSpace: es))
        ..zoomExtents();

  const square = CadPolyline(
    CadEntityProps(),
    vertices: [
      CadPolylineVertex(0, 0),
      CadPolylineVertex(10, 0),
      CadPolylineVertex(10, 10),
      CadPolylineVertex(0, 10),
    ],
    closed: true,
  );

  test('FILLET rounds a polyline corner, and undo squares it', () {
    final c = plan([square])..filletRadius = 2;
    c.runCommand('F');
    c.commandInput('5,0');
    c.commandInput('10,5');
    expect(c.command, isNull);
    final p = c.entities.single as CadPolyline;
    expect(p.vertices, hasLength(5));
    expect(p.vertices[1].bulge, closeTo(math.tan(math.pi / 8), 1e-9));
    c.undo();
    expect((c.entities.single as CadPolyline).vertices, hasLength(4));
  });

  test('FILLET joins a line to a polyline, and undo parts them', () {
    final c = plan([
      _line(12, 2, 12, 10),
      const CadPolyline(
        CadEntityProps(),
        vertices: [
          CadPolylineVertex(0, 10),
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 0),
        ],
      ),
    ])..filletRadius = 2;
    c.runCommand('F');
    c.commandInput('12,8');
    c.commandInput('5,0');
    expect((c.entities.single as CadPolyline).vertices, hasLength(5));
    c.undo();
    expect(c.entities, hasLength(2));
  });

  test('OFFSET: a polyline with an arc, in two parts, and to nothing', () {
    final c = plan([
      square,
      const CadPolyline(
        CadEntityProps(),
        vertices: [
          CadPolylineVertex(30, 0),
          CadPolylineVertex(40, 0, bulge: 1),
          CadPolylineVertex(40, 10),
        ],
      ),
      // Two rooms with a gap between them too narrow to follow.
      const CadPolyline(
        CadEntityProps(),
        vertices: [
          CadPolylineVertex(60, 0),
          CadPolylineVertex(70, 0),
          CadPolylineVertex(70, 4.5),
          CadPolylineVertex(80, 4.5),
          CadPolylineVertex(80, 0),
          CadPolylineVertex(90, 0),
          CadPolylineVertex(90, 10),
          CadPolylineVertex(80, 10),
          CadPolylineVertex(80, 5.5),
          CadPolylineVertex(70, 5.5),
          CadPolylineVertex(70, 10),
          CadPolylineVertex(60, 10),
        ],
        closed: true,
      ),
    ]);
    c.runCommand('O');
    c.commandInput('1');
    c.commandInput('35,0');
    c.commandInput('35,5');
    expect(
      (c.entities.last as CadPolyline).vertices[1].bulge,
      closeTo(1, 1e-9),
    );
    c.commandInput('65,0');
    expect(c.command!.preview(const Offset(65, 5)), hasLength(2));
    c.commandInput('65,5');
    expect(c.entities, hasLength(6));
    c.undo(); // both parts at once
    expect(c.entities, hasLength(4));
    c.enter();

    c.runCommand('O');
    c.commandInput('8');
    c.commandInput('5,0');
    expect(c.command!.preview(const Offset(5, 4)), isEmpty);
    c.commandInput('5,4');
    expect(c.history.last, contains('Nothing is left'));
    expect(c.entities, hasLength(4));
    expect(c.command!.prompt, startsWith('Select object'));
    c.cancel();
  });

  test('EXTEND a polyline and an arc', () {
    final c = plan([
      const CadPolyline(
        CadEntityProps(),
        vertices: [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(5, 5),
          CadPolylineVertex(10, 5),
        ],
      ),
      _line(20, -10, 20, 30),
      const CadArc(
        CadEntityProps(),
        center: CadVec3(20, 20),
        radius: 5,
        startAngle: math.pi / 2 + 1,
        endAngle: math.pi,
      ),
    ]);
    c.runCommand('EX');
    c.commandInput('9,5');
    expect((c.entities[0] as CadPolyline).vertices.last.x, closeTo(20, 1e-9));
    c.commandInput('15,20');
    expect((c.entities[2] as CadArc).endAngle, closeTo(1.5 * math.pi, 1e-9));
    c.enter();
  });

  test('EXPLODE notes what does not explode', () {
    final c = _ctl(
      CadDrawing(
        units: CadUnits.millimeters,
        modelSpace: [
          _line(0, 0, 10, 0),
          CadPolyline(
            const CadEntityProps(layer: 'P'),
            vertices: const [
              CadPolylineVertex(0, 10),
              CadPolylineVertex(10, 10),
              CadPolylineVertex(10, 20),
            ],
          ),
        ],
      ),
    );
    c.select([c.entities.first]);
    c.runCommand('X');
    expect(c.history.last, contains('Nothing in the selection explodes'));
    c.clearSelection();
    c.select(c.entities);
    c.runCommand('EXPLODE');
    expect(c.history.last, contains('could not be exploded'));
    expect(c.entities, hasLength(3));
  });

  test('ARRAY: typed rows, columns and gaps; Enter defaults', () {
    final c = _ctl();
    c.select([c.entities.first]);
    c.runCommand('AR');
    final cmd = c.command!;
    expect(cmd.prompt, 'Enter number of rows <1>');
    expect(cmd.value(0), isFalse);
    c.commandInput('2');
    expect(cmd.prompt, 'Enter number of columns <4>');
    expect(cmd.value(0), isFalse);
    c.commandInput('3');
    expect(cmd.prompt, 'Specify the distance between rows');
    c.commandInput('10');
    expect(cmd.prompt, 'Specify the distance between columns');
    c.commandInput('200');
    expect(c.command, isNull);
    expect(c.entities, hasLength(3 + 5));

    c.select([c.entities.first]);
    c.runCommand('ARRAY');
    c.enter();
    c.enter();
    c.enter();
    c.enter();
    expect(c.command, isNull);
    expect(c.entities, hasLength(8 + 3));

    // Selecting first: numbers are ignored until Enter.
    c.clearSelection();
    c.runCommand('ARRAYRECT');
    expect(c.command!.value(2), isFalse);
    c.enter();
    expect(c.command, isNull);
  });

  test('ARRAYPOLAR: count, fill angle, Enter defaults', () {
    final c = _ctl();
    c.select([c.entities.first]);
    c.runCommand('AP');
    final cmd = c.command!;
    expect(cmd.prompt, 'Specify center point of array');
    expect(cmd.value(4), isFalse);
    c.enter(); // no centre: stays
    expect(c.command, same(cmd));
    c.commandInput('0,0');
    expect(cmd.base, Offset.zero);
    expect(cmd.prompt, 'Enter number of items <6>');
    expect(cmd.value(1), isFalse);
    c.commandInput('4');
    expect(cmd.prompt, 'Specify the angle to fill <360>');
    c.commandInput('180');
    expect(c.command, isNull);
    final n = c.entities.length;

    c.select([c.entities.first]);
    c.runCommand('ARRAYPOLAR');
    c.commandInput('0,0');
    c.enter();
    c.enter();
    expect(c.entities.length, n + 5);

    c.clearSelection();
    c.runCommand('AP');
    c.enter();
    expect(c.command, isNull);
  });

  test('DIMLINEAR direction choices and previews', () {
    final c = _ctl();
    c.runCommand('DLI');
    final cmd = c.command as DimensionCommand;
    expect(cmd.preview(Offset.zero), isEmpty);
    expect(cmd.readout(Offset.zero), isNull);
    c.commandInput('0,0');
    expect(cmd.preview(const Offset(5, 5)).single, isA<CadLine>());
    c.commandInput('0,0'); // same point ignored
    expect(cmd.prompt, 'Specify second extension line origin');
    c.commandInput('10,4');
    // Outside both ranges: the longer extent wins (horizontal).
    expect(cmd.preview(const Offset(20, 20)), isNotEmpty);
    // Within x only, within y only.
    expect(cmd.preview(const Offset(5, 20)), isNotEmpty);
    expect(cmd.preview(const Offset(20, 2)), isNotEmpty);
    c.commandInput('20,20');
    expect(c.entities.last, isA<CadDimension>());

    // Taller than wide: vertical.
    c.runCommand('DIMLINEAR');
    c.commandInput('0,0');
    c.commandInput('2,10');
    c.commandInput('20,20');
    expect(c.command, isNull);
  });

  test('controller command line: Enter repeats, unknown, other command', () {
    final c = _ctl();
    expect(c.commandInput(''), isFalse); // nothing to repeat
    expect(c.commandInput('BOGUS'), isFalse);
    expect(c.history.last, contains('Unknown command'));
    c.runCommand('POINT');
    c.commandInput('1,1');
    // Typing another command name while one runs doesn't end it.
    expect(c.commandInput('LINE'), isFalse);
    expect(c.command, isA<PointCommand>());
    // A button or menu does.
    expect(c.runCommand('LINE'), isTrue);
    expect(c.command, isA<LineCommand>());
    expect(c.history, contains('*Cancel*'));
    c.cancel();
    expect(c.commandInput(''), isTrue); // repeats LINE
    expect(c.command, isA<LineCommand>());
    c.cancel();

    expect(c.runCommand('ZE'), isTrue);
    expect(c.runCommand('Z'), isTrue);
    expect(c.tool, CadTool.zoomWindow);
    expect(c.runCommand('DIST'), isTrue);
    expect(c.tool, CadTool.measure);
    // Starting a command returns to the select tool.
    c.runCommand('LINE');
    expect(c.tool, CadTool.select);
    c.runCommand('REDO');
    expect(c.lastCommand, 'REDO');

    final ro = CadViewController(_drawing(), editable: false);
    expect(ro.runCommand('LINE'), isFalse);
    expect(ro.runCommand('U'), isTrue);
  });
}
