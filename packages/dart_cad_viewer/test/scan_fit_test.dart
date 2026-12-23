import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A bent sheet of 2 mm with a hole.
final _part = SheetMetalPart(
  outline: rectangleLoop(0, 0, 60, 40),
  thickness: 2,
  radius: 2,
  rule: const KFactorRule(0.4),
  holes: [circleLoop(20, 20, 6)],
  flanges: const [SheetFlange(edge: 1, length: 25, relief: BendRelief.none)],
);

/// Points all over [part], [scale] times as large.
CadScan _scanOf(SheetMetalPart part, {double scale = 1}) {
  final random = math.Random(1);
  final m = part.mesh(tolerance: 0.02);
  final out = <double>[];
  double shaken(double v) => (v + (random.nextDouble() - 0.5) * 0.06) * scale;
  for (var i = 0; i < m.triangleCount; i++) {
    final (a, b, c) = m.triangle(i);
    var want = (b - a).cross(c - a).length / 2 * 2.5;
    for (; want > 0; want--) {
      if (want < 1 && random.nextDouble() > want) break;
      var r = random.nextDouble(), s = random.nextDouble();
      if (r + s > 1) (r, s) = (1 - r, 1 - s);
      final p = a + (b - a) * r + (c - a) * s;
      out.addAll([shaken(p.x), shaken(p.y), shaken(p.z)]);
    }
  }
  return CadScan(
    origin: const CadVec3(300, 200, 100),
    points: Float32List.fromList(out),
  );
}

Future<CadViewController> _show(WidgetTester t, CadDrawing d) async {
  final c = CadViewController(d);
  final scene = CadSceneController(c);
  addTearDown(c.dispose);
  addTearDown(scene.dispose);
  await t.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: CadSceneView(controller: scene),
    ),
  );
  c
    ..attachViewport(const Size(800, 600))
    ..lens = scene;
  await t.pump();
  return c;
}

/// Does [act], and lets the command that runs do its work, until it is done
/// or asks something.
Future<void> _done(WidgetTester t, CadViewController c, void Function() act) =>
    t.runAsync(() async {
      act();
      for (var i = 0; i < 1500 && c.command != null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        if (c.command?.prompt.startsWith('Type') ?? false) return;
      }
    });

CadDrawing _drawing() => scanDrawing(
  'part.ply',
  _scanOf(_part),
  const CadScanSetup(units: CadUnits.millimeters, yUp: false),
);

void main() {
  testWidgets('a part is fitted to a scan where it is, and compared', (
    t,
  ) async {
    final c = await _show(t, _drawing());
    final scan = c.drawing.blocks.values.singleWhere((b) => b.scan != null);
    c.runCommand('SCANFIT');
    expect(c.command!.prompt, contains('0.5'));
    await _done(t, c, c.enter);
    expect(c.command, isNull);

    final insert = c.entities.whereType<CadInsert>().singleWhere(
      (e) => c.drawing.block(e.block)!.scan == null,
    );
    final part = PartSource.decode(c.drawing.block(insert.block)!.source)!
        .sheetMetal!;
    expect(part.thickness, 2);
    expect(part.flanges, hasLength(1));
    expect(part.holes.single, hasLength(2));

    final said = c.history.join('\n');
    expect(said, contains('1 bend, 1 hole'));
    expect(said, contains('95% within'));
    expect(c.history.last, contains('Not proven'));

    final shown = c.comparison!;
    expect(shown.half, lessThan(0.05));
    expect(shown.most, lessThan(0.2));
    expect(shown.beyond, lessThan(0.001));
    expect(scan.scan!.shades, hasLength(scan.scan!.pointCount));

    // The colours are of now, and go when the part does.
    c.undo();
    expect(c.comparison, isNull);
    expect(scan.scan!.shades, isNull);
    expect(c.entities, hasLength(1));
  });

  testWidgets('comparing again puts the colours of the scan back', (t) async {
    final d = _drawing();
    final c = await _show(t, d);
    await _done(t, c, () => c.runCommand('SCANCOMPARE'));
    expect(c.comparison, isNull);
    expect(c.history.last, contains('No part'));

    // Half a millimetre too high.
    final block = PartSource.sheetMetal(_part).block('PART1')!;
    c.session.change(
      c.entities,
      add: [
        const CadInsert(
          CadEntityProps(),
          block: 'PART1',
          position: CadVec3(300, 200, 100.5),
        ),
      ],
      blocks: [block],
      label: 'part',
    );
    await _done(t, c, () => c.runCommand('SCANCOMPARE'));
    expect(c.comparison!.most, closeTo(0.5, 0.06));
    expect(c.comparison!.scale, anyOf(closeTo(0.5, 1e-9), closeTo(1, 1e-9)));
    c.runCommand('SCANCOMPARE');
    expect(c.command, isNull);
    expect(c.comparison, isNull);
  });

  testWidgets('its options are typed', (t) async {
    final c = await _show(t, _drawing());
    c.runCommand('SCANFIT');
    c.commandInput('R');
    expect(c.commandInput('-1'), isFalse);
    c.commandInput('0');
    expect(c.command!.prompt, contains('rounded to 0'));
    c.commandInput('T');
    expect(c.commandInput('0'), isFalse);
    c.commandInput('2.1');
    c.commandInput('O');
    expect(c.history.last, contains('other side'));
    c.commandInput('O');
    await _done(t, c, c.enter);
    expect(c.history.join('\n'), contains('2.100 mm thick, 1 bend'));
  });

  testWidgets('asks for the thickness when it is not in the scan', (t) async {
    final random = math.Random(2);
    final c = await _show(
      t,
      scanDrawing(
        'top.ply',
        CadScan(
          points: Float32List.fromList([
            for (var i = 0; i < 8000; i++) ...[
              random.nextDouble() * 60,
              random.nextDouble() * 40,
              0,
            ],
          ]),
        ),
        const CadScanSetup(units: CadUnits.millimeters, yUp: false),
      ),
    );
    c.runCommand('SCANFIT');
    await _done(t, c, c.enter);
    expect(c.history.last, contains("can't be measured"));
    expect(c.command!.prompt, contains('how thick'));
    await _done(t, c, () => c.commandInput('1.5'));
    expect(c.history.join('\n'), contains('1.500 mm thick, no bends'));
    expect(c.history.join('\n'), contains('Otherside'));
  });

  testWidgets('what is no sheet, and no scan', (t) async {
    final c = await _show(t, CadDrawing());
    for (final name in ['SCANFIT', 'SCANCOMPARE']) {
      c.runCommand(name);
      expect(c.command, isNull);
      expect(c.history.last, contains('3D scan'));
    }
    final d = await _show(
      t,
      scanDrawing(
        'few.ply',
        CadScan(points: Float32List.fromList([0, 0, 0, 1, 1, 1, 2, 0, 5])),
        const CadScanSetup(units: CadUnits.millimeters, yUp: false),
      ),
    );
    d.runCommand('SCANFIT');
    await _done(t, d, d.enter);
    expect(d.history.last, contains('No flat sheet'));
  });

  test('the colours of a difference', () {
    expect(shadeOf(-5), shadeOf(-1));
    expect(shadeOf(0), 0x3DB54A);
    expect(shadeOf(1), 0xD8301F);
  });
}
