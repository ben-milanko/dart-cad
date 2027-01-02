import 'dart:io';
import 'dart:typed_data';

import 'package:dart_cad_viewer/dart_cad_viewer.dart';

/// [path] with single forward slashes and without `.` and `..`, as far as
/// they can be taken out.
String _tidy(String path) {
  final p = path.replaceAll(r'\', '/');
  final root = RegExp('^(//|/|[A-Za-z]:/)').firstMatch(p)?[0] ?? '';
  final out = <String>[];
  for (final part in p.substring(root.length).split('/')) {
    if (part.isEmpty || part == '.') continue;
    if (part == '..' && out.isNotEmpty && out.last != '..') {
      out.removeLast();
    } else if (part != '..' || root.isEmpty) {
      out.add(part);
    }
  }
  return '$root${out.join('/')}';
}

String _folderOf(String tidy) {
  final at = tidy.lastIndexOf('/');
  return at < 0 ? '' : tidy.substring(0, at + 1);
}

bool _isWhole(String tidy) =>
    tidy.startsWith('/') || RegExp('^[A-Za-z]:/').hasMatch(tidy);

/// Whether [path] says where a file is without knowing where the drawing is.
bool isWholePath(String path) => _isWhole(_tidy(path));

/// Finds the drawings that the one at [host] references.
///
/// A drawing from someone else must not be able to make us open just any
/// place, network shares among them. So only files in the folder of the
/// drawing, or in folders inside of that, are read, and likewise in the folders
/// of [allowed]: files that the person picked for a reference themselves.
class LinkedFiles extends CadXrefReader {
  LinkedFiles(String? host, Iterable<String> allowed)
    : _host = host == null ? null : _tidy(host),
      _roots = {
        if (host != null) _folderOf(_tidy(host)),
        for (final f in allowed) _folderOf(_tidy(f)),
      }..remove('');

  final String? _host;
  final Set<String> _roots;

  // Of a drawing at the top of a disk, only the files beside it.
  bool _mayRead(String tidy) => _roots.any(
    (r) => r.length > 3 ? tidy.startsWith(r) : _folderOf(tidy) == r,
  );

  /// Where the file saved as [path] may be, the likeliest first.
  List<String> _places(String path, String? from) {
    var p = _tidy(path.trim());
    final name = p.split('/').last;
    if (name.isEmpty) return const [];
    if (!name.contains('.')) p = '$p.dwg';
    final folders = {
      if (from != null) _folderOf(from),
      if (_host != null) _folderOf(_host),
    };
    return [
      if (_isWhole(p)) p else for (final f in folders) _tidy('$f$p'),
      // Moved along with the drawing, or saved without a folder.
      for (final f in folders) '$f${p.split('/').last}',
    ];
  }

  /// The location named by the drawing, even for a missing file or
  /// a folder we may not read. This does no file system access.
  String? targetOf(String path) => _places(path, null).firstOrNull;

  @override
  String? locate(String path, String? from) {
    for (final place in _places(path, from)) {
      if (!_mayRead(place)) continue;
      if (_existing(place) case final file?) return file;
    }
    return null;
  }

  /// Whether the file saved as [path] is somewhere that nobody has allowed.
  bool isOutside(String path) =>
      locate(path, null) == null &&
      (_places(path, null).firstOrNull ?? '') != '' &&
      !_mayRead(_places(path, null).first);

  final _folders = <String, Map<String, String>>{};

  /// [tidy] as the file is really called, as references often differ in
  /// upper and lower case.
  String? _existing(String tidy) {
    try {
      if (File(tidy).existsSync()) return tidy;
      final folder = _folderOf(tidy);
      final names = _folders[folder] ??= {
        for (final f in Directory(folder).listSync().whereType<File>())
          f.uri.pathSegments.last.toLowerCase(): _tidy(f.path),
      };
      return names[tidy.substring(folder.length).toLowerCase()];
    } on FileSystemException {
      return null; // No such folder, or not ours to look in.
    }
  }

  @override
  Uint8List? read(String file) {
    try {
      return File(file).readAsBytesSync();
    } on FileSystemException {
      return null;
    }
  }
}

/// How a drawing at [host] should name [file]: from its own folder, as
/// `..\parts\plate.dxf`, which still holds when both are moved, or all of the
/// path when that can't be done. nanoCAD and AutoCAD read the same.
String linkPath(String? host, String file) {
  final to = _tidy(file);
  if (host == null) return to;
  final from = _folderOf(_tidy(host)).split('/')..removeLast();
  final parts = to.split('/');
  var same = 0;
  while (same < from.length &&
      same < parts.length - 1 &&
      from[same] == parts[same]) {
    same++;
  }
  // Another drive, or nothing in common but the root.
  if (same == 0 || same == 1 && from.length > 1 && from[0].isEmpty) return to;
  final up = from.length - same;
  return [
    if (up == 0) '.' else for (var i = 0; i < up; i++) '..',
    ...parts.skip(same),
  ].join(r'\');
}

/// When a file was last written and how large it is, or null when it can't be
/// told.
Future<(DateTime, int)?> stampOf(String file) async {
  try {
    final s = await File(file).stat();
    return s.type == FileSystemEntityType.notFound
        ? null
        : (s.modified, s.size);
  } on FileSystemException {
    return null;
  }
}
