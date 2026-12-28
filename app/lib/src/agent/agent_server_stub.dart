import 'agent_tools.dart';

/// A browser can't be connected to.
const isSupported = false;

class AgentServer {
  static Future<AgentServer> start({
    required int port,
    required bool Function(String key) isKey,
    required List<AgentTool> tools,
  }) => throw UnsupportedError('No agents here');

  Future<void> stop() async {}
}
