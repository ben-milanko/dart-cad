import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:mcp_dart/mcp_dart.dart';

import 'agent_tools.dart';

/// Phones run one app at a time, so there is nothing there to connect.
bool get isSupported => const {
  TargetPlatform.macOS,
  TargetPlatform.windows,
  TargetPlatform.linux,
}.contains(defaultTargetPlatform);

/// Offers tools to agents on this computer over the Model Context Protocol.
class AgentServer {
  AgentServer._(this._http);

  final StreamableMcpServer _http;

  /// Throws when the port is taken.
  static Future<AgentServer> start({
    required int port,
    required bool Function(String key) isKey,
    required List<AgentTool> tools,
  }) async {
    // Its log would have what drawings hold.
    silenceMcpLogs();
    final http = StreamableMcpServer(
      serverFactory: (_) => _serverWith(tools),
      // This computer's own address, which no other can reach. Not
      // 'localhost', which can be given another meaning.
      host: '127.0.0.1',
      port: port,
      enableJsonResponse: true,
      authenticator: (request) {
        final sent = request.headers.value('authorization') ?? '';
        const scheme = 'Bearer ';
        return sent.startsWith(scheme) && isKey(sent.substring(scheme.length));
      },
    );
    await http.start();
    return AgentServer._(http);
  }

  int get port => _http.boundPort;

  Future<void> stop() => _http.stop();

  static McpServer _serverWith(List<AgentTool> tools) {
    final server = McpServer(
      const Implementation(name: 'dartcad', version: '0.1.2'),
      options: const McpServerOptions(
        capabilities: ServerCapabilities(tools: ServerCapabilitiesTools()),
        instructions: agentInstructions,
      ),
    );
    for (final t in tools) {
      server.registerTool(
        t.name,
        title: t.title,
        description: t.description,
        inputSchema: JsonSchema.fromJson({
          'type': 'object',
          'properties': t.inputs,
          'required': t.required,
          'additionalProperties': false,
        }) as ToolInputSchema,
        annotations: ToolAnnotations(
          readOnlyHint: t.readOnly,
          // Edits can be undone, and files are only replaced when the person
          // allows it.
          destructiveHint: false,
          openWorldHint: false,
        ),
        callback: (arguments, _) async {
          final answer = await t.call(arguments);
          return CallToolResult(
            isError: answer.isError,
            content: [
              if (answer.picture case final png?)
                ImageContent(data: base64Encode(png), mimeType: 'image/png'),
              TextContent(text: jsonEncode(answer.json)),
            ],
          );
        },
      );
    }
    return server;
  }
}
