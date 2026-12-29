import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'solid_editing.dart';
import 'solid_model.dart';
import 'solid_sketches.dart';
import 'solids_panel.dart';

/// Shown over the bottom of the 3D view while solids are changed there: their
/// name, a menu of what else can be done with them, and a button that ends
/// it. Above that what is waited for, or why the last change was refused.
class SolidEditingBar extends StatelessWidget {
  const SolidEditingBar({
    super.key,
    required this.editing,
    required this.menu,
    this.onDone,
  });

  final SolidEditing editing;

  /// What the menu has.
  final List<Widget> Function(SolidModel) menu;

  /// Called once the work has ended.
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: editing,
    builder: (context, _) {
      final m = editing.model;
      // A sketch has a bar of its own.
      if (m == null || editing.sketching.sketch != null) {
        return const SizedBox.shrink();
      }
      final l = appL10n(context);
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final dense = CadDensity.of(context).dense;
      final error = m.error;
      final hint = error != null
          ? l.sheetCantMake(error)
          : switch (m.pending) {
              SolidKind.subtraction => l.solidPickTool,
              null => null,
              _ => l.solidPickOther,
            };
      final name = m.source.name;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Material(
                color: error != null
                    ? colors.errorContainer
                    : colors.inverseSurface,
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
                          ? colors.onErrorContainer
                          : colors.onInverseSurface,
                    ),
                  ),
                ),
              ),
            ),
          Material(
            elevation: 2,
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: 12,
                end: dense ? 4 : 8,
                top: dense ? 2 : 4,
                bottom: dense ? 2 : 4,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      l.partEditing(
                        name.isEmpty ? editing.part?.block ?? l.solids : name,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  MenuAnchor(
                    menuChildren: menu(m),
                    builder: (context, menu, _) => IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .showMenuTooltip,
                      icon: const Icon(Icons.more_horiz),
                      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: () {
                      editing.close();
                      onDone?.call();
                    },
                    child: Text(l.sketchFinish),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// The solids being changed and their sizes, in the place of [otherwise],
/// which shows when there are none.
class SolidEditingPanel extends StatelessWidget {
  const SolidEditingPanel({
    super.key,
    required this.editing,
    required this.otherwise,
    required this.onPull,
    required this.onShell,
  });

  final SolidEditing editing;
  final Widget otherwise;

  /// Pulls or pushes the face that is picked, or hollows the solid out with
  /// that left open.
  final VoidCallback onPull, onShell;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: editing,
    builder: (context, _) => switch (editing.model) {
      null => otherwise,
      final m => SolidsPanel(
        m,
        edges: editing.edges,
        sketch: editing.sketch,
        // The ribbon has them too, and the sizes are to be seen.
        adds: m.selected == null,
        onPull: onPull,
        onShell: onShell,
        onNewSketch: () => sketchSolid(context, m, editing),
        onEditSketch: () => editSolidSketch(context, m, editing),
        onSketchOnFace: editing.face == null
            ? null
            : (cut) => sketchOnSolid(
                context,
                m,
                editing.face!,
                cut: cut,
                editing: editing,
              ),
      ),
    },
  );
}
