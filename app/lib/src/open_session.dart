import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The files that were open, to open again on the next launch (not on the
/// web, where files have no path to reopen).
class OpenSession {
  OpenSession._(this._prefs, this.paths, this.active);

  static const _key = 'openFiles', _activeKey = 'openFileShown';

  /// Loads the list without the files that can no longer be read: moved,
  /// deleted, or out of reach of a sandboxed app that was started again.
  static Future<OpenSession> load() async {
    if (kIsWeb) return OpenSession._(null, const [], null);
    try {
      final prefs = SharedPreferencesAsync();
      final paths = await prefs.getStringList(_key) ?? const [];
      return OpenSession._(prefs, [
        for (final p in paths)
          if (await _readable(p)) p,
      ], await prefs.getString(_activeKey));
    } catch (_) {
      return OpenSession._(null, const [], null);
    }
  }

  static Future<bool> _readable(String path) async {
    try {
      await (await File(path).open()).close();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// An unsaved one (tests).
  @visibleForTesting
  OpenSession.memory([List<String> paths = const [], String? active])
    : this._(null, paths, active);

  final SharedPreferencesAsync? _prefs;

  /// In the order of their tabs.
  List<String> paths;

  /// The one on screen, if it is a file.
  String? active;

  void save(List<String> paths, String? active) {
    if (listEquals(paths, this.paths) && active == this.active) return;
    this.paths = paths;
    this.active = active;
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.setStringList(_key, paths).catchError((_) {});
    (active == null
            ? prefs.remove(_activeKey)
            : prefs.setString(_activeKey, active))
        .catchError((_) {});
  }
}
