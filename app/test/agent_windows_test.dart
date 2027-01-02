import 'dart:convert';
import 'dart:io';

import 'package:dartcad/main.dart';
import 'package:dartcad/src/agent/agent_files.dart';
import 'package:dartcad/src/agent/agent_tools.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:dartcad/src/agent/agent_server.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/viewer_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

class _Loopback extends HttpOverrides {}

void main() {
  testWidgets('stateless clients choose independently and a closed id fails', (
    t,
  ) async {
    setWindow(t, const Size(2400, 900));
    final shared = SharedTools()..agents.useFreePort();
    final access = shared.agents;
    Widget windows(int count) => Row(
      textDirection: TextDirection.ltr,
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            child: DartCadApp(shared: shared, recents: RecentFiles.memory()),
          ),
      ],
    );
    await t.pumpWidget(windows(2));
    await settle(t);
    final tools = access.tools.all;
    final list = tools.singleWhere((t) => t.name == 'list_windows');
    final rows = (await list.call({})).json['windows'] as List;
    final first = rows.first['id'], second = rows.last['id'];
    expect(first, isNot(second));
    access.windows.first.toolActions['_new']!.run();
    await settle(t);
    await t.runAsync(() async {
      final server = await AgentServer.start(
        port: 0,
        isKey: (k) => k == 'test',
        tools: AgentTools(access).all,
      );
      try {
        Future<Map> read(Object? window) async {
          final client = _Loopback().createHttpClient(null)
            ..findProxy = (_) => "DIRECT";
          try {
            final request = await client.post('127.0.0.1', server.port, '/mcp');
            request.headers
              ..contentType = ContentType.json
              ..set('authorization', 'Bearer test')
              ..set('accept', 'application/json, text/event-stream')
              ..set('mcp-protocol-version', '2026-07-28')
              ..set('mcp-method', 'tools/call')
              ..set('mcp-name', 'get_state');
            request.write(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': 1,
                'method': 'tools/call',
                'params': {
                  'name': 'get_state',
                  'arguments': {'window': ?window},
                  '_meta': {
                    'io.modelcontextprotocol/protocolVersion': '2026-07-28',
                    'io.modelcontextprotocol/clientInfo': {
                      'name': 't',
                      'version': '1',
                    },
                    'io.modelcontextprotocol/clientCapabilities':
                        <String, Object>{},
                  },
                },
              }),
            );
            final result = jsonDecode(
              await utf8.decodeStream(
                await request.close().timeout(const Duration(seconds: 10)),
              ),
            );
            return jsonDecode(
              result['result']['content'].last['text'] as String,
            ) as Map;
          } finally {
            client.close();
          }
        }

        final answers = await Future.wait([
          read(first),
          read(second),
          read(null),
        ]).timeout(const Duration(seconds: 15));
        expect(answers.first['tabs'], hasLength(1));
        expect(answers[1]['tabs'], isEmpty);
        expect(answers.last['window'], second);
      } finally {
        await server.stop();
      }
    });
    // The newest window is the default, but the first requested the file.
    AgentFiles.install(() => true, () => first as int);
    addTearDown(AgentFiles.remove);
    final pending = FileSelectorPlatform.instance.openFiles();
    final choose = tools.singleWhere((tool) => tool.name == 'choose_file');
    final wrong = await choose.call({'window': second, 'paths': []});
    expect(wrong.json['error'], contains('window'));
    expect(AgentFiles.wanted, isNotNull);
    AgentAnswer? reply;
    choose.call({'paths': []}).then((a) => reply = a);
    await waitUntil(t, () => reply != null);
    expect(reply!.isError, false, reason: '${reply!.json}');
    expect(await pending, isEmpty);
    AgentFiles.remove();
    await t.pumpWidget(windows(1));
    await settle(t);
    final run = tools.singleWhere((t) => t.name == 'run_command');
    final refused = await run.call({'window': second, 'command': '_new'});
    expect(refused.json['error'], contains('closed'));
    expect(access.windows.single.openTabs, hasLength(1));
    await t.pumpWidget(const SizedBox());
  });
}
