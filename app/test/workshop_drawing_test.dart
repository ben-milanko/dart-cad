import 'dart:io';
import 'dart:ui' as ui;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/l10n/app_l10n.dart';
import 'package:dartcad/l10n/app_localizations.dart';
import 'package:dartcad/src/sheet_metal_page.dart';
import 'package:dartcad/src/solids_page.dart';
import 'package:dartcad/src/workshop_drawing.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// A page takes longer to slide away than [settle] waits.
Future<void> _leave(WidgetTester t) async {
  await settle(t);
  await settle(t);
}

Future<void> _menu(WidgetTester t) async {
  await t.tap(find.byTooltip('File'));
  await settle(t);
  await t.tap(find.text('Make workshop drawing…'));
  await settle(t);
}

Future<void> _type(WidgetTester t, String label, String text) async {
  await t.enterText(find.widgetWithText(TextField, label), text);
  await t.pump();
}

Future<void> _ok(WidgetTester t) async {
  await t.tap(find.text('OK'));
  await _leave(t);
}

List<String> _texts(CadViewController c) => [
  for (final e in c.entities.whereType<CadText>()) e.text,
];

List<CadInsert> _views(CadViewController c) =>
    c.entities.whereType<CadInsert>().toList();

/// Too narrow to change parts in the main view, so they have their page.
const _phone = Size(700, 1000);

