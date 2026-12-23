// The server agents connect to, over real connections.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartcad/src/agent/agent_server.dart';
import 'package:dartcad/src/agent/agent_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AgentServer server;
  final got = <Map<String, dynamic>>[];

  setUp(() async {
    got.clear();
    server = await AgentServer.start(
      port: 0,
      isKey: (k) => k == 'secret',
      tools: [
        AgentTool(
          name: 'look',
          title: 'Look',
          description: 'Looks.',
          readOnly: true,
          inputs: const {
            'at': {'type': 'string'},
          },
          required: const ['at'],
          call: (inputs) async {
            got.add(inputs);
            return AgentAnswer(const {
              'seen': 1,
            }, picture: Uint8List.fromList([1, 2, 3]));
          },
        ),
      ],
    );
  });
  tearDown(() => server.stop());

  Future<(int, dynamic)> post(
    Map<String, Object?> body, {
    String? key = 'secret',
    Map<String, String> headers = const {},
  }) async {
    final client = HttpClient();
    try {
      final r = await client.post('127.0.0.1', server.port, '/mcp');
      r.headers
        ..contentType = ContentType.json
        ..set('accept', 'application/json, text/event-stream');
      if (key != null) r.headers.set('authorization', 'Bearer $key');
      headers.forEach(r.headers.set);
      r.write(jsonEncode({'jsonrpc': '2.0', 'id': 1, ...body}));
      final answer = await r.close();
      final text = await utf8.decodeStream(answer);
      return (
        answer.statusCode,
        text.startsWith('{') ? jsonDecode(text) : text,
      );
    } finally {
      client.close();
    }
  }

  /// A request as MCP 2026-07-28 has them, without a handshake.
  Future<(int, dynamic)> modern(
    String method, [
    Map<String, Object?> params = const {},
  ]) => post(
    {
      'method': method,
      'params': {
        ...params,
        '_meta': {
          'io.modelcontextprotocol/protocolVersion': '2026-07-28',
          'io.modelcontextprotocol/clientInfo': {'name': 't', 'version': '1'},
          'io.modelcontextprotocol/clientCapabilities': <String, Object>{},
        },
      },
    },
    headers: {
      'mcp-protocol-version': '2026-07-28',
      'mcp-method': method,
      if (params['name'] case final String name) 'mcp-name': name,
    },
  );

  Map<String, Object?> hello() => {
    'method': 'initialize',
    'params': {
      'protocolVersion': '2025-11-25',
      'capabilities': <String, Object>{},
      'clientInfo': {'name': 't', 'version': '1'},
    },
  };

  test('lets in only those with the key', () async {
    expect((await post(hello(), key: null)).$1, anyOf(401, 403));
    expect((await post(hello(), key: 'guess')).$1, anyOf(401, 403));
    expect((await post(hello())).$1, 200);
  });

  test('turns away web pages', () async {
    final (status, _) = await post(
      hello(),
      headers: {'origin': 'https://example.com'},
    );
    expect(status, 403);
    final (other, _) = await post(hello(), headers: {'host': 'example.com'});
    expect(other, 403);
  });

  test('gives its tools and their answers', () async {
    final (status, list) = await modern('tools/list');
    expect(status, 200, reason: '$list');
    final tool = (list['result']['tools'] as List).single;
    expect(tool['name'], 'look');
    expect(tool['inputSchema']['required'], ['at']);
    expect(tool['annotations']['readOnlyHint'], true);

    final (_, answer) = await modern('tools/call', {
      'name': 'look',
      'arguments': {'at': 'it'},
    });
    expect(got, [
      {'at': 'it'},
    ]);
    final content = answer['result']['content'] as List;
    expect(content.first, containsPair('data', base64Encode([1, 2, 3])));
    expect(jsonDecode(content.last['text'] as String), {'seen': 1});

    final (_, bad) = await modern('tools/call', {
      'name': 'look',
      'arguments': <String, Object>{},
    });
    expect(got, hasLength(1));
    expect('$bad', contains('at'));
  });
}
