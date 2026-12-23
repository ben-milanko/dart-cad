import 'dart:io';

/// Shows the file at [path] in Finder or the file manager (desktop only).
/// False when that can't be done.
Future<bool> showInFolder(String path) async {
  try {
    if (!await File(path).exists()) return false;
    if (Platform.isWindows) {
      // Explorer takes no quotes round the whole argument, so not
      // `/select,path` as one, and its exit code says nothing.
      await Process.run('explorer.exe', ['/select,', path]);
      return true;
    }
    final result = Platform.isMacOS
        ? await Process.run('open', ['-R', path])
        : await Process.run('xdg-open', [File(path).parent.path]);
    return result.exitCode == 0;
  } on Exception {
    return false;
  }
}
