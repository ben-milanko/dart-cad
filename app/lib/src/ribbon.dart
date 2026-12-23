import 'dart:math' as math;

import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_l10n.dart';
import 'cad_icons.dart';
import 'ribbon_layout.dart';
import 'tools.dart';

const _rows = 3;

/// The heights of the ribbon's parts.
extension on CadDensity {
  double get titleRow => smallText + 3;
  double get tools => _rows * row;
  double get panel => tools + titleRow + 4;
}

/// The tools of a drawing in tabs and groups, as in AutoCAD and nanoCAD.
/// What it holds is in `ribbon_layout.dart`.
class Ribbon extends StatefulWidget {
  const Ribbon({
    super.key,
    required this.controller,
    required this.actions,
    this.beforeRun,
    this.listen,
  });

  final CadViewController controller;

  /// The window's own buttons, by the names `tools.dart` gives them, as they
  /// stand now. Every other tool runs as a command.
  final Map<String, ToolAction> Function() actions;

  /// Called before a tool runs (to give the drawing the focus).
  final VoidCallback? beforeRun;

  /// Something else the [actions] depend on.
  final Listenable? listen;

  @override
  State<Ribbon> createState() => _RibbonState();
}

class _RibbonState extends State<Ribbon> {
  static const _key = 'ribbonCollapsed';

