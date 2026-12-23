// Nothing that is drawn over a drawing goes past the edges of the view, over
// the ribbon and the panels.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();
final _all = GlobalKey();

/// Far past every side, close to the middle, flat and upright.
final _cross = [
  const CadLine(_p, start: CadVec3(-900, 0), end: CadVec3(900, 0)),
  const CadLine(_p, start: CadVec3(0, -900), end: CadVec3(0, 900)),
  const CadLine(_p, start: CadVec3(-900, -900), end: CadVec3(900, 900)),
  const CadFace(
    _p,
    corners: [
      CadVec3(-900, -5),
      CadVec3(900, -5),
      CadVec3(900, 5, 3),
      CadVec3(-900, 5, 3),
    ],
  ),
];

Future<void> _show(WidgetTester t, CadViewController c, CadSceneController? s) {
  return t.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: RepaintBoundary(
          key: _all,
          child: Center(
            child: SizedBox(
              width: 200,
              height: 160,
              child: Stack(
                children: [
                  if (s != null) CadSceneView(controller: s, autofocus: false),
                  CadView(controller: c, turnable: true),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// What the view looks like, as one number, and how many pixels are painted
/// around it.
Future<(int, int)> _painted(WidgetTester t) async {
  final box = _all.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final view = t.getRect(find.byType(CadView));
  late ByteData bytes;
  late int width;
  await t.runAsync(() async {
    final image = await box.toImage();
    width = image.width;
    bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
  });
  var within = 0, around = 0;
  for (var i = 0; i < bytes.lengthInBytes; i += 4) {
    if (bytes.getUint32(i) == 0) continue;
    final at = Offset(i ~/ 4 % width + 0.5, (i ~/ 4 ~/ width) + 0.5);
    view.contains(at)
        ? within = Object.hash(within, i, bytes.getUint32(i))
        : around++;
  }
  return (within, around);
}

void main() {
  for (final turned in [false, true]) {
    testWidgets('stays within the view${turned ? ', turned' : ''}', (t) async {
      final s = CadSceneController(
        CadViewController(CadDrawing(modelSpace: _cross)),
      );
      final c = s.drawing;
      Future<void> settle() async {
        for (var i = 0; i < 4; i++) {
          await t.runAsync(() async {
            await _show(t, c, turned ? s : null);
            await Future<void>.delayed(const Duration(milliseconds: 60));
          });
          await t.pump(const Duration(milliseconds: 200));
        }
      }

      await settle();
      if (turned) {
        c.lens = s;
        s.fit(CadSceneController.southWest);
        c.zoomBy(10);
      } else {
        c.zoomBy(10);
      }
      await settle();
      final middle = t.getCenter(find.byType(CadView));
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      var last = await _painted(t);
      expect(last.$2, 0);
      Future<void> check(String what) async {
        await settle();
        final now = await _painted(t);
        expect(now.$1, isNot(last.$1), reason: '$what shows');
        expect(now.$2, 0, reason: what);
        last = now;
      }

      await mouse.moveTo(middle);
      await check('hover');
      expect(c.pointer.value!.hover, isNotNull);
      await mouse.moveTo(Offset.zero);
      await check('no hover');
      c.highlight.value = CadHighlight(matching: matchObjects(c.entities));
      await check('highlight');
      c.highlight.value = null;
      c.selectAll();
      await check('selection');
      c.runCommand('MOVE');
      await mouse.moveTo(middle);
      await mouse.down(middle);
      await mouse.up();
      await mouse.moveTo(middle + const Offset(30, 20));
      await check('preview');
    });
  }

  testWidgets('a sheet stays within the view', (t) async {
    final d = CadDrawing(
      blocks: {'S': CadBlock('S', entities: _cross)},
      layouts: [const CadLayout('S', block: 'S')],
      initialLayout: 'S',
    );
    final c = CadViewController(d)..setPaper(d.layouts.single, 420, 297);
    await _show(t, c, null);
    c.zoomBy(20);
    await _show(t, c, null);
    final (within, around) = await _painted(t);
    expect(within, isNot(0));
    expect(around, 0);
  });
}
