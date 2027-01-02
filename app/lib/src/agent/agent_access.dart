import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../document_tab.dart';
import '../preferences.dart';
import '../safe_save.dart';
import '../tools.dart';
import 'agent_dialogs.dart';
import 'agent_files.dart';
import 'agent_server_stub.dart'
    if (dart.library.io) 'agent_server.dart'
    as server;
import 'agent_tools.dart';
import 'person_only.dart';

/// A window of the app, as agents use it.
abstract interface class AgentWindow {
  BuildContext get context;
  bool get mounted;

  /// Whether it is the one in front.
  bool get isFront;

  List<DocumentTab> get openTabs;
  DocumentTab? get shownTab;
  void showTab(DocumentTab tab);

  /// What the window's buttons do now, by the name of the tool. With no
  /// drawing open only the few that open one.
  Map<String, ToolAction> get toolActions;

  /// A file is being read or written.
  bool get isBusy;

  /// Round the drawing on screen, for a picture of it.
  RenderRepaintBoundary? get drawingBoundary;
}

/// The way in for agents (Claude and others) that speak the Model Context
/// Protocol: whether there is one, and what it may do.
///
/// It is off until the person turns it on. It only listens on this computer
/// and only to programs that send [key].
class AgentAccess extends ChangeNotifier {
  AgentAccess();

  static const _onKey = 'agentAccess', _secretKey = 'agentKey';

  /// Always the same, because the agent's settings have it.
  static const port = 47823;

  int _listenPort = port;

  /// A widget test must never compete with an open copy of the app.
  @visibleForTesting
  void useFreePort() => _listenPort = 0;

  static bool get isSupported => server.isSupported;

  Preferences? _preferences;
  server.AgentServer? _server;
  final _windows = <AgentWindow>[];
  final _ids = Map<AgentWindow, int>.identity();
  int _lastWindow = 0;

  int idOf(AgentWindow w) => _ids[w]!;

  // HTTP requests can be stateless. Keep a choice only for the call and
  // the work it starts (including asynchronous file dialogs).
  static const _target = #dartCadWindow;

  AgentWindow? get target => Zone.current[_target] as AgentWindow?;

  Future<T> inWindow<T>(AgentWindow w, Future<T> Function() run) =>
      runZoned(run, zoneValues: {_target: w});

  late final tools = AgentTools(this);

  bool get isOn => _preferences?.get<bool>(_onKey) ?? false;

  /// Whether agents can connect now.
  bool get isRunning => _server != null;

  /// Why they can't although [isOn].
  String? error;

  String get address => 'http://127.0.0.1:$port/mcp';

  /// What a program has to send to be let in.
  String get key => _preferences?.get<String>(_secretKey) ?? '';

  void _newKey() {
    final random = Random.secure();
    final key = base64Url
        .encode([for (var i = 0; i < 24; i++) random.nextInt(256)])
        .replaceAll('=', '');
    _preferences?.set(_secretKey, key);
  }

  /// Shuts out everything that has the present key.
  void changeKey() {
    _newKey();
    notifyListeners();
  }

  /// The command that connects Claude Code.
  String get connectCommand =>
      'claude mcp add --transport http --scope user dartcad $address '
      '--header "Authorization: Bearer $key"';

  // ---- Windows

  void add(AgentWindow window, Preferences preferences) {
    _windows.add(window);
    _ids[window] = ++_lastWindow;
    if (_preferences != null) return;
    _preferences = preferences;
    if (isOn) _start();
  }

  void remove(AgentWindow window) {
    _windows.remove(window);
    final id = _ids.remove(window);
    if (id != null && AgentFiles.wanted?.window == id) {
      AgentFiles.choose(const []);
    }
    if (_windows.isEmpty) {
      _stop();
      _preferences = null;
    }
  }

  List<AgentWindow> get windows => [
    for (final w in _windows)
      if (w.mounted) w,
  ];

  /// The one in front, or the newest when another program is.
  AgentWindow? get window =>
      windows.where((w) => w.isFront).lastOrNull ?? windows.lastOrNull;

  // ---- On and off

  Future<void> turn(bool on) async {
    _preferences?.set(_onKey, on);
    on ? await _start() : await _stop();
  }

  bool _starting = false;

  Future<void> _start() async {
    if (_server != null || _starting || !isSupported) return;
    _starting = true;
    error = null;
    // The first window adds itself while it is being built.
    await Future<void>.value();
    if (key.isEmpty) _newKey();
    try {
      final started = await server.AgentServer.start(
        port: _listenPort,
        isKey: (sent) => key.isNotEmpty && _same(sent, key),
        tools: tools.all,
      );
      // Turned off again meanwhile.
      if (!isOn) return await started.stop();
      _server = started;
      SafeSaver.mayReplace = _mayReplace;
      AgentFiles.install(() => agentActs, () => _ids[target ?? window]);
      GestureBinding.instance.pointerRouter.addGlobalRoute(_pointed);
      HardwareKeyboard.instance.addHandler(_typed);
    } catch (e) {
      error = '$e';
    } finally {
      _starting = false;
    }
    if (_preferences != null) notifyListeners();
  }

  Future<void> _stop() async {
    tools.screen.close();
    final running = _server;
    if (running == null) return;
    _server = null;
    _agentLast = false;
    SafeSaver.mayReplace = null;
    AgentFiles.remove();
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointed);
    HardwareKeyboard.instance.removeHandler(_typed);
    await running.stop();
    if (_preferences != null) notifyListeners();
  }

  /// Takes as long whether the first character is wrong or the last.
  static bool _same(String a, String b) {
    var differ = a.length ^ b.length;
    for (var i = 0; i < a.length && i < b.length; i++) {
      differ |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return differ == 0;
  }

  // ---- Who is at it

  static const _zone = #dartCadAgent;

  /// The last to do something was an agent rather than the person.
  bool _agentLast = false;

  void _pointed(PointerEvent e) {
    if (e is PointerDownEvent && Zone.current[_zone] != true) {
      _agentLast = false;
    }
  }

  bool _typed(KeyEvent e) {
    if (Zone.current[_zone] != true) _agentLast = false;
    return false;
  }

  /// Whether what is being done now is an agent's doing: begun by one, or
  /// carried on after an agent answered what the person had begun.
  bool get agentActs => Zone.current[_zone] == true || _agentLast;

  /// Runs [body] as an agent's doing, with all that comes of it.
  T asAgent<T>(T Function() body) {
    _agentLast = true;
    return runZoned(body, zoneValues: {_zone: true});
  }

  /// What the person is being asked. Agents can't answer it.
  String? get question => PersonOnly.question;

  /// Asks the person before an agent replaces the file at [path].
  Future<bool> _mayReplace(String path) async {
    if (!agentActs) return true;
    final w = target ?? window;
    if (w == null || !windows.contains(w) || question != null) return false;
    return PersonOnly.ask(
      'Replace the file $path?',
      () => askToReplace(w.context, path),
    );
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}

/// How the 3D view of [tab] is, for agents.
Map<String, Object?>? describeScene(DocumentTab tab) {
  final CadSceneController? scene = tab.scene;
  return scene == null
      ? null
      : {'style': scene.style.name, 'perspective': scene.perspective};
}
