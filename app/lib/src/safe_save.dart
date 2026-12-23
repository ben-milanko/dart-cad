import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path_provider/path_provider.dart';

/// Writes drawings over existing files so that a save cut short (a crash, a
/// power cut, a full disk) doesn't cost the user the file they had.
///
/// The new content goes to a hidden file beside the original, which is then
/// renamed over it: there is always one whole version or the other.
///
/// That needs write access to the folder. The macOS sandbox only gives the
/// app the file the user picked, and a folder may be read-only. There the
/// new content is first kept in the app's own folder, then written over the
/// original in place. If that is cut short, [finishInterrupted] completes it
/// when the drawing is next opened.
///
/// Desktop only: phones save through the share sheet and browsers download,
/// so neither ever writes over the original.
class SafeSaver {
  SafeSaver({Future<Directory> Function()? supportDirectory})
    : _support = supportDirectory ?? getApplicationSupportDirectory;

  /// Asked before a file that is there is replaced, by a save or an export.
  /// Null lets all go ahead.
  static Future<bool> Function(String path)? mayReplace;

  /// Throws a [FileSystemException] when [path] is there and [mayReplace]
  /// says no.
  static Future<void> checkReplace(String path) async {
    final ask = mayReplace;
    if (ask == null || !await File(path).exists()) return;
    if (!await ask(path)) {
      throw FileSystemException('Not allowed to replace', path);
    }
  }

  final Future<Directory> Function() _support;

  /// The save under way. Saves run one at a time, so that two of the same
  /// file can't mix.
  Future<void> _last = Future.value();

  Future<void> write(String path, Uint8List bytes) async {
    await checkReplace(path);
    final save = _last.then((_) => _write(path, bytes));
    _last = save.then((_) {}, onError: (_) {});
    await save;
  }

  Future<void> _write(String path, Uint8List bytes) async {
    final stat = await FileStat.stat(path);
    if (stat.type != FileSystemEntityType.file) {
      // Nothing there to lose.
      await File(path).writeAsBytes(bytes, flush: true);
      return;
    }
    // Replace what a link points to, not the link.
    final target = await File(path).resolveSymbolicLinks();
    if (!await _swap(target, stat, bytes)) await _writeInPlace(target, bytes);
    await _forget(target);
  }

  /// False, with the original untouched, where a file can't be swapped in.
  Future<bool> _swap(String target, FileStat stat, Uint8List bytes) async {
    final file = File(target);
    final name = file.uri.pathSegments.last;
    final temp = File('${file.parent.path}/.$name.$pid.tmp');
    try {
      try {
        // Starting from a copy keeps the original's permissions (and on
        // macOS its extended attributes).
        await file.copy(temp.path);
      } on FileSystemException {
        return false;
      }
      // The umask can take permissions away from the copy.
      if ((await temp.stat()).mode != stat.mode) return false;
      await temp.writeAsBytes(bytes, flush: true);
      try {
        await temp.rename(target);
      } on FileSystemException {
        return false; // Windows, while another program has the file open
      }
      return true;
    } finally {
      await _delete(temp);
    }
  }

  Future<void> _writeInPlace(String target, Uint8List bytes) async {
    final before = await File(target).readAsBytes();
    final kept = await keep(target, bytes);
    final RandomAccessFile out;
    try {
      // Append mode, because write mode empties the file on opening it.
      out = await File(target).open(mode: FileMode.append);
    } catch (_) {
      await _delete(kept);
      rethrow;
    }
    try {
      await _replace(out, bytes);
    } catch (_) {
      // The old content fitted before, so it should again. If not, leave
      // the kept copy for [finishInterrupted].
      try {
        await _replace(out, before);
        await _delete(kept);
      } on FileSystemException {
        // Report the first failure.
      }
      rethrow;
    } finally {
      await out.close();
    }
  }

  static Future<void> _replace(RandomAccessFile out, Uint8List bytes) async {
    await out.truncate(0);
    await out.setPosition(0);
    await out.writeFrom(bytes);
    await out.flush();
  }

  /// Completes a save of [path] that was cut short while writing in place.
  /// Leaves the file alone unless it is plainly an unfinished copy of what
  /// was being saved. Never throws.
  Future<void> finishInterrupted(String path) {
    final done = _last.then((_) => _finish(path));
    _last = done;
    return done;
  }

  Future<void> _finish(String path) async {
    try {
      final all = await _kept();
      if (all.isEmpty) return;
      final target = await File(path).resolveSymbolicLinks();
      for (final file in all) {
        final bytes = await _contentFor(file, target);
        if (bytes == null) continue;
        final now = await File(target).readAsBytes();
        if (!isUnfinished(now, bytes)) continue;
        await File(target).writeAsBytes(bytes, flush: true);
        await _delete(file);
        return;
      }
    } on FileSystemException {
      // Open the file as it is; the kept copy stays for another try.
    } on MissingPlatformDirectoryException {
      // Nothing can have been kept.
    }
  }

  /// Whether [now] is what a write of [whole] leaves when it stops part way:
  /// its beginning, perhaps with zeros where the data never reached the disk.
  @visibleForTesting
  static bool isUnfinished(Uint8List now, Uint8List whole) {
    if (now.length > whole.length) return false;
    var i = 0;
    while (i < now.length && now[i] == whole[i]) {
      i++;
    }
    if (i == whole.length) return false;
    while (i < now.length && now[i] == 0) {
      i++;
    }
    return i == now.length;
  }

  Future<Directory> _folder() async =>
      Directory('${(await _support()).path}/unfinished_saves');

  /// Stores [bytes], on their way to [target], in the app's own folder: the
  /// path as a line of JSON, then the content.
  @visibleForTesting
  Future<File> keep(String target, Uint8List bytes) async {
    final dir = await (await _folder()).create(recursive: true);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final part = File('${dir.path}/$stamp-$pid.part');
    try {
      final content = BytesBuilder(copy: false)
        ..add(utf8.encode('${jsonEncode(target)}\n'))
        ..add(bytes);
      await part.writeAsBytes(content.takeBytes(), flush: true);
      // Only a whole copy gets the name that is looked for.
      return await part.rename('${dir.path}/$stamp-$pid.save');
    } catch (_) {
      await _delete(part);
      rethrow;
    }
  }

  /// The kept copies, newest first.
  Future<List<File>> _kept() async {
    final dir = await _folder();
    if (!await dir.exists()) return const [];
    return [
      await for (final f in dir.list())
        if (f is File && f.path.endsWith('.save')) f,
    ]..sort((a, b) => b.path.compareTo(a.path));
  }

  /// What [kept] holds, if it was on its way to [target].
  static Future<Uint8List?> _contentFor(File kept, String target) async {
    final prefix = utf8.encode('${jsonEncode(target)}\n');
    final bytes = await kept.readAsBytes();
    if (bytes.length < prefix.length) return null;
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[i] != prefix[i]) return null;
    }
    return Uint8List.sublistView(bytes, prefix.length);
  }

  /// Drops the copies kept for [target], now that it is saved.
  Future<void> _forget(String target) async {
    try {
      for (final file in await _kept()) {
        if (await _contentFor(file, target) != null) await _delete(file);
      }
    } on FileSystemException {
      // The save itself succeeded.
    } on MissingPlatformDirectoryException {
      // Nothing can have been kept.
    }
  }

  static Future<void> _delete(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // Left behind; harmless.
    }
  }
}
