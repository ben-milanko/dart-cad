import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'part_editing.dart';
import 'part_sketch.dart';
import 'part_widgets.dart';
import 'sheet_metal_panel.dart';
import 'sheet_toolbar.dart';
import 'sketch_widgets.dart';
import 'solid_editing.dart';

/// Shown over the bottom of the 3D view while a part is changed or sketched
/// there: its name, how far it is folded, and a button that ends it. Above
/// that what the tool waits for, or why the last change was refused.
class PartEditingBar extends StatelessWidget {
  const PartEditingBar({
    super.key,
    required this.editing,
    this.solids,
    this.onDone,
  });

  final PartEditing editing;
  PartSketching get _sketching => editing.sketching;

  /// Those that the sketch can be for instead.
  final SolidEditing? solids;

  /// Called once the work has ended.
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([editing, _sketching]),
    builder: (context, _) => switch (_sketching.sketch) {
      null => _bar(context),
      final sketch => ListenableBuilder(
        listenable: sketch,
        builder: (context, _) => _bar(context),
      ),
    },
  );

  Widget _bar(BuildContext context) {
    final m = editing.model, part = editing.part;
    final sketch = _sketching.sketch;
    if (m == null && sketch == null) return const SizedBox.shrink();
    final l = appL10n(context);
    final name = switch ((part, solids?.part)) {
      (final part?, _) => partName(m!.source.name, part),
      (_, final part?) => partName(solids!.model!.source.name, part),
      _ => null,
    };
    final theme = Theme.of(context);
    final dense = CadDensity.of(context).dense;
    final error = sketch != null
        ? sketchMessage(context, sketch.model, problem: sketch.problem)
        : m!.error == null
        ? null
        : l.sheetCantMake(m.error!);
    final hint =
        error ??
        (sketch != null
            ? sketchHint(context, sketch.model, start: sketch.startHint)
            : editing.tool != null
            ? l.sheetClickEdge
            : null);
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
                        name == null ? l.sheetNewPart : l.partEditing(name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (sketch != null) ...[
                      TextButton(
                        onPressed: () async {
                          if (sketch.model.dirty &&
                              !await askDiscard(context)) {
                            return;
                          }
                          if (_sketching.sketch != sketch) return;
                          _sketching.cancel();
                          onDone?.call();
                        },
                        child: Text(l.cancel),
                      ),
                      const SizedBox(width: 8),
                    ] else ...[
                      if (roomy)
                        Text(l.sheetFlat, style: theme.textTheme.bodySmall),
                      SizedBox(
                        width: roomy ? 130 : 90,
                        height: dense ? 24 : 40,
                        child: Slider(
                          value: m!.fold,
                          onChanged: (v) => m.fold = v,
                        ),
                      ),
                      if (roomy)
                        Text(l.sheetFolded, style: theme.textTheme.bodySmall),
                      const SizedBox(width: 12),
                    ],
                    FilledButton(
                      onPressed: () {
                        if (sketch == null) {
                          editing.close();
                        } else if (!_sketching.finish()) {
                          return;
                        }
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
  }

  /// What to call the part that [insert] shows.
  static String partName(String name, CadInsert insert) =>
      name.isEmpty ? insert.block : name;
}

/// The constraints of the sketch that is open, or the sizes of the part that
/// is being changed, in the place of the properties, which show instead when
/// there is neither.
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
    listenable: Listenable.merge([editing, editing.sketching]),
    builder: (context, _) =>
        switch ((editing.sketching.sketch, editing.model)) {
          (final sketch?, _) => SketchPanel(sketch.model),
          (_, final m?) => SheetMetalPanel(
            m,
            addingEdge: editing.tool == SheetTool.addEdge,
            onAddEdge: () => editing.use(SheetTool.addEdge),
            onSketch: onSketch,
            onProfile: onProfile,
          ),
          _ => properties,
        },
  );
}
