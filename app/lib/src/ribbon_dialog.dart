import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'ribbon_choices.dart';
import 'ribbon_layout.dart';
import 'text_prompt.dart';
import 'tools.dart';

/// Lets the user arrange the ribbon. It changes behind the dialog, and goes
/// back to how it was if that is cancelled. [onShow] brings a tab, by its id,
/// to the front there.
Future<void> customizeRibbon(
  BuildContext context,
  RibbonChoices choices, {
  required String tab,
  required ValueChanged<String> onShow,
}) async {
  final before = choices.tabs;
  final ok = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black12,
    builder: (context) => _RibbonDialog(choices, tab: tab, onShow: onShow),
  );
  if (ok ?? false) {
    await choices.save();
  } else if (context.mounted) {
    choices.tabs = before;
  }
}

class _RibbonDialog extends StatefulWidget {
  const _RibbonDialog(this.choices, {required this.tab, required this.onShow});

  final RibbonChoices choices;
  final String tab;
  final ValueChanged<String> onShow;

  @override
  State<_RibbonDialog> createState() => _RibbonDialogState();
}

class _RibbonDialogState extends State<_RibbonDialog> {
  RibbonChoices get _c => widget.choices;

  final _filter = TextEditingController();
  final _scroll = ScrollController();

  /// The tool picked in the list of all, and the place picked on the ribbon.
  String? _tool;
  late RibbonPlace _at = (
    tab: _c.tabs.indexWhere((t) => t.id == widget.tab).clamp(0, 1 << 20),
    group: null,
    item: null,
  );

