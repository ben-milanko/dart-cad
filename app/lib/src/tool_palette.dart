import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'cad_icons.dart';

/// A draw or modify command for the palette.
class PaletteItem {
  const PaletteItem(
    this.command,
    this.label,
    this.alias, {
    this.icon,
    this.glyph,
    this.inContextMenu = true,
  });

  /// English command name, alias and display [label]; [labelIn] gives
  /// the label in the UI language.
  final String command, label, alias;
  final IconData? icon;
  final CadGlyph? glyph;

  /// Whether the selection's context menu lists it. Commands that pick
  /// their own objects can stay out, to keep the menu on screen.
  final bool inContextMenu;

  String labelIn(BuildContext context) =>
      commandLabel(command, cadL10n(context));

  Widget iconWidget([double size = 20]) =>
      glyph != null ? CadIcon(glyph!, size: size) : Icon(icon, size: size);
}

const drawItems = [
  PaletteItem('LINE', 'Line', 'L', glyph: CadGlyph.line),
  PaletteItem('PLINE', 'Polyline', 'PL', glyph: CadGlyph.polyline),
  PaletteItem('CIRCLE', 'Circle', 'C', glyph: CadGlyph.circle),
  PaletteItem('ARC', 'Arc', 'A', glyph: CadGlyph.arc),
  PaletteItem('RECTANG', 'Rectangle', 'REC', glyph: CadGlyph.rectangle),
  PaletteItem('ELLIPSE', 'Ellipse', 'EL', glyph: CadGlyph.ellipse),
  PaletteItem('POLYGON', 'Polygon', 'POL', glyph: CadGlyph.polygon),
  PaletteItem('TEXT', 'Text', 'T', glyph: CadGlyph.text),
  PaletteItem('MTEXT', 'MText', 'MT', icon: Icons.notes),
  PaletteItem('POINT', 'Point', 'PO', glyph: CadGlyph.point),
  PaletteItem('DIMLINEAR', 'Dimension', 'DLI', glyph: CadGlyph.dimension),
  PaletteItem('LEADER', 'Leader', 'LE', icon: Icons.call_received),
  PaletteItem('HATCH', 'Hatch', 'H', icon: Icons.texture),
  PaletteItem('BLOCK', 'Block', 'B', icon: Icons.widgets_outlined),
  PaletteItem('INSERT', 'Insert block', 'I', icon: Icons.add_box_outlined),
  PaletteItem('BEDIT', 'Edit block', 'BE', icon: Icons.edit_note),
  PaletteItem('ATTDEF', 'Attribute', 'ATT', icon: Icons.label_outline),
];

/// Commands for layouts only.
const layoutItems = [
  PaletteItem('MVIEW', 'Viewport', 'MV', icon: Icons.picture_in_picture_alt),
  PaletteItem('VPCLIP', 'Clip viewport', 'VPCLIP', icon: Icons.crop),
];

const modifyItems = [
  PaletteItem('MOVE', 'Move', 'M', icon: Icons.open_with),
  PaletteItem('COPY', 'Copy', 'CO', icon: Icons.copy_all_outlined),
  PaletteItem('ROTATE', 'Rotate', 'RO', icon: Icons.rotate_right),
  PaletteItem('SCALE', 'Scale', 'SC', icon: Icons.open_in_full),
  PaletteItem('MIRROR', 'Mirror', 'MI', icon: Icons.flip),
  PaletteItem('OFFSET', 'Offset', 'O', glyph: CadGlyph.offset),
  PaletteItem('STRETCH', 'Stretch', 'S', icon: Icons.unfold_more_double),
  PaletteItem('TRIM', 'Trim', 'TR', icon: Icons.content_cut),
  PaletteItem('EXTEND', 'Extend', 'EX', icon: Icons.keyboard_tab),
  PaletteItem('FILLET', 'Fillet', 'F', icon: Icons.rounded_corner),
  PaletteItem(
    'CHAMFER',
    'Chamfer',
    'CHA',
    glyph: CadGlyph.chamfer,
    inContextMenu: false,
  ),
  PaletteItem(
    'BREAK',
    'Break',
    'BR',
    glyph: CadGlyph.breakLine,
    inContextMenu: false,
  ),
  PaletteItem('ARRAY', 'Array', 'AR', icon: Icons.grid_view),
  PaletteItem('JOIN', 'Join', 'J', icon: Icons.merge_type),
  PaletteItem('EXPLODE', 'Explode', 'X', icon: Icons.scatter_plot_outlined),
  PaletteItem(
    'MATCHPROP',
    'Match properties',
    'MA',
    icon: Icons.format_paint_outlined,
  ),
  PaletteItem('ERASE', 'Erase', 'E', icon: Icons.delete_outline),
];

/// Vertical strip of draw and modify commands (desktop), like AutoCAD's
/// Draw and Modify panels.
class ToolPalette extends StatelessWidget {
  const ToolPalette({super.key, required this.controller, this.onUsed});

  final CadViewController controller;

  /// Called after a command starts (to refocus the drawing).
  final VoidCallback? onUsed;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    Widget button(PaletteItem it) {
      final active = c.command?.name == it.command;
      return Tooltip(
        message: '${it.labelIn(context)} (${it.alias})',
        waitDuration: const Duration(milliseconds: 300),
        child: IconButton(
          isSelected: active,
          style: IconButton.styleFrom(visualDensity: sizes.tight),
          icon: it.iconWidget(sizes.dense ? sizes.icon + 2 : 20),
          onPressed: () {
            c.runCommand(it.command);
            onUsed?.call();
          },
        ),
      );
    }

    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) => SingleChildScrollView(
          padding: EdgeInsets.symmetric(vertical: sizes.dense ? 2 : 6),
          child: Column(
            children: [
              _Label(appL10n(context).paletteDraw, theme),
              for (final it in drawItems) button(it),
              if (c.layout != null)
                for (final it in layoutItems) button(it),
              Padding(
                padding: EdgeInsets.symmetric(vertical: sizes.dense ? 3 : 6),
                child: const SizedBox(width: 28, child: Divider(height: 1)),
              ),
              _Label(appL10n(context).paletteModify, theme),
              for (final it in modifyItems) button(it),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, this.theme);
  final String text;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Text(
      text,
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// The draw and modify commands as a sheet (phones).
Future<void> showCommandSheet(BuildContext context, CadViewController c) =>
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      // As tall as the commands need: Erase is last and should not hide.
      isScrollControlled: true,
      builder: (context) {
        Widget grid(String title, List<PaletteItem> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
            Wrap(
              children: [
                for (final it in items)
                  SizedBox(
                    width: 84,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.pop(context);
                        c.runCommand(it.command);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          children: [
                            it.iconWidget(24),
                            const SizedBox(height: 4),
                            Text(
                              it.labelIn(context),
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                grid(appL10n(context).paletteDraw, [
                  ...drawItems,
                  if (c.layout != null) ...layoutItems,
                ]),
                grid(appL10n(context).paletteModify, modifyItems),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
