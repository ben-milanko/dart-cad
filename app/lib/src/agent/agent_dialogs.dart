import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_l10n.dart';
import '../property_grid.dart';
import 'agent_access.dart';
import 'person_only.dart';

/// Lets the person turn the way in for agents on, and shows how to connect.
/// Not for agents themselves.
Future<void> showAgentDialog(BuildContext context, AgentAccess access) async {
  if (access.agentActs) return;
  await PersonOnly.ask(
    'How agents may use DartCAD.',
    () => showDialog<void>(
      context: context,
      builder: (context) => _AgentDialog(access: access),
    ),
  );
}

class _AgentDialog extends StatelessWidget {
  const _AgentDialog({required this.access});
  final AgentAccess access;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: access,
    builder: (context, _) {
      final l = appL10n(context);
      final theme = Theme.of(context);
      final sizes = CadDensity.of(context);
      return CadAlertDialog(
        title: Text(l.agents),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(l.agentsAllow)),
                  SizedBox(width: sizes.gap),
                  OnOff(value: access.isOn, onChanged: access.turn),
                ],
              ),
              SizedBox(height: sizes.padding),
              Text(
                l.agentsAbout,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (access.error case final e?) ...[
                SizedBox(height: sizes.padding),
                Text(
                  l.agentsFailed(e),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              if (access.isRunning) ...[
                SizedBox(height: sizes.padding * 2),
                Text(l.agentsConnect),
                SizedBox(height: sizes.gap),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: SelectableText(
                    access.connectCommand,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      fontFamilyFallback: const ['Menlo', 'Consolas'],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (access.isRunning) ...[
            TextButton(
              onPressed: access.changeKey,
              child: Text(l.agentsNewKey),
            ),
            TextButton(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: access.connectCommand)),
              child: Text(l.agentsCopy),
            ),
          ],
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.close),
          ),
        ],
      );
    },
  );
}

/// Asks the person whether an agent may replace the file at [path].
Future<bool> askToReplace(BuildContext context, String path) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final l = appL10n(context);
      return CadAlertDialog(
        title: Text(l.agentsReplaceTitle),
        content: Text(l.agentsReplaceBody(path)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.overwrite),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
        ],
      );
    },
  );
  return ok ?? false;
}
