import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';

/// Number of warnings and errors the reader reported.
int problemCount(CadDrawing d) =>
    d.diagnostics.where((x) => x.level != CadDiagnosticLevel.info).length;

/// Facts about the open drawing and what the reader had to say about it.
Future<void> showDrawingInfo(
  BuildContext context,
  String name,
  CadViewController c,
) {
  final d = c.drawing;
  final theme = Theme.of(context);
  final l = appL10n(context);
  String n(int v) => NumberFormat.decimalPattern(l.localeName).format(v);
  final layouts = [
    for (final s in c.spaces)
      if (s is CadLayoutSpace) s.layout.name,
  ];
  final rows = <(String, String)>[
    (l.infoFormat, describeDrawing(d, cadL10n(context))),
    if (d.version.isNotEmpty) (l.infoVersion, d.version),
    (
      l.infoUnits,
      d.units == CadUnits.unitless ? l.unitsNotSet : l.unitName(d.units.name),
    ),
    (l.infoModelEntities, n(d.modelSpace.length)),
    (l.infoLayers, n(d.layers.length)),
    (l.infoBlocks, n(d.blocks.length)),
    (l.infoLayouts, layouts.isEmpty ? l.infoNone : layouts.join(', ')),
  ];
  final diags = [...d.diagnostics]
    ..sort((a, b) => b.level.index.compareTo(a.level.index));

  return showDialog(
    context: context,
    builder: (context) => CadAlertDialog(
      title: Text(name, overflow: TextOverflow.ellipsis),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Table(
                columnWidths: const {0: IntrinsicColumnWidth()},
                children: [
                  for (final (k, v) in rows)
                    TableRow(
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            0,
                            4,
                            16,
                            4,
                          ),
                          child: Text(
                            k,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: SelectableText(v),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                diags.isEmpty
                    ? l.readWithoutProblems
                    : l.readerMessages(diags.length),
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              for (final x in diags.take(200))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  leading: Icon(
                    switch (x.level) {
                      CadDiagnosticLevel.error => Icons.error_outline,
                      CadDiagnosticLevel.warning => Icons.warning_amber_rounded,
                      CadDiagnosticLevel.info => Icons.info_outline,
                    },
                    size: 18,
                    color: switch (x.level) {
                      CadDiagnosticLevel.error => theme.colorScheme.error,
                      CadDiagnosticLevel.warning => Colors.orange,
                      CadDiagnosticLevel.info =>
                        theme.colorScheme.onSurfaceVariant,
                    },
                  ),
                  title: SelectableText(x.message),
                ),
              if (diags.length > 200)
                Text(
                  l.moreMessages(diags.length - 200),
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      ],
    ),
  );
}
