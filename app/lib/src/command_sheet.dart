import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'tools.dart';

/// The draw and modify commands as a sheet (phones).
Future<void> showCommandSheet(BuildContext context, CadViewController c) =>
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      // As tall as the commands need: Erase is last and should not hide.
      isScrollControlled: true,
      builder: (context) {
        Widget grid(String title, List<AppTool> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
            Wrap(
              children: [
                for (final it in items)
                  SizedBox(
                    width: 84,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.pop(context);
                        c.runCommand(it.command);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          children: [
                            it.iconWidget(24),
                            const SizedBox(height: 4),
                            Text(
                              it.labelIn(context),
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                grid(appL10n(context).paletteDraw, [
                  ...drawItems,
                  if (c.layout != null) ...layoutItems,
                ]),
                grid(appL10n(context).paletteModify, modifyItems),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
