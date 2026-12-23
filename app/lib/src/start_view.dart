import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'recent_files.dart';
import 'shortcuts.dart';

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
    final l = appL10n(context);
    final shortcut = shortcutLabel(LogicalKeyboardKey.keyO);
    final view = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.architecture, size: 72, color: scheme.primary),
              const SizedBox(height: 16),
              Text(l.appTitle, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text(
                l.appTagline,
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
                    label: Text(l.openDrawing),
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
                      label: Text(l.newDrawing),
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
                _canDrop ? l.dropHint(shortcut) : l.supportedFormats,
                textAlign: TextAlign.center,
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
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              16,
                              8,
                              4,
                              0,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l.recentFiles,
                                    style: theme.textTheme.titleSmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                TextButton(
                                  onPressed: recents.clear,
                                  child: Text(l.clearRecent),
                                ),
                              ],
                            ),
                          ),
                          for (final p in paths)
                            CadContextMenu(
                              items: () => [
                                CadMenuItem(
                                  l.openDrawing,
                                  () => onOpenRecent(p),
                                  icon: Icons.folder_open,
                                ),
                                CadMenuItem(
                                  l.removeFromList,
                                  () => recents.remove(p),
                                  icon: Icons.close,
                                ),
                              ],
                              child: ListTile(
                                dense: true,
                                leading: Icon(switch (p
                                    .toLowerCase()
                                    .split('.')
                                    .last) {
                                  'dgn' => Icons.map_outlined,
                                  'pdf' => Icons.picture_as_pdf_outlined,
                                  _ => Icons.description_outlined,
                                }),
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
                                  tooltip: l.removeFromList,
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () => recents.remove(p),
                                ),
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
    // With nothing in focus the page around this hears no shortcuts.
    return Focus(autofocus: true, skipTraversal: true, child: view);
  }
}
