// What agents (MCP) can do in the app.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart' show CadDefinitions, XrefContents;
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/agent/agent_access.dart';
import 'package:dartcad/src/agent/agent_tools.dart';
import 'package:dartcad/src/devtools.dart';
import 'package:dartcad/src/notices.dart';
import 'package:dartcad/src/preferences.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/safe_save.dart';
import 'package:dartcad/src/tools.dart';
import 'package:dartcad/src/viewer_page.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

final _desktop = TargetPlatformVariant.only(.linux);

/// The app with a new drawing, and an agent at it.
class _Agent {
  _Agent(this.t, this.access);
  final WidgetTester t;
  final AgentAccess access;

  static Future<_Agent> start(
    WidgetTester t, {
    Preferences? preferences,
  }) async {
    setWindow(t, const Size(1400, 900));
    final shared = SharedTools()..agents.useFreePort();
    await t.pumpWidget(
      DartCadApp(
        recents: RecentFiles.memory(),
        shared: shared,
        preferences: preferences,
      ),
    );
    return _Agent(t, shared.agents);
  }

  CadViewController get c => controllerOf(t);

  /// Calls a tool, with the app going on meanwhile.
  Future<AgentAnswer> answer(
    String tool, [
    Map<String, dynamic> inputs = const {},
  ]) async {
    AgentAnswer? answer;
    access.tools.all
        .singleWhere((x) => x.name == tool)
        .call(inputs)
        .then((a) => answer = a);
    await waitUntil(t, () => answer != null);
    // As it goes over the wire.
    jsonEncode(answer!.json);
    return answer!;
  }

