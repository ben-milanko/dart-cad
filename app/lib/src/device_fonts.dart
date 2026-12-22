import 'dart:io';
import 'dart:typed_data';

import 'package:cad_pdf/cad_pdf.dart';

/// Folders the platform keeps its fonts in, those that don't exist
/// included.
List<String> fontFolders() {
  final env = Platform.environment;
  final home = env['HOME'];
  return switch (Platform.operatingSystem) {
    'windows' => [
      '${env['WINDIR'] ?? r'C:\Windows'}\\Fonts',
      if (env['LOCALAPPDATA'] case final d?) '$d\\Microsoft\\Windows\\Fonts',
    ],
    'macos' => [
      '/System/Library/Fonts',
      '/Library/Fonts',
      if (home != null) '$home/Library/Fonts',
    ],
    'ios' => ['/System/Library/Fonts'],
    'android' => ['/system/fonts', '/product/fonts'],
    _ => [
      '/usr/share/fonts',
      '/usr/local/share/fonts',
      if (home != null) ...['$home/.local/share/fonts', '$home/.fonts'],
    ],
  };
}

/// The fonts in [folders]. Looks at every font file there, so call it off
/// the UI thread. [language] as in [CadFontLibrary.new].
CadFontLibrary deviceFonts(List<String> folders, {String language = ''}) {
  final files = <String, List<CadFontFace>>{};
  final kinds = RegExp(r'\.(ttf|otf|ttc|otc)$', caseSensitive: false);
  for (final folder in folders) {
    final List<FileSystemEntity> found;
    try {
      found = Directory(folder).listSync(recursive: true)
        ..sort((a, b) => a.path.compareTo(b.path));
    } on FileSystemException {
      continue; // Not there, or not for us to read.
    }
    for (final f in found.whereType<File>()) {
      if (!kinds.hasMatch(f.path)) continue;
      RandomAccessFile? open;
      try {
        final file = open = f.openSync();
        files[f.path] = readFontFaces((offset, length) {
          file.setPositionSync(offset);
          return file.readSync(length);
        });
      } on FileSystemException {
        continue;
      } finally {
        open?.closeSync();
      }
    }
  }
  return CadFontLibrary(files, _read, language: language);
}

Uint8List? _read(String path) {
  try {
    return File(path).readAsBytesSync();
  } on FileSystemException {
    return null;
  }
}
