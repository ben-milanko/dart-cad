import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';

/// Every block of the drawing that can be placed by name, with how many
/// copies there are of it and a field to find one. Pointing at one lights up
/// its copies, a click selects them and a second one zooms to them.
class BlockPanel extends StatefulWidget {
  const BlockPanel({super.key, required this.controller});

  final CadViewController controller;

  @override
  State<BlockPanel> createState() => _BlockPanelState();
}

class _BlockPanelState extends State<BlockPanel> {
  final _filter = TextEditingController();
  final _twice = SecondClick();

  // Counted again only when the drawing has changed.
  int? _revision;
  List<CadBlock> _blocks = const [];
  Map<String, int> _counts = const {};

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  int _countOf(CadBlock b) => _counts[b.name.toUpperCase()] ?? 0;

  void _count() {
    final c = widget.controller;
    if (_revision == c.session.revision) return;
    _revision = c.session.revision;
    _counts = blockReferences(c.drawing);
    _blocks = [
      for (final b in insertableBlocks(c.drawing))
        // One without entities only keeps something, such as how parts fit.
        if (b.entities.isNotEmpty || b.source == null || _countOf(b) > 0) b,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final l = appL10n(context);
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([c.changes, _filter]),
      builder: (context, _) {
        _count();
        Widget message(String text) => Padding(
          padding: EdgeInsets.all(sizes.padding),
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        );
        if (_blocks.isEmpty) return message(cadL10n(context).noteNoBlocks);
        final words = _filter.text.toLowerCase().split(' ');
        final shown = [
          for (final b in _blocks)
            if (words.every(b.name.toLowerCase().contains)) b,
        ];
        final selected = {
          for (final e in c.selection)
            if (e is CadInsert) e.block.toUpperCase(),
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.all(sizes.dense ? 4 : 12),
              child: TextField(
                controller: _filter,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: l.blocksFilter,
                  prefixIcon: const Icon(Icons.search, size: 18),
                  suffixIcon: _filter.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: cadL10n(context).clear,
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: _filter.clear,
                        ),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            Expanded(
              child: shown.isEmpty
                  ? message(l.blocksNoMatch)
                  : ListView.builder(
                      itemExtent: sizes.row,
                      itemCount: shown.length,
                      itemBuilder: (context, i) => _BlockRow(
                        key: ValueKey(shown[i].name),
                        controller: c,
                        block: shown[i],
                        count: _countOf(shown[i]),
                        chosen: selected.contains(shown[i].name.toUpperCase()),
                        onTap: () => _tap(shown[i].name),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  void _tap(String name) {
    final c = widget.controller;
    // Zooming on the second click, so that the first needn't wait.
    if (_twice(name) || !c.editable) {
      c.zoomToBlock(name);
    } else {
      c.selectBlock(name);
    }
  }
}

class _BlockRow extends StatelessWidget {
  const _BlockRow({
    super.key,
    required this.controller,
    required this.block,
    required this.count,
    required this.chosen,
    required this.onTap,
  });

  final CadViewController controller;
  final CadBlock block;

  /// How many references of it the drawing has.
  final int count;

  final bool chosen;
  final VoidCallback onTap;

  /// What the row's button and a right-click on it offer.
  List<Widget> _items(BuildContext context) {
    final c = controller, name = block.name;
    final s = cadL10n(context);
    return [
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
        CadMenuItem(s.commandInsert, () {
          c.runCommand('INSERT');
          c.commandInput(name);
        }, icon: Icons.add),
        CadMenuItem(
          s.commandEditBlock,
          () => c.editBlock(name),
          icon: Icons.edit_outlined,
        ),
        CadMenuItem(
          s.undoRenameBlock,
          () => showDialog<void>(
            context: context,
            builder: (_) => _NameDialog(controller: c, block: block),
          ),
          icon: Icons.drive_file_rename_outline,
        ),
        CadMenuItem(
          s.undoDeleteBlock,
          c.canDeleteBlock(name) ? () => c.deleteBlock(name) : null,
          icon: Icons.delete_outline,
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
    return CadContextMenu(
      items: () => _items(context),
      child: CadHighlightRegion(
        controller: controller,
        highlight: () => count == 0
            ? null
            : CadHighlight(
                matching: matchBlock(controller.drawing, block.name),
              ),
        child: Material(
          color: chosen ? scheme.secondaryContainer : Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: sizes.padding),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      block.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: count == 0 ? scheme.outline : null,
                      ),
                    ),
                  ),
                  SizedBox(width: sizes.gap),
                  Tooltip(
                    message: l.blockPlaced(count),
                    child: Text(
                      '$count',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: count == 0
                            ? scheme.outline
                            : scheme.onSurfaceVariant,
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

/// Asks for another name for [block].
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.controller, required this.block});
  final CadViewController controller;
  final CadBlock block;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _text = TextEditingController(text: widget.block.name)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.block.name.length,
    );
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final c = widget.controller;
    if (c.renameBlock(widget.block.name, _text.text)) {
      Navigator.pop(context);
      return;
    }
    setState(
      () => _error = blockNameOf(_text.text) == null
          ? cadL10n(context).noteBlockName
          : appL10n(context).blockNameTaken,
    );
  }

  @override
  Widget build(BuildContext context) => CadAlertDialog(
    title: Text(cadL10n(context).undoRenameBlock),
    content: SizedBox(
      width: 360,
      child: TextField(
        controller: _text,
        autofocus: true,
        decoration: InputDecoration(
          labelText: cadL10n(context).layerNameLabel,
          errorText: _error,
          errorMaxLines: 3,
        ),
        onSubmitted: (_) => _submit(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(appL10n(context).cancel),
      ),
      FilledButton(onPressed: _submit, child: Text(appL10n(context).ok)),
    ],
  );
}
