import 'dart:io';

import 'package:cad_graphics/cad_graphics.dart' show ShxFont;
import 'package:cad_pdf/cad_pdf.dart' show readFontFaces;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'device_fonts.dart' show isOutlineFontFile;

/// The fonts the user has added: SHX fonts for drawings that come without
/// theirs, and TrueType and OpenType fonts that aren't installed.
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

  /// Where the added fonts are kept; null when this platform has no place.
  Future<String?> folder() async {
    if (kIsWeb) return null;
    try {
      return await _open();
    } catch (_) {
      return null;
    }
  }

  /// The TrueType and OpenType fonts added since the start, by file name.
  Map<String, Uint8List> get outlines => {
    for (final MapEntry(:key, :value) in _added.entries)
      if (isOutlineFontFile(key)) key: value,
  };

  /// File names of the added SHX fonts.
  Future<Set<String>> names() async {
    final out = {
      for (final name in _added.keys)
        if (name.endsWith('.shx')) name,
    };
    if (await folder() case final path?) {
      try {
        await for (final f in Directory(path).list()) {
          final name = f.uri.pathSegments.last;
          if (_isPlain(name)) out.add(name);
        }
      } on FileSystemException {
        // None added yet.
      }
    }
    return out;
  }

  /// Keeps those of [files], by name, that are fonts. Returns how many.
  Future<int> add(Map<String, Uint8List> files) async {
    final fonts = {
      for (final MapEntry(:key, :value) in files.entries)
        if (_isPlain(key)
            ? ShxFont.parse(value) != null
            : _isPlainOutline(key) && _hasFaces(value))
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
    return _loader(first, Map.of(_added), await folder());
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
      name.toLowerCase().endsWith('.shx') && !name.contains(_separator);

  static bool _isPlainOutline(String name) =>
      isOutlineFontFile(name) && !name.contains(_separator);

  static final _separator = RegExp(r'[/\\:]');

  static bool _hasFaces(Uint8List bytes) => readFontFaces(
    (offset, length) => Uint8List.sublistView(bytes, offset, offset + length),
  ).isNotEmpty;
}
