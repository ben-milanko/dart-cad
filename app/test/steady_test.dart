import 'package:dartcad/src/cut_text.dart';
import 'package:dartcad/src/ribbon.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('picking a tab or a switch moves none of those beside it', (
    t,
  ) async {
    final c = await newDrawing(t);
    c.newLayout();
    c.newLayout();
    c.space = c.spaces.first;
    await settle(t);

    Future<void> steady(List<Finder> row) async {
      List<Rect> places() => [for (final f in row) t.getRect(f)];
      final before = places();
      for (final f in row) {
        await t.tap(f);
        await settle(t);
        expect(places(), before, reason: 'after picking $f');
      }
    }

    await steady([
      for (final s in ['GRID', 'SNAP', 'POLAR', 'OSNAP', 'TRACK', 'ORTHO'])
        find.text(s),
    ]);
    await steady([
      for (final s in ['Model', 'Layout1', 'Layout2']) find.text(s),
    ]);
    await steady([
      for (final s in ['Insert', 'Annotate', 'View', 'Output', 'Home'])
        find.descendant(of: find.byType(Ribbon), matching: find.text(s)).first,
    ]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('text that is cut off shows whole under the mouse', (t) async {
    const name = 'A long name that has no room';
    Widget at(double width) => MaterialApp(
      home: Center(
        child: SizedBox(
          width: width,
          child: const CutText(name, style: TextStyle(fontSize: 12)),
        ),
      ),
    );
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);

    await t.pumpWidget(at(60));
    await mouse.moveTo(t.getCenter(find.byType(CutText)));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text(name), findsNWidgets(2));

    // With room for it there is nothing to add.
    await mouse.moveTo(Offset.zero);
    await settle(t);
    await t.pumpWidget(at(790));
    await settle(t);
    await mouse.moveTo(t.getCenter(find.byType(CutText)));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text(name), findsOneWidget);
  });
}
