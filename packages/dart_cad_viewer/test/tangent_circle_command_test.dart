// CIRCLE by the objects it touches.
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

/// The two axes, a slope that makes a 40, 30, 50 triangle with them (a side
/// of a polyline), and an ellipse apart.
CadViewController _ctl() =>
    CadViewController(
        CadDrawing(
          layers: const {'0': CadLayer('0')},
          modelSpace: [
            const CadLine(_p, start: CadVec3(0, 0), end: CadVec3(40, 0)),
            const CadLine(_p, start: CadVec3(0, 0), end: CadVec3(0, 30)),
            const CadPolyline(
              _p,
              vertices: [
                CadPolylineVertex(40, 0),
                CadPolylineVertex(0, 30),
                CadPolylineVertex(0, 60),
              ],
            ),
            const CadEllipse(
              _p,
              center: CadVec3(60, 60),
              majorAxis: CadVec3(10, 0),
              ratio: 0.5,
            ),
          ],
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

void _is(CadViewController c, double x, double y, double r) {
  final made = c.entities.last as CadCircle;
  expect(made.center.x, closeTo(x, 1e-6));
  expect(made.center.y, closeTo(y, 1e-6));
  expect(made.radius, closeTo(r, 1e-6));
}

void main() {
  test('CIRCLE offers the last radius for Enter', () {
    final c = _ctl();
    _type(c, ['CIRCLE', '100,100']);
    expect(c.command!.prompt, isNot(contains('<')));
    c.enter();
    expect(c.command, isNull);
    expect(c.entities.whereType<CadCircle>(), isEmpty);

    _type(c, ['CIRCLE', '100,100', '7']);
    _type(c, ['CIRCLE', '200,100']);
    expect(c.command!.prompt, contains('<7'));
    c.enter();
    expect(c.command, isNull);
    final made = c.entities.whereType<CadCircle>().last;
    expect((made.center.x, made.radius), (200, 7));
  });

  test('two objects and a radius', () {
    final c = _ctl();
    _type(c, ['C', 'T']);
    final cmd = c.command!;
    expect(cmd.prompt, contains('first object'));
    expect(cmd.picksObjects, isTrue);
    expect(cmd.value(5), isFalse);
    _click(c, 90, 90); // nothing there
    _click(c, 70, 60);
    expect(c.history.last, contains('can touch lines'));
    _click(c, 10, 0);
    expect(cmd.prompt, contains('second object'));
    _click(c, 0, 10);
    // Half as far as the picks are apart, until a circle has been made.
    expect(cmd.prompt, startsWith('Specify radius of circle <7.07'));
    expect(cmd.picksObjects, isFalse);
    cmd.point(const Offset(10, 0)); // no more objects
    expect(cmd.value(0), isFalse);
    _type(c, ['8']);
    expect(c.command, isNull);
    _is(c, 8, 8, 8);
    _type(c, ['C', 'T']);
    _click(c, 10, 0);
    _click(c, 0, 10);
    _type(c, ['']); // the same again
    _is(c, 8, 8, 8);
    _type(c, ['C', 'T', '']);
    expect(c.command, isNull);
  });

  test('three objects, shown before the last click', () {
    final c = _ctl();
    _type(c, ['C', '3T']);
    _click(c, 10, 0);
    expect(c.command!.preview(const Offset(0, 10)), isEmpty);
    _click(c, 0, 10);
    expect(c.command!.prompt, contains('third object'));
    expect(c.command!.preview(const Offset(90, 90)), isEmpty);
    final shown = c.command!.preview(const Offset(20, 15)).single as CadCircle;
    expect(shown.radius, closeTo(10, 1e-6));
    // The same line again leaves it open.
    _click(c, 10, 0);
    expect(c.history.last, contains('No such circle'));
    expect(c.command, isNotNull);
    _click(c, 20, 15);
    expect(c.command, isNull);
    _is(c, 10, 10, 10);
  });
}
