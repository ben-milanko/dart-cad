import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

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
  final layouts = [
    for (final s in c.spaces)
      if (s is CadLayoutSpace) s.layout.name,
  ];
  final rows = <(String, String)>[
    ('Format', describeDrawing(d)),
    if (d.version.isNotEmpty) ('Version', d.version),
    ('Units', d.units == CadUnits.unitless ? 'Not set' : d.units.name),
    ('Model entities', '${d.modelSpace.length}'),
    ('Layers', '${d.layers.length}'),
    ('Blocks', '${d.blocks.length}'),
    ('Layouts', layouts.isEmpty ? 'None' : layouts.join(', ')),
  ];
  final diags = [...d.diagnostics]
    ..sort((a, b) => b.level.index.compareTo(a.level.index));

  return showDialog(
    context: context,
    builder: (context) => AlertDialog(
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
                          padding: const EdgeInsets.fromLTRB(0, 4, 16, 4),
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
                    ? 'Read without problems.'
                    : 'Reader messages (${diags.length})',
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
                  '…and ${diags.length - 200} more',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
