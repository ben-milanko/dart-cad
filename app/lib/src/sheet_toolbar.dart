import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';

/// A sheet metal tool. The main window and the sheet metal page both show
/// them, in this order. To add one: a line here, its label below, and what
/// it does in the page's `_use`.
enum SheetTool {
  newPart('SMNEW', Icons.note_add_outlined),
  sketch('SMSKETCH', Icons.draw_outlined),
  flange('SMFLANGE', Icons.turn_left, onEdge: true),
  hem('SMHEM', Icons.u_turn_left, onEdge: true),
  jog('SMJOG', Icons.stairs_outlined, onEdge: true),
  bend('SMBEND', Icons.keyboard_return, onEdge: true),
  corners('SMCORNERS', Icons.rounded_corner),
  roundHole('SMHOLE', Icons.circle_outlined),
  rectangularHole('SMCUTOUT', Icons.rectangle_outlined),
  roundStamp('SMSTAMP', Icons.album_outlined),
  rectangularStamp('SMSTAMPRECT', Icons.branding_watermark_outlined),
  louvre('SMLOUVRE', Icons.blinds_outlined),
  flat('SMFLAT', Icons.add_to_photos_outlined),
  drawing('SMDRAWING', Icons.architecture),
  lasercut('LASERCUT', Icons.content_cut),
  export('SMEXPORT', Icons.file_upload_outlined);

  const SheetTool(this.command, this.icon, {this.onEdge = false});

  /// Its name for the command line.
  final String command;
  final IconData icon;

  /// Takes a click on an edge of the part to say where.
  final bool onEdge;

  String label(AppLocalizations l) => switch (this) {
    newPart => l.sheetNewPart,
    sketch => l.sketchEdit,
    flange => l.sheetAddFlange,
    hem => l.sheetAddHem,
    jog => l.sheetAddJog,
    bend => l.sheetAddBend,
    corners => l.sheetCloseCorners,
    roundHole => l.sheetRoundHole,
    rectangularHole => l.sheetRectangularHole,
    roundStamp => l.sheetRoundStamp,
    rectangularStamp => l.sheetRectangularStamp,
    louvre => l.sheetAddLouvre,
    flat => l.sheetFlatPattern,
    drawing => l.workshopDrawing,
    lasercut => l.lasercutFile,
    export => l.sheetExport,
  };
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
    final l = appL10n(context);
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
                _button(theme, t, t.label(l), !disabled.contains(t)),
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
                Icon(tool.icon, size: 16, color: color),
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

/// Whether the main window shows the toolbar, persisted.
class SheetToolbarChoice extends ValueNotifier<bool> {
  SheetToolbarChoice() : super(true) {
    _load();
  }

  static const _key = 'sheetToolbar';
  SharedPreferencesAsync? _prefs;

  Future<void> _load() async {
    try {
      final prefs = _prefs = SharedPreferencesAsync();
      final saved = await prefs.getBool(_key);
      if (!_disposed && saved != null) value = saved;
    } catch (_) {
      // No storage: shown each time.
    }
  }

  void toggle() {
    value = !value;
    _prefs?.setBool(_key, value).catchError((_) {});
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
