// RECTANG's options.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadViewController _ctl() =>
    CadViewController(
        CadDrawing(layers: const {'0': CadLayer('0')}, modelSpace: []),
      )
      ..attachViewport(const Size(800, 800))
      ..osnapOn = false
      ..polarOn = false;

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

CadPolyline _last(CadViewController c) => c.entities.last as CadPolyline;

void _corner(CadPolyline p, int i, double x, double y) {
  expect(p.vertices[i].x, closeTo(x, 1e-9), reason: 'x of $i');
  expect(p.vertices[i].y, closeTo(y, 1e-9), reason: 'y of $i');
}

void main() {
  test('by its size, on the side that is clicked', () {
    final c = _ctl();
    _type(c, ['REC', '10,10']);
    expect(c.command!.keywords, ['Area', 'Dimensions', 'Rotate']);
    _type(c, ['D']);
    expect(c.command!.prompt, contains('width of the rectangle'));
    expect(c.command!.value(0), isFalse);
    expect(c.command!.preview(Offset.zero), isEmpty);
    expect(c.command!.readout(Offset.zero), isNull);
    _type(c, ['30']);
    expect(c.command!.prompt, contains('height'));
    _type(c, ['20']);
    expect(c.command!.value(5), isFalse);
    expect(c.command!.preview(const Offset(0, 90)), hasLength(1));
    expect(c.command!.readout(Offset.zero), contains('30'));
    _type(c, ['0,90']); // up and to the left
    expect(c.command, isNull);
    _corner(_last(c), 2, -20, 30);
    // Enter puts it to the right and up.
    _type(c, ['REC', '0,0', 'D', '30', '20', '']);
    _corner(_last(c), 2, 30, 20);
  });

  test('by its area, less what the corners take', () {
    final c = _ctl();
    _type(c, ['REC', '0,0', 'A', '600', '30', '']);
    _corner(_last(c), 2, 30, 20);
    _type(c, ['REC', 'F', '2', '0,0', 'A', '600', '30', '']);
    expect(_last(c).vertices, hasLength(8));
    expect(areaOf(_last(c))!.area, closeTo(600, 1e-9));
    _type(c, ['REC', 'C', '2', '3', '0,0', 'A', '600', '30', '']);
    expect(areaOf(_last(c))!.area, closeTo(600, 1e-9));
    // Corners too big for it stay sharp.
    _type(c, ['REC', 'F', '20', '0,0', 'A', '600', '30', '']);
    expect(_last(c).vertices, hasLength(4));
    expect(areaOf(_last(c))!.area, closeTo(600, 1e-9));
  });

  test('turned, by an angle or towards a point', () {
    final c = _ctl();
    _type(c, ['REC', '10,0', 'R', '90']);
    expect(c.command!.prompt, startsWith('Specify other corner'));
    _type(c, ['D', '30', '20', '']);
    _corner(_last(c), 1, 10, 30);
    _corner(_last(c), 2, -10, 30);

    _type(c, ['REC', '0,0', 'R']);
    c.command!.point(Offset.zero); // no direction
    expect(c.command!.preview(const Offset(5, 5)).single, isA<CadLine>());
    expect(c.command!.readout(const Offset(5, 5)), contains('45.0°'));
    _type(c, ['5,5']);
    final r = 10 * math.sqrt2;
    expect(c.command!.readout(const Offset(0, 20)), contains('14.14'));
    expect(c.command!.preview(const Offset(0, 20)), hasLength(1));
    c.command!.point(const Offset(9, 9)); // flat
    _type(c, ['0,20']);
    _corner(_last(c), 1, 10, 10);
    expect(areaOf(_last(c))!.area, closeTo(r * r, 1e-9));
  });

  test('corners and line width are remembered and shown', () {
    final c = _ctl();
    _type(c, ['REC']);
    expect(c.command!.keywords, ['Chamfer', 'Fillet', 'Width']);
    _type(c, ['F']);
    expect(c.command!.value(-1), isFalse);
    c.command!.point(Offset.zero); // no number
    _type(c, ['5', 'F', '', 'W', '2']);
    expect(c.command!.keyword('D'), isFalse);
    _type(c, ['0,0', '40,30']);
    expect(_last(c).vertices, hasLength(8));
    expect(_last(c).constantWidth, 2);
    expect(_last(c).vertices.first.bulge, closeTo(math.tan(math.pi / 8), 1e-9));

    _type(c, ['REC']);
    expect(c.history.last, allOf(contains('Fillet 5'), contains('Width 2')));
    _type(c, ['C', '4', '', 'C', '', '3', 'W', '0', '0,0', '40,30']);
    expect(c.rectangleCorners, (fillet: 0.0, chamfer: (4.0, 3.0)));
    _corner(_last(c), 0, 0, 4);
    _corner(_last(c), 1, 3, 0);
    _type(c, ['REC']);
    expect(c.history.last, contains('Chamfer 4'));
    _type(c, ['0,0', '6,30']); // narrower than the corners need
    expect(_last(c).vertices, hasLength(4));
  });

  test('Enter goes back from a question, then ends it', () {
    final c = _ctl();
    _type(c, ['REC', '0,0', 'D', '', 'A', '', 'R', '']);
    expect(c.command!.prompt, startsWith('Specify other corner'));
    _type(c, ['']);
    expect(c.command, isNull);
    expect(c.entities, isEmpty);
  });
}
