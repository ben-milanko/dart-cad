import 'dart:math' as math;

import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'cut_text.dart';
import 'dock_layout.dart';

/// A panel that can be docked, stacked, floated and closed.
class DockPanel {
  const DockPanel({
    required this.id,
    required this.title,
    required this.builder,
    this.onClose,
    this.keepWhen,
  });

  /// Names it in the saved layout, so it can't change later.
  final String id;

  final String title;

  /// Makes the content, while it can be seen, when the panels are given anew
  /// but not when the layout changes. State below is kept when the panel
  /// moves, not while it is hidden.
  final WidgetBuilder builder;

  /// For a panel that is there only while something is going on, such as
  /// putting parts together: ends that. Such a panel comes to the front when
  /// it turns up. Otherwise closing hides the panel until it is asked for.
  final VoidCallback? onClose;

  /// When non-null and equal to the previous panel's [keepWhen] for the same
  /// [id], [DockArea] reuses the already-built content widget when the panel
  /// list updates instead of rebuilding it.
  final Object? keepWhen;
}

/// [child] with panels docked around it and floating over it, as [layout]
/// has them. Their titles drag them elsewhere, lines between them change
/// their sizes, and right-clicking a title gives the rest.
class DockArea extends StatefulWidget {
  const DockArea({
    super.key,
    required this.layout,
    required this.panels,
    required this.child,
    this.barHeight,
    this.sideWidth,
  });

  final DockLayout layout;
  final List<DockPanel> panels;
  final Widget child;

  /// Height of panels at the top and bottom, until it is changed.
  final double? barHeight;

  /// Width of those at the sides, until it is changed.
  final double? sideWidth;

  @override
  State<DockArea> createState() => _DockAreaState();
}

/// Panels on their way to somewhere else.
class _Drag {
  _Drag(this.panels, this.group, this.grab, this.size, this.at);

  final List<String> panels;
  final DockGroup group;

  /// From the corner of what floats to the pointer.
  final Offset grab;
  final Size size;
  Offset at;
  DockTarget? target;

  Rect get rect => (at - grab) & size;
}

class _DockAreaState extends State<DockArea> {
  final _contents = <String, GlobalKey>{};
  final _tabs = <String, GlobalKey>{};

  /// What the [DockPanel.builder]s made, so that a change to one panel leaves
  /// the others as they are.
  final _built = <String, Widget>{};

  /// Whether the last press on a row of titles brought another panel to the
  /// front.
  bool _switched = false;
  final _center = GlobalKey();
  final _menu = GlobalKey<CadContextMenuState>();

  late DockGeometry _geometry;
  _Drag? _drag;

  /// A splitter or an edge being dragged: what it started from and how far
  /// it has come.
  DockGeometry? _from;
  Rect? _fromRect;
  Offset _moved = Offset.zero;

  /// The line or edge that lights up, as it can be dragged: the one held,
  /// or else the one under the pointer.
  final _lit = ValueNotifier<Object?>(null);
  Object? _over, _held;

  DockLayout get _layout => widget.layout;
  Set<String> get _ids => {for (final p in widget.panels) p.id};
  DockPanel _panel(String id) => widget.panels.firstWhere((p) => p.id == id);
  bool get _mirrored => Directionality.of(context) == TextDirection.rtl;

  /// A distance on screen as one from the start edge.
  Offset _logical(Offset d) => _mirrored ? Offset(-d.dx, d.dy) : d;

  /// A point on screen in the area's own terms.
  Offset _local(Offset global) {
    final box = context.findRenderObject()! as RenderBox;
    final p = box.globalToLocal(global);
    return _mirrored ? Offset(box.size.width - p.dx, p.dy) : p;
  }

