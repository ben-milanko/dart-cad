import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'part_editing.dart';
import 'sheet_metal_panel.dart';

/// Shown over the bottom of the 3D view while a part is changed there: its
/// name, how far it is folded, and a button that ends it. Above that what
/// the tool waits for, or why the last change was refused.
class PartEditingBar extends StatelessWidget {
  const PartEditingBar({super.key, required this.editing, this.onDone});

  final PartEditing editing;

  /// Called once the work has ended.
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: editing,
    builder: (context, _) {
      final m = editing.model, part = editing.part;
      if (m == null || part == null) return const SizedBox.shrink();
      final l = appL10n(context);
      final theme = Theme.of(context);
      final dense = CadDensity.of(context).dense;
      final error = m.error;
      final hint = error != null
          ? l.sheetCantMake(error)
          : editing.tool != null
          ? l.sheetClickEdge
          : null;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Material(
                color: error != null
                    ? theme.colorScheme.errorContainer
                    : theme.colorScheme.inverseSurface,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(
                    hint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: error != null
                          ? theme.colorScheme.onErrorContainer
                          : theme.colorScheme.onInverseSurface,
                    ),
                  ),
                ),
              ),
            ),
          Material(
            elevation: 2,
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: 12,
                end: dense ? 4 : 8,
                top: dense ? 2 : 4,
                bottom: dense ? 2 : 4,
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  final roomy = box.maxWidth >= 500;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          l.partEditing(partName(m.source.name, part)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      if (roomy)
                        Text(l.sheetFlat, style: theme.textTheme.bodySmall),
                      SizedBox(
                        width: roomy ? 130 : 90,
                        height: dense ? 24 : 40,
                        child: Slider(
                          value: m.fold,
                          onChanged: (v) => m.fold = v,
                        ),
                      ),
                      if (roomy)
                        Text(l.sheetFolded, style: theme.textTheme.bodySmall),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: () {
                          editing.close();
                          onDone?.call();
                        },
                        child: Text(l.sketchFinish),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      );
    },
  );

  /// What to call the part that [insert] shows.
  static String partName(String name, CadInsert insert) =>
      name.isEmpty ? insert.block : name;
}

/// The sizes of the part that is being changed, in the place of the
/// properties, which show instead when there is none.
class PartEditingPanel extends StatelessWidget {
  const PartEditingPanel({
    super.key,
    required this.editing,
    required this.onSketch,
    required this.onProfile,
    required this.properties,
  });

  final PartEditing editing;
  final VoidCallback onSketch, onProfile;
  final Widget properties;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: editing,
    builder: (context, _) => switch (editing.model) {
      null => properties,
      final m => SheetMetalPanel(m, onSketch: onSketch, onProfile: onProfile),
    },
  );
}
