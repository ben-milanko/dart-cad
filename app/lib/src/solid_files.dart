import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'export_file.dart';
import 'part_widgets.dart';
import 'solid_model.dart';
import 'solids_panel.dart';

/// Extension of a saved set of solids.
const solidsExtension = 'dcsolid';

/// The files that can be made of solids.
enum SolidFile {
  /// This app's own, to go on with.
  own,
  step,
  stl,
}

/// Makes a [file] of [m] called [name], without an extension. Returns what it
/// was saved as, or null when that was cancelled. Throws what went wrong.
Future<String?> exportSolids(
  BuildContext context,
  SolidModel m,
  SolidFile file, {
  required String name,
}) => switch (file) {
  SolidFile.own => exportFile(
    context,
    m.encode(),
    name: '$name.$solidsExtension',
    label: appL10n(context).solids,
    mimeType: 'application/json',
  ),
  SolidFile.step => exportFile(
    context,
    m.encodeStepFile((i) => solidRowName(context, m, [i])),
    name: '$name.step',
    label: 'STEP',
    mimeType: 'model/step',
  ),
  SolidFile.stl => exportFile(
    context,
    m.encodeStlFile(),
    name: '$name.stl',
    label: 'STL',
    mimeType: 'model/stl',
  ),
};

/// Asks for a file that [exportSolids] made. Null when cancelled. Throws a
/// message for the reader when it can't be read.
Future<SolidModel?> pickSolids(BuildContext context) async {
  final l = appL10n(context);
  XFile? file;
  try {
    file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: l.solids,
          extensions: const [solidsExtension],
          uniformTypeIdentifiers: const ['public.data'],
        ),
      ],
    );
    return file == null ? null : SolidModel.decode(await file.readAsBytes());
  } catch (e) {
    throw SolidFileException(
      l.couldNotRead(
        file?.name ?? l.solids,
        e is FormatException ? e.message : '$e',
      ),
    );
  }
}

/// Why a file of solids can't be read, in the language of the reader.
class SolidFileException implements Exception {
  const SolidFileException(this.message);
  final String message;
}

/// What a menu offers to do with [m] as a whole.
List<Widget> solidFileItems(
  BuildContext context,
  SolidModel m, {
  required VoidCallback onOpen,
  required ValueChanged<SolidFile> onExport,
  required VoidCallback onDraw,
  LogicalKeyboardKey? openKey,
  LogicalKeyboardKey? saveKey,
}) {
  final l = appL10n(context);
  VoidCallback? some(VoidCallback f) => m.solids.isEmpty ? null : f;
  return [
    PartMenuItem(Icons.folder_open, l.solidOpen, onOpen, shortcut: openKey),
    PartMenuItem(
      Icons.save_outlined,
      l.partSaveFile,
      some(() => onExport(SolidFile.own)),
      shortcut: saveKey,
    ),
    const Divider(height: 1),
    PartMenuItem(Icons.architecture, l.workshopDrawingMenu, some(onDraw)),
    PartMenuItem(
      Icons.view_in_ar,
      l.solidExportStep,
      some(() => onExport(SolidFile.step)),
    ),
    PartMenuItem(
      Icons.change_history,
      l.solidExportStl,
      some(() => onExport(SolidFile.stl)),
    ),
  ];
}
