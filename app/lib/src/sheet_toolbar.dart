import 'package:material_ui/material_ui.dart';

import 'tools.dart';

/// A sheet metal tool, in the order the sheet metal page shows them. To add
/// one: a line here, its name and icon in `tools.dart`, its place on the
/// ribbon in `ribbon_layout.dart`, and what it does in the page's `_use`.
enum SheetTool {
  newPart('SMNEW'),
  sketch('SMSKETCH'),
  flange('SMFLANGE', onEdge: true),
  addEdge('SMADDEDGE', onEdge: true),
  hem('SMHEM', onEdge: true),
  jog('SMJOG', onEdge: true),
  bend('SMBEND', onEdge: true),
  stiffener('SMSTIFFENER'),
  corners('SMCORNERS'),
  roundHole('SMHOLE'),
  rectangularHole('SMCUTOUT'),
  roundStamp('SMSTAMP'),
  rectangularStamp('SMSTAMPRECT'),
  louvre('SMLOUVRE'),
  bead('SMBEAD'),
  flat('SMFLAT'),
  drawing('SMDRAWING'),
  lasercut('LASERCUT'),
  export('SMEXPORT');

  const SheetTool(this.command, {this.onEdge = false});

  /// Its name for the command line.
  final String command;

  /// Takes a click on an edge of the part to say where.
  final bool onEdge;

  AppTool get tool => tools[command]!;
}

/// A strip of sheet metal tools, each with its name.
class SheetToolbar extends StatelessWidget {
  const SheetToolbar({
    super.key,
    required this.onTool,
    this.tools = SheetTool.values,
    this.active,
    this.disabled = const {},
  });

  final ValueChanged<SheetTool> onTool;
  final List<SheetTool> tools;

  /// The one that waits for a click on an edge.
  final SheetTool? active;
  final Set<SheetTool> disabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: SizedBox(
        height: 44,
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              for (final t in tools)
                _button(
                  theme,
                  t,
                  t.tool.labelIn(context),
                  !disabled.contains(t),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(ThemeData theme, SheetTool tool, String label, bool enabled) {
    final on = tool == active;
    final color = !enabled
        ? theme.disabledColor
        : on
        ? theme.colorScheme.onSecondaryContainer
        : theme.colorScheme.onSurface;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: on,
      child: Material(
        color: on ? theme.colorScheme.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          // The drawing keeps the keyboard.
          canRequestFocus: false,
          onTap: enabled ? () => onTool(tool) : null,
          child: SizedBox(
            width: 66,
            height: 42,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Opacity(
                  opacity: enabled ? 1 : 0.38,
                  child: tool.tool.iconWidget(),
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    height: 1,
                    fontSize: 10,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
