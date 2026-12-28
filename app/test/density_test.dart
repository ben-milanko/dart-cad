import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/properties_panel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// Runs [body] with the app on [platform].
void _on(
  String name,
  TargetPlatform platform,
  Future<void> Function(WidgetTester t, CadViewController c) body,
) => testWidgets(name, (t) async {
  debugDefaultTargetPlatformOverride = platform;
  try {
    await body(t, await newDrawing(t));
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
});

double _rowStep(WidgetTester t) =>
    t.getCenter(find.text('Start Y')).dy - t.getCenter(find.text('Start X')).dy;

void main() {
  test('sizes by platform', () {
    for (final p in TargetPlatform.values) {
      final touch = const {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.fuchsia,
      }.contains(p);
      expect(CadDensity.forPlatform(p).dense, !touch);
    }
  });

  _on('dense with a mouse', TargetPlatform.windows, (t, c) async {
    const sizes = CadDensity.desktop;
    c.addEntities([line(0, 0, 10, 10)]);
    c.select([c.entities.first]);
    await settle(t);
    expect(_rowStep(t), sizes.row);
    // The ribbon's tabs share their row with the file menu.
    expect(find.byType(AppBar), findsNothing);
    expect(
      t.getSize(find.widgetWithText(FilledButton, 'File')).height,
      sizes.button,
    );
    expect(
      t.getSize(
        find.ancestor(
          of: find.byTooltip(RegExp('^Undo')),
          matching: find.byType(IconButton),
        ),
      ),
      Size.square(sizes.button),
    );
    await t.tap(find.text('Layers').last);
    await settle(t);
    // Each state of a layer has a button of its own.
    expect(find.byType(Checkbox), findsNothing);
    await t.tap(find.byIcon(Icons.lock_open).first);
    await settle(t);
    expect(c.isLayerLocked('0'), isTrue);
    await t.tap(find.byIcon(Icons.visibility_outlined).first);
    await settle(t);
    expect(c.isLayerVisible('0'), isFalse);
  });

  _on('roomy for fingers', TargetPlatform.android, (t, c) async {
    c.addEntities([line(0, 0, 10, 10)]);
    c.select([c.entities.first]);
    await settle(t);
    expect(_rowStep(t), greaterThanOrEqualTo(CadDensity.touch.row));
    expect(
      t.getSize(find.widgetWithText(FilledButton, 'File')).height,
      greaterThanOrEqualTo(CadDensity.touch.button),
    );
  });

  _on('a tick box for a mouse', TargetPlatform.windows, (t, c) async {
    c.addEntities([
      CadPolyline(
        const CadEntityProps(),
        vertices: const [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 0),
          CadPolylineVertex(10, 10),
        ],
      ),
    ]);
    c.select([c.entities.first]);
    await settle(t);
    await t.tap(
      find.descendant(
        of: find.byType(PropertiesPanel),
        matching: find.byType(Checkbox),
      ),
    );
    await settle(t);
    expect((c.entities.first as CadPolyline).closed, isTrue);
  });

  _on('layout tabs never run into the text', TargetPlatform.windows, (
    t,
    c,
  ) async {
    for (var i = 0; i < 12; i++) {
      c.newLayout();
    }
    await settle(t);
    final tabs = find.ancestor(
      of: find.text('Model'),
      matching: find.byType(SingleChildScrollView),
    );
    final text = find.textContaining('layer');
    expect(t.getRect(tabs.first).right, lessThan(t.getRect(text.last).left));
  });
}
