import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dartcad/src/scan_legend.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('says what the colours of a comparison mean, until closed', (
    t,
  ) async {
    // Points 0.4 above a plate of 40 by 40, and some far away.
    final scan = CadScan(
      points: Float32List.fromList([
        for (var x = 1.0; x < 40; x++)
          for (var y = 1.0; y < 40; y++) ...[x, y, 2.4],
        for (var x = 1.0; x < 40; x++) ...[x, 5, 90],
      ]),
    );
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 40, 40),
      thickness: 2,
    );
    final d = CadDrawing(
      units: CadUnits.millimeters,
      blocks: {
        'S': CadBlock('S', scan: scan),
        'P': PartSource.sheetMetal(part).block('P')!,
      },
      modelSpace: [
        CadInsert(const CadEntityProps(), block: 'S', position: CadVec3.zero),
        const CadInsert(CadEntityProps(), block: 'P', position: CadVec3.zero),
      ],
    );
    final c = CadViewController(d);
    addTearDown(c.dispose);
    var closed = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ScanLegend(controller: c, onClosed: () => closed++),
          ),
        ),
      ),
    );
    expect(find.byType(TextButton), findsNothing);

    final inserts = d.modelSpace.cast<CadInsert>();
    await t.runAsync(() async {
      c.comparison = await compareScans(d, [inserts.first], [inserts.last]);
    });
    await t.pump();
    expect(find.text('Inside 0.5 mm'), findsOneWidget);
    expect(find.text('0.5 mm Outside'), findsOneWidget);
    expect(find.textContaining('95% within 0.4000 mm'), findsOneWidget);
    expect(find.textContaining('Not proven on real scans'), findsOneWidget);
    expect(find.textContaining('Gray'), findsOneWidget);

    await t.tap(find.text('Close'));
    await t.pump();
    expect(closed, 1);
    expect(c.comparison, isNull);
    expect(scan.shades, isNull);
    expect(find.byType(TextButton), findsNothing);
  });
}
