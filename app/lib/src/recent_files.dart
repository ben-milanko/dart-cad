import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'file_access.dart';

/// Recently opened drawings, by path (not on the web, where files have no
/// path to reopen).
class RecentFiles extends ChangeNotifier {
  RecentFiles._(this._prefs, this._paths, [this._access]);

  static const _key = 'recentFiles';
  static const maxEntries = 10;

  /// Loads the list, dropping files that no longer exist (on mobile the
  /// picker hands out copies the OS may clear).
  static Future<RecentFiles> load([FileAccess? access]) async {
    if (kIsWeb) return RecentFiles._(null, []);
    try {
      final prefs = SharedPreferencesAsync();
      final paths = await prefs.getStringList(_key) ?? const [];
      final found = await Future.wait([
        for (final p in paths) access?.restore(p) ?? Future.value(p),
      ]);
      final existing = [
        for (final p in found.toSet())
          if (await File(p).exists()) p,
      ];
      final recents = RecentFiles._(prefs, existing, access);
      // The next launch looks for them by these names.
      if (!listEquals(found, paths)) recents._save();
      return recents;
    } catch (_) {
      return RecentFiles._(null, []);
    }
  }

  /// An empty, unsaved list (tests, web).
  @visibleForTesting
  RecentFiles.memory([List<String>? paths]) : this._(null, paths ?? []);

  final SharedPreferencesAsync? _prefs;
  final List<String> _paths;
  final FileAccess? _access;

  /// Most recent first.
  List<String> get paths => List.unmodifiable(_paths);

  bool get supported => !kIsWeb;

  void add(String path) {
    _paths
      ..remove(path)
      ..insert(0, path);
    if (_paths.length > maxEntries) _paths.removeLast();
    keep(path);
    _save();
  }

  /// Makes sure that [path], which has just been picked, can be opened again
  /// after a restart, even if it isn't looked at before.
  void keep(String path) => _access?.keep(path);

  /// Brings [path], once kept, within reach again. Gives where it is now.
  Future<String> restore(String path) =>
      _access?.restore(path) ?? Future.value(path);

  /// Waits until all files are kept, before the app ends.
  Future<void> settled() async => _access?.settled();

  void remove(String path) {
    if (_paths.remove(path)) _save();
  }

  void clear() {
    _paths.clear();
    _save();
  }

  void _save() {
    notifyListeners();
    _prefs?.setStringList(_key, _paths).catchError((_) {});
  }
}

/// Last path segment, for either separator.
String baseName(String path) => path.split(RegExp(r'[/\\]')).last;

/// [baseName] up to its last dot.
String baseNameWithoutExtension(String path) {
  final name = baseName(path);
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(0, dot) : name;
}

/// Everything before [baseName], shortened with ~ for the home folder.
String parentLabel(String path) {
  final name = baseName(path);
  var dir = path.substring(0, path.length - name.length);
  if (dir.length > 1 && (dir.endsWith('/') || dir.endsWith(r'\'))) {
    dir = dir.substring(0, dir.length - 1);
  }
  final home = RegExp(r'^(/Users/[^/]+|/home/[^/]+)');
  return dir.replaceFirst(home, '~');
}
