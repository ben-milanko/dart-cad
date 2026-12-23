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

/// What each font file in [folders] holds. Looks at every one there, so call
/// it off the UI thread.
Map<String, List<CadFontFace>> scanFonts(List<String> folders) {
  final files = <String, List<CadFontFace>>{};
  for (final folder in folders) {
    final List<FileSystemEntity> found;
    try {
      found = Directory(folder).listSync(recursive: true)
        ..sort((a, b) => a.path.compareTo(b.path));
    } on FileSystemException {
      continue; // Not there, or not for us to read.
    }
    for (final f in found.whereType<File>()) {
      if (!isOutlineFontFile(f.path)) continue;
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
  return files;
}

final _outline = RegExp(r'\.(ttf|otf|ttc|otc)$', caseSensitive: false);

/// Whether [name] is that of a TrueType or OpenType file.
bool isOutlineFontFile(String name) => _outline.hasMatch(name);

/// The fonts in [folders] for a PDF. As slow as [scanFonts]. [language] as in
/// [CadFontLibrary.new].
CadFontLibrary deviceFonts(List<String> folders, {String language = ''}) =>
    CadFontLibrary(scanFonts(folders), readFontFile, language: language);

Uint8List? readFontFile(String path) {
  try {
    return File(path).readAsBytesSync();
  } on FileSystemException {
    return null;
  }
}
