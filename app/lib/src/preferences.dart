import 'dart:convert';

import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the person has set up in the interface, kept between sessions: one
/// value for each key.
///
/// All of it is read once, before the app starts, so that widgets have it in
/// their first frame. There is one for the whole app, whatever the number of
/// windows, so that a change in one is seen by the others.
class Preferences extends ChangeNotifier {
  Preferences._(this._store, this._values);

  /// Reads everything saved. Without storage, changes last until the app
  /// closes.
  static Future<Preferences> load() async {
    try {
      final store = SharedPreferencesAsync();
      return Preferences._(store, {
        for (final e in (await store.getAll()).entries) e.key: ?e.value,
      });
    } catch (_) {
      return Preferences.memory();
    }
  }

  /// Not saved (tests, or no storage).
  Preferences.memory([Map<String, Object>? values])
    : this._(null, {...?values});

  /// Those given by the [PreferencesScope] around [context]. Without one,
  /// they are empty and forgotten.
  ///
  /// This doesn't rebuild the widget on a change: listen for that.
  static Preferences of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PreferencesScope>()?.preferences ??
      Preferences.memory();

  final SharedPreferencesAsync? _store;
  final Map<String, Object> _values;

  final _keys = <String, _KeyChanges>{};

  /// Tells of changes to the value at [key] and no other. Much is saved as
  /// one works, such as which panel is in front, so what builds widgets
  /// listens to this and not to all of the preferences.
  Listenable changesOf(String key) => _keys[key] ??= _KeyChanges();

  /// Writes happen in the order they are asked for.
  Future<void> _writes = Future.value();

  /// Done when everything written so far is saved.
  Future<void> get saved => _writes;

  /// The value at [key], or null when there is none of that type.
  T? get<T extends Object>(String key) {
    final v = _values[key];
    if (v is T) return v;
    // The web's storage gives whole numbers back as int.
    if (T == double && v is int) return v.toDouble() as T;
    return null;
  }

  /// The [values] element named at [key].
  T? getEnum<T extends Enum>(String key, List<T> values) {
    final name = get<String>(key);
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }

  /// The list or map written at [key] by [setJson].
  Object? getJson(String key) {
    final text = get<String>(key);
    if (text == null) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  /// Saves a bool, int, double or String, or forgets [key] when it is null.
  void set(String key, Object? value) {
    assert(
      value == null ||
          value is bool ||
          value is int ||
          value is double ||
          value is String,
    );
    if (_values[key] == value) return;
    if (value == null) {
      _values.remove(key);
    } else {
      _values[key] = value;
    }
    _keys[key]?.tell();
    notifyListeners();
    final store = _store;
    if (store == null) return;
    _writes = _writes
        .then(
          (_) => switch (value) {
            final bool v => store.setBool(key, v),
            final int v => store.setInt(key, v),
            final double v => store.setDouble(key, v),
            final String v => store.setString(key, v),
            _ => store.remove(key),
          },
        )
        .catchError((_) {});
  }

  void setEnum(String key, Enum? value) => set(key, value?.name);

  void setJson(String key, Object? value) =>
      set(key, value == null ? null : jsonEncode(value));
}

class _KeyChanges extends ChangeNotifier {
  void tell() => notifyListeners();
}

/// Whether the interface is light or dark, a ThemeMode; like the device's
/// when there is none.
const themeModeKey = 'theme';

/// Gives [preferences] to the widgets below, dialogs and pages included when
/// it is around the app.
class PreferencesScope extends InheritedWidget {
  const PreferencesScope({
    super.key,
    required this.preferences,
    required super.child,
  });

  final Preferences preferences;

  @override
  bool updateShouldNotify(PreferencesScope old) =>
      preferences != old.preferences;
}

/// Keeps the drawing aids (snaps, grid, tracking, background...) of the
/// drawing on screen and the saved ones the same, both ways: they are set
/// once for all drawings and windows, as in AutoCAD.
class SharedAids {
  SharedAids(this.preferences) {
    preferences.changesOf(_key).addListener(_load);
  }

  static const _key = 'drawingAids';

  final Preferences preferences;
  CadViewController? _controller;

  /// Those a new drawing starts with.
  CadAids get saved => CadAids.fromJson(preferences.getJson(_key));

  /// The drawing on screen. It takes the saved aids.
  set controller(CadViewController? c) {
    if (c == _controller) return;
    _controller?.changes.removeListener(_save);
    _controller = c;
    _load();
    c?.changes.addListener(_save);
  }

  /// What was saved or loaded last.
  late CadAids _last = saved;

  void _load() {
    _last = saved;
    _controller?.aids = _last;
  }

  void _save() {
    final aids = _controller?.aids;
    if (aids == null || aids == _last) return;
    _last = aids;
    preferences.setJson(_key, aids.toJson());
  }

  void dispose() {
    preferences.changesOf(_key).removeListener(_load);
    _controller?.changes.removeListener(_save);
  }
}
