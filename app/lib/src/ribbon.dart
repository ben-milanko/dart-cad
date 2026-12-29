import 'dart:async';
import 'dart:math' as math;

import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'cad_icons.dart';
import 'preferences.dart';
import 'inset_border.dart';
import 'ribbon_choices.dart';
import 'ribbon_dialog.dart';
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
/// What it holds is in `ribbon_layout.dart`, until the user changes it.
class Ribbon extends StatefulWidget {
  const Ribbon({
    super.key,
    required this.controller,
    required this.actions,
    this.beforeRun,
    this.listen,
    this.start = const [],
    this.end = const [],
  });

  final CadViewController controller;

  /// The window's own buttons, by the names `tools.dart` gives them, as they
  /// stand now. Every other tool runs as a command.
  final Map<String, ToolAction> Function() actions;

  /// Called before a tool runs (to give the drawing the focus).
  final VoidCallback? beforeRun;

  /// Something else the [actions] depend on. Only the buttons that it changes
  /// are built again.
  final Listenable? listen;

  /// What of the window's own is beside the tabs, before and after them.
  final List<Widget> start, end;

  @override
  State<Ribbon> createState() => _RibbonState();
}

class _RibbonState extends State<Ribbon> {
  static const _key = 'ribbonCollapsed', _tabKey = 'ribbonTab';

  late final _preferences = Preferences.of(context);

  /// The id of the tab in front.
  late String _tab = _preferences.get(_tabKey) ?? ribbonTabs.first.id;
  late final _choices = RibbonChoices(_preferences);
  final _menu = GlobalKey<CadContextMenuState>();
  late bool _collapsed = _preferences.get(_key) ?? false;
  final _peek = MenuController();
  final _actions = _Actions();

  /// The tab tapped a moment ago, until [_tapTimer] runs out.
  RibbonTab? _tapped;
  Timer? _tapTimer;

  @override
  void initState() {
    super.initState();
    _choices; // What is around it can't be looked up later.
    widget.listen?.addListener(_refresh);
    widget.controller.changes.addListener(_drawingChanged);
  }

  @override
  void didUpdateWidget(Ribbon old) {
    super.didUpdateWidget(old);
    // Parent rebuilds can change action state without going through _refresh().
    _panelCache = null;
    old.listen?.removeListener(_refresh);
    widget.listen?.addListener(_refresh);
    if (old.controller != widget.controller) {
      old.controller.changes.removeListener(_drawingChanged);
      widget.controller.changes.addListener(_drawingChanged);
    }
  }

  void _refresh() => _actions.update(widget.actions());

  /// Which of the tabs that come and go there are.
  (bool, bool) _has = (false, false);

