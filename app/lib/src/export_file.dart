import 'dart:io' show File;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import 'safe_save.dart';

/// Hands [bytes] to the user as [name]: a save dialog on desktop, a
/// download on the web, the share sheet on phones. [label] names the file
/// type in the dialog. Returns the name it was given, or null when they
/// cancelled.
Future<String?> exportFile(
  BuildContext context,
  Uint8List bytes, {
  required String name,
  required String label,
  required String mimeType,
}) async {
  final file = XFile.fromData(bytes, mimeType: mimeType, name: name);
  if (kIsWeb) {
    await file.saveTo(name);
    return name;
  }
  final desktop = const {
    TargetPlatform.macOS,
    TargetPlatform.windows,
    TargetPlatform.linux,
  }.contains(defaultTargetPlatform);
  if (!desktop) {
    final box = context.findRenderObject() as RenderBox?;
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [name],
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
    return result.status == ShareResultStatus.success ? name : null;
  }
  final extension = name.substring(name.lastIndexOf('.') + 1);
  final location = await getSaveLocation(
    suggestedName: name,
    acceptedTypeGroups: [
      XTypeGroup(label: label, extensions: [extension]),
    ],
  );
  if (location == null) return null;
  var path = location.path;
  if (!path.toLowerCase().endsWith('.$extension')) path = '$path.$extension';
  await SafeSaver.checkReplace(path);
  await File(path).writeAsBytes(bytes, flush: true);
  return path.split(RegExp(r'[/\\]')).last;
}