  Future<Map<String, dynamic>> call(
    String tool, [
    Map<String, dynamic> inputs = const {},
  ]) async {
    final a = await answer(tool, inputs);
    return jsonDecode(jsonEncode(a.json)) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> run(String command, [List<String>? inputs]) =>
      call('run_command', {'command': command, 'inputs': ?inputs});
}

void main() {
  group('part geometry', () {
    Future<_Agent> drawing(
      WidgetTester t, {
      bool sheet = false,
      SolidKind kind = SolidKind.box,
    }) async {
      final a = await _Agent.start(t);
      await a.run('_new');
      final part = sheet
          ? PartSource.sheetMetal(
              SheetMetalPart(
                outline: rectangleLoop(0, 0, 80, 50),
                thickness: 2,
              ),
            )
          : PartSource.solids([
              SolidFeature(
                kind: kind,
                sizes: {
                  if (kind == SolidKind.box) ...{
                    SolidSize.length: 60,
                    SolidSize.width: 40,
                  } else
                    SolidSize.radius: 5,
                  SolidSize.height: 15,
                },
              ),
            ]);
      final created = await a.call('change_part', {
        'kind': part.kind,
        'design': jsonDecode(jsonEncode(part.data)),
        'at': [10, 20, 7],
      });
      expect(created['added'].single['z_range'], [7, sheet ? 9 : 22]);
      return a;
    }

    Future<Map> geometry(_Agent a, String type, {int limit = 100}) =>
        a.call('list_geometry', {'object': 1, 'type': type, 'limit': limit});
    Future<Map> use(
      _Agent a,
      String command,
      List ids, [
      List<String> inputs = const [],
    ]) => a.call('run_command', {
      'command': command,
      'geometry': ids,
      'inputs': inputs,
    });

    for (final command in ['FILLETEDGE', 'CHAMFEREDGE', 'PRESSPULL', 'SHELL']) {
      testWidgets('$command by id, atomic refusals, undo and redo', (t) async {
        final a = await drawing(t);
        final before = await a.call('get_state');
        final edges = await geometry(a, 'edge', limit: 2);
        expect(edges['count'], 12);
        expect(edges['next_offset'], 2);
        expect(edges['items'].first['length'], greaterThan(0));
        final edge = edges['items'].first['id'];
        final faces = await geometry(a, 'face');
        expect(faces['count'], 6);
        final top = faces['items'].firstWhere((f) => f['normal'][2] == 1);
        expect(top['position'][2], closeTo(22, 1e-6));
        expect(top['area'], closeTo(2400, 1e-6));
        expect(await a.call('get_state'), before);
        final rev = a.c.session.revision;
        for (final bad in [
          [],
          [edge, 'stale'],
          [edge, edge],
          [edge, top['id']],
          [false],
        ]) {
          expect((await use(a, 'FILLETEDGE', bad))['error'], isNotNull);
        }
        expect(a.c.session.revision, rev);
        final face = !command.endsWith('EDGE');
        final changed = await use(a, command, [
          face ? top['id'] : edge,
        ], face ? ['2'] : []);
        expect(changed['finished'], true, reason: '$changed');
        final after = a.c.session.revision;
        expect(after, isNot(rev));
        expect(
          (await use(a, 'FILLETEDGE', [edge]))['error'],
          contains('list_geometry'),
        );
        await a.run('U');
        expect(a.c.session.revision, rev);
        await a.run('REDO');
        expect(a.c.session.revision, after);
      }, variant: _desktop);
    }

    testWidgets(
      'changing sizes invalidates picks even with the same edge count',
      (t) async {
        final a = await drawing(t);
        final edges = await geometry(a, 'edge');
        final changed = await a.call('change_part', {
          'part': 1,
          'sizes': [
            {'step': '0', 'size': 'height', 'value': 25},
          ],
        });
        expect(changed, isNot(contains('error')), reason: '$changed');
        final next = await geometry(a, 'edge');
        expect(next['count'], edges['count']);
        final old = edges['items'].first['id'];
        expect((await use(a, 'FILLETEDGE', [old]))['error'], contains('stale'));
        final rev = a.c.session.revision;
        final result = await a.call('set_properties', {
          'ids': [1],
          'properties': {
            'material': 'steel',
            'finish': 'matte',
            'density': 7800,
          },
        });
        expect(result['updated'], [1], reason: '$result');
        await a.run('U');
        expect(a.c.session.revision, rev);
        await a.run('REDO');
        expect((await a.call('get_part', {'part': 1}))['density'], 7800);
      },
    );

    testWidgets('SMADDEDGE extends the chosen flange in one edit', (t) async {
      final a = await drawing(t, sheet: true);
      final base = (await geometry(a, 'edge'))['items'].first;
      await use(a, 'SMFLANGE', [base['id']]);
      final rev = a.c.session.revision;
      final part = await a.call('get_part', {'part': 1});
      final step = part['steps'].last['step'];
      final other = (await geometry(a, 'edge'))['items'].firstWhere(
        (e) =>
            !e['used'] &&
            e['step'] == base['step'] &&
            (e['length'] - base['length']).abs() < 1e-6,
      );
      final result = await use(a, 'SMADDEDGE', [other['id']], [step]);
      expect(result['finished'], true, reason: '$result');
      final changed = a.c.session.revision;
      expect(changed, isNot(rev));
      await a.run('U');
      expect(a.c.session.revision, rev);
      await a.run('REDO');
      expect(a.c.session.revision, changed);
    });

    for (final type in ['edge', 'face']) {
      testWidgets('ASSEMBLY fits two parts by $type id', (t) async {
        final a = await drawing(t);
        await a.call('select_objects', {'ids': []});
        final copy = await a.run('COPY', ['#1', '', '0,0', '100,0', '']);
        expect(copy['added'], hasLength(1), reason: '$copy');
        final second = copy['added'].single['id'];
        await a.run('ASSEMBLY');
        final rev = a.c.session.revision;
        final one = (await geometry(a, type))['items'].first['id'];
        final two = (await a.call('list_geometry', {
          'object': second,
          'type': type,
        }))['items'].first['id'];
        expect((await use(a, 'ASSEMBLY', [one, 'stale']))['error'], isNotNull);
        expect(a.c.session.revision, rev);
        final result = await use(a, 'ASSEMBLY', [one, two]);
        expect(result['finished'], true, reason: '$result');
        int fits() => DrawingAssembly.of(a.c.drawing).assembly.mates.length;
        expect(fits(), 1);
        await a.run('U');
        expect(a.c.session.revision, rev);
        expect(fits(), 0);
        await a.run('REDO');
        expect(fits(), 1);
        await t.pumpWidget(const SizedBox());
      }, variant: _desktop);
    }

    testWidgets('3DCLIP takes a face without editing the drawing', (t) async {
      final a = await drawing(t);
      await a.run('SWISO');
      final rev = a.c.session.revision;
      final face = (await geometry(a, 'face'))['items'].first;
      final result = await use(a, '3DCLIP', [face['id']], ['1']);
      expect(result['finished'], true, reason: '$result');
      expect(a.c.lens!.cut, isNotNull);
      expect(a.c.session.revision, rev);
      await t.pumpWidget(const SizedBox());
    }, variant: _desktop);

    testWidgets('round edges identify centre, radius and thread', (t) async {
      final a = await drawing(t, kind: SolidKind.cylinder);
      final edges = await geometry(a, 'edge');
      final arc = edges['items'].firstWhere((e) => e['kind'] == 'arc');
      expect(arc['radius'], 5);
      expect(arc['center'], hasLength(3));
      final answer = await use(a, 'THREAD', [arc['id']]);
      expect(answer['finished'], true, reason: '$answer');
      await a.run('U');
      await a.run('REDO');
      expect(
        (await a.call('get_part', {'part': 1}))['steps'].first['type'],
        'thread',
      );
    });

    testWidgets('sheet metal tools take the edge or owning face', (t) async {
      final a = await drawing(t, sheet: true);
      final rev = a.c.session.revision;
      for (final command in [
        'SMFLANGE',
        'SMHEM',
        'SMJOG',
        'SMBEND',
        'SMHOLE',
      ]) {
        final g = await geometry(a, command == 'SMHOLE' ? 'face' : 'edge');
        final answer = await use(a, command, [g['items'].first['id']]);
        expect(answer['finished'], true, reason: '$command $answer');
        final changed = a.c.session.revision;
        expect(changed, isNot(rev));
        await a.run('U');
        expect(a.c.session.revision, rev);
        await a.run('REDO');
        expect(a.c.session.revision, changed);
        await a.run('U');
      }
    });
  });

  testWidgets('multi-object properties validate before one replacement', (
    t,
  ) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    await a.run('CIRCLE', ['0,0', '5']);
    await a.run('TEXT', ['0,10', '3', '0', 'A', '']);
    Future<Map> set(List ids, Map<String, dynamic> p) =>
        a.call('set_properties', {'ids': ids, 'properties': p});
    final changed = await set(
      [1, 2],
      {'color': 2, 'lineweight': 35, 'linetype': 'Continuous'},
    );
    expect(changed['changed'], hasLength(2), reason: '$changed');
    await a.run('U');
    expect(a.c.entities.every((e) => e.props.color == CadColor.byLayer), true);
    await a.run('REDO');
    expect(a.c.entities.every((e) => e.props.lineweight == 35), true);
    await set([2], {'height': 6, 'rotation': 90, 'text': 'B'});
    expect((a.c.entities.last as CadText).height, 6);
    await a.run('U');
    expect((a.c.entities.last as CadText).text, 'A');
    await a.run('REDO');
    expect((a.c.entities.last as CadText).text, 'B');
    final beforeFont = a.c.session.revision;
    final font = await set([2], {'font': 'Example Sans'});
    expect(font['updated'], [2], reason: '$font');
    final afterFont = a.c.session.revision;
    expect(afterFont, isNot(beforeFont));
    await a.run('U');
    expect(a.c.session.revision, beforeFont);
    await a.run('REDO');
    expect(a.c.session.revision, afterFont);
    final rev = a.c.session.revision;
    for (final ids in [
      [],
      [1, 999],
      [1, 2],
      ['1'],
      [1, 1],
    ]) {
      expect((await set(ids, {'radius': 10}))['error'], isNotNull);
    }
    for (final bad in [0, -1, 1e100, double.nan, '5']) {
      expect((await set([1], {'radius': bad}))['error'], isNotNull);
    }
    expect(a.c.session.revision, rev);
    await a.call('change_layer', {'name': '0', 'locked': true});
    expect((await set([1], {'radius': 10}))['error'], contains('locked'));
    expect((a.c.entities.first as CadCircle).radius, 5);
  });

