import 'dart:convert';
import 'dart:typed_data';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_scan/cad_scan.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List text(String s) => Uint8List.fromList(latin1.encode(s));

/// A step of 3 by 1 by 2, in metres with Y up.
final obj = text('v 0 0 0\nv 3 0 0\nv 0 2 0\nv 0 0 1\nf 1 2 3\nf 1 2 4\n');

void main() {
  CadScanSetup guess(CadScanFormat format, List<double> size) =>
      CadScanSetup.guess(
        format,
        CadScan(points: Float32List.fromList([0, 0, 0, ...size])),
      );

  test('guesses the units from the size and the kind of file', () {
    expect(guess(CadScanFormat.obj, [5, 2, 4]).units, CadUnits.meters);
    expect(guess(CadScanFormat.obj, [5, 2, 4]).yUp, isTrue);
    expect(guess(CadScanFormat.ply, [120, 80, 60]).units, CadUnits.millimeters);
    expect(guess(CadScanFormat.stl, [20, 5, 5]).units, CadUnits.millimeters);
    expect(guess(CadScanFormat.stl, [2, 1, 1]).units, CadUnits.meters);
    expect(guess(CadScanFormat.las, [900, 900, 50]).units, CadUnits.meters);
  });

  test('a scan becomes a drawing that finds it again when reopened', () async {
    final scan = await openCadScan('My room.obj', obj);
    final d = scanDrawing(
      'My room.obj',
      scan,
      CadScanSetup.guess(CadScanFormat.obj, scan),
    );
    final block = d.blocks['My room']!;
    expect(
      block.scan!.box.$2 - block.scan!.box.$1,
      const CadVec3(3000, 1000, 2000),
    );
    expect(block.entities, hasLength(12));
    expect(scanFileOf(block), 'My room.obj');
    expect(scanFileOf(CadBlock('A')), isNull);

    final file = encodeDxf(d);
    final asked = <String>[];
    final again = parseCadDrawing(
      file,
      loadReference: (name) {
        asked.add(name);
        return name == 'My room.obj' ? obj : null;
      },
    );
    expect(asked.where((n) => n == 'My room.obj'), hasLength(1));
    final found = again.blocks['My room']!.scan!;
    expect(found.triangleCount, 2);
    expect(found.box, block.scan!.box);
    expect(found.origin, block.scan!.origin);

    for (final other in [null, text('hello')]) {
      final without = parseCadDrawing(file, loadReference: (_) => other);
      expect(without.blocks['My room']!.scan, isNull);
      expect(without.blocks['My room']!.entities, hasLength(12));
      expect(
        without.diagnostics.map((d) => d.message),
        contains('scan files not supplied: My room.obj'),
      );
    }
  });

  test('what is no scan', () {
    expect(openCadScan('a.dwg', obj), throwsA(isA<ScanException>()));
  });

  testWidgets('shows, is picked and turns in the 3D view', (t) async {
    final scan = readScan(obj, CadScanFormat.obj);
    final d = scanDrawing(
      'room.obj',
      scan,
      const CadScanSetup(units: CadUnits.meters, yUp: true),
    );
    final controller = CadViewController(d);
    final scene = CadSceneController(controller);
    addTearDown(controller.dispose);
    addTearDown(scene.dispose);
    await t.runAsync(() async {
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: CadSceneView(controller: scene),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await t.pump();
      expect(scene.hasParts, isTrue);
      expect(scene.showsScan, isTrue);
      final at = scene.project(const CadVec3(500, -300, 0));
      final hit = scene.pick(at)!;
      expect((hit.point - const CadVec3(500, -300, 0)).length, lessThan(20));
      expect(scene.entityAt(at, 5), d.modelSpace.single);
      // The box is what a window has to enclose.
      const all = [
        Offset.zero,
        Offset(800, 0),
        Offset(800, 600),
        Offset(0, 600),
      ];
      expect(scene.within(all), [d.modelSpace.single]);
      scene.turn(20, 10);
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await t.pump();
    });
    controller.setLayerVisible('Scan', false);
    expect(scene.showsScan, isFalse);
  });

  test('a scan is added where it belongs', () {
    final scan = CadScan(
      points: Float32List.fromList([10, 10, 0, 14, 10, 0, 14, 12, 3]),
    );
    const setup = CadScanSetup(units: CadUnits.meters, yUp: false);
    CadVec3 at(CadDrawing d, [CadBounds? used]) =>
        scanInsert(d, 'a/b.ply', scan, setup, used: used).$1.position;
    final d = CadDrawing(units: CadUnits.meters);
    expect(at(d), CadVec3.zero);
    expect(at(d, CadBounds()), CadVec3.zero);
    // Over what is there: they share coordinates.
    final over = CadBounds()
      ..add(0, 0)
      ..add(11, 11);
    expect(at(d, over), CadVec3.zero);
    final apart = CadBounds()
      ..add(-5, -5)
      ..add(0, 0);
    final to = at(d, apart);
    expect(to.x + 10, closeTo(0.4, 1e-6));
    expect(to.y + 10, closeTo(-5, 1e-6));

    // In the units of the drawing, which has a layer for them already.
    final (insert, define) = scanInsert(
      CadDrawing(
        layers: {'Scan': const CadLayer('Scan')},
        blocks: {'A_B': CadBlock('A_B', entities: const [])},
      ),
      'a/b.ply',
      scan,
      setup,
    );
    expect(insert.block, 'a_b 2');
    expect(define.layers, isEmpty);
    final (low, high) = define.blocks.single.scan!.box;
    expect((high - low).x, closeTo(4000, 0.01));
  });
}
