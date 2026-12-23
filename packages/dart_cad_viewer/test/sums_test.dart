// Sums on the command line: in place of a number or in a point, and CAL.
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/sums.dart';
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

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

CadLine _line(CadViewController c, List<String> inputs) {
  _type(c, ['L', ...inputs, '']);
  return c.entities.last as CadLine;
}

void _ends(CadLine l, double x0, double y0, double x1, double y1) {
  expect(l.start.x, closeTo(x0, 1e-9));
  expect(l.start.y, closeTo(y0, 1e-9));
  expect(l.end.x, closeTo(x1, 1e-9));
  expect(l.end.y, closeTo(y1, 1e-9));
}

void main() {
  test('only sums are worked out', () {
    String? shown(String t) => workOutSums(t)?.shown;
    expect(shown('1200/2-15'), '585');
    expect(shown('SQRT(16)*PI'), '12.5663706144');
    expect(shown('0.1+0.2'), '0.3');
    expect(shown('100+25,50*2'), '125,100');
    expect(shown('@100/2,-5'), '@50,-5');
    expect(shown('5--3,-(2+1),4/2'), '8,-3,2');
    expect(shown('@300/4<90/2'), '@75<45');
    expect(shown('min(3,4),max(1, 2)'), '3,2');
    for (final t in [
      '', '@', '5', '-5', '1e3', '@5,-3', '5<45', '1,2,3', //
      'C', 'TAN', 'MID', '2P', '3DMOVE', '-PURGE', "5'6\"", '1:50', //
      '1/0', '2+', '(1', '1)', '1+2,', 'A+1', '5,x',
    ]) {
      expect(shown(t), isNull, reason: t);
    }
    // In full where it counts.
    expect(double.parse(workOutSums('10/3')!.plain), 10 / 3);
  });

  test('points and distances', () {
    final c = _ctl();
    _ends(_line(c, ['100+25,50*2', '@100/2,-10/4']), 125, 100, 175, 97.5);
    expect(c.history, contains('100+25,50*2 = 125,100'));
    _ends(_line(c, ['0,0', '@50*2<180/2']), 0, 0, 0, 100);

    _type(c, ['L', '0,0']);
    c.hover(c.toScreen(const Offset(30, 0)));
    _type(c, ['1200/2-15', '']);
    _ends(c.entities.last as CadLine, 0, 0, 585, 0);
  });

  test('radius, angle and scale', () {
    final c = _ctl();
    _type(c, ['C', '0,0', '50/4']);
    expect((c.entities.last as CadCircle).radius, 12.5);

    final c2 = _ctl()..selectAll();
    _type(c2, ['RO', '0,0', '180/4*2']);
    expect((c2.entities.single as CadLine).end.y, closeTo(100, 1e-9));
    c2.selectAll();
    _type(c2, ['SC', '0,0', '1/4']);
    expect((c2.entities.single as CadLine).end.y, closeTo(25, 1e-9));
  });

  test('a sum on its own, and in text', () {
    final c = _ctl();
    _type(c, ['1200/2-15']);
    expect(c.history.last, '1200/2-15 = 585');
    expect(c.command, isNull);
    expect(c.commandInput('12'), isFalse);

    _type(c, ['T', '0,0', '5/2', '0', '1+2']);
    final text = c.entities.last as CadText;
    expect(text.text, '1+2');
    expect(text.height, 2.5);
  });

  test('zoom by a sum', () {
    final c = _ctl();
    final before = c.scale;
    _type(c, ['Z', '1/2X']);
    expect(c.scale, closeTo(before / 2, 1e-9));
  });

  test('CAL', () {
    final c = _ctl();
    _type(c, ['CAL']);
    expect(c.command!.prompt, cadEnglish.promptExpression);
    expect(c.takesText, isTrue);
    _type(c, ['2 +']);
    expect(c.history.last, contains('2 +'));
    expect(c.command, isNotNull);
    _type(c, ['2 + 3']);
    expect(c.history.last, '2 + 3 = 5');
    expect(c.command, isNull);

    // Enter does it again, and leaves it.
    _type(c, ['']);
    expect(c.command?.name, 'CAL');
    _type(c, ['']);
    expect(c.command, isNull);

    _type(c, ["'cal sqrt(9)"]);
    expect(c.history.last, 'sqrt(9) = 3');
  });

  test('CAL while another command waits', () {
    final c = _ctl();
    _type(c, ['C', '0,0', "'CAL"]);
    final circle = c.command;
    expect(c.commandPrompt, cadEnglish.promptExpression);
    expect(c.commandOptions, isEmpty);
    expect(c.commandInput('2+'), isFalse);
    expect(c.commandPrompt, cadEnglish.promptExpression);
    // Escape and Enter only leave the calculator.
    c.cancel();
    expect(c.command, same(circle));
    expect(c.commandPrompt, circle!.prompt);
    expect(c.commandOptions, circle.options);
    c.runCommand('CAL');
    c.enter();
    expect(c.takesText, isFalse);
    expect(c.command, same(circle));

    _type(c, ['cal', '30 / 4']);
    expect(c.command, isNull);
    expect((c.entities.last as CadCircle).radius, 7.5);
  });

  test('CAL where its result is no answer', () {
    final c = _ctl();
    _type(c, ['L', 'CAL 6*7']);
    expect(c.history.last, '6*7 = 42');
    expect(c.command?.name, 'LINE');
    // A click is still a point for the command.
    _type(c, ['CAL']);
    c.tapAt(c.toScreen(const Offset(10, 10)));
    expect(c.takesText, isFalse);
    expect(c.command?.name, 'LINE');
    c.cancel();

    // The text to write isn't the result.
    _type(c, ['T', '0,0', '5', '0']);
    c.runCommand('CAL');
    _type(c, ['1+1', 'Label']);
    expect((c.entities.last as CadText).text, 'Label');

    c.runCommand('CAL');
    final cal = c.command;
    c.runCommand('CAL');
    expect(c.command, same(cal));
  });
}
