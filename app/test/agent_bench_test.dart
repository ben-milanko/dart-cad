// MCP_BENCH=1 fvm flutter test --no-pub test/agent_bench_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/agent/agent_tools.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/viewer_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('MCP on 500 placements of a drilled and rounded plate', (
    t,
  ) async {
    setWindow(t, const Size(1400, 900));
    final shared = SharedTools()..agents.useFreePort();
    await t.pumpWidget(
      DartCadApp(shared: shared, recents: RecentFiles.memory()),
    );
    final tools = shared.agents.tools.all;
    Future<AgentAnswer> call(String name, Map<String, dynamic> args) async {
      AgentAnswer? answer;
      tools
          .singleWhere((x) => x.name == name)
          .call(args)
          .then((a) => answer = a);
      while (answer == null) {
        await t.pump(const Duration(milliseconds: 20));
        if (answer == null) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 1)),
          );
        }
      }
      final a = answer!;
      jsonEncode(a.json);
      expect(a.isError, isFalse, reason: a.json['error']?.toString());
      return a;
    }

    await call('run_command', {'command': '_new'});
    final c = controllerOf(t);
    const box = SolidFeature(
      kind: SolidKind.box,
      sizes: {SolidSize.length: 60, SolidSize.width: 40, SolidSize.height: 15},
    );
    final shape = box.build();
    final rounded = SolidFeature(
      kind: SolidKind.fillet,
      parts: const [box],
      sizes: const {SolidSize.radius: 2},
      edges: [EdgeMark.of(shape, shape.edges.first)],
    );
    final plate = SolidFeature(
      kind: SolidKind.subtraction,
      sizes: const {},
      parts: [
        rounded,
        for (final x in [15.0, 45.0])
          SolidFeature(
            kind: SolidKind.cylinder,
            position: CadVec3(x, 20, -1),
            sizes: const {SolidSize.radius: 5, SolidSize.height: 17},
          ),
      ],
    );
    final block = PartSource.solids([plate]).block('Plate')!;
    debugPrint(
      'Plate: ${block.entities.length} entities, ${block.surfaces.length} surfaces',
    );
    c.session.change(
      c.entities,
      blocks: [block],
      add: [
        for (var i = 0; i < 500; i++)
          CadInsert(
            c.newProps,
            block: block.name,
            position: CadVec3(i % 25 * 80.0, i ~/ 25 * 60.0, 0),
          ),
      ],
    );
    await settle(t);
    Future<void> bench(String what, Future<void> Function() body) async {
      final times = <int>[];
      for (var i = 0; i < 6; i++) {
        final watch = Stopwatch()..start();
        await body();
        times.add(watch.elapsedMicroseconds);
      }
      final warm = times.skip(1).toList()..sort();
      debugPrint('$what cold and five warm (us) $times median ${warm[2]}');
    }

    await bench('list_objects', () async {
      final a = await call('list_objects', {'limit': 500});
      expect((a.json['objects'] as List).length, 500);
    });
    await bench('MOVE', () async {
      c.select(c.entities);
      final a = await call('run_command', {
        'command': 'MOVE',
        'inputs': ['0,0', '1,0'],
      });
      expect(a.json['changed_count'], 500);
    });
    await bench('get_picture', () async {
      final a = await call('get_picture', {
        'direction': 'seiso',
        'box': [0, 0, 2000, 1200],
        'z_range': [0, 15],
      });
      expect(a.picture, isNotEmpty);
    });
    await call('run_command', {'command': '_new'});
    final labels = controllerOf(t);
    labels.session.change(
      labels.entities,
      add: [
        for (var i = 0; i < 500; i++)
          CadText(
            labels.newProps,
            text: 'Plate $i',
            position: CadVec3(i % 25 * 80.0, i ~/ 25 * 60.0, 0),
            height: 6,
          ),
      ],
    );
    await settle(t);
    await bench('list labels', () async {
      final a = await call('list_objects', {'limit': 500});
      expect((a.json['objects'] as List).length, 500);
    });
  }, skip: Platform.environment['MCP_BENCH'] != '1');
}
