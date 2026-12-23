import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'cad_icons.dart';
import 'drawing_links.dart';

/// The other drawings that this one shows, with how each is: up to date,
/// changed since it was read, or not to be found. Pointing at one lights up
/// its copies, a click selects them and a second one zooms to them.
class LinkPanel extends StatefulWidget {
  const LinkPanel({
    super.key,
    required this.controller,
    required this.links,
    required this.onAttach,
    required this.onReload,
    required this.onFind,
    required this.onOpen,
  });

  final CadViewController controller;
  final DrawingLinks links;

  /// Picks a file to show here too.
  final VoidCallback onAttach;

  /// Reads the references with these names again.
  final void Function(List<String> names) onReload;

  /// Picks another file for the reference.
  final void Function(CadBlock link) onFind;

  /// Opens its file in a tab.
  final void Function(CadBlock link) onOpen;

  @override
  State<LinkPanel> createState() => _LinkPanelState();
}

class _LinkPanelState extends State<LinkPanel> {
  final _twice = SecondClick();

  void _tap(String name) {
    final c = widget.controller;
    // Zooming on the second click, so that the first needn't wait.
    if (_twice(name) || !c.editable) {
      c.zoomToBlock(name);
    } else {
      c.selectBlock(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller, links = widget.links;
    final l = appL10n(context), s = cadL10n(context);
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([c.changes, links]),
      builder: (context, _) {
        final all = links.all;
        final counts = blockReferences(c.drawing);
        final selected = {
          for (final e in c.selection)
            if (e is CadInsert) e.block.toUpperCase(),
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.all(sizes.dense ? 4 : 12),
              child: Wrap(
                spacing: sizes.gap,
                runSpacing: sizes.gap,
                children: [
                  OutlinedButton.icon(
                    onPressed: c.editable ? widget.onAttach : null,
                    icon: CadIcon(CadGlyph.linkFile, size: sizes.icon),
                    label: Text(s.commandXattach),
                  ),
                  OutlinedButton.icon(
                    onPressed: all.isEmpty
                        ? null
                        : () => widget.onReload([for (final b in all) b.name]),
                    icon: Icon(Icons.refresh, size: sizes.icon),
                    label: Text(l.linksReload),
                  ),
                ],
              ),
            ),
            Expanded(
              child: all.isEmpty
                  ? Padding(
                      padding: EdgeInsets.all(sizes.padding),
                      child: Text(
                        s.noteNoXrefs,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemExtent: sizes.row,
                      itemCount: all.length,
                      itemBuilder: (context, i) => _LinkRow(
                        key: ValueKey(all[i].name),
                        panel: widget,
                        block: all[i],
                        count: counts[all[i].name.toUpperCase()] ?? 0,
                        chosen: selected.contains(all[i].name.toUpperCase()),
                        onTap: () => _tap(all[i].name),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    super.key,
    required this.panel,
    required this.block,
    required this.count,
    required this.chosen,
    required this.onTap,
  });

  final LinkPanel panel;
  final CadBlock block;

  /// How many times the drawing shows it.
  final int count;

  final bool chosen;
  final VoidCallback onTap;

  /// What the row's button and a right-click on it offer.
  List<Widget> _items(BuildContext context) {
    final c = panel.controller, name = block.name;
    final l = appL10n(context), s = cadL10n(context);
    final loaded = c.xrefs?.contentsOf(block) != null;
    return [
      CadMenuItem(
        l.linkOpen,
        panel.links.fileOf(block) == null ? null : () => panel.onOpen(block),
        icon: Icons.open_in_new,
      ),
      CadMenuItem(
        s.keywordReload,
        () => panel.onReload([name]),
        icon: Icons.refresh,
      ),
      if (c.editable)
        CadMenuItem(
          l.linkFind,
          () => panel.onFind(block),
          icon: Icons.folder_open,
        ),
      const CadMenuDivider(),
      if (c.editable)
        CadMenuItem(
          s.selectBlockCopies,
          count == 0 ? null : () => c.selectBlock(name),
          icon: Icons.select_all,
        ),
      CadMenuItem(
        s.zoomToBlockCopies,
        count == 0 ? null : () => c.zoomToBlock(name),
        icon: Icons.zoom_in,
      ),
      if (c.editable) ...[
        const CadMenuDivider(),
        CadMenuItem(
          l.linkBind,
          loaded ? () => c.bindXref(name) : null,
          icon: Icons.input,
        ),
        CadMenuItem(
          s.keywordDetach,
          () => c.detachXref(name),
          icon: Icons.link_off,
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sizes = CadDensity.of(context);
    final links = panel.links, c = panel.controller;
    final (icon, color, said) = switch (links.stateOf(block)) {
      LinkState.loaded => (Icons.link, scheme.onSurfaceVariant, null),
      LinkState.changed => (Icons.sync_problem, scheme.tertiary, l.linkChanged),
      LinkState.missing => (Icons.link_off, scheme.error, l.linkMissing),
      LinkState.outside => (
        Icons.folder_off_outlined,
        scheme.error,
        l.linkOutside,
      ),
      LinkState.unreadable => (
        Icons.error_outline,
        scheme.error,
        l.linkUnreadable,
      ),
    };
    final why = links.problemOf(block) ?? '';
    return CadContextMenu(
      items: () => _items(context),
      child: CadHighlightRegion(
        controller: c,
        highlight: () => count == 0
            ? null
            : CadHighlight(matching: matchBlock(c.drawing, block.name)),
        child: Material(
          color: chosen ? scheme.secondaryContainer : Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: sizes.padding),
              child: Row(
                children: [
                  Icon(icon, size: sizes.icon, color: color),
                  SizedBox(width: sizes.gap),
                  Expanded(
                    child: Tooltip(
                      message: [
                        block.name,
                        links.fileOf(block) ?? block.xrefPath,
                        if (said != null && why.isNotEmpty) why,
                      ].join('\n'),
                      child: Text.rich(
                        TextSpan(
                          text: block.name,
                          children: [
                            TextSpan(
                              text: '  ${said ?? block.xrefPath}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: color,
                              ),
                            ),
                          ],
                        ),
                        style: theme.textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  Builder(
                    builder: (context) => IconButton(
                      tooltip: l.blockOptions,
                      visualDensity: sizes.tight,
                      icon: Icon(Icons.more_vert, size: sizes.icon),
                      onPressed: () {
                        final box = context.findRenderObject()! as RenderBox;
                        context
                            .findAncestorStateOfType<CadContextMenuState>()!
                            .open(
                              box.localToGlobal(
                                box.size.bottomLeft(Offset.zero),
                              ),
                              _items(context),
                            );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
