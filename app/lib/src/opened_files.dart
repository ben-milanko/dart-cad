import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Drawings that the system asks the running app to open: one that was
/// double-clicked while the app is open already, or while it is starting.
///
/// The runner keeps what it is asked for until `ready` is called on this
/// channel, then calls `open` with the paths.
class OpenedFiles {
  OpenedFiles._();

  static const _channel = MethodChannel('dartcad/open');
  static final _pages = <OpensFiles>[];

  static void add(OpensFiles page) {
    _pages.add(page);
    if (_pages.length > 1 || kIsWeb) return;
    _channel.setMethodCallHandler(_handle);
    // A runner that never asks has no such call.
    _channel.invokeMethod<void>('ready').catchError((_) {});
  }

  static void remove(OpensFiles page) => _pages.remove(page);

  static Future<void> _handle(MethodCall call) async {
    if (call.method != 'open' || _pages.isEmpty) return;
    final page = _pages.firstWhere((p) => p.isFront, orElse: () => _pages.last);
    page.openPaths((call.arguments as List<Object?>).cast<String>());
  }
}

/// A window that files can be opened in.
abstract interface class OpensFiles {
  bool get isFront;
  void openPaths(List<String> paths);
}
