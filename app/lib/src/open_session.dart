import 'dart:convert';
import 'dart:io' show File, PathNotFoundException;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'file_access.dart';

/// The files that were open in each window, to open again on the next launch
/// (not on the web, where files have no path to reopen).
class OpenSession {
  OpenSession._(this._prefs);

  /// An independent window for previews, without restoring or saving files.
  OpenSession.memory() : this._(null);

  static const _key = 'openWindows';

  /// Loads the windows without the files that are gone.
  static Future<OpenSession> load([FileAccess? access]) async {
    if (kIsWeb) return OpenSession._(null);
    try {
      final prefs = SharedPreferencesAsync();
      final session = OpenSession._(prefs);
      final all = await prefs.getStringList(_key) ?? const <String>[];
      var moved = false;
      for (final text in all) {
        final {
          'files': List<dynamic> files,
          'shown': String? shown,
          'place': String? place,
          'layout': Map<dynamic, dynamic>? layout,
        } = <String, dynamic>{
          'shown': null,
          'place': null,
          'layout': null,
          ...jsonDecode(text) as Map<String, dynamic>,
        };
        final found = await Future.wait([
          for (final p in files.cast<String>())
            access?.restore(p) ?? Future.value(p),
        ]);
        moved = moved || !listEquals(found, files);
        final paths = [
          for (final p in found.toSet())
            if (await _isThere(p)) p,
        ];
        if (paths.isEmpty && all.length > 1) continue;
        session.windows.add(
          SessionWindow._(
            session,
            paths,
            shown == null ? null : await access?.restore(shown) ?? shown,
            place,
            layout?.cast(),
          ),
        );
      }
      // The next launch looks for them by these names.
      if (moved) session._save();
      return session;
    } catch (_) {
      return OpenSession._(null);
    }
  }

  /// How long a launch waits for a file, on a server say.
  static const _patience = Duration(seconds: 3);

  /// Only a file that is surely gone is left out. One that can't be read just
  /// now (a server or cloud folder that isn't up yet, or access not given)
  /// keeps its tab, or it would be forgotten for good.
  static Future<bool> _isThere(String path) async {
    try {
      final file = await File(path).open().timeout(_patience);
      await file.close();
    } on PathNotFoundException {
      return false;
    } catch (_) {
      // Its tab says what is wrong once it is shown.
    }
    return true;
  }

  final SharedPreferencesAsync? _prefs;

  /// In the order they were opened.
  final windows = <SessionWindow>[];

  SessionWindow add() {
    final window = SessionWindow._(this, const [], null);
    windows.add(window);
    return window;
  }

  /// All of the files.
  List<String> get paths => [for (final w in windows) ...w.paths];

  void _save() {
    _prefs
        ?.setStringList(_key, [
          for (final w in windows)
            // The only one is where it was, files or not.
            if (w.paths.isNotEmpty || windows.length == 1)
              jsonEncode({
                'files': w.paths,
                'shown': ?w.active,
                'place': ?w._place,
                'layout': ?w._layout,
              }),
        ])
        .catchError((_) {});
  }
}

/// The files of one window, and how it was.
class SessionWindow {
  SessionWindow._(
    this._session,
    this.paths,
    this.active, [
    this._place,
    this._layout,
  ]);

  /// One that is not kept (tests).
  @visibleForTesting
  SessionWindow.memory([List<String> paths = const [], String? active])
    : this._(null, paths, active);

  final OpenSession? _session;

  /// In the order of their tabs.
  List<String> paths;

  /// The one on screen, if it is a file.
  String? active;

  /// Where it is on the screen and its size, in the system's own words.
  String? get place => _place;
  String? _place;
  set place(String? place) {
    if (place == _place) return;
    _place = place;
    _session?._save();
  }

  /// How its panels are laid out.
  Map<String, Object?>? get layout => _layout;
  Map<String, Object?>? _layout;
  set layout(Map<String, Object?>? layout) {
    _layout = layout;
    _session?._save();
  }

  void save(List<String> paths, String? active) {
    if (listEquals(paths, this.paths) && active == this.active) return;
    this.paths = paths;
    this.active = active;
    _session?._save();
  }

  /// The window was closed while others stay.
  void forget() {
    if (_session?.windows.remove(this) ?? false) _session!._save();
  }
}
