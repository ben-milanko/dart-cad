// The grid behind the drawing (F7).
//
// GRID=dir writes pictures of it there.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadDrawing _drawing() => CadDrawing(
  units: CadUnits.millimeters,
  modelSpace: const [
    CadLine(CadEntityProps(), start: CadVec3(0, 0), end: CadVec3(300, 0)),
    CadLine(CadEntityProps(), start: CadVec3(300, 0), end: CadVec3(300, 200)),
    CadLine(CadEntityProps(), start: CadVec3(300, 200), end: CadVec3(0, 0)),
    CadCircle(CadEntityProps(), center: CadVec3(220, 60), radius: 35),
  ],
  blocks: {
    '*Paper_Space': CadBlock(
      '*Paper_Space',
      entities: const [
        // The first is the sheet itself.
        CadViewport(
          CadEntityProps(),
          center: CadVec3(150, 100),
          width: 300,
          height: 200,
          viewCenter: CadVec3(150, 100),
          viewHeight: 200,
        ),
        CadViewport(
          CadEntityProps(),
          center: CadVec3(150, 100),
          width: 280,
          height: 180,
          viewCenter: CadVec3(150, 100),
          viewHeight: 180,
          twist: math.pi / 6,
        ),
      ],
    ),
  },
  layouts: const [CadLayout('Sheet', block: '*Paper_Space', unitsPerMm: 1)],
);

final _key = GlobalKey();
const _size = Size(400, 300);

/// Red, green and blue of every pixel, row by row.
Future<List<int>> _shot(
  WidgetTester t,
  CadViewController c,
  String name,
) async {
  await t.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox.fromSize(
          size: _size,
          child: RepaintBoundary(
            key: _key,
            child: CadView(controller: c),
          ),
        ),
      ),
    ),
  );
  await t.pump();
  final box = t.renderObject<RenderRepaintBoundary>(find.byKey(_key));
  return (await t.runAsync(() async {
    final image = await box.toImage();
    if (Platform.environment['GRID'] case final dir?) {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
    final data = (await image.toByteData())!;
    return [
      for (var i = 0; i < image.width * image.height; i++)
        data.getUint32(i * 4) >> 8,
    ];
  }))!;
}

int _different(List<int> a, List<int> b) => [
  for (var i = 0; i < a.length; i++)
    if (a[i] != b[i]) i,
].length;

void main() {
  for (final dark in [true, false]) {
    testWidgets('shows in model space, ${dark ? 'dark' : 'light'}', (t) async {
      final c = CadViewController(_drawing(), darkBackground: dark);
      addTearDown(c.dispose);
      expect(c.gridOn, isTrue);
      final on = await _shot(t, c, dark ? 'dark' : 'light');
      c.toggleGrid();
      final off = await _shot(t, c, dark ? 'dark_off' : 'light_off');

      // Along a row between two level lines: the background, lines of one
      // strength, and every fifth of another. None is blurred over two
      // pixels.
      final g = c.gridSpacing;
      final row = (c.toScreen(Offset(0, -0.5 * g)).dy).round();
      final seen = <int, List<int>>{};
      for (var x = 0; x < _size.width; x++) {
        final i = row * _size.width.toInt() + x;
        if (on[i] != off[i]) (seen[on[i]] ??= []).add(x);
      }
      expect(seen, hasLength(2));
      final [major, minor] = seen.values.toList()
        ..sort((a, b) => a.length.compareTo(b.length));
      expect(minor.length, greaterThan(major.length * 3));
      for (final xs in [major, minor]) {
        for (final x in xs) {
          expect(xs, isNot(contains(x + 1)));
          final at = c.toWorld(Offset(x + 0.5, 0)).dx / g;
          expect((at - at.round()).abs() * g * c.scale, lessThan(1.01));
          expect(at.round() % 5 == 0, xs == major);
        }
      }
    });
  }

  testWidgets('a sheet has its own, off until asked for', (t) async {
    final c = CadViewController(_drawing());
    addTearDown(c.dispose);
    c.space = c.spaces.whereType<CadLayoutSpace>().first;
    await _shot(t, c, 'sheet_off');
    expect(c.gridOn, isFalse);
    c.toggleGrid();
    expect(c.gridOn, isTrue);
    c.toggleGrid();
    c.space = const CadModelSpace();
    expect(c.gridOn, isTrue);
    c.toggleGrid();
    c.space = c.spaces.whereType<CadLayoutSpace>().first;
    c.toggleGrid();
    final next = CadViewController(_drawing())..copyAidsFrom(c);
    addTearDown(next.dispose);
    expect(next.gridOn, isFalse);
    next.space = next.spaces.whereType<CadLayoutSpace>().first;
    expect(next.gridOn, isTrue);
  });

  testWidgets('turns with a turned viewport', (t) async {
    final c = CadViewController(_drawing());
    addTearDown(c.dispose);
    c.space = c.spaces.whereType<CadLayoutSpace>().first;
    await _shot(t, c, 'sheet');
    c.zoomExtents();
    expect(c.openViewport(c.toScreen(const Offset(150, 100))), isTrue);
    expect(c.rotation, isNot(0));
    final off = await _shot(t, c, 'viewport_off');
    c.toggleGrid();
    final on = await _shot(t, c, 'viewport');
    expect(_different(on, off), greaterThan(5000));
    // Lines of the model's grid, not the sheet's.
    final g = c.gridSpacing;
    final line = c.toScreen(Offset(20 * g, -1.5 * g));
    final between = c.toScreen(Offset(20.5 * g, -1.5 * g));
    int at(Offset p) => p.dy.floor() * _size.width.toInt() + p.dx.floor();
    expect(on[at(line)], isNot(off[at(line)]));
    expect(on[at(between)], off[at(between)]);
  });
}