  testWidgets('layer properties, rename and current are one edit', (t) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    Future<Map> layer(Map<String, dynamic> p) => a.call('change_layer', p);
    final made = await layer({
      'name': 'Cut',
      'create': true,
      'color': '#123456',
      'lineweight': 25,
      'plot': false,
    });
    expect(made['layer']['color'], '#123456');
    expect(a.c.currentLayer, 'Cut');
    await a.run('U');
    expect(a.c.drawing.layer('Cut'), isNull);
    await a.run('REDO');
    expect(a.c.currentLayer, 'Cut');
    await a.run('CIRCLE', ['0,0', '5']);
    final renamed = await layer({
      'name': 'cut',
      'rename': 'Edge',
      'color': 3,
      'locked': true,
    });
    expect(renamed['layer']['locked'], true);
    expect(a.c.entities.single.props.layer, 'Edge');
    await a.run('U');
    expect(a.c.entities.single.props.layer, 'Cut');
    await a.run('REDO');
    expect(a.c.currentLayer, 'Edge');
    final layers = (await a.call('get_state'))['drawing']['layers'] as List;
    expect(
      layers,
      contains(
        allOf(
          containsPair('color', 3),
          containsPair('plot', false),
          containsPair('lineweight', 25),
        ),
      ),
    );
    final rev = a.c.session.revision;
    for (final p in <Map<String, dynamic>>[
      {'name': '0', 'rename': 'bad'},
      {'name': 'Edge', 'rename': '0'},
      {'name': 'edge', 'create': true},
      {'name': 'Edge', 'frozen': true},
      {'name': 'bad|name', 'create': true},
      {'name': 'Edge', 'on': 'yes'},
      {'name': 'Edge', 'lineweight': 999},
      {'name': 'Edge', 'color': 256},
    ]) {
      expect((await layer(p))['error'], isNotNull, reason: '$p');
    }
    expect(a.c.session.revision, rev);
    await layer({'name': '0', 'current': true});
    expect(a.c.currentLayer, '0');
    await a.run('U');
    expect(a.c.currentLayer, 'Edge');
    await a.run('REDO');
    expect(a.c.currentLayer, '0');
    await layer({'name': 'Edge', 'frozen': true, 'locked': false});
    expect(a.c.isLayerFrozen('Edge'), true);
    await a.run('U');
    expect(a.c.isLayerFrozen('Edge'), false);
    await a.run('REDO');
    expect(a.c.isLayerFrozen('Edge'), true);
  });

  testWidgets('text has a measured cap box alongside the pick bounds', (
    t,
  ) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    await a.run('TEXT', ['0,27', '6', '0', 'LABEL', '']);
    final e = (await a.call('list_objects'))['objects'].single;
    expect(e['bounds'][1], closeTo(16.98, 0.01));
    expect(e['text_bounds'], [0, 27, greaterThan(0), 33]);
    a.c.session.markSaved();
    final before = await a.call('get_state');
    final label = await a.answer('get_picture', {
      'direction': 'top',
      'box': [-10, 0, 80, 50],
    });
    final blank = await a.answer('get_picture', {
      'direction': 'top',
      'box': [500, 0, 590, 50],
    });
    expect(label.picture, isNotEmpty, reason: '${label.json}');
    expect(label.picture, isNot(orderedEquals(blank.picture!)));
    expect(await a.call('get_state'), before);
    expect(a.c.session.dirty, isFalse);
    await a.run('MOVE', ['#1', '', '0,0', '510,0']);
    final moved = await a.answer('get_picture', {
      'direction': 'top',
      'box': [500, 0, 590, 50],
    });
    expect(moved.picture, isNotEmpty);
    expect(moved.picture, isNot(orderedEquals(blank.picture!)));
  });

  testWidgets('placement heights use each elevation and scale in the page', (
    t,
  ) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    final c = a.c;
    c.session.change(
      c.entities,
      blocks: [
        CadBlock(
          'Part',
          basePoint: const CadVec3(0, 0, 2),
          entities: [
            CadLine(
              c.newProps,
              start: const CadVec3(0, 0, 3),
              end: const CadVec3(2, 3, 8),
            ),
          ],
        ),
      ],
      add: [
        for (final (z, sz) in [
          (1.0, 1.0),
          (10.0, 1.0),
          (6.0, -2.0),
          (5.0, -2.0),
        ])
          CadInsert(
            c.newProps,
            block: 'Part',
            position: CadVec3(0, 0, z),
            scale: CadVec3(1, 1, sz),
          ),
      ],
    );
    final list = await a.call('list_objects');
    expect(
      [for (final e in list['objects']) e['z_range']],
      [
        [2, 7],
        [11, 16],
        [-6, 4],
        [-7, 3],
      ],
    );
  });

  testWidgets('insert heights and read-only block coordinates', (t) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    final c = a.c;
    c.session.change(
      c.entities,
      add: [
        CadInsert(
          c.newProps,
          block: 'Shape',
          position: const CadVec3(7, 8, 10),
          scale: const CadVec3(1, 1, -2),
        ),
      ],
      blocks: [
        CadBlock(
          'Shape',
          entities: [
            CadLine(
              c.newProps,
              start: const CadVec3(1, 2, 3),
              end: const CadVec3(5, 6, 8),
            ),
          ],
        ),
      ],
    );
    await settle(t);
    final e = (await a.call('list_objects'))['objects'].single;
    expect(e['z_range'], [-6, 4]);
    expect(e['bounds'], hasLength(4));
    await a.call('select_objects', {
      'ids': [e['id']],
    });
    final before = await a.call('get_state');
    final block = await a.call('list_objects', {'block': 'shape'});
    final child = block['objects'].single;
    expect(child['z_range'], [3, 8]);
    expect(child['read_only'], true);
    expect(child['bounds'], [1, 2, 5, 6]);
    final id = child['id'];
    expect(
      (await a.call('select_objects', {
        'ids': [id],
      }))['error'],
      contains('read-only'),
    );
    expect((await a.call('get_state')), before);
    expect(
      (await a.call('select_objects', {
        'ids': [1, 1.5],
      }))['error'],
      contains('integer'),
    );
    expect((await a.run('ERASE', ['#1', '#999']))['error'], contains('999'));
    expect((await a.run('ERASE', ['#$id']))['error'], contains('read-only'));
    expect((await a.call('get_state')), before);
    expect((await a.run('MOVE', ['#$id']))['error'], contains('read-only'));
  });

  testWidgets('an initial text prompt accepts a literal object-like name', (
    t,
  ) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    final tag = await a.run('ATTDEF', ['#12']);
    expect(tag, isNot(contains('error')), reason: '$tag');
    expect(tag['running']['wants'], a.c.strings.promptAttributeQuestion);
    await a.call('cancel_command');
    await a.run('CIRCLE', ['0,0', '5']);
    await a.call('select_objects', {
      'ids': [1],
    });
    final block = await a.run('B', ['#12', '0,0']);
    expect(block, isNot(contains('error')), reason: '$block');
    expect(a.c.drawing.block('#12'), isNotNull);
  });

  testWidgets('default fields and large selections stay compact', (t) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    await a.call('change_layer', {
      'create': true,
      'name': 'Points',
      'current': false,
    });
    final c = a.c;
    c.session.change(
      c.entities,
      add: [
        for (var i = 0; i < 80; i++)
          CadPoint(c.newProps, position: CadVec3(i.toDouble(), 0)),
      ],
    );
    c.select(c.entities);
    final state = await a.call('get_state');
    final layers = state['drawing']['layers'] as List;
    expect(layers.singleWhere((l) => l['name'] == 'Points'), {
      'name': 'Points',
    });
    final points = await a.call('list_objects', {'limit': 1});
    expect(points['objects'].single, isNot(contains('lineweight')));
    final result = await a.run('SCALE');
    expect(result['selection_count'], 80);
    expect(result['selection'].length, lessThanOrEqualTo(20));
    expect((await a.call('list_objects', {'selected': true}))['count'], 80);
  });

  testWidgets('ARRAY preselection and SCALE selection prompts', (t) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    await a.run('CIRCLE', ['0,0', '5']);
    final array = await a.run('ARRAY', ['#1', '', '2', '3', '20', '20']);
    expect(array['selection'], [1], reason: '$array');
    final skipped = await a.run('SCALE', ['#1']);
    expect(skipped['error'], contains('already selected'));
    expect(skipped['running']['wants'], isNotEmpty);
    await a.call('cancel_command');
    await a.call('select_objects', {'ids': []});
    final waiting = await a.run('SCALE', ['#1', '2']);
    expect(waiting['error'], contains('Enter'));
    expect(waiting['running']['finish'], contains('""'));
    expect((await a.run('', ['', '0,0', '2']))['finished'], true);
  });

  testWidgets('describes immediate solids and explains how TEXT ends', (
    t,
  ) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    final commands = (await a.call('list_commands'))['commands'] as List;
    expect([
      for (final c in commands)
        if (c['does'] == c['command']) c['command'],
    ], isEmpty);
    for (final command in [
      'BOX',
      'WEDGE',
      'CYLINDER',
      'CONE',
      'SPHERE',
      'TORUS',
    ]) {
      expect(
        commands.singleWhere((c) => c['command'] == command)['does'],
        contains('3D'),
      );
    }
    final text = await a.run('TEXT', ['0,27', '6', '0', 'LABEL']);
    expect(text['running']['finish'], contains('another line'));
    expect((await a.run('', ['']))['finished'], true);
    final made = await a.run('BOX', ['1,2']);
    expect(made['error'], contains('60'));
  }, variant: _desktop);

  testWidgets('an agent reads the developer tools', (t) async {
    final a = await _Agent.start(t);
    await t.tap(find.text('New drawing'));
    await settle(t);
    DevTools.instance
      ..clearLog()
      ..add('something odd', isError: true);
    await a.run('LINE', ['0,0', '5,5', '']);
    final all = await a.call('get_devtools');
    expect(all['Open drawing']['Objects'], '1');
    expect(all['App']['Build'], 'debug');
    expect('${all['log']}', contains('Agent: run_command'));
    final errors = await a.call('get_devtools', {
      'errors_only': true,
      'find': 'odd',
    });
    expect(errors['log'], [contains('something odd')]);
  }, variant: _desktop);

  testWidgets('draws, reads back, edits and undoes', (t) async {
    final a = await _Agent.start(t);
    expect((await a.run('LINE'))['error'], contains('_new'));
    final opened = await a.run('_new');
    expect(opened['now_on_screen'], 'Untitled');

    final drawn = await a.run('LINE', ['0,0', '100,0', '@0,50', '']);
    expect(drawn['finished'], true);
    expect(drawn, isNot(contains('error')));
    final [first, second] = drawn['added'] as List;
    expect(first, containsPair('kind', 'line'));
    expect(first, containsPair('length', 100));
    expect(second, containsPair('end', [100, 50]));
    expect(second, containsPair('bounds', [100, 0, 100, 50]));

    // Keeps its id through an edit and through undo.
    final id = second['id'];
    await a.call('select_objects', {
      'ids': [id],
    });
    final moved = await a.run('MOVE', ['0,0', '10,0']);
    expect(moved, isNot(contains('added')));
    expect(moved['changed'], [
      allOf(containsPair('id', id), containsPair('end', [110, 50])),
    ]);
    final undone = await a.run('U');
    expect(undone['changed'], [
      allOf(containsPair('id', id), containsPair('end', [100, 50])),
    ]);
    final list = await a.call('list_objects', {'kind': 'line', 'limit': 1});
    expect(list['count'], 2);
    expect(list['next_offset'], 1);
  });

  testWidgets('reads notices', (t) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    notify(t.element(find.byType(ViewerPage)), 'One font is missing');
    await t.pump();
    expect((await a.call('get_state'))['notices'], ['One font is missing']);
    await t.pumpWidget(const SizedBox());
  }, variant: _desktop);

  testWidgets('goes on with a command, and says what it wants', (t) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    final asked = await a.run('CIRCLE', ['5,5']);
    expect(asked['running'], containsPair('command', 'CIRCLE'));
    expect(asked['running']['wants'], isNotEmpty);
    expect(asked['running']['options'], isNotEmpty);

    final wrong = await a.answer('run_command', {
      'inputs': ['banana', '3'],
    });
    expect(wrong.isError, isTrue);
    expect(wrong.json['error'], contains('banana'));
    expect(wrong.json['at_input'], 1);
    // It still runs.
    final done = await a.call('run_command', {
      'inputs': ['3'],
    });
    expect(done['added'], [containsPair('radius', 3)]);
    expect((await a.call('run_command'))['error'], contains('No command'));

    await a.run('LINE', ['0,0']);
    expect((await a.call('cancel_command'))['cancelled'], 'LINE');
    expect(a.c.command, isNull);
    expect((await a.run('NONSENSE'))['error'], contains('NONSENSE'));
    final long = await a.run('POINT', ['1,1', '2,2']);
    expect(long['added'], isNotEmpty);
  });

  testWidgets('knows what is in other files shown here', (t) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    final part = PartSource.solids([
      SolidFeature(
        kind: SolidKind.box,
        sizes: {
          for (final s in [SolidSize.length, SolidSize.width, SolidSize.height])
            s: 10,
        },
      ),
    ]);
    final b = part.block('BOX')!;
    CadInsert at(String name) =>
        CadInsert(const CadEntityProps(), block: name, position: CadVec3.zero);
    a.c.attachXref(
      CadBlock('FRAME', isXref: true, xrefPath: 'frame.dxf'),
      XrefContents(
        [at('FRAME|BOX')],
        CadDefinitions(
          layers: const [CadLayer('FRAME|CUT', fromXref: true)],
          blocks: [
            CadBlock(
              'FRAME|BOX',
              entities: b.entities,
              source: b.source,
              fromXref: true,
            ),
          ],
        ),
      ),
      at('FRAME'),
    );
    final state = await a.call('get_state');
    expect(state['drawing']['references'], [
      {'name': 'FRAME', 'file': 'frame.dxf'},
    ]);
    expect(state['drawing']['blocks'], isEmpty);
    final refused = await a.call('change_layer', {
      'name': 'FRAME|CUT',
      'rename': 'Cut',
    });
    expect(refused['error'], contains('reference'));
    final local = await a.call('change_layer', {
      'name': 'FRAME|CUT',
      'color': 4,
    });
    expect(local['layer']['color'], 4);
    expect(a.c.drawing.layer('FRAME|CUT')!.fromXref, false);
    await a.run('U');
    expect(a.c.drawing.layer('FRAME|CUT')!.fromXref, true);
    // The panel offers every defined layer for these two operations.
    await a.call('change_layer', {'name': 'FRAME|CUT', 'current': true});
    expect(a.c.currentLayer, 'FRAME|CUT');
    expect(a.c.drawing.layer('FRAME|CUT')!.fromXref, true);
    await a.run('U');
    final id = (await a.call('list_objects'))['objects'].single['id'];
    final moved = await a.call('set_properties', {
      'ids': [id],
      'properties': {'layer': 'FRAME|CUT'},
    });
    expect(a.c.entities.single.props.layer, 'FRAME|CUT', reason: '$moved');
    await a.run('U');
    final parts = await a.call('get_part');
    expect(parts['parts'], [containsPair('in_reference', 'FRAME')]);
    final no = await a.answer('change_part', {'part': part.id, 'name': 'New'});
    expect(no.json['error'], contains('Open that file'));
    await a.call('select_objects', {
      'ids': [id],
    });
    final gone = await a.run('-XREF', ['D']);
    expect(gone, isNot(contains('error')), reason: '$gone');
    expect(a.c.entities, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('names objects to a command by id', (t) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    final box = await a.run('RECTANG', ['0,0', '40,20']);
    final id = box['added'][0]['id'];
    expect(box['added'][0], containsPair('area', 800));
    final solid = await a.run('EXTRUDE', ['#$id', '', '5']);
    expect(solid, isNot(contains('error')), reason: '$solid');
    final part = (solid['added'] as List).singleWhere(
      (e) => e['kind'] == 'insert',
    );
    expect(part['part'], containsPair('kind', 'solids'));
    expect((await a.run('ERASE', ['#999']))['error'], contains('999'));

    // With a view of it, which is drawn again when it moves.
    await a.call('cancel_command');
    final view = await a.run('VIEWBASE', ['', '0,-100', '']);
    expect(view, isNot(contains('error')), reason: '$view');
    for (final (command, x) in [('MOVE', 10), ('U', 0), ('REDO', 10)]) {
      if (command == 'MOVE') {
        await a.call('select_objects', {
          'ids': [part['id']],
        });
      }
      final moved = await a.run(command, [
        if (command == 'MOVE') ...['0,0', '10,0'],
      ]);
      expect(moved, isNot(contains('added')), reason: command);
      expect(moved['changed'], [
        allOf(containsPair('id', part['id']), containsPair('position', [x, 0])),
      ]);
    }

    await a.call('cancel_command');
    final far = await a.run('LINE', ['100,0', '100,50', '']);
    final near = await a.run('LINE', ['90,25', '80,25', '']);
    final trimmed = await a.run('EXTEND', ['#${near['added'][0]['id']}']);
    expect(far['added'], hasLength(1));
    expect(trimmed, isNot(contains('error')), reason: '$trimmed');
  });

  testWidgets('sees the drawing, its layers and what is open', (t) async {
    final a = await _Agent.start(t);
    expect((await a.call('get_state'))['tabs'], isEmpty);
    await a.run('_new');
    await a.run('CIRCLE', ['0,0', '10']);
    final state = await a.call('get_state');
    expect(state['tabs'], [
      {
        'number': 1,
        'title': 'Untitled',
        'on_screen': true,
        'unsaved_changes': true,
      },
    ]);
    expect(state['drawing'], containsPair('units', 'millimeters'));
    expect(state['drawing'], containsPair('objects', 1));
    expect(state['command_line'], isNotEmpty);
    await a.run('SWISO');
    expect((await a.call('get_state'))['view_3d'], isNotNull);
    final scene = a.access.window!.shownTab!.scene!;
    final camera = scene.camera;
    final iso = await a.answer('get_picture', {
      'box': [-20, -20, 20, 20],
      'z_range': [0, 5],
      'direction': 'seiso',
    });
    expect(iso.picture, isNotEmpty, reason: '${iso.json}');
    final empty = await a.answer('get_picture', {
      'box': [500, 500, 540, 540],
      'z_range': [0, 5],
      'direction': 'seiso',
    });
    expect(empty.picture, isNotEmpty);
    expect(iso.picture, isNot(orderedEquals(empty.picture!)));
    expect(scene.camera, same(camera));
    await a.run('PLAN');
    await a.call('select_objects', {
      'ids': [1],
    });
    final c = a.c;
    final before = (
      c.center,
      c.scale,
      c.space,
      c.session.revision,
      c.selection.single,
    );
    final picture = await a.answer('get_picture', {
      'box': [5, 6, 20, 30],
    });
    expect(picture.picture!.sublist(1, 4), 'PNG'.codeUnits);
    final framed = await a.answer('get_picture', {
      'of': 'window',
      'box': [0, 0, 20, 20],
    });
    expect(framed.json['warning'], contains('screen points'));
    for (final name in ['get_picture', 'use_pointer']) {
      final description = a.access.tools.all
          .singleWhere((t) => t.name == name)
          .description;
      expect(description, contains('plain window picture'));
    }
    expect(
      (await a.answer('get_picture', {'of': 'window'})).json,
      isNot(contains('warning')),
    );
    expect(framed.json['width'], closeTo(1568, 1), reason: '${framed.json}');
    expect((
      c.center,
      c.scale,
      c.space,
      c.session.revision,
      c.selection.single,
    ), before);
    for (final box in [
      [0, 0, 0, 1],
      [0, 0, double.nan, 1],
      [0, 0, 1e100, 1],
    ]) {
      expect((await a.answer('get_picture', {'box': box})).isError, true);
    }

    // A dialog is in the way until it is closed.
    final dialog = await a.run('DIMSTYLE');
    expect(dialog, contains('open_over_the_drawing'));
    expect((await a.run('LINE'))['error'], contains('dialog'));
    final window = await a.answer('get_picture', {'of': 'window'});
    expect(window.json['width'], closeTo(1568, 1));

    expect((await a.call('show_drawing', {'tab': 4}))['error'], isNotNull);
  });

  testWidgets('every command is there for agents', (t) async {
    final a = await _Agent.start(t);
    await a.run('_new');
    final c = a.c;
    final listed = (await a.call('list_commands'))['commands'] as List;
    final names = {
      for (final x in listed) ...[x['command'], x['short']],
    };
    expect(names, containsAll(tools.keys));
    expect(names, containsAll(c.hostCommands.keys));
    // What the command line knows is in a switch, so it is read from there.
    final source = File('../packages/dart_cad_viewer/lib/src/cad_commands.dart')
        .readAsStringSync();
    final start = source.indexOf('CadCommand? commandFor(');
    final known = RegExp(
      r"'([A-Z0-9-]+)'",
    ).allMatches(source.substring(start, source.indexOf('_ => null', start)));
    expect(known.length, greaterThan(150));
    // Other names of a command that is listed.
    final kinds = {
      for (final n in names.whereType<String>())
        if (commandFor(n, c) case final cmd?) (cmd.runtimeType, cmd.name),
    };
    for (final m in known) {
      final cmd = commandFor(m[1]!, c)!;
      expect(
        kinds,
        contains((cmd.runtimeType, cmd.name)),
        reason: '${m[1]} is in neither tools.dart nor commandHelp',
      );
    }
    for (final x in listed) {
      expect(x['name'], isNotEmpty);
    }
    final flange = await a.call('list_commands', {'find': 'flange'});
    expect([
      for (final x in flange['commands']) x['command'],
    ], contains('SMFLANGE'));
  });

  testWidgets('every command of the ribbon runs for agents', (t) async {
    // These would open a window of the system's.
    const system = {
      '_open', '_save', '_saveDxf', '_fonts', 'PDFIMPORT', 'PHOTOTRACE', //
      'PAPERTRACE',
    };
    for (final command in tools.keys.where((k) => !system.contains(k))) {
      final a = await _Agent.start(t, preferences: Preferences.memory());
      await a.run('_new');
      final answer = await a.run(command);
      if (command == '_saveDwg') {
        expect(answer['waiting_for_the_person'], contains('DWG'));
        await t.tap(find.text('Cancel'));
        await drain(t);
      }
      final error = answer['error'] as String?;
      expect(
        error,
        anyOf(isNull, contains("can't be used now")),
        reason: '$command: $answer',
      );
      await t.pumpWidget(const SizedBox());
      await settle(t);
      expect(t.takeException(), isNull, reason: command);
    }
  }, variant: _desktop);

  group('parts', () {
    Map<String, Object?> design() => PartSource.sheetHistory(
      SheetHistory.of(
        SheetMetalPart(
          outline: rectangleLoop(0, 0, 100, 60),
          thickness: 2,
          flanges: const [SheetFlange(edge: 2, length: 20, angle: math.pi / 2)],
        ),
      ),
    ).data;

    testWidgets('makes, reads and changes sheet metal', (t) async {
      final a = await _Agent.start(t);
      await a.run('_new');
      final made = await a.call('change_part', {
        'design': jsonDecode(jsonEncode(design())),
        'name': 'Bracket',
        'at': [0, 0],
      });
      expect(made['name'], 'Bracket');
      expect(made['added'], [containsPair('kind', 'insert')]);
      final [_, flange] = made['steps'] as List;
      expect(flange['type'], 'flange');
      expect(flange['sizes'], containsPair('length', 20));
      expect(flange['sizes'], containsPair('angle', 90));

      final object = (made['added'] as List).single['id'];
      final changed = await a.call('change_part', {
        'part': object,
        'named_sizes': {'height': 30},
        'sizes': [
          {'step': flange['step'], 'size': 'length', 'value': 'height + 5'},
          {'step': '0', 'size': 'thickness', 'value': 3},
        ],
      });
      expect(changed, isNot(contains('error')));
      final read = await a.call('get_part', {'part': 'bracket'});
      expect(read['steps'][1]['sizes'], containsPair('length', 35));
      expect(read['steps'][1]['formulas'], {'length': 'height + 5'});
      expect(read['steps'][0]['sizes'], containsPair('thickness', 3));
      expect(read['named_sizes'], [
        {'name': 'height', 'formula': '30', 'value': 30},
      ]);

      // By its name alone the formula follows.
      final named = await a.call('change_part', {
        'part': made['part'],
        'named_sizes': {'height': 40},
      });
      expect(named['steps'][1]['sizes'], containsPair('length', 45));

      // A material that is known brings the rest.
      final steel = await a.call('change_part', {
        'part': made['part'],
        'material': 'Stainless steel',
      });
      expect(steel['density'], 7.9);
      expect(steel['finish'], 'brushed');
      final own = await a.call('change_part', {
        'part': made['part'],
        'material': 'Hardox',
        'density': 7.8,
        'finish': 'matte',
      });
      expect(own['material'], 'Hardox');
      expect(own['density'], 7.8);
      expect(own['finish'], 'matte');

      // What can't be changes nothing.
      for (final (inputs, why) in [
        (
          [
            {'step': '9', 'size': 'length', 'value': 1},
          ],
          'no step 9',
        ),
        (
          [
            {'step': '1', 'size': 'girth', 'value': 1},
          ],
          'It has: length',
        ),
        (
          [
            {'step': '0', 'size': 'thickness', 'value': 1},
            {'step': '1', 'size': 'length', 'value': 'nothing * 2'},
          ],
          'nothing',
        ),
      ]) {
        final no = await a.answer('change_part', {
          'part': object,
          'sizes': inputs,
        });
        expect(no.json['error'], contains(why));
      }
      expect(await a.call('get_part', {'part': object}), {
        for (final MapEntry(:key, :value) in own.entries)
          if (key != 'notices') key: value,
      });

      // Each change is one step to undo.
      await a.run('U');
      await a.run('U');
      await a.run('U');
      await a.run('U');
      final undone = await a.call('get_part', {'part': object});
      expect(undone['steps'][1]['sizes'], containsPair('length', 20));
      expect((await a.call('get_part'))['parts'], [
        allOf(
          containsPair('name', 'Bracket'),
          containsPair('objects', [object]),
        ),
      ]);
      await t.pumpWidget(const SizedBox());
    }, variant: _desktop);

    testWidgets('changes a solid of another program', (t) async {
      final a = await _Agent.start(t);
      await a.run('_new');
      final part = PartSource.sheetMetal(
        SheetMetalPart(outline: rectangleLoop(0, 0, 100, 60), thickness: 2),
      );
      a.c.session.change(
        a.c.entities,
        add: [CadInsert(a.c.newProps, block: 'SOLID', position: CadVec3.zero)],
        blocks: [
          CadBlock(
            'SOLID',
            readSurfaces: () {
              final m = part.mesh()!;
              return [
                for (final face in m.faces.toSet())
                  CadSurface(
                    const CadEntityProps(),
                    points: m.points,
                    faces: [
                      for (var i = 0; i < m.triangleCount; i++)
                        if (m.faces[i] == face)
                          m.triangles.sublist(i * 3, i * 3 + 3),
                    ],
                  ),
              ];
            },
          ),
        ],
        label: 'Solid',
      );
      await settle(t);
      final read = await a.call('get_part', {'part': 1});
      expect('$read', contains('made_in_another_program'));
      final changed = await a.call('change_part', {
        'part': 1,
        'sizes': [
          {'step': '0', 'size': 'thickness', 'value': 3},
        ],
      });
      expect(changed, isNot(contains('error')));
      final now = await a.call('get_part', {'part': 1});
      expect(now, isNot(contains('made_in_another_program')));
      expect('${now['steps']}', contains('thickness: 3'));
      await t.pumpWidget(const SizedBox());
    }, variant: _desktop);

    testWidgets('gives a chamfer a second distance or an angle', (t) async {
      final a = await _Agent.start(t);
      await a.run('_new');
      const block = SolidFeature(
        kind: SolidKind.box,
        sizes: {
          SolidSize.length: 60,
          SolidSize.width: 40,
          SolidSize.height: 20,
        },
      );
      final solid = block.build();
      final made = await a.call('change_part', {
        'kind': 'solids',
        'design': jsonDecode(
          jsonEncode(
            PartSource.solids([
              SolidFeature(
                kind: SolidKind.chamfer,
                sizes: const {SolidSize.distance: 2},
                parts: const [block],
                edges: [EdgeMark.of(solid, solid.edges.first)],
              ),
            ]).data,
          ),
        ),
      });
      Future<Map<String, dynamic>> set(String size, num value) async {
        final changed = await a.call('change_part', {
          'part': made['part'],
          'sizes': [
            {'step': '0', 'size': size, 'value': value},
          ],
        });
        return (changed['steps'] as List).first['sizes']
            as Map<String, dynamic>;
      }

      expect(await set('secondDistance', 5), containsPair('distance', 2));
      final angled = await set('angle', 30);
      expect(angled, containsPair('angle', 30));
      expect(angled, isNot(contains('secondDistance')));
      final no = await a.answer('change_part', {
        'part': made['part'],
        'sizes': [
          {'step': '0', 'size': 'taper', 'value': 1},
        ],
      });
      expect(no.json['error'], contains('secondDistance'));
      await t.pumpWidget(const SizedBox());
    }, variant: _desktop);

    testWidgets('changes solids', (t) async {
      final a = await _Agent.start(t);
      await a.run('_new');
      final data = PartSource.solids(const [
        SolidFeature(
          kind: SolidKind.box,
          sizes: {
            SolidSize.length: 60,
            SolidSize.width: 40,
            SolidSize.height: 20,
          },
        ),
      ]).data;
      final made = await a.call('change_part', {
        'kind': 'solids',
        'design': jsonDecode(jsonEncode(data)),
      });
      final changed = await a.call('change_part', {
        'part': made['part'],
        'sizes': [
          {'step': '0', 'size': 'height', 'value': 25},
          {'step': '0', 'size': 'rotationZ', 'value': 90},
        ],
      });
      expect(changed['steps'].single['sizes'], containsPair('height', 25));
      expect(changed['steps'].single['sizes'], containsPair('rotationZ', 90));
      final whole = await a.call('get_part', {
        'part': made['part'],
        'design': true,
      });
      expect(whole['design'], contains('solids'));
      final broken = await a.answer('change_part', {
        'part': made['part'],
        'design': {'solids': 'none'},
      });
      expect(broken.json['error'], contains('Nothing was changed'));
      await t.pumpWidget(const SizedBox());
    }, variant: _desktop);
  });

  group('screen', () {
    List<Map<String, dynamic>> controls(Map<String, dynamic> answer) => [
      for (final c
          in (answer['controls'] ?? answer['new_on_screen'] ?? const [])
              as List)
        c as Map<String, dynamic>,
    ];

    testWidgets('changes a property in the panel', (t) async {
      final a = await _Agent.start(t);
      await a.run('_new');
      await a.run('CIRCLE', ['0,0', '10']);
      await a.call('select_objects', {
        'ids': [1],
      });
      final [radius] = controls(
        await a.call('list_controls', {'find': 'radius'}),
      );
      expect(radius, containsPair('kind', 'field'));
      expect(radius, containsPair('value', '10'));
      final set = await a.call('use_control', {
        'control': 'Radius',
        'value': '25',
        'enter': true,
      });
      expect(set, isNot(contains('error')));
      expect(set['changed'], [containsPair('radius', 25)]);
      await t.pumpWidget(const SizedBox());
    }, variant: _desktop);

    testWidgets('opens a dialog, fills it in and closes it', (t) async {
      final a = await _Agent.start(t);
      await a.run('_new');
      final opened = await a.run('DIMSTYLE');
      expect(opened['open_over_the_drawing'], isNotNull);
      expect((await a.run('LINE'))['error'], contains('use_control'));
      final there = controls(await a.call('list_controls'));
      expect(there.map((c) => c['label']), contains('Cancel'));
      final shut = await a.call('use_control', {'control': 'Cancel'});
      expect(shut, isNot(contains('open_over_the_drawing')));
      expect(shut['gone_from_screen'], greaterThan(3));
      await t.pumpWidget(const SizedBox());
    }, variant: _desktop);

    testWidgets('draws with the pointer, and undoes with a key', (t) async {
      final a = await _Agent.start(t);
      await a.run('_new');
      await a.run('CIRCLE');
      await a.call('use_pointer', {
        'at': [600, 500],
      });
      final drawn = await a.call('use_pointer', {
        'at': [700, 500],
      });
      expect(drawn['added'], [containsPair('kind', 'circle')]);
      final keys = await a.call('press_key', {'key': 'ctrl+z'});
      expect(keys['removed'], hasLength(1));
      expect(
        (await a.answer('press_key', {'key': 'ctrl+nothing'})).isError,
        true,
      );
      await t.pumpWidget(const SizedBox());
    }, variant: _desktop);

    testWidgets("can't answer for the person", (t) async {
      final a = await _Agent.start(t);
      await a.run('_new');
      await a.run('CIRCLE', ['0,0', '10']);
      final asked = await a.call('press_key', {'key': 'ctrl+w'});
      expect(asked['waiting_for_the_person'], contains('discard'));
      final there = controls(await a.call('list_controls'));
      final discard = there.firstWhere((c) => c['label'] == "Don't save");
      for (final (tool, inputs) in [
        ('use_control', {'control': discard['id']}),
        (
          'use_pointer',
          {
            'at': [
              ((discard['box'][0] as int) + (discard['box'][2] as int)) / 2,
              ((discard['box'][1] as int) + (discard['box'][3] as int)) / 2,
            ],
          },
        ),
        ('press_key', {'key': 'enter'}),
        ('run_command', {'command': '_new'}),
      ]) {
        final no = await a.answer(tool, inputs);
        expect(no.isError, true, reason: tool);
        expect(no.json['error'], contains('only they can'), reason: tool);
      }
      expect(find.text("Don't save"), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect((await a.call('get_state'))['drawing']['objects'], 1);
      await t.pumpWidget(const SizedBox());
    }, variant: _desktop);
  });

  group('files', () {
    late Directory dir;
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    void folder(Future<Object?>? Function(MethodCall)? answer) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(pathProvider, answer);
    setUp(() {
      dir = Directory.systemTemp.createTempSync('agent');
      folder((_) async => dir.path);
    });
    tearDown(() {
      folder(null);
      SafeSaver.mayReplace = null;
      dir.deleteSync(recursive: true);
    });

    testWidgets('asks the person before an agent replaces one', (t) async {
      final path = '${dir.path}/a.dxf';
      final original = encodeDxf(
        CadDrawing(layers: {'0': const CadLayer('0')})
          ..modelSpace.add(line(0, 0, 10, 0)),
      );
      File(path).writeAsBytesSync(original);
      setWindow(t, const Size(1400, 900));
      final shared = SharedTools()..agents.useFreePort();
      final preferences = Preferences.memory({'agentAccess': true});
      await t.pumpWidget(
        DartCadApp(
          recents: RecentFiles.memory(),
          shared: shared,
          preferences: preferences,
          startupFile: path,
        ),
      );
      await waitFor(t, find.byType(CadView));
      await waitUntil(t, () => shared.agents.isRunning);
      final a = _Agent(t, shared.agents);
      await a.run('CIRCLE', ['0,0', '3']);
      final saving = await a.run('_save');
      expect(saving['waiting_for_the_person'], contains(path));
      final denied = await a.call('use_control', {
        'control': 'Overwrite',
        'window': (await a.call('get_state'))['window'],
      });
      expect(denied['error'], contains('only they can'));
      expect(File(path).readAsBytesSync(), original);
      expect((await a.run('LINE'))['error'], isNotNull);

      await t.tap(find.text('Cancel'));
      await drain(t);
      expect(File(path).readAsBytesSync(), original);
      expect((await a.call('get_state'))['problem'], contains('a.dxf'));

      await a.run('_save');
      await t.tap(find.text('Overwrite'));
      // The session marks this revision saved only after the write completes.
      await waitUntil(t, () => !a.c.session.dirty);
      expect(File(path).readAsBytesSync(), isNot(original));

      // The person's own save isn't asked about.
      final saved = File(path).readAsBytesSync();
      await click(t, onCanvas(t, a.c, const Offset(50, 50)));
      a.c.runCommand('CIRCLE');
      a.c
        ..commandInput('9,9')
        ..commandInput('1');
      await settle(t);
      await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyS);
      await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await waitUntil(t, () => !a.c.session.dirty);
      expect(shared.agents.question, isNull);
      expect(File(path).readAsBytesSync(), isNot(saved));
      await t.runAsync(() => shared.agents.turn(false));
      expect(SafeSaver.mayReplace, isNull);
    }, variant: TargetPlatformVariant.only(.macOS));

    testWidgets('opens and saves by path', (t) async {
      final path = '${dir.path}/a.dxf', copy = '${dir.path}/b';
      File(path).writeAsBytesSync(
        encodeDxf(
          CadDrawing(layers: {'0': const CadLayer('0')})
            ..modelSpace.add(line(0, 0, 10, 0)),
        ),
      );
      final system = FileSelectorPlatform.instance;
      final a = await _Agent.start(
        t,
        preferences: Preferences.memory({'agentAccess': true}),
      );
      await waitUntil(t, () => a.access.isRunning);
      Future<AgentAnswer> choose(List<String> paths) =>
          a.answer('choose_file', {'paths': paths});

      expect((await choose([path])).json['error'], contains('No file'));
      final asked = await a.run('_open');
      expect(asked['wants_file'], containsPair('for', 'files to open'));
      expect((await a.run('_new'))['error'], contains('choose_file'));
      for (final (wrong, why) in [
        ('a.dxf', 'full path'),
        ('${dir.path}/none.dxf', 'no file'),
        (Platform.resolvedExecutable, 'isn\'t one of'),
      ]) {
        final no = await choose([wrong]);
        expect(no.json['error'], contains(why));
      }
      final opened = await choose([path]);
      expect(opened.json['now_on_screen'], contains('a'));
      expect((await a.call('get_state'))['drawing']['objects'], 1);

      // Nothing there yet, so nobody is asked.
      final saving = await a.run('_saveDxf');
      expect(saving['wants_file'], containsPair('for', 'the file to save as'));
      final saved = await choose([copy]);
      expect(saved.json, isNot(contains('waiting_for_the_person')));
      expect(saved.json['notices'], contains(contains('b.dxf')));
      await waitUntil(t, File('$copy.dxf').existsSync);
      expect(File('$copy.dxf').existsSync(), isTrue);

      final before = File(path).readAsBytesSync();
      await a.run('_saveDxf');
      final again = await choose([path]);
      expect(again.json['waiting_for_the_person'], contains(path));
      await t.tap(find.text('Cancel'));
      await drain(t);
      expect(File(path).readAsBytesSync(), before);

      // No paths is Cancel.
      await a.run('_open');
      expect((await choose([])).json, isNot(contains('wants_file')));

      await t.runAsync(() => a.access.turn(false));
      expect(FileSelectorPlatform.instance, system);
      await t.pumpWidget(const SizedBox());
    }, variant: _desktop);
  });

  testWidgets('is off until it is turned on', (t) async {
    final a = await _Agent.start(t);
    expect(a.access.isOn, isFalse);
    expect(a.access.isRunning, isFalse);
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('AI agents (MCP)'));
    await settle(t);
    expect(find.textContaining('claude mcp add'), findsNothing);
    await t.runAsync(() => a.access.turn(true));
    await settle(t);
    expect(find.textContaining('claude mcp add'), findsOneWidget);
    final key = a.access.key;
    final denied = await a.call('use_control', {
      'control': 'New key',
      'window': (await a.call('get_state'))['window'],
    });
    expect(denied['error'], contains('only they can'));
    expect(a.access.key, key);
    await t.tap(find.text('New key'));
    await settle(t);
    expect(a.access.key, isNot(key));
    expect(find.textContaining(a.access.key), findsOneWidget);
    await t.runAsync(() => a.access.turn(false));
    await settle(t);
    expect(find.textContaining('claude mcp add'), findsNothing);
  }, variant: _desktop);

  test('answers have pictures as bytes', () {
    expect(AgentAnswer(const {}, picture: Uint8List(1)).isError, isFalse);
  });
}