  RibbonTab _tab = ribbonTabs.first;
  bool _collapsed = false;
  final _peek = MenuController();
  (RibbonTab, DateTime)? _tapped;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final v = await SharedPreferencesAsync().getBool(_key);
      if (mounted && v != null) setState(() => _collapsed = v);
    } catch (_) {
      // Open, then.
    }
  }

  Future<void> _collapse(bool v) async {
    _peek.close();
    setState(() => _collapsed = v);
    try {
      await SharedPreferencesAsync().setBool(_key, v);
    } catch (_) {
      // Only for this time, then.
    }
  }

  /// Shows [t], under the tabs for the moment if the ribbon is folded away. A
  /// second tap at once folds it away or brings it back. A recognizer for
  /// double taps would hold back the first one.
  void _tapTab(RibbonTab t, RibbonTab shown) {
    final now = DateTime.now();
    final last = _tapped;
    _tapped = (t, now);
    if (last != null &&
        last.$1 == t &&
        now.difference(last.$2) < const Duration(milliseconds: 300)) {
      _tapped = null;
      _collapse(!_collapsed);
      return;
    }
    final again = t == shown && _peek.isOpen;
    setState(() => _tab = t);
    if (_collapsed) again ? _peek.close() : _peek.open();
  }

  void _run(String command) {
    final action = widget.actions()[command];
    _peek.close();
    widget.beforeRun?.call();
    if (action != null) {
      action.run();
    } else {
      widget.controller.runCommand(command);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    final l = appL10n(context);
    return Material(
      color: scheme.surfaceContainerLow,
      child: ListenableBuilder(
        listenable: Listenable.merge([c, widget.listen]),
        builder: (context, _) => LayoutBuilder(
          builder: (context, box) {
            final tabs = [
              for (final t in ribbonTabs)
                if (switch (t.context) {
                  .always => true,
                  .layout => c.layout != null,
                  .block => c.editedBlock != null,
                })
                  t,
            ];
            final tab = tabs.contains(_tab) ? _tab : tabs.first;
            Widget panel(BuildContext context) => _Panel(
              tab: tab,
              width: box.maxWidth,
              tools: _Tools(c, widget.actions(), _run),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MenuAnchor(
                  controller: _peek,
                  style: _menuStyle,
                  menuChildren: [
                    if (_collapsed)
                      SizedBox(
                        width: box.maxWidth,
                        height: CadDensity.of(context).panel,
                        child: Builder(builder: panel),
                      ),
                  ],
                  builder: (context, _, _) => SizedBox(
                    height: CadDensity.of(context).menuRow,
                    child: Row(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                const SizedBox(width: 4),
                                for (final t in tabs)
                                  _TabButton(
                                    label: t.label(l),
                                    selected: t == tab,
                                    contextual: t.context != .always,
                                    onTap: () => _tapTab(t, tab),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        _Flat(
                          tooltip: _collapsed
                              ? l.ribbonExpand
                              : l.ribbonCollapse,
                          onTap: () => _collapse(!_collapsed),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Icon(
                              _collapsed
                                  ? Icons.keyboard_arrow_down
                                  : Icons.keyboard_arrow_up,
                              size: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                    ),
                  ),
                ),
                if (!_collapsed)
                  SizedBox(
                    height: CadDensity.of(context).panel,
                    child: panel(context),
                  ),
                const Divider(height: 1),
              ],
            );
          },
        ),
      ),
    );
  }
}

const _menuStyle = MenuStyle(padding: WidgetStatePropertyAll(EdgeInsets.zero));

/// The tools as they stand, and how to run one.
class _Tools {
  _Tools(this.controller, this.actions, this.run);

  final CadViewController controller;
  final Map<String, ToolAction> actions;
  final ValueChanged<String> run;

  bool on(String command) =>
      actions[command]?.on ?? controller.command?.name == command;

  bool enabled(String command) => actions[command]?.enabled ?? true;
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.contextual,
    required this.onTap,
  });

  final String label;
  final bool selected, contextual;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = contextual ? scheme.tertiary : scheme.primary;
    return Semantics(
      selected: selected,
      child: InkWell(
        canRequestFocus: false,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? accent : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: CadDensity.of(context).text,
              height: 1.2,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected || contextual ? accent : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// How much of itself a group shows.
enum _Room { full, icons, button }

TextStyle _labelStyle(BuildContext context) => TextStyle(
  fontFamily: Theme.of(context).textTheme.labelSmall?.fontFamily,
  fontSize: CadDensity.of(context).smallText,
  height: 1.1,
  letterSpacing: 0,
  color: Theme.of(context).colorScheme.onSurface,
);

double _textWidth(BuildContext context, String text) {
  final p = TextPainter(
    text: TextSpan(text: text, style: _labelStyle(context)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final w = p.width;
  p.dispose();
  return w.ceilToDouble();
}

/// A label over at most two lines, and how wide that is.
(String, double) _twoLines(BuildContext context, String text) {
  final whole = _textWidth(context, text);
  var best = (text, whole);
  if (whole <= 44) return best;
  for (final m in ' '.allMatches(text)) {
    final a = text.substring(0, m.start), b = text.substring(m.end);
    final w = math.max(_textWidth(context, a), _textWidth(context, b));
    if (w < best.$2) best = ('$a\n$b', w);
  }
  return best;
}

/// A group measured for each [_Room].
class _Measured {
  _Measured(BuildContext context, this.group) {
    final l = appL10n(context);
    label = group.label(l);
    final large = [
      for (final i in group.items)
        if (i.large) i,
    ];
    final small = [
      for (final i in group.items)
        if (!i.large) i,
    ];
    // Large buttons stay where the group lists them; small ones between them
    // stand in columns.
    var column = <RibbonItem>[];
    void flush() {
      if (column.isNotEmpty) columns.add(column);
      column = [];
    }

    for (final i in group.items) {
      if (i.large) {
        flush();
        columns.add([i]);
      } else {
        if (column.length == _rows) flush();
        column.add(i);
      }
    }
    flush();
    for (final i in large) {
      final (text, w) = _twoLines(context, tools[i.command]!.labelIn(context));
      texts[i] = text;
      widths[i] = math.max(44, w + 8);
    }
    for (final i in small) {
      final text = texts[i] = tools[i.command]!.labelIn(context);
      widths[i] = 16 + 4 + _textWidth(context, text) + 10 + _arrow(i);
    }
    title = _textWidth(context, label) + 8;
  }

  static double _arrow(RibbonItem i) => i.more.isEmpty ? 0 : 12;

  final RibbonGroup group;
  late final String label;
  late final double title;
  final columns = <List<RibbonItem>>[];
  final texts = <RibbonItem, String>{};
  final widths = <RibbonItem, double>{};

  double columnWidth(List<RibbonItem> column, _Room room) => [
    for (final i in column)
      i.large || room == _Room.full ? widths[i]! : 26 + _arrow(i),
  ].reduce(math.max);

  double width(_Room room) =>
      switch (room) {
        _Room.button => math.max(48, title),
        _ => math.max(
          title,
          columns.fold(0.0, (w, c) => w + columnWidth(c, room)),
        ),
      } +
      9; // its padding, and the line after it
}

class _Panel extends StatelessWidget {
  const _Panel({required this.tab, required this.width, required this.tools});

  final RibbonTab tab;
  final double width;
  final _Tools tools;

  @override
  Widget build(BuildContext context) {
    final groups = [for (final g in tab.groups) _Measured(context, g)];
    final rooms = List.filled(groups.length, _Room.full);
    double total() =>
        [for (final (i, g) in groups.indexed) g.width(rooms[i])]
            .fold(0, (a, b) => a + b);
    for (final next in [_Room.icons, _Room.button]) {
      for (var i = groups.length - 1; i >= 0 && total() > width; i--) {
        final less = groups[i].width(next);
        if (less < groups[i].width(rooms[i])) rooms[i] = next;
      }
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, g) in groups.indexed) ...[
            if (rooms[i] == _Room.button)
              _GroupButton(g, tools)
            else
              _Group(g, rooms[i], tools),
            const VerticalDivider(width: 1, indent: 4, endIndent: 4),
          ],
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.group, this.room, this.tools);

  final _Measured group;
  final _Room room;
  final _Tools tools;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: group.width(room) - 1,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
      child: Column(
        children: [
          SizedBox(
            height: CadDensity.of(context).tools,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final column in group.columns)
                  SizedBox(
                    width: group.columnWidth(column, room),
                    child: Column(
                      children: [
                        for (final i in column)
                          i.large
                              ? _LargeButton(i, group.texts[i]!, tools)
                              : _SmallButton(
                                  i,
                                  room == _Room.full ? group.texts[i] : null,
                                  tools,
                                ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: CadDensity.of(context).titleRow,
            child: Text(
              group.label,
              maxLines: 1,
              style: _labelStyle(context).copyWith(
                fontSize: CadDensity.of(context).smallText - 1,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A group with no room for more than its name: its tools are in a menu.
class _GroupButton extends StatelessWidget {
  const _GroupButton(this.group, this.tools);

  final _Measured group;
  final _Tools tools;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    style: _menuStyle,
    menuChildren: [
      SizedBox(
        height: CadDensity.of(context).panel,
        child: Builder(
          builder: (context) => _Group(
            group,
            _Room.full,
            _Tools(tools.controller, tools.actions, (command) {
              MenuController.maybeOf(context)?.close();
              tools.run(command);
            }),
          ),
        ),
      ),
    ],
    builder: (context, menu, _) => SizedBox(
      width: group.width(_Room.button) - 1,
      height: CadDensity.of(context).panel - 4,
      child: _Flat(
        onTap: () => menu.isOpen ? menu.close() : menu.open(),
        child: Column(
          children: [
            const SizedBox(height: 4),
            CadIcon(
              _toolOf(group.group.items.first.command).glyph,
              size: CadIcon.large,
            ),
            const SizedBox(height: 3),
            Text(group.label, maxLines: 1, style: _labelStyle(context)),
            const _Arrow(),
          ],
        ),
      ),
    ),
  );
}

AppTool _toolOf(String command) => tools[command]!;

class _LargeButton extends StatelessWidget {
  const _LargeButton(this.item, this.text, this.tools);

  final RibbonItem item;
  final String text;
  final _Tools tools;

  @override
  Widget build(BuildContext context) {
    final twoLines = text.contains('\n');
    final tool = _toolOf(item.command);
    final label = Text(
      text,
      maxLines: 2,
      textAlign: TextAlign.center,
      style: _labelStyle(context),
    );
    return SizedBox(
      height: CadDensity.of(context).tools,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ToolButton(
              tool,
              tools,
              child: Column(
                children: [
                  const SizedBox(height: 3),
                  tool.iconWidget(CadIcon.large),
                  const SizedBox(height: 2),
                  label,
                ],
              ),
            ),
          ),
          if (item.more.isNotEmpty)
            SizedBox(
              height: twoLines ? 10 : 14,
              child: _More(item, tools, child: const _Arrow()),
            ),
        ],
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton(this.item, this.text, this.tools);

  final RibbonItem item;

  /// Null to show the icon alone.
  final String? text;
  final _Tools tools;

  @override
  Widget build(BuildContext context) {
    final tool = _toolOf(item.command);
    return SizedBox(
      height: CadDensity.of(context).row,
      child: Row(
        // The whole row takes clicks.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ToolButton(
              tool,
              tools,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Row(
                  children: [
                    tool.iconWidget(),
                    if (text case final text?) ...[
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          softWrap: false,
                          style: _labelStyle(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (item.more.isNotEmpty)
            SizedBox(
              width: 12,
              height: CadDensity.of(context).row,
              child: _More(item, tools, child: const _Arrow()),
            ),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow();

  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox(
      width: 12,
      height: 10,
      child: FittedBox(
        fit: BoxFit.none,
        child: Icon(Icons.arrow_drop_down, size: 14),
      ),
    ),
  );
}

/// The menu of tools like [item].
class _More extends StatelessWidget {
  const _More(this.item, this.tools, {required this.child});

  final RibbonItem item;
  final _Tools tools;
  final Widget child;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final command in [item.command, ...item.more])
        ToolMenuItem(
          _toolOf(command),
          onPressed: tools.enabled(command) ? () => tools.run(command) : null,
        ),
    ],
    builder: (context, menu, _) => _Flat(
      semanticLabel: _toolOf(item.command).labelIn(context),
      onTap: () => menu.isOpen ? menu.close() : menu.open(),
      child: child,
    ),
  );
}

/// A tool in a menu: its icon, name and short command.
class ToolMenuItem extends StatelessWidget {
  const ToolMenuItem(this.tool, {super.key, required this.onPressed});

  final AppTool tool;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => MenuItemButton(
    leadingIcon: Opacity(
      opacity: onPressed == null ? 0.38 : 1,
      child: tool.iconWidget(),
    ),
    trailingIcon: Text(
      tool.alias,
      style: TextStyle(
        fontSize: CadDensity.of(context).smallText,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
    onPressed: onPressed,
    child: Text(tool.labelIn(context)),
  );
}

class _ToolButton extends StatelessWidget {
  const _ToolButton(this.tool, this.tools, {required this.child});

  final AppTool tool;
  final _Tools tools;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final help = tool.helpIn(context);
    final enabled = tools.enabled(tool.command);
    return _Flat(
      tooltip: tool.tooltipIn(context),
      help: help,
      on: enabled && tools.on(tool.command),
      semanticLabel: tool.labelIn(context),
      onTap: enabled ? () => tools.run(tool.command) : null,
      child: Opacity(opacity: enabled ? 1 : 0.38, child: child),
    );
  }
}

/// A flat button that never takes the focus from the drawing.
class _Flat extends StatelessWidget {
  const _Flat({
    required this.onTap,
    required this.child,
    this.tooltip,
    this.help,
    this.semanticLabel,
    this.on = false,
  });

  final VoidCallback? onTap;
  final Widget child;
  final String? tooltip, help, semanticLabel;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const radius = BorderRadius.all(Radius.circular(4));
    final button = Semantics(
      button: true,
      enabled: onTap != null,
      selected: on,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      onTap: onTap,
      child: Material(
        type: on ? MaterialType.canvas : MaterialType.transparency,
        color: on ? scheme.primaryContainer : null,
        borderRadius: on ? radius : null,
        child: InkWell(
          canRequestFocus: false,
          borderRadius: radius,
          onTap: onTap,
          child: child,
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(
      message: help == null ? tooltip : '$tooltip\n$help',
      child: button,
    );
  }
}