  @override
  void didUpdateWidget(DockArea old) {
    super.didUpdateWidget(old);
    final oldById = {for (final p in old.panels) p.id: p};
    final newById = {for (final p in widget.panels) p.id: p};
    _built.removeWhere((id, _) {
      final prev = oldById[id];
      final next = newById[id];
      return prev == null ||
          next == null ||
          next.keepWhen == null ||
          prev.keepWhen != next.keepWhen;
    });
    for (final p in widget.panels) {
      if (p.onClose == null || oldById.containsKey(p.id)) continue;
      if (_layout.isShown(p.id, _ids)) continue;
      // It tells the listeners, which can't be during a build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _layout.show(p.id);
      });
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_dragKey);
    _lit.dispose();
    super.dispose();
  }

  // Moving panels.

  void _startDrag(List<String> panels, DockGroup group, Offset global) {
    final at = _local(global);
    final r = _geometry.groups[group] ?? _geometry.floats[group]!;
    // Panels from the top and bottom get a shape that suits them on their own.
    final docked = _geometry.groups.containsKey(group);
    final size = docked
        ? Size(math.min(r.width, 420), r.height.clamp(120, 420))
        : r.size;
    HardwareKeyboard.instance.addHandler(_dragKey);
    setState(
      () => _drag = _Drag(
        panels,
        group,
        Offset((at.dx - r.left).clamp(0, size.width - 20), at.dy - r.top),
        size,
        at,
      ),
    );
  }

  void _moveDrag(Offset global) {
    final d = _drag;
    if (d == null) return;
    setState(() {
      d.at = _local(global);
      d.target = _targetOf(d, global);
    });
  }

  DockTarget? _targetOf(_Drag d, Offset global) {
    final all = _layout.open(d.group, _ids).length == d.panels.length;
    final float = DockFloat(d.rect);
    // Held down, it floats wherever it is, as in AutoCAD.
    if (HardwareKeyboard.instance.isControlPressed) return float;
    // Onto a row of tabs: between two of them.
    for (final MapEntry(key: id, value: key) in _tabs.entries) {
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final p = box.globalToLocal(global);
      if (!(Offset.zero & box.size).contains(p)) continue;
      final g = _layout.groupOf(id);
      if (g == null || g == d.group && all) break;
      // Not on a panel that floats above this one.
      final over = _geometry.target(_local(global));
      if (over is DockAsTab && over.group != g) break;
      final before = (p.dx < box.size.width / 2) != _mirrored;
      return DockAsTab(g, g.panels.indexOf(id) + (before ? 0 : 1));
    }
    return _geometry.target(d.at, moving: all ? d.group : null) ??
        (all && _geometry.groups[d.group]?.contains(d.at) == true
            ? null // Not moved out of its place.
            : float);
  }

  void _endDrag({bool drop = true}) {
    HardwareKeyboard.instance.removeHandler(_dragKey);
    final d = _drag;
    if (d == null) return;
    final carried = _carried(d.group);
    setState(() => _drag = null);
    final target = d.target;
    if (!drop || target == null) return;
    // A floating group that stays one keeps its order and tabs.
    if (target is DockFloat && carried) {
      d.group.rect = target.rect;
      _layout.changed();
      return;
    }
    _layout.move(d.panels, target);
  }

  bool _dragKey(KeyEvent e) {
    if (e.logicalKey != LogicalKeyboardKey.escape) return false;
    if (e is KeyDownEvent) _endDrag(drop: false);
    return true;
  }

  /// Whether [g] floats and follows the pointer as a whole.
  bool _carried(DockGroup g) {
    final d = _drag;
    return d != null &&
        d.group == g &&
        g.rect != null &&
        _layout.open(g, _ids).length == d.panels.length;
  }

  void _bringToFront(DockGroup g, String id) {
    g.active = id;
    _layout.changed();
  }

  /// A press on the titles of [g]. This isn't left to a recognizer for taps:
  /// with one for double taps around it, that waits 300 ms for a second one.
  void _pressTitles(DockGroup g, PointerDownEvent e) {
    _switched = false;
    if (e.buttons != kPrimaryButton) return;
    for (final id in _layout.open(g, _ids)) {
      final box = _tabs[id]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      if (!box.size.contains(box.globalToLocal(e.position))) continue;
      if (id == _layout.front(g, _ids)) return;
      _switched = true;
      return _bringToFront(g, id);
    }
  }

  void _toggleFloat(DockGroup g) {
    final side = _layout.sideOf(g);
    final panels = _layout.open(g, _ids);
    if (side == null) {
      _layout.move(panels, _homeOf(panels.first));
      return;
    }
    final r = _geometry.groups[g] ?? _geometry.center;
    _layout.move(
      panels,
      DockFloat(
        Rect.fromLTWH(
          _geometry.center.left + 40,
          _geometry.center.top + 40,
          math.min(r.width, 420),
          r.height.clamp(120, 420),
        ),
      ),
    );
  }

  /// Where [id] is docked at first, or beside the panels that are there now.
  DockTarget _homeOf(String id) {
    for (final MapEntry(key: side, value: groups) in _layout.defaults.entries) {
      for (final g in groups) {
        if (!g.contains(id)) continue;
        for (final mate in g) {
          final at = _layout.groupOf(mate);
          if (mate != id && at != null && _layout.sideOf(at) != null) {
            return DockAsTab(at);
          }
        }
        return DockAtSide(side);
      }
    }
    return const DockAtSide(DockSide.end);
  }

  void _close(String id) {
    final p = _panel(id);
    p.onClose != null ? p.onClose!() : _layout.close(id);
  }

  void _openMenu(DockGroup g, String? id, Offset global) {
    final l = appL10n(context);
    final side = _layout.sideOf(g);
    final panels = id == null ? _layout.open(g, _ids) : [id];
    void to(DockSide s) => _layout.move(panels, DockAtSide(s));
    final left = _mirrored ? DockSide.end : DockSide.start;
    final right = _mirrored ? DockSide.start : DockSide.end;
    final alone =
        side != null &&
        _layout.strip(side).groups.length == 1 &&
        _layout.open(g, _ids).length == panels.length;
    _menu.currentState?.open(global, [
      for (final (s, name, icon) in [
        (left, l.dockLeft, Icons.align_horizontal_left),
        (right, l.dockRight, Icons.align_horizontal_right),
        (DockSide.top, l.dockTop, Icons.align_vertical_top),
        (DockSide.bottom, l.dockBottom, Icons.align_vertical_bottom),
      ])
        CadMenuItem(name, alone && s == side ? null : () => to(s), icon: icon),
      const CadMenuDivider(),
      if (side != null) ...[
        CadMenuItem(
          l.dockFloat,
          () => id == null
              ? _toggleFloat(g)
              : _layout.move(
                  [id],
                  DockFloat(
                    _geometry.center.topLeft + const Offset(40, 40) &
                        const Size(280, 320),
                  ),
                ),
          icon: Icons.open_in_new,
        ),
        CadMenuItem(
          _layout.strip(side).collapsed ? l.dockExpand : l.dockCollapse,
          () => _layout.setCollapsed(side, !_layout.strip(side).collapsed),
          icon: Icons.unfold_less,
        ),
      ] else
        CadMenuItem(g.rolledUp ? l.dockExpand : l.dockCollapse, () {
          g.rolledUp = !g.rolledUp;
          _layout.changed();
        }, icon: Icons.unfold_less),
      CadMenuItem(l.close, () => panels.forEach(_close), icon: Icons.close),
      const CadMenuDivider(),
      CadMenuItem(l.dockReset, _layout.reset, icon: Icons.restart_alt),
    ]);
  }

  // Building.

  Widget _place(Rect r, Widget child, {Key? key}) => PositionedDirectional(
    key: key,
    start: r.left,
    top: r.top,
    width: r.width,
    height: r.height,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final sizes = CadDensity.of(context);
    final dock = DockSizes(
      side: widget.sideWidth ?? (sizes.dense ? 260 : 300),
      bar: widget.barHeight ?? 160,
      rail: sizes.row,
      minWidth: 140,
      minHeight: sizes.row * 2,
    );
    return ListenableBuilder(
      listenable: _layout,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          final g = _geometry = DockGeometry(_layout, _ids, box.biggest, dock);
          final theme = Theme.of(context);
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              _place(
                g.center,
                key: const ValueKey('center'),
                KeyedSubtree(key: _center, child: widget.child),
              ),
              for (final MapEntry(key: side, value: groups) in g.rails.entries)
                _place(
                  g.strips[side]!,
                  key: ValueKey(side),
                  _rail(side, groups),
                ),
              for (final MapEntry(key: group, value: r) in g.groups.entries)
                _place(r, key: ObjectKey(group), _group(group, r)),
              for (final r in g.lines)
                _place(r, ColoredBox(color: theme.dividerColor)),
              for (final (i, s) in g.splitters.indexed)
                _place(
                  s.movesSideways
                      ? s.line.inflateXY(3, 0)
                      : s.line.inflateXY(0, 3),
                  key: ValueKey(('splitter', s.side, i)),
                  _splitter(s, (s.side, i)),
                ),
              for (final MapEntry(key: group, value: r) in g.floats.entries)
                _place(
                  _carried(group)
                      ? DockGeometry.clampFloat(_drag!.rect, box.biggest)
                      : r,
                  key: ObjectKey(group),
                  _floating(group, r),
                ),
              if (_drag case final d?)
                if (d.target case final target?
                    when target is! DockFloat || !_carried(d.group))
                  _place(
                    g.preview(target),
                    key: const ValueKey('preview'),
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.18,
                          ),
                          border: Border.all(
                            color: theme.colorScheme.primary,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
              // Only where its menu is measured from.
              Positioned.fill(
                child: CadContextMenu(
                  key: _menu,
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _light({Object? over, Object? held}) {
    _over = over;
    _held = held;
    _lit.value = held ?? over;
  }

  /// Something that changes a size when it is dragged. [id] is what [_lit]
  /// calls it.
  Widget _resizer(
    Object id, {
    required MouseCursor cursor,
    required VoidCallback onStart,
    required ValueChanged<Offset> onDrag,
    VoidCallback? onDoubleTap,
    Widget? child,
  }) => MouseRegion(
    cursor: cursor,
    onEnter: (_) => _light(over: id, held: _held),
    onExit: (_) => _light(over: _over == id ? null : _over, held: _held),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onPanStart: (_) {
        _moved = Offset.zero;
        _light(over: _over, held: id);
        onStart();
      },
      onPanUpdate: (d) {
        _moved += _logical(d.delta);
        onDrag(_moved);
        _layout.changing();
      },
      onPanEnd: (_) {
        _light(over: _over);
        _layout.changed();
      },
      onDoubleTap: onDoubleTap,
      child: child,
    ),
  );

  Widget _splitter(DockSplitter s, Object id) => _resizer(
    id,
    cursor: s.movesSideways
        ? SystemMouseCursors.resizeColumn
        : SystemMouseCursors.resizeRow,
    onStart: () => _from = _geometry,
    onDrag: (moved) => _from?.drag(_layout, s, moved),
    // Back to the size it has at first.
    onDoubleTap: () {
      if (s.before == null) {
        _layout.strip(s.side).size = null;
      } else {
        for (final g in _layout.strip(s.side).groups) {
          g.share = null;
        }
      }
      _layout.changed();
    },
    child: Center(
      child: ValueListenableBuilder(
        valueListenable: _lit,
        builder: (context, lit, _) => AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: s.movesSideways ? 3 : double.infinity,
          height: s.movesSideways ? double.infinity : 3,
          color: Theme.of(context).colorScheme.primary
              .withValues(alpha: lit == id ? 1 : 0),
        ),
      ),
    ),
  );

  Widget _group(DockGroup g, Rect r) {
    final open = _layout.open(g, _ids);
    final front = _layout.front(g, _ids)!;
    final side = _layout.sideOf(g);
    final content = _content(front);
    final theme = Theme.of(context);
    // Low panels, such as the command line, have their grip beside them:
    // the row above would cost them half their height.
    final low = side != null && !side.vertical && open.length == 1;
    // A layer of its own: what is beside it isn't painted again with it.
    return RepaintBoundary(
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        child: low
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _grip(g, front),
                  Expanded(child: content),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _titles(g, open, front),
                  if (!g.rolledUp || side != null) Expanded(child: content),
                ],
              ),
      ),
    );
  }

  Widget _content(String id) => _built[id] ??= KeyedSubtree(
    key: _contents[id] ??= GlobalKey(debugLabel: id),
    child: ClipRect(child: Builder(builder: _panel(id).builder)),
  );

  /// Drags [panels] of [g] and opens their menu.
  Widget _handle(
    DockGroup g,
    List<String> panels, {
    String? id,
    VoidCallback? onDoubleTap,
    required Widget child,
  }) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onDoubleTap: onDoubleTap,
    onPanStart: (d) => _startDrag(panels, g, d.globalPosition),
    onPanUpdate: (d) => _moveDrag(d.globalPosition),
    onPanEnd: (_) => _endDrag(),
    onPanCancel: () => _endDrag(drop: false),
    onSecondaryTapUp: (d) => _openMenu(g, id, d.globalPosition),
    onLongPressStart: (d) => _openMenu(g, id, d.globalPosition),
    child: child,
  );

  Widget _grip(DockGroup g, String id) {
    final scheme = Theme.of(context).colorScheme;
    final sizes = CadDensity.of(context);
    return _handle(
      g,
      [id],
      child: Tooltip(
        message: _panel(id).title,
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: Container(
            width: sizes.icon,
            color: scheme.surfaceContainerHigh,
            alignment: Alignment.center,
            child: Icon(
              Icons.drag_indicator,
              size: sizes.icon - 4,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _titles(DockGroup g, List<String> open, String front) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sizes = CadDensity.of(context);
    final side = _layout.sideOf(g);
    final l = appL10n(context);
    final height = sizes.dense ? sizes.row : sizes.row + 4;
    Widget button(IconData icon, String tooltip, VoidCallback onPressed) =>
        SizedBox(
          width: height,
          child: IconButton(
            tooltip: tooltip,
            iconSize: sizes.icon - 2,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: Icon(icon),
            onPressed: onPressed,
          ),
        );
    return SizedBox(
      height: height,
      child: ColoredBox(
        color: scheme.surfaceContainerHigh,
        child: Row(
          children: [
            Expanded(
              child: Listener(
                onPointerDown: (e) => _pressTitles(g, e),
                child: _handle(
                  g,
                  open,
                  // Two tabs clicked one after the other are no double click.
                  onDoubleTap: () {
                    if (!_switched) _toggleFloat(g);
                  },
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final id in open)
                          Flexible(
                            child: _handle(
                              g,
                              [id],
                              id: id,
                              onDoubleTap: open.length > 1
                                  ? null
                                  : () => _toggleFloat(g),
                              child: Semantics(
                                button: true,
                                selected: id == front,
                                onTap: id == front
                                    ? null
                                    : () => _bringToFront(g, id),
                                child: Container(
                                  key: _tabs[id] ??= GlobalKey(),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: sizes.padding,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: id == front && open.length > 1
                                        ? scheme.surfaceContainerLow
                                        : null,
                                    border: id == front && open.length > 1
                                        ? Border(
                                            top: BorderSide(
                                              color: scheme.primary,
                                              width: 2,
                                            ),
                                          )
                                        : null,
                                  ),
                                  child: CutText(
                                    _panel(id).title,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: id == front
                                          ? scheme.onSurface
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (side != null)
              button(
                switch (side) {
                  DockSide.start => Icons.keyboard_double_arrow_left,
                  DockSide.end => Icons.keyboard_double_arrow_right,
                  DockSide.top => Icons.keyboard_double_arrow_up,
                  DockSide.bottom => Icons.keyboard_double_arrow_down,
                },
                l.dockCollapse,
                () => _layout.setCollapsed(side, true),
              )
            else
              button(
                g.rolledUp ? Icons.expand_more : Icons.expand_less,
                g.rolledUp ? l.dockExpand : l.dockCollapse,
                () {
                  g.rolledUp = !g.rolledUp;
                  _layout.changed();
                },
              ),
            button(Icons.close, l.close, () => _close(front)),
          ],
        ),
      ),
    );
  }

  /// The names of the panels of a collapsed side; one opens it again.
  Widget _rail(DockSide side, List<DockGroup> groups) {
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    final turns = switch (side) {
      DockSide.start => 3,
      DockSide.end => 1,
      _ => 0,
    };
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      child: SingleChildScrollView(
        scrollDirection: side.vertical ? Axis.vertical : Axis.horizontal,
        child: Flex(
          direction: side.vertical ? Axis.vertical : Axis.horizontal,
          children: [
            for (final g in groups)
              for (final id in _layout.open(g, _ids))
                GestureDetector(
                  onSecondaryTapUp: (d) => _openMenu(g, id, d.globalPosition),
                  child: InkWell(
                    onTap: () => _layout.show(id),
                    child: RotatedBox(
                      quarterTurns: turns,
                      child: Container(
                        height: sizes.row,
                        alignment: Alignment.center,
                        padding: EdgeInsets.symmetric(
                          horizontal: sizes.padding,
                        ),
                        child: Text(
                          _panel(id).title,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _floating(DockGroup g, Rect r) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: g.rolledUp ? null : 0,
          child: Listener(
            onPointerDown: (_) => _layout.raise(g),
            child: Material(
              elevation: 6,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: scheme.outlineVariant),
                borderRadius: BorderRadius.circular(3),
              ),
              clipBehavior: Clip.antiAlias,
              child: _group(g, r),
            ),
          ),
        ),
        if (!g.rolledUp) ...[
          Positioned.fill(
            child: IgnorePointer(
              child: ValueListenableBuilder(
                valueListenable: _lit,
                builder: (context, lit, _) {
                  final (x, y) = switch (lit) {
                    (final DockGroup of, final int x, final int y)
                        when of == g =>
                      (x, y),
                    _ => (0, 0),
                  };
                  final line = BorderSide(color: scheme.primary, width: 2);
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      border: BorderDirectional(
                        start: x < 0 ? line : BorderSide.none,
                        end: x > 0 ? line : BorderSide.none,
                        top: y < 0 ? line : BorderSide.none,
                        bottom: y > 0 ? line : BorderSide.none,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          for (final (x, y) in const [
            (-1, 0), (1, 0), (0, -1), (0, 1), //
            (-1, -1), (1, -1), (-1, 1), (1, 1),
          ])
            _edge(g, r, x, y),
        ],
      ],
    );
  }

  /// Changes the size of a floating group by the edge or corner at [x], [y].
  Widget _edge(DockGroup g, Rect r, int x, int y) {
    const width = 5.0, corner = 10.0;
    return PositionedDirectional(
      start: x > 0 ? null : (x == 0 ? corner : 0),
      end: x < 0 ? null : (x == 0 ? corner : 0),
      top: y > 0 ? null : (y == 0 ? corner : 0),
      bottom: y < 0 ? null : (y == 0 ? corner : 0),
      width: x == 0 ? null : (y == 0 ? width : corner),
      height: y == 0 ? null : (x == 0 ? width : corner),
      child: _resizer(
        (g, x, y),
        cursor: x == 0
            ? SystemMouseCursors.resizeUpDown
            : y == 0
            ? SystemMouseCursors.resizeLeftRight
            : (x == y) != _mirrored
            ? SystemMouseCursors.resizeUpLeftDownRight
            : SystemMouseCursors.resizeUpRightDownLeft,
        onStart: () => _fromRect = _geometry.floats[g],
        onDrag: (moved) {
          final from = _fromRect;
          if (from == null) return;
          const least = Size(140, 60);
          g.rect = Rect.fromLTRB(
            x < 0
                ? math.min(from.left + moved.dx, from.right - least.width)
                : from.left,
            y < 0
                ? (from.top + moved.dy).clamp(
                    0,
                    math.max(0, from.bottom - least.height),
                  )
                : from.top,
            x > 0
                ? math.max(from.right + moved.dx, from.left + least.width)
                : from.right,
            y > 0
                ? math.max(from.bottom + moved.dy, from.top + least.height)
                : from.bottom,
          );
        },
      ),
    );
  }
}

/// Menu items that show and hide [panels], and put them all back.
List<Widget> dockMenuItems(
  BuildContext context,
  DockLayout layout,
  List<DockPanel> panels,
) {
  final l = appL10n(context);
  final ids = {for (final p in panels) p.id};
  return [
    for (final p in panels)
      CadMenuItem(
        p.title,
        () => !layout.isShown(p.id, ids)
            ? layout.show(p.id)
            : p.onClose != null
            ? p.onClose!()
            : layout.close(p.id),
        icon: layout.isOpen(p.id) ? Icons.check : null,
      ),
    const CadMenuDivider(),
    CadMenuItem(l.dockReset, layout.reset, icon: Icons.restart_alt),
  ];
}

/// A button with [dockMenuItems].
class DockMenuButton extends StatelessWidget {
  const DockMenuButton({super.key, required this.layout, required this.panels});

  final DockLayout layout;
  final List<DockPanel> panels;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: layout,
    builder: (context, _) => MenuAnchor(
      menuChildren: dockMenuItems(context, layout, panels),
      builder: (context, menu, _) => IconButton(
        tooltip: appL10n(context).panels,
        icon: const Icon(Icons.view_sidebar_outlined),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    ),
  );
}

extension on Rect {
  Rect inflateXY(double x, double y) =>
      Rect.fromLTRB(left - x, top - y, right + x, bottom + y);
}