  /// The tabs that show their groups.
  late final _open = {widget.tab};

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void dispose() {
    _filter.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _pick(RibbonPlace p) {
    setState(() {
      _at = p;
      if (p.group != null) _open.add(_c.tabAt(p).id);
    });
    widget.onShow(_c.tabAt(p).id);
    _reveal();
  }

  /// Scrolls the ribbon's list to what is picked.
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_scroll.hasClients) return;
    final row = CadDensity.of(context).row;
    final top = _places().indexOf(_at) * row;
    final at = _scroll.position;
    if (top < at.pixels || top + row > at.pixels + at.viewportDimension) {
      // With some of what follows.
      _scroll.jumpTo(
        (top - at.viewportDimension / 3).clamp(0, at.maxScrollExtent),
      );
    }
  });

  /// The lines of the ribbon's list.
  List<RibbonPlace> _places() => [
    for (final (t, tab) in _c.tabs.indexed) ...[
      (tab: t, group: null, item: null),
      if (_open.contains(tab.id))
        for (final (g, group) in tab.groups.indexed) ...[
          (tab: t, group: g, item: null),
          for (var i = 0; i < group.items.length; i++)
            (tab: t, group: g, item: i),
        ],
    ],
  ];

  void _add(String command, [RibbonPlace? at]) {
    var to = at ?? _at;
    if (_c.tabAt(to).groups.isEmpty) {
      to = _c.addGroup(appL10n(context).ribbonNewGroup, to);
    }
    _pick(_c.addTool(command, to)!);
  }

  void _remove(RibbonPlace p) {
    _c.remove(p);
    // What follows takes the place, or else what holds it is picked.
    final tab = p.tab.clamp(0, _c.tabs.length - 1);
    final groups = _c.tabs[tab].groups;
    final RibbonPlace next;
    if (p.item case final i?) {
      final left = groups[p.group!].items.length;
      next = (
        tab: tab,
        group: p.group,
        item: left == 0 ? null : i.clamp(0, left - 1),
      );
    } else {
      next = (tab: tab, group: null, item: null);
    }
    _pick(next);
  }

  Future<void> _rename() async {
    final l = appL10n(context);
    final p = _at;
    final name = await promptText(
      context,
      title: l.sheetRename,
      initial: _c.groupAt(p)?.labelIn(l) ?? _c.tabAt(p).labelIn(l),
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    setState(() => _c.rename(p, name.trim()));
  }

  void _drop(Object what, RibbonPlace to) => switch (what) {
    final RibbonPlace from => _pick(_c.drop(from, to)),
    // Before the button it is dropped on.
    final String command => _add(command, (
      tab: to.tab,
      group: to.group,
      item: to.item == null ? null : to.item! - 1,
    )),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final sizes = CadDensity.of(context);
    return Dialog(
      // The ribbon stays in view.
      alignment: Alignment.bottomCenter,
      insetPadding: const EdgeInsets.fromLTRB(24, 160, 24, 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 560),
        child: Padding(
          padding: EdgeInsets.all(sizes.dialogPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.ribbonCustomize,
                style: TextStyle(
                  fontSize: sizes.titleText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: sizes.gap),
              Text(l.ribbonCustomizeHint),
              SizedBox(height: sizes.padding),
              Expanded(
                child: ListenableBuilder(
                  listenable: _c,
                  builder: (context, _) => Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 4, child: _allTools(l, sizes)),
                      Center(child: _addButton(l)),
                      Expanded(flex: 5, child: _tree(sizes)),
                      _buttons(l),
                    ],
                  ),
                ),
              ),
              SizedBox(height: sizes.padding),
              Row(
                children: [
                  TextButton(
                    onPressed: () {
                      _c.tabs = ribbonTabs;
                      _pick((tab: 0, group: null, item: null));
                    },
                    child: Text(l.ribbonReset),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l.cancel),
                  ),
                  SizedBox(width: sizes.gap),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(l.ok),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _framed(Widget child) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).dividerColor),
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );

  Widget _allTools(AppLocalizations l, CadDensity sizes) {
    final words = _filter.text.toLowerCase().split(' ');
    final shown = [
      for (final t in tools.values)
        if ('${t.labelIn(context)} ${t.command.replaceFirst('_', '')} '
                    '${t.alias}'
                .toLowerCase()
            case final text when words.every(text.contains))
          t,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _filter,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l.ribbonFindTool,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (shown.isNotEmpty) _add(shown.first.command);
          },
        ),
        SizedBox(height: sizes.gap),
        Expanded(
          child: _framed(
            ListView.builder(
              itemExtent: sizes.row,
              itemCount: shown.length,
              itemBuilder: (context, i) => _toolRow(shown[i]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _toolRow(AppTool t) => _drag(
    data: t.command,
    label: t.labelIn(context),
    child: GestureDetector(
      onDoubleTap: () => _add(t.command),
      child: _Row(
        selected: t.command == _tool,
        onTap: () => setState(() => _tool = t.command),
        children: [
          t.iconWidget(),
          const SizedBox(width: 6),
          Expanded(child: _name(t.labelIn(context))),
          Text(t.alias, style: TextStyle(color: Theme.of(context).hintColor)),
        ],
      ),
    ),
  );

  Widget _addButton(AppLocalizations l) => IconButton(
    tooltip: l.ribbonAdd,
    icon: const Icon(Icons.arrow_forward),
    onPressed: _tool == null ? null : () => _add(_tool!),
  );

  Widget _tree(CadDensity sizes) {
    final rows = _places();
    return _framed(
      ListView.builder(
        controller: _scroll,
        itemExtent: sizes.row,
        itemCount: rows.length,
        itemBuilder: (context, i) => _placeRow(rows[i]),
      ),
    );
  }

  Widget _placeRow(RibbonPlace p) {
    final l = appL10n(context);
    final tab = _c.tabAt(p), group = _c.groupAt(p), item = _c.itemAt(p);
    final List<Widget> children;
    if (item != null) {
      final tool = tools[item.command]!;
      final more = item.more.isEmpty ? '' : ' (+${item.more.length})';
      children = [
        const SizedBox(width: 44),
        tool.iconWidget(),
        const SizedBox(width: 6),
        Expanded(child: _name('${tool.labelIn(context)}$more')),
        if (item.large)
          Tooltip(
            message: l.ribbonLarge,
            child: const Icon(Icons.open_in_full, size: 16),
          ),
      ];
    } else if (group != null) {
      children = [
        const SizedBox(width: 26),
        Expanded(child: _name(group.labelIn(l))),
      ];
    } else {
      final open = _open.contains(tab.id);
      children = [
        InkWell(
          onTap: () =>
              setState(() => open ? _open.remove(tab.id) : _open.add(tab.id)),
          child: Icon(
            open ? Icons.arrow_drop_down : Icons.arrow_right,
            size: 18,
          ),
        ),
        Checkbox(
          semanticLabel: l.ribbonShowTab,
          value: !tab.hidden,
          onChanged: tab.hidden || _c.canHide(p.tab)
              ? (v) => _c.setHidden(p.tab, !v!)
              : null,
        ),
        const SizedBox(width: 4),
        Expanded(child: _name(tab.labelIn(l), bold: true)),
      ];
    }
    return DragTarget<Object>(
      onWillAcceptWithDetails: (d) => switch (d.data) {
        final RibbonPlace from => _c.canDrop(from, p),
        String() => true,
        _ => false,
      },
      onAcceptWithDetails: (d) => _drop(d.data, p),
      builder: (context, over, _) => _drag(
        data: p,
        label: item != null
            ? tools[item.command]!.labelIn(context)
            : group?.labelIn(l) ?? tab.labelIn(l),
        child: _Row(
          selected: p == _at,
          target: over.isNotEmpty,
          onTap: () => _pick(p),
          children: children,
        ),
      ),
    );
  }

  Widget _name(String text, {bool bold = false}) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: bold ? const TextStyle(fontWeight: FontWeight.w600) : null,
  );

  /// [child], to be dragged: at once with a mouse, and after holding it where
  /// a finger would scroll.
  Widget _drag({
    required Object data,
    required String label,
    required Widget child,
  }) {
    final feedback = Material(
      elevation: 3,
      child: Padding(padding: const EdgeInsets.all(4), child: Text(label)),
    );
    return CadDensity.of(context).dense
        ? Draggable(
            data: data,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: feedback,
            child: child,
          )
        : LongPressDraggable(
            data: data,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: feedback,
            child: child,
          );
  }

  /// What can be done to the place that is picked.
  Widget _buttons(AppLocalizations l) {
    final p = _at;
    final item = _c.itemAt(p);
    final canRemove =
        p.group != null || _c.tabAt(p).custom && _c.canHide(p.tab);
    Widget button(
      IconData icon,
      String tip,
      VoidCallback? onPressed, {
      bool on = false,
    }) => IconButton(
      tooltip: tip,
      isSelected: on,
      icon: Icon(icon),
      onPressed: onPressed,
    );
    return Column(
      children: [
        button(
          Icons.arrow_upward,
          l.ribbonMoveUp,
          _c.canStep(p, -1) ? () => _pick(_c.step(p, -1)) : null,
        ),
        button(
          Icons.arrow_downward,
          l.ribbonMoveDown,
          _c.canStep(p, 1) ? () => _pick(_c.step(p, 1)) : null,
        ),
        button(
          Icons.open_in_full,
          l.ribbonLarge,
          item == null ? null : () => _c.setLarge(p, !item.large),
          on: item?.large ?? false,
        ),
        button(
          Icons.drive_file_rename_outline,
          l.sheetRename,
          item == null ? _rename : null,
        ),
        button(
          Icons.delete_outline,
          l.ribbonRemove,
          canRemove ? () => _remove(p) : null,
        ),
        const SizedBox(height: 8),
        button(
          Icons.tab,
          l.ribbonNewTab,
          () => _pick(_c.addTab(l.ribbonNewTab, after: p.tab)),
        ),
        button(
          Icons.playlist_add,
          l.ribbonNewGroup,
          () => _pick(_c.addGroup(l.ribbonNewGroup, p)),
        ),
      ],
    );
  }
}

/// A line of a list that can be picked, and dropped on.
class _Row extends StatelessWidget {
  const _Row({
    required this.selected,
    required this.onTap,
    required this.children,
    this.target = false,
  });

  final bool selected, target;
  final VoidCallback onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? scheme.primaryContainer : null,
            border: Border(
              top: BorderSide(
                width: 2,
                color: target ? scheme.primary : Colors.transparent,
              ),
            ),
          ),
          child: Row(children: children),
        ),
      ),
    );
  }
}
