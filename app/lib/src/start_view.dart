import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'recent_files.dart';

/// Shown before a drawing is open: open button, drop hint, recent files.
class StartView extends StatelessWidget {
  const StartView({
    super.key,
    required this.onOpen,
    this.onNew,
    required this.onOpenRecent,
    required this.recents,
  });

  final VoidCallback onOpen;

  /// Starts an empty drawing.
  final VoidCallback? onNew;
  final ValueChanged<String> onOpenRecent;
  final RecentFiles recents;

  static bool get _canDrop =>
      kIsWeb ||
      const {
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      }.contains(defaultTargetPlatform);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shortcut = defaultTargetPlatform == TargetPlatform.macOS
        ? '⌘O'
        : 'Ctrl+O';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.architecture, size: 72, color: scheme.primary),
              const SizedBox(height: 16),
              Text('DartCAD', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text(
                'View and edit AutoCAD DWG and MicroStation DGN drawings',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: onOpen,
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Open drawing'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                    ),
                  ),
                  if (onNew != null)
                    OutlinedButton.icon(
                      onPressed: onNew,
                      icon: const Icon(Icons.note_add_outlined),
                      label: const Text('New drawing'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _canDrop
                    ? 'or drop a file here · $shortcut'
                    : 'DWG R13–2018, DGN V7 and V8',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              ListenableBuilder(
                listenable: recents,
                builder: (context, _) {
                  final paths = recents.paths;
                  if (paths.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 32),
                    child: Card.outlined(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
                            child: Row(
                              children: [
                                Text(
                                  'Recent',
                                  style: theme.textTheme.titleSmall,
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: recents.clear,
                                  child: const Text('Clear'),
                                ),
                              ],
                            ),
                          ),
                          for (final p in paths)
                            ListTile(
                              dense: true,
                              leading: Icon(
                                p.toLowerCase().endsWith('.dgn')
                                    ? Icons.map_outlined
                                    : Icons.description_outlined,
                              ),
                              title: Text(
                                baseName(p),
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                parentLabel(p),
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () => onOpenRecent(p),
                              trailing: IconButton(
                                tooltip: 'Remove from list',
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () => recents.remove(p),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
