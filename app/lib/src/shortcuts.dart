import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

bool get _mac => defaultTargetPlatform == TargetPlatform.macOS;

/// [key] with Cmd on a Mac and with Ctrl elsewhere, for a menu to show.
SingleActivator platformShortcut(
  LogicalKeyboardKey key, {
  bool shift = false,
}) => SingleActivator(key, meta: _mac, control: !_mac, shift: shift);

/// Runs [action] on [key] with either Cmd or Ctrl, on every platform.
Map<ShortcutActivator, VoidCallback> onShortcut(
  LogicalKeyboardKey key,
  VoidCallback action, {
  bool shift = false,
}) => {
  SingleActivator(key, meta: true, shift: shift): action,
  SingleActivator(key, control: true, shift: shift): action,
};

/// Undo and redo on the keys used for them on any platform.
Map<ShortcutActivator, VoidCallback> undoShortcuts(
  VoidCallback undo,
  VoidCallback redo,
) => {
  ...onShortcut(LogicalKeyboardKey.keyZ, undo),
  ...onShortcut(LogicalKeyboardKey.keyZ, redo, shift: true),
  ...onShortcut(LogicalKeyboardKey.keyY, redo),
};

/// How the shortcut is written: ⇧⌘Z on a Mac, Ctrl+Shift+Z elsewhere.
String shortcutLabel(LogicalKeyboardKey key, {bool shift = false}) => _mac
    ? '${shift ? '⇧' : ''}⌘${key.keyLabel}'
    : 'Ctrl+${shift ? 'Shift+' : ''}${key.keyLabel}';

/// [tip] with its shortcut after it, where there is a keyboard to expect.
String tipWithShortcut(
  String tip,
  LogicalKeyboardKey key, {
  bool shift = false,
}) => switch (defaultTargetPlatform) {
  TargetPlatform.macOS ||
  TargetPlatform.windows ||
  TargetPlatform.linux => '$tip (${shortcutLabel(key, shift: shift)})',
  _ => tip,
};
