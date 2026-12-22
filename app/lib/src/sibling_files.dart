import 'dart:io';

import 'package:dart_cad_viewer/dart_cad_viewer.dart';

/// Reads files a drawing references from the folder [path] is in (desktop
/// only), whatever the case of their names, as references often differ in
/// it. Only that folder: a drawing from someone else must not be able to
/// make us open other places, network shares among them.
CadReferenceLoader siblingReader(String path) {
  Map<String, File>? files;
  return (name) {
    try {
      files ??= {
        for (final f in File(path).parent.listSync().whereType<File>())
          f.uri.pathSegments.last.toLowerCase(): f,
      };
      return files![name.toLowerCase()]?.readAsBytesSync();
    } catch (_) {
      return null; // Unreadable (e.g. sandboxed): open without it.
    }
  };
}