  /// Rebuilt panel widget cached while the active tab, width, choices and
  /// theme/locale dependencies stay the same (e.g. when a contextual tab
  /// appears or disappears while another tab is active).
  Object? _panelKey;
  Widget? _panelCache;
  int _depGen = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _depGen++;
    _panelCache = null;
  }

  (bool, bool) get _hasNow =>
      (widget.controller.layout != null, widget.controller.editedBlock != null);

  /// Every click in the drawing changes something, but seldom what the
  /// ribbon shows.
  void _drawingChanged() {
    if (_has == _hasNow) {
      _refresh();
    } else {
      _refresh();
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.listen?.removeListener(_refresh);
    widget.controller.changes.removeListener(_drawingChanged);
    _actions.dispose();
    _tapTimer?.cancel();
    _choices.dispose();
    super.dispose();
  }

  /// Brings the tab with this [id] to the front, also the next time.
  void _show(String id) {
    setState(() => _tab = id);
    _preferences.set(_tabKey, id);
  }

  void _collapse(bool v) {
    _peek.close();
    setState(() => _collapsed = v);
    _preferences.set(_key, v);
  }

  /// Shows [t], under the tabs for the moment if the ribbon is folded away. A
  /// second tap at once folds it away or brings it back. A recognizer for
  /// double taps would hold back the first one.
  void _tapTab(RibbonTab t, RibbonTab shown) {
    final twice = t == _tapped;
    _tapTimer?.cancel();
    _tapped = null;
    if (twice) return _collapse(!_collapsed);
    _tapped = t;
    _tapTimer = Timer(const Duration(milliseconds: 300), () => _tapped = null);
    final again = t == shown && _peek.isOpen;
    _show(t.id);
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

  void _customize(RibbonTab tab) {
    _peek.close();
    customizeRibbon(
      context,
      _choices,
      tab: tab.id,
      onShow: (id) {
        if (mounted) _show(id);
      },
    );
  }

  /// The right-click menu of a button, or of a tab without [item].
  void _openMenu(Offset global, RibbonTab tab, [int? group, int? item]) {
    final l = appL10n(context);
    final place = (tab: _choices.tabs.indexOf(tab), group: group, item: item);
    if (place.tab < 0) return;
    final button = _choices.itemAt(place);
    void change(VoidCallback f) {
      f();
      _choices.save();
    }

    _peek.close();
    Widget entry(String label, VoidCallback? onPressed, [IconData? icon]) =>
        MenuItemButton(
          leadingIcon: SizedBox(
            width: 16,
            child: icon == null ? null : Icon(icon, size: 16),
          ),
          onPressed: onPressed,
          child: Text(label),
        );
    _menu.currentState?.open(global, [
      if (button != null) ...[
        entry(
          l.ribbonLarge,
          () => change(() => _choices.setLarge(place, !button.large)),
          button.large ? Icons.check : null,
        ),
        entry(
          l.ribbonRemove,
          () => change(() => _choices.remove(place)),
          Icons.delete_outline,
        ),
      ] else
        entry(
          l.ribbonHideTab,
          _choices.canHide(place.tab)
              ? () => change(() => _choices.setHidden(place.tab, true))
              : null,
          Icons.visibility_off_outlined,
        ),
      const CadMenuDivider(),
      entry(l.ribbonCustomize, () => _customize(tab), Icons.tune),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    final l = appL10n(context);
    _has = _hasNow;
    final (inLayout, inBlock) = _has;
    return CadContextMenu(
      key: _menu,
      child: Material(
        color: scheme.surfaceContainerLow,
        child: ListenableBuilder(
          listenable: _choices,
          builder: (context, _) => LayoutBuilder(
            builder: (context, box) {
              final tabs = [
                for (final t in _choices.tabs)
                  if (!t.hidden &&
                      switch (t.context) {
                        .always => true,
                        .layout => inLayout,
                        .block => inBlock,
                      })
                    t,
              ];
              final tab = tabs.firstWhere(
                (t) => t.id == _tab,
                orElse: () => tabs.first,
              );
              Widget buildPanel(BuildContext context) => _Panel(
                tab: tab,
                width: box.maxWidth,
                tools: _Tools(
                  c,
                  _actions,
                  _run,
                  (at, group, item) => _openMenu(at, tab, group, item),
                ),
              );
              final key = (tab, box.maxWidth, c, _choices.tabs, _depGen);
              final reusePanel =
                  !_collapsed && _panelKey == key && _panelCache != null;
              if (!reusePanel) {
                // Every button is built below, so none needs telling.
                _actions.now = widget.actions();
              }
              final panelWidget = reusePanel
                  ? _panelCache!
                  : _collapsed
                  ? null
                  : (_panelCache = buildPanel(context));
              if (!_collapsed) _panelKey = key;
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
                          child: Builder(builder: buildPanel),
                        ),
                    ],
                    builder: (context, _, _) => SizedBox(
                      height: CadDensity.of(context).button + 2,
                      child: Row(
                        children: [
                          ...widget.start,
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  const SizedBox(width: 4),
                                  for (final t in tabs)
                                    _TabButton(
                                      label: t.labelIn(l),
                                      selected: t == tab,
                                      contextual: t.context != .always,
                                      onTap: () => _tapTab(t, tab),
                                      onMenu: (at) => _openMenu(at, t),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          _Flat(
                            tooltip: l.ribbonCustomize,
                            onTap: () => _customize(tab),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(Icons.tune, size: 16),
                            ),
                          ),
                          _Flat(
                            tooltip: _collapsed
                                ? l.ribbonExpand
                                : l.ribbonCollapse,
                            onTap: () => _collapse(!_collapsed),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Icon(
                                _collapsed
                                    ? Icons.keyboard_arrow_down
                                    : Icons.keyboard_arrow_up,
                                size: 16,
                              ),
                            ),
                          ),
                          ...widget.end,
                          const SizedBox(width: 4),
                        ],
                      ),
                    ),
                  ),
                  if (panelWidget != null)
                    SizedBox(
                      height: CadDensity.of(context).panel,
                      child: panelWidget,
                    ),
                  const Divider(height: 1),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

const _menuStyle = MenuStyle(padding: WidgetStatePropertyAll(EdgeInsets.zero));

/// The window's own buttons as they stand.
class _Actions extends ChangeNotifier {
  Map<String, ToolAction> now = const {};

  void update(Map<String, ToolAction> actions) {
    now = actions;
    notifyListeners();
  }
}

/// The tools as they stand, and how to run one.
class _Tools {
  _Tools(this.controller, this.actions, this.run, this.menu);

  final CadViewController controller;
  final _Actions actions;
  final ValueChanged<String> run;

  /// Opens the menu of the button at [item] of a group.
  final void Function(Offset global, int group, int item) menu;

  bool on(String command) =>
      actions.now[command]?.on ?? controller.command?.name == command;

  bool enabled(String command) => actions.now[command]?.enabled ?? true;
}

/// Builds again when [tools] turns one of [commands] on or off.
class _Live extends StatefulWidget {
  const _Live(this.tools, this.commands, {required this.builder});

  final _Tools tools;
  final List<String> commands;
  final WidgetBuilder builder;

  @override
  State<_Live> createState() => _LiveState();
}

class _LiveState extends State<_Live> {
  late List<(bool, bool)> _shown;

  List<(bool, bool)> get _now => [
    for (final c in widget.commands)
      (widget.tools.on(c), widget.tools.enabled(c)),
  ];

  @override
  void initState() {
    super.initState();
    widget.tools.actions.addListener(_changed);
  }

  @override
  void dispose() {
    widget.tools.actions.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!listEquals(_now, _shown)) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    _shown = _now;
    return widget.builder(context);
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.contextual,
    required this.onTap,
    required this.onMenu,
  });

  final String label;
  final bool selected, contextual;
  final VoidCallback onTap;
  final ValueChanged<Offset> onMenu;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = contextual ? scheme.tertiary : scheme.primary;
    return Semantics(
      selected: selected,
      child: InkWell(
        canRequestFocus: false,
        onTap: onTap,
        onSecondaryTapUp: (d) => onMenu(d.globalPosition),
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
  static final _cache = Expando<(Object, _Measured)>();

  static _Measured of(BuildContext context, RibbonGroup group, int index) {
    final key = (
      index,
      appL10n(context).localeName,
      CadDensity.of(context).smallText,
      Theme.of(context).textTheme.labelSmall?.fontFamily,
      MediaQuery.textScalerOf(context),
      Directionality.of(context),
    );
    final cached = _cache[group];
    if (cached != null && cached.$1 == key) return cached.$2;
    final built = _Measured(context, group, index);
    _cache[group] = (key, built);
    return built;
  }

  _Measured(BuildContext context, this.group, this.index) {
    final l = appL10n(context);
    label = group.labelIn(l);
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

  /// Where it is in its tab.
  final int index;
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
    final groups = [
      for (final (i, g) in tab.groups.indexed)
        if (g.items.isNotEmpty) _Measured.of(context, g, i),
    ];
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
                          GestureDetector(
                            onSecondaryTapUp: (d) => tools.menu(
                              d.globalPosition,
                              group.index,
                              group.group.items.indexOf(i),
                            ),
                            child: i.large
                                ? _LargeButton(i, group.texts[i]!, tools)
                                : _SmallButton(
                                    i,
                                    room == _Room.full ? group.texts[i] : null,
                                    tools,
                                  ),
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
            }, tools.menu),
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
  Widget build(BuildContext context) =>
      _Live(tools, [item.command, ...item.more], builder: _menu);

  Widget _menu(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final command in [item.command, ...item.more])
        ToolMenuItem(
          _toolOf(command),
          on: tools.actions.now[command]?.on ?? false,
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
  const ToolMenuItem(
    this.tool, {
    super.key,
    this.on = false,
    required this.onPressed,
  });

  final AppTool tool;

  /// Ticked.
  final bool on;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => MenuItemButton(
    leadingIcon: Opacity(
      opacity: onPressed == null ? 0.38 : 1,
      child: tool.iconWidget(),
    ),
    trailingIcon: on
        ? const Icon(Icons.check, size: 16)
        : Text(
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
  Widget build(BuildContext context) =>
      _Live(tools, [tool.command], builder: _button);

  Widget _button(BuildContext context) {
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
    const shape = InsetBorder();
    final button = Semantics(
      button: true,
      enabled: onTap != null,
      selected: on,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: ShapeDecoration(
            color: on ? scheme.primaryContainer : null,
            shape: shape,
          ),
          child: InkWell(
            canRequestFocus: false,
            customBorder: shape,
            onTap: onTap,
            child: child,
          ),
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
