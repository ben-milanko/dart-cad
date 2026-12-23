// ELLIPSE, POLYGON, MTEXT, CHAMFER and BREAK driven through the
// controller.
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps(layer: '0');
CadLine _line(double x0, double y0, double x1, double y1) =>
    CadLine(_p, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

CadViewController _ctl([List<CadEntity> es = const []]) {
  final c = CadViewController(
    CadDrawing(
      units: CadUnits.millimeters,
      layers: {'0': const CadLayer('0')},
      modelSpace: [_line(0, 0, 100, 0), ...es],
    ),
  );
  c.attachViewport(const Size(400, 300));
  c.osnapOn = false;
  c.polarOn = false;
  return c;
}

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: i);
  }
}

void main() {
  Matcher near(double v) => closeTo(v, 1e-9);

  group('ELLIPSE', () {
    test('by the ends of an axis', () {
      final c = _ctl();
      _type(c, ['EL', '0,0']);
      final cmd = c.command!;
      expect(cmd.prompt, 'Specify other endpoint of axis');
      expect(cmd.keywords, isEmpty);
      expect(cmd.keyword('C'), isFalse);
      expect(cmd.preview(const Offset(5, 5)), hasLength(1));
      _type(c, ['0,0']); // No axis yet.
      expect(cmd.prompt, 'Specify other endpoint of axis');
      _type(c, ['20,0']);
      expect(cmd.prompt, 'Specify distance to other axis');
      expect(cmd.base, const Offset(10, 0));
      expect(cmd.preview(const Offset(10, 4)).first, isA<CadEllipse>());
      expect(cmd.preview(const Offset(10, 0)), hasLength(1));
      expect(cmd.value(0), isFalse);
      _type(c, ['10,0']); // On the centre: no second axis.
      expect(c.command, isNotNull);
      _type(c, ['4']);
      expect(c.command, isNull);
      final e = c.entities.last as CadEllipse;
      expect(e.center, const CadVec3(10, 0));
      expect(e.majorAxis, const CadVec3(10, 0));
      expect(e.ratio, near(0.4));
      expect(c.session.undoLabel, 'Ellipse');
    });

    test('by its centre, with picked and direct distances', () {
      final c = _ctl();
      c.runCommand('ELLIPSE');
      final cmd = c.command!;
      expect(cmd.prompt, 'Specify endpoint of axis');
      expect(cmd.preview(Offset.zero), isEmpty);
      expect(cmd.keyword('X'), isFalse);
      _type(c, ['C']);
      expect(cmd.prompt, 'Specify center of ellipse');
      expect(cmd.keywords, isEmpty);
      _type(c, ['5,5']);
      expect(cmd.prompt, 'Specify endpoint of axis');
      c.hover(c.toScreen(const Offset(50, 5)));
      _type(c, ['10', '5,35']);
      final e = c.entities.last as CadEllipse;
      expect(e.center, const CadVec3(5, 5));
      expect(e.majorAxis.length, closeTo(30, 1e-6));
      expect(e.ratio, closeTo(1 / 3, 1e-6));
    });
  });

  group('POLYGON', () {
    test('typed radius stands on a level side', () {
      final c = _ctl();
      c.runCommand('POL');
      final cmd = c.command!;
      expect(cmd.prompt, 'Enter number of sides <4>');
      expect(cmd.keywords, isEmpty);
      expect(cmd.keyword('E'), isFalse);
      cmd.point(Offset.zero); // Not a point yet.
      expect(cmd.value(2), isFalse);
      expect(cmd.value(5000), isFalse);
      _type(c, ['6']);
      expect(cmd.prompt, 'Specify center of polygon');
      expect(cmd.keyword('X'), isFalse);
      _type(c, ['0,0']);
      expect(cmd.prompt, contains('<Inscribed>'));
      expect(cmd.keyword('X'), isFalse);
      expect(cmd.base, isNull);
      expect(cmd.preview(const Offset(1, 1)), isEmpty);
      cmd.point(const Offset(9, 9)); // Still choosing.
      _type(c, ['']);
      expect(cmd.prompt, startsWith('Specify radius'));
      expect(cmd.preview(const Offset(5, 0)), hasLength(1));
      expect(cmd.preview(Offset.zero), isEmpty);
      cmd.point(Offset.zero);
      expect(cmd.value(0), isFalse);
      _type(c, ['10']);
      expect(c.command, isNull);
      final p = c.entities.last as CadPolyline;
      expect(p.vertices, hasLength(6));
      final low = p.vertices.map((v) => v.y).reduce(math.min);
      expect(p.vertices.where((v) => (v.y - low).abs() < 1e-9), hasLength(2));
      expect(c.polygonSides, 6);
    });

    test('circumscribed', () {
      final c = _ctl();
      _type(c, ['POLYGON', '', '0,0', 'C', '10']);
      final p = c.entities.last as CadPolyline;
      for (final v in p.vertices) {
        expect(v.x.abs(), near(10));
        expect(v.y.abs(), near(10));
      }
    });

    test('by an edge', () {
      final c = _ctl();
      _type(c, ['POLYGON', '3', 'E']);
      final cmd = c.command!;
      expect(cmd.prompt, 'Specify first endpoint of edge');
      expect(cmd.keywords, isEmpty);
      _type(c, ['0,0']);
      expect(cmd.prompt, 'Specify second endpoint of edge');
      _type(c, ['10,0']);
      final p = c.entities.last as CadPolyline;
      expect(p.vertices[2].x, near(5));
      expect(p.vertices[2].y, near(10 * math.sqrt(3) / 2));
    });

    test('Enter without a centre ends it', () {
      final c = _ctl();
      _type(c, ['POLYGON', '5', '']);
      expect(c.command, isNull);
      expect(c.entities, hasLength(1));
    });
  });

  group('LEADER', () {
    test('an arrow, a corner, and a note of two lines', () {
      final c = _ctl();
      final before = c.entities.length;
      c.textHeight = 2;
      _type(c, ['LE']);
      final cmd = c.command!;
      expect(cmd.prompt, 'Specify what the arrow points at');
      expect(cmd.keywords, isEmpty);
      expect(cmd.keyword('U'), isFalse);
      expect(cmd.preview(Offset.zero), isEmpty);
      _type(c, ['0,0']);
      expect(cmd.prompt, 'Specify next point');
      expect(cmd.preview(Offset.zero), isEmpty);
      expect(cmd.preview(const Offset(5, 9)).single, isA<CadLeader>());
      _type(c, ['99,99', 'U', '10,20']);
      expect(cmd.prompt, startsWith('Specify next point (Enter'));
      expect(cmd.base, const Offset(10, 20));
      expect(cmd.keyword('X'), isFalse);
      _type(c, ['']);
      expect(cmd.prompt, 'Enter the note (Enter for none)');
      expect(cmd.acceptsText, isTrue);
      expect(cmd.base, isNull);
      expect((cmd.preview(Offset.zero).last as CadMText).text, 'MText');
      cmd.point(Offset.zero); // The line is done.
      _type(c, ['WELD']);
      expect(cmd.prompt, 'Enter next line (Enter to finish)');
      _type(c, ['BOTH SIDES', '']);
      expect(c.command, isNull);
      final [leader as CadLeader, note as CadMText] = c.entities.sublist(
        before,
      );
      expect(leader.vertices, hasLength(3));
      expect(leader.arrowSize, 2);
      expect(note.text, r'WELD\PBOTH SIDES');
      expect(note.height, 2);
      expect(leader.note, same(note));
      // As big as dimensions are, which follow the style it made.
      expect(c.dimStyle, isNull);
      expect(c.drawing.dimStyle('Standard')!.textHeight, 2);
      c.undo();
      expect(c.entities, hasLength(before));
      expect(c.drawing.dimStyles, isEmpty);
    });

    test('curved, without a note, and given up', () {
      final c = _ctl();
      final before = c.entities.length;
      _type(c, ['MLEADER', '0,0', 'S']);
      expect(c.command!.keywords, ['Lines', 'Undo']);
      _type(c, ['L', 'S', '10,20', '12,40', '', '']);
      final leader = c.entities.last as CadLeader;
      expect(leader.splined, isTrue);
      expect(c.entities, hasLength(before + 1));
      _type(c, ['LEADER', '0,0', '']);
      expect(c.command, isNull);
      expect(c.entities, hasLength(before + 1));
    });
  });

  group('MTEXT', () {
    test('a box, then lines until an empty one', () {
      final c = _ctl();
      c.runCommand('MT');
      final cmd = c.command!;
      expect(cmd.prompt, 'Specify first corner');
      expect(cmd.value(3), isFalse);
      expect(cmd.keyword('H'), isFalse);
      expect(cmd.preview(Offset.zero), isEmpty);
      _type(c, ['50,10']);
      expect(cmd.keywords, ['Height', 'Style']);
      expect(cmd.preview(const Offset(10, 30)), hasLength(2));
      _type(c, ['H']);
      expect(cmd.prompt, startsWith('Specify height'));
      expect(cmd.preview(Offset.zero), isEmpty);
      expect(cmd.readout(const Offset(50, 13)), contains('3.00'));
      expect(cmd.value(0), isFalse);
      _type(c, ['2.5']);
      expect(cmd.readout(Offset.zero), isNull);
      _type(c, ['50,40']); // No width.
      expect(cmd.acceptsText, isFalse);
      _type(c, ['10,30']);
      expect(cmd.acceptsText, isTrue);
      expect(cmd.prompt, 'Enter text');
      expect((cmd.preview(Offset.zero).single as CadMText).text, 'MText');
      _type(c, [r'See C:\Plans']);
      expect(cmd.prompt, 'Enter next line (Enter to finish)');
      cmd.point(Offset.zero); // Clicks don't move the box.
      _type(c, ['L', '']);
      expect(c.command, isNull);
      final t = c.entities.last as CadMText;
      expect(t.text, r'See C:\\Plans\PL');
      expect(t.position, const CadVec3(10, 30));
      expect(t.width, 40);
      expect(t.height, 2.5);
      expect(c.entities, hasLength(2));
    });

    test('a typed width, a picked height, and nothing typed', () {
      final c = _ctl();
      _type(c, ['MTEXT', '0,0', 'H', '']);
      expect(c.command!.keywords, ['Height', 'Style']);
      _type(c, ['H', '0,4']);
      expect(c.textHeight, 4);
      expect(c.command!.value(-1), isFalse);
      _type(c, ['25', '']);
      expect(c.command, isNull);
      expect(c.entities, hasLength(1));
      _type(c, ['MTEXT', '0,0', '']);
      expect(c.command, isNull);
    });
  });

  group('CHAMFER', () {
    test('with distances', () {
      final c = _ctl([_line(100, 0, 100, 60), _line(0, 50, 80, 50)]);
      c.runCommand('CHA');
      final cmd = c.command!;
      expect(cmd.prompt, contains('0.00'));
      expect(cmd.picksObjects, isTrue);
      expect(cmd.value(3), isFalse);
      _type(c, ['D']);
      expect(cmd.prompt, startsWith('Specify first chamfer'));
      cmd.point(Offset.zero);
      expect(cmd.value(-1), isFalse);
      _type(c, ['10']);
      expect(cmd.prompt, contains('second chamfer distance <10'));
      _type(c, ['20']);
      _type(c, ['D', '', '']); // Enter keeps both.
      expect(c.chamferDistances, (10, 20));
      cmd.point(const Offset(50, 30)); // Nothing there.
      c.tapAt(c.toScreen(const Offset(50, 0)));
      expect(cmd.prompt, 'Select second line');
      expect(cmd.keyword('D'), isFalse);
      c.tapAt(c.toScreen(const Offset(50, 0))); // The same line.
      c.tapAt(c.toScreen(const Offset(20, 50))); // Parallel.
      expect(c.history.last, contains('parallel'));
      c.tapAt(c.toScreen(const Offset(100, 40)));
      expect(c.command, isNull);
      expect(c.entities, hasLength(4));
      final edge = c.entities.last as CadLine;
      expect(edge.start.x, near(90));
      expect(edge.end.y, near(20));
      c.undo();
      expect(c.entities, hasLength(3));
    });

    test('lines only, and Enter ends it', () {
      final c = _ctl([
        const CadCircle(_p, center: CadVec3(50, 30), radius: 10),
      ]);
      c.runCommand('CHAMFER');
      c.tapAt(c.toScreen(const Offset(60, 30)));
      expect(c.history.last, startsWith('CHAMFER works on lines'));
      _type(c, ['']);
      expect(c.command, isNull);
    });
  });

  group('BREAK', () {
    test('from the pick to a second point', () {
      final c = _ctl();
      c.runCommand('BR');
      final cmd = c.command!;
      expect(cmd.prompt, 'Select object to break');
      expect(cmd.keyword('F'), isFalse);
      expect(cmd.preview(Offset.zero), isEmpty);
      c.tapAt(c.toScreen(const Offset(50, 40))); // Nothing there.
      c.tapAt(c.toScreen(const Offset(30, 0)));
      expect(cmd.picksObjects, isFalse);
      expect(cmd.preview(const Offset(60, 0)), hasLength(2));
      expect(cmd.readout(Offset.zero), isNull);
      _type(c, ['60,0']);
      expect(c.command, isNull);
      expect(c.entities, hasLength(2));
      expect((c.entities[0] as CadLine).end.x, closeTo(30, 1e-6));
      expect((c.entities[1] as CadLine).start.x, near(60));
      c.undo();
      expect(c.entities, hasLength(1));
    });

    test('First point, then @ splits without a gap', () {
      final c = _ctl();
      c.runCommand('BREAK');
      c.tapAt(c.toScreen(const Offset(30, 0)));
      _type(c, ['F']);
      expect(c.command!.prompt, 'Specify first break point');
      expect(c.command!.preview(Offset.zero), isEmpty);
      _type(c, ['40,0', '@']);
      expect((c.entities[0] as CadLine).end.x, near(40));
      expect((c.entities[1] as CadLine).start.x, near(40));
    });

    test('what it refuses', () {
      final c = _ctl([
        const CadPoint(_p, position: CadVec3(50, 40)),
        const CadCircle(_p, center: CadVec3(50, 20), radius: 10),
      ]);
      c.runCommand('BREAK');
      c.tapAt(c.toScreen(const Offset(50, 40)));
      expect(c.history.last, startsWith('BREAK works on'));
      c.tapAt(c.toScreen(const Offset(60, 20)));
      _type(c, ['@']);
      expect(c.history.last, 'Nothing to break between those points.');
      expect(c.command, isNotNull);
      _type(c, ['50,30']);
      expect(c.entities.last, isA<CadArc>());
    });
  });

  test('@ alone is the last point', () {
    expect(parsePoint('@', const Offset(3, 4)), const Offset(3, 4));
    expect(parsePoint('@', null), isNull);
  });
}
