import 'dart:io';

import 'package:cad_graphics/cad_graphics.dart' show ShxFont;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// The SHX fonts the user has added, for drawings that come without theirs.
///
/// Copies are kept in the app's own folder: the macOS sandbox and phones
/// only lend the app the files that were picked, until it quits. In a
/// browser they last until the page closes.
class ShxFonts {
  ShxFonts({Future<Directory> Function()? supportDirectory})
    : _support = supportDirectory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _support;

  /// Added since the start, by lower-case file name.
  final _added = <String, Uint8List>{};

  String? _folder;

  Future<String> _open() async =>
      _folder ??= '${(await _support()).path}/fonts';

  /// Keeps those of [files], by name, that are SHX fonts. Returns how many.
  Future<int> add(Map<String, Uint8List> files) async {
    final fonts = {
      for (final MapEntry(:key, :value) in files.entries)
        if (_isPlain(key) && ShxFont.parse(value) != null)
          key.toLowerCase(): value,
    };
    _added.addAll(fonts);
    if (kIsWeb || fonts.isEmpty) return fonts.length;
    try {
      final folder = await _open();
      await Directory(folder).create(recursive: true);
      for (final MapEntry(:key, :value) in fonts.entries) {
        await File('$folder/$key').writeAsBytes(value);
      }
    } catch (_) {
      // Not kept, then, but there until the app quits.
    }
    return fonts.length;
  }

  /// Finds the added fonts by file name, after [first] (the files beside
  /// the drawing). Can be sent to another isolate.
  Future<CadReferenceLoader> loader([CadReferenceLoader? first]) async {
    String? folder;
    if (!kIsWeb) {
      try {
        folder = await _open();
      } catch (_) {
        // No such folder on this platform.
      }
    }
    return _loader(first, Map.of(_added), folder);
  }

  // Static, so that the closure holds nothing but what it needs.
  static CadReferenceLoader _loader(
    CadReferenceLoader? first,
    Map<String, Uint8List> added,
    String? folder,
  ) => (name) {
    if (first?.call(name) case final bytes?) return bytes;
    final file = name.toLowerCase();
    if (!_isPlain(file)) return null;
    if (added[file] case final bytes?) return bytes;
    if (folder == null) return null;
    try {
      return File('$folder/$file').readAsBytesSync();
    } catch (_) {
      return null;
    }
  };

  /// Whether [name] is an SHX file's and nothing more: drawings from others
  /// name files too, and must not reach outside the folder.
  static bool _isPlain(String name) =>
      name.toLowerCase().endsWith('.shx') && !name.contains(RegExp(r'[/\\:]'));
}
