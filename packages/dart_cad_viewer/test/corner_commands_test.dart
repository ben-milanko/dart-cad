// FILLET and CHAMFER on several corners and on whole polylines.
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadLine _line(double x0, double y0, double x1, double y1) => CadLine(
  const CadEntityProps(),
  start: CadVec3(x0, y0),
  end: CadVec3(x1, y1),
);

CadPolyline _square(double x) => CadPolyline(
  const CadEntityProps(),
  vertices: [
    CadPolylineVertex(x, 0),
    CadPolylineVertex(x + 40, 0),
    CadPolylineVertex(x + 40, 40),
    CadPolylineVertex(x, 40),
  ],
  closed: true,
);

CadViewController _ctl(List<CadEntity> es) =>
    CadViewController(
        CadDrawing(layers: const {'0': CadLayer('0')}, modelSpace: es),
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

int _corners(CadViewController c, int i) =>
    (c.entities[i] as CadPolyline).vertices.length;

void main() {
  test('FILLET Multiple goes on until Enter, and Undo takes one back', () {
    final c = _ctl([
      _line(0, 0, 40, 0),
      _line(40, 0, 40, 40),
      _line(40, 40, 0, 40),
    ]);
    _type(c, ['F', 'R', '5', 'M']);
    expect(c.command!.keywords, ['Polyline', 'Radius']);
    _click(c, 20, 0);
    _click(c, 40, 20);
    expect(c.entities.whereType<CadArc>(), hasLength(1));
    expect(c.command!.keywords, contains('Undo'));
    expect(c.selection, isEmpty);
    _click(c, 40, 20);
    _click(c, 20, 40);
    expect(c.entities.whereType<CadArc>(), hasLength(2));
    _type(c, ['U']);
    expect(c.entities.whereType<CadArc>(), hasLength(1));
    _type(c, ['']);
    expect(c.command, isNull);
    c.undo();
    expect(c.entities.whereType<CadArc>(), isEmpty);
  });

  test('FILLET Polyline rounds every corner', () {
    final c = _ctl([_square(0), _line(60, 0, 60, 40)]);
    _type(c, ['F', 'R', '5', 'P']);
    expect(c.command!.prompt, 'Select a 2D polyline');
    expect(c.command!.keywords, isEmpty);
    _click(c, 80, 80); // nothing there
    _click(c, 60, 20);
    expect(c.history.last, 'Select a 2D polyline');
    _click(c, 20, 0);
    expect(c.command, isNull);
    expect(c.history.last, 'Corners changed: 4, left as they were: 0');
    expect(_corners(c, 0), 8);
    c.undo();
    expect(_corners(c, 0), 4);
  });

  test('a radius that fits nowhere changes nothing', () {
    final c = _ctl([_square(0)]);
    _type(c, ['F', 'R', '50', 'P']);
    _click(c, 20, 0);
    expect(c.history.last, 'Corners changed: 0, left as they were: 4');
    expect(c.command, isNotNull);
    expect(c.session.canUndo, isFalse);
  });

  test('CHAMFER cuts all corners of one polyline after another', () {
    final c = _ctl([_square(0), _square(60)]);
    _type(c, ['CHA', 'D', '5', '3', 'M', 'P']);
    _click(c, 20, 0);
    _type(c, ['P']);
    _click(c, 80, 0);
    expect((_corners(c, 0), _corners(c, 1)), (8, 8));
    _type(c, ['U', '']);
    expect((_corners(c, 0), _corners(c, 1)), (8, 4));
  });

  test('CHAMFER cuts the corner between two sides of a polyline', () {
    final c = _ctl([_square(0), _line(60, 0, 60, 40)]);
    _type(c, ['CHA', 'D', '5', '3']);
    _click(c, 20, 0);
    _click(c, 20, 0); // the same side
    expect(c.history.last, contains('too short'));
    _click(c, 60, 20); // a line doesn't join a polyline
    expect(c.history.last, contains('too short'));
    _click(c, 40, 20);
    expect(c.command, isNull);
    final v = (c.entities.first as CadPolyline).vertices;
    expect(v, hasLength(5));
    expect((v[1].x, v[2].y), (35, 3));
  });
}
