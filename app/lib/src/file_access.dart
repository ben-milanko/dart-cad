import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the right to open files again after a restart.
///
/// The macOS sandbox gives the app a file the user picked only until it
/// quits. A security-scoped bookmark, made while the file is within reach,
/// brings that back on the next launch, and finds the file if it has moved.
/// Elsewhere paths are enough, and this does nothing.
class FileAccess {
  FileAccess._(this._prefs, this._bookmarks);

  static const _key = 'fileBookmarks';
  static const _channel = MethodChannel('dartcad/file_access');

  /// How long a launch waits for a file, on a server or in the cloud say.
  static const _patience = Duration(seconds: 3);

  static Future<FileAccess> load() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.macOS) {
      return FileAccess._(null, {});
    }
    final prefs = SharedPreferencesAsync();
    try {
      final text = await prefs.getString(_key);
      return FileAccess._(prefs, {
        if (text != null)
          ...(jsonDecode(text) as Map<String, dynamic>).cast<String, String>(),
      });
    } catch (_) {
      return FileAccess._(prefs, {});
    }
  }

  final SharedPreferencesAsync? _prefs;

  /// Base64 bookmarks by path.
  final Map<String, String> _bookmarks;

  final _restored = <String, Future<String>>{};

  /// Whose bookmark didn't work: it may only have been slow, so that it is
  /// kept, but a new one is better once the user has picked the file again.
  final _failed = <String>{};
  final _keeping = <String, Future<void>>{};

  /// Brings the file kept as [path] within reach until the app quits, and
  /// gives where it is now. Gives [path] itself when there is nothing to
  /// restore or that fails: it may be within reach all the same. Asking again
  /// then tries again.
  Future<String> restore(String path) =>
      _restored[path] ??= _restore(path).catchError((_) => _notNow(path));

  String _notNow(String path) {
    _failed.add(path);
    // Not here: it hasn't been put there yet.
    Timer.run(() => _restored.remove(path));
    return path;
  }

  Future<String> _restore(String path) async {
    final bookmark = _bookmarks[path];
    if (bookmark == null) return path;
    final found = await _channel
        .invokeMapMethod<String, String>('restore', bookmark)
        .timeout(_patience);
    final now = found?['path'];
    if (now == null) return _notNow(path);
    _failed.remove(path);
    // A new one comes back when the old one is out of date.
    final fresh = found?['bookmark'] ?? bookmark;
    if (now != path || fresh != bookmark) {
      _bookmarks
        ..remove(path)
        ..[now] = fresh;
      // Asking for where it is now needn't do this again.
      _restored[now] = Future.value(now);
      _save();
    }
    return now;
  }

  /// Remembers [path], which must be within reach now.
  Future<void> keep(String path) async {
    if (_prefs == null) return;
    if (_bookmarks.containsKey(path) && !_failed.contains(path)) return;
    await (_keeping[path] ??= _keep(path));
  }

  Future<void> _keep(String path) async {
    try {
      final bookmark = await _channel.invokeMethod<String>('bookmark', path);
      if (bookmark == null) return;
      _bookmarks[path] = bookmark;
      _failed.remove(path);
      await _save();
    } on Exception {
      // It won't open again by itself.
    } finally {
      _keeping.remove(path)?.ignore();
    }
  }

  /// Waits until the files opened or saved so far are kept, before the app
  /// ends.
  Future<void> settled() async {
    try {
      await Future.wait(_keeping.values.toList()).timeout(_patience);
    } on TimeoutException {
      // Ending matters more.
    }
  }

  /// Forgets every file that is in none of [lists] any more.
  void keepOnly(Iterable<List<String>> lists) {
    final wanted = {for (final l in lists) ...l};
    final before = _bookmarks.length;
    _bookmarks.removeWhere((path, _) => !wanted.contains(path));
    if (_bookmarks.length != before) _save();
  }

  Future<void> _save() async {
    try {
      await _prefs?.setString(_key, jsonEncode(_bookmarks));
    } catch (_) {
      // They won't open again by themselves.
    }
  }
}