void main() {
  testWidgets('a sheet metal part gets a layout of its own', (t) async {
    final c = await newDrawing(t, size: _phone);
    c.addEntities([
      CadPolyline(
        const CadEntityProps(),
        closed: true,
        vertices: rectangleLoop(0, 0, 160, 100),
      ),
      const CadCircle(CadEntityProps(), center: CadVec3(40, 50), radius: 6),
    ], select: true);
    c.runCommand('SM');
    await _leave(t);
    final view = t.widget<CadPartView>(find.byType(CadPartView)).controller;
    view.selected = view.edges[1];
    await settle(t);
    await t.tap(find.text('Add flange'));
    await settle(t);

    await _menu(t);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(find.byType(SheetMetalPage), findsOneWidget);

    await _menu(t);
    await _type(t, 'Title', 'Fan bracket');
    await _type(t, 'Drawing number', 'D-100');
    await _type(t, 'Material', '2 mm steel');
    await t.ensureVisible(find.text('Section view'));
    await t.tap(find.text('Section view'));
    await t.pump();
    await _ok(t);

    expect(find.byType(SheetMetalPage), findsNothing);
    final d = c.drawing;
    expect(d.layouts.single.name, 'Fan bracket');
    expect(c.layout, same(d.layouts.single));
    expect(c.layout!.page!.width, 420);
    expect(
      [for (final v in _views(c)) v.block],
      [
        'Fan bracket - Front',
        'Fan bracket - Top',
        'Fan bracket - Right',
        'Fan bracket - Section A',
        'Fan bracket - Isometric',
        'Fan bracket - Flat pattern',
        'Fan bracket - Bend table',
        'Fan bracket - Thickness',
      ],
    );
    expect(
      _texts(c),
      containsAll(['FRONT', 'SECTION A-A', 'D-100', '2 mm steel']),
    );
    expect(c.entities.whereType<CadDimension>(), isNotEmpty);
    expect(d.dimStyles, contains('Workshop'));
    // The part itself is in the model, not on its sheet.
    expect(d.modelSpace.whereType<CadInsert>().single.block, 'PART1');

    // It is all still there after saving.
    final back = readDxf(encodeDxf(d));
    expect(back.layouts.single.name, 'Fan bracket');
    expect(
      back.block(back.layouts.single.block)!.entities.whereType<CadInsert>(),
      hasLength(8),
    );
    expect(back.block('Fan bracket - Front')!.entities, isNotEmpty);

    final shot = Platform.environment['WORKSHOP_SHOT'];
    if (shot != null) {
      await t.runAsync(() async {
        final box = t.firstRenderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary),
        );
        final image = await box.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File(shot).writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    // One step takes it all away.
    c.undo();
    await settle(t);
    expect(d.layouts, isEmpty);
    expect(c.layout, isNull);
    expect(d.block('Fan bracket - Front'), isNull);
    expect(d.layer('VISIBLE'), isNull);
    c.redo();
    await settle(t);

    // Another of the same name, without sizes on smaller paper. What was
    // typed about the material is offered again.
    c.space = const CadModelSpace();
    c.clearSelection();
    c.runCommand('SM');
    await _leave(t);
    await _menu(t);
    expect(find.text('2 mm steel'), findsOneWidget);
    expect(find.text('D-100'), findsNothing);
    await _type(t, 'Title', 'Fan bracket');
    await t.ensureVisible(find.text('A3'));
    await t.tap(find.text('A3'));
    await settle(t);
    await t.tap(find.text('A4').last);
    await settle(t);
    for (final label in [
      'Dimensions',
      'Hidden lines',
      'Lines where bends start',
      'Section view',
    ]) {
      await t.ensureVisible(find.text(label));
      await t.tap(find.text(label));
      await t.pump();
    }
    await _ok(t);
    expect(c.layout!.name, 'Fan bracket (2)');
    expect(c.layout!.page!.width, 297);
    expect(_views(c).first.block, 'Fan bracket (2) - Front');
    expect(_views(c), hasLength(7));
    expect(c.entities.whereType<CadDimension>(), isEmpty);
    final front = d.block('Fan bracket (2) - Front')!.entities;
    expect({for (final e in front) e.props.layer}, {'VISIBLE'});
  });

  testWidgets('the drawing follows the part', (t) async {
    final c = await newDrawing(t, size: _phone);
    c.addEntities([
      CadPolyline(
        const CadEntityProps(),
        closed: true,
        vertices: rectangleLoop(0, 0, 160, 100),
      ),
    ], select: true);
    c.runCommand('SM');
    await _leave(t);
    await _menu(t);
    if (!t
        .widget<CheckboxListTile>(
          find.widgetWithText(CheckboxListTile, 'Dimensions'),
        )
        .value!) {
      await t.ensureVisible(find.text('Dimensions'));
      await t.tap(find.text('Dimensions'));
      await t.pump();
    }
    await _ok(t);
    List<double> sizes() => [
      for (final d in c.entities.whereType<CadDimension>())
        (d.measurement! * d.style.number(CadDimVar.lengthFactor) * 1000)
                .round() /
            1000,
    ];
    expect(sizes(), containsAll([160, 100, 2]));
    // The part itself is in the model, not on the sheet.
    final d = c.drawing;
    expect(d.modelSpace.whereType<CadInsert>().map((e) => e.block), ['PART1']);

    c.runCommand('SM');
    await _leave(t);
    final thickness = find.descendant(
      of: find.ancestor(of: find.text('Thickness'), matching: find.byType(Row)),
      matching: find.byType(TextField),
    );
    await t.enterText(thickness.first, '3');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    await t.pageBack();
    await _leave(t);
    expect(sizes(), containsAll([160, 100, 3]));
    expect(sizes(), isNot(contains(2)));
    String noted() => [
      for (final MapEntry(:key, :value) in d.blocks.entries)
        if (key.endsWith('Thickness'))
          for (final e in value.entities.whereType<CadText>()) e.text,
    ].single;
    expect(noted(), '3');
    c.undo();
    expect(sizes(), contains(2));
    expect(noted(), '2');

    // Also after the drawing was saved and opened again.
    final back = readDxf(encodeDxf(d));
    final part = partsOf(back).firstWhere((p) => p.$1.name == 'PART1').$2;
    final made = changePart(
      back,
      part.copyWith(data: part.sheetMetal!.copyWith(thickness: 4).toJson()),
      builders: workshopBuilders(back),
    );
    expect(made.blocks, hasLength(8));
    final moved = made.replace.values.single.values.whereType<CadDimension>();
    expect(
      moved.map(
        (e) => (e.measurement! * e.style.number(CadDimVar.lengthFactor))
            .toStringAsFixed(3),
      ),
      contains('4.000'),
    );
  });

  testWidgets('solids too, in inches and without a title', (t) async {
    final c = await newDrawing(t, size: const Size(1400, 1000));
    c.drawing.units = CadUnits.inches;
    c.runCommand('BOX');
    await _leave(t);
    await _menu(t);
    await _type(t, 'Title', '');
    await t.ensureVisible(find.text('Dimensions'));
    if (!t
        .widget<CheckboxListTile>(
          find.widgetWithText(CheckboxListTile, 'Dimensions'),
        )
        .value!) {
      await t.tap(find.text('Dimensions'));
      await t.pump();
    }
    await _ok(t);
    expect(find.byType(SolidsPage), findsNothing);
    expect(c.layout!.name, 'Layout1');
    expect(c.layout!.unitsPerMm, closeTo(1 / 25.4, 1e-12));
    expect(
      [for (final v in _views(c)) v.block],
      ['Part - Front', 'Part - Top', 'Part - Right', 'Part - Isometric'],
    );
    expect(c.drawing.modelSpace.whereType<CadInsert>().single.block, 'PART1');
    expect(c.entities.whereType<CadDimension>(), isNotEmpty);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale lays out on a small phone', (t) async {
      setWindow(t, const Size(320, 568));
      final c = CadViewController(
        CadDrawing(
          units: CadUnits.millimeters,
          layers: {'0': const CadLayer('0')},
        ),
      );
      addTearDown(c.dispose);
      await t.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final options = await askWorkshopDrawing(context, name: 'x');
                if (!context.mounted) return;
                addWorkshopDrawing(
                  context,
                  c,
                  WorkshopPart(
                    meshSolid(boxSolid(40, 30, 20)),
                    CadUnits.millimeters,
                  ),
                  options!,
                );
              },
              child: const Text('go'),
            ),
          ),
        ),
      );
      await t.tap(find.text('go'));
      await settle(t);
      await t.tap(find.byType(FilledButton));
      await settle(t);
      final names = _texts(c);
      expect(names, isNot(contains('')));
      if (locale.languageCode == 'tr') {
        expect(names, contains('\u0130ZOMETR\u0130K'));
      }
    });
  }
}
