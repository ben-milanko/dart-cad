import 'package:cad_model/cad_model.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/dart_cad_viewer_localizations.dart';
import 'cad_context_menu.dart';
import 'cad_density.dart';
import 'cad_dialog.dart';
import 'cad_highlight.dart';
import 'cad_l10n.dart';
import 'cad_view_controller.dart';
import 'cad_when_changed.dart';

/// Layers used by the current space: visibility checkboxes, a filter
/// field, show all/none, and solo (long-press a row, or its solo button).
/// When editing, each layer's menu also makes it current, locks, freezes,
/// recolours, renames and deletes it.
class CadLayerList extends StatefulWidget {
  const CadLayerList({super.key, required this.controller});

  final CadViewController controller;

  @override
  State<CadLayerList> createState() => _CadLayerListState();
}

class _CadLayerListState extends State<CadLayerList> {
  final _filter = TextEditingController();

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    final s = cadL10n(context);
    return CadWhenChanged(
      listenable: Listenable.merge([c.changes, _filter]),
      // Not the selection, nor edits that leave the layers alone.
      value: () => (
        _filter.text,
        c.editable,
        c.currentLayer,
        // A selected one counts too.
        c.layersViewport,
        _viewportName(c, s),
        Object.hashAll([
          for (final name in c.listedLayers) ...[
            name,
            c.isLayerVisible(name),
            identityHashCode(c.drawing.layer(name)),
          ],
        ]),
      ),
      builder: (context, _) {
        final all = c.listedLayers;
        final q = _filter.text.trim().toLowerCase();
        final layers = q.isEmpty
            ? all
            : [
                for (final l in all)
                  if (l.toLowerCase().contains(q)) l,
              ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                sizes.padding,
                sizes.dense ? 0 : 12,
                sizes.gap,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          // The tab above a desktop's list says so.
                          if (!sizes.dense)
                            TextSpan(
                              text: '${s.layersTitle} ',
                              style: theme.textTheme.titleSmall,
                            ),
                          TextSpan(
                            text: s.layersVisibleCount(
                              c.visibleLayerCount,
                              all.length,
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (c.editable)
                    IconButton(
                      tooltip: s.newLayer,
                      icon: const Icon(Icons.add, size: 20),
                      visualDensity: CadDensity.of(context).tight,
                      onPressed: () => _newLayer(context, c),
                    ),
                  // Long labels (some languages) shrink rather than
                  // squeeze the heading.
                  for (final (label, all) in [
                    (s.layersShowAll, true),
                    (s.layersShowNone, false),
                  ])
                    Flexible(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: CadDensity.of(context).tight,
                        ),
                        onPressed: () => c.setAllLayersVisible(all),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_viewportName(c, s) case final name? when sizes.dense)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sizes.padding),
                // The buttons it is about are in this colour too.
                child: Row(
                  children: [
                    for (final icon in [
                      Icons.wb_sunny_outlined,
                      Icons.palette_outlined,
                    ])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 4),
                        child: Icon(
                          icon,
                          size: 14,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    Expanded(
                      child: Text(
                        s.onlyInViewport(name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (all.length > 8)
              Padding(
                padding: sizes.dense
                    ? const EdgeInsets.all(4)
                    : const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: TextField(
                  controller: _filter,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: s.layersFilterHint,
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: q.isEmpty
                        ? null
                        : IconButton(
                            tooltip: s.clear,
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: _filter.clear,
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            Expanded(
              child: CadContextMenu(
                items: () => [
                  if (c.editable)
                    CadMenuItem(
                      s.newLayer,
                      () => _newLayer(this.context, c),
                      icon: Icons.add,
                    ),
                  CadMenuItem(
                    s.showAllLayers,
                    () => c.setAllLayersVisible(true),
                    icon: Icons.visibility_outlined,
                  ),
                  CadMenuItem(
                    s.hideAllLayers,
                    () => c.setAllLayersVisible(false),
                    icon: Icons.visibility_off_outlined,
                  ),
                ],
                child: layers.isEmpty
                    ? Center(
                        child: Text(
                          all.isEmpty ? s.noLayers : s.noLayersMatch,
                          style: theme.textTheme.bodySmall,
                        ),
                      )
                    : ListView.builder(
                        // Those out of sight would hold up the panel.
                        scrollCacheExtent: sizes.dense
                            ? const ScrollCacheExtent.pixels(0)
                            : null,
                        itemCount: layers.length,
                        itemBuilder: (context, i) => _LayerRow(
                          key: ValueKey(layers[i]),
                          controller: c,
                          name: layers[i],
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// What to call the viewport whose own layers can be changed; null for none.
String? _viewportName(CadViewController c, DartCadViewerLocalizations s) {
  final v = c.layersViewport;
  if (v == null || !c.editable) return null;
  if (v.name.isNotEmpty) return v.name;
  final i = c.viewports.indexWhere((e) => identical(e, v));
  return '${s.entityViewport} ${i + 1}';
}

Future<void> _newLayer(BuildContext context, CadViewController c) =>
    showDialog<void>(
      context: context,
      builder: (context) {
        final s = cadL10n(context);
        return _LayerNameDialog(
          title: s.newLayer,
          action: s.create,
          name: _nextName(c),
          onSubmit: c.addLayer,
        );
      },
    );

Future<void> _renameLayer(
  BuildContext context,
  CadViewController c,
  String name,
) => showDialog<void>(
  context: context,
  builder: (context) {
    final s = cadL10n(context);
    return _LayerNameDialog(
      title: s.undoRenameLayer,
      action: s.renameLayer,
      name: name,
      onSubmit: (to) => c.renameLayer(name, to),
    );
  },
);

/// Asks for a layer name. Owns its text controller, so it outlives the
/// closing animation.
class _LayerNameDialog extends StatefulWidget {
  const _LayerNameDialog({
    required this.title,
    required this.action,
    required this.name,
    required this.onSubmit,
  });
  final String title, action, name;

  /// False when the name is empty or taken.
  final bool Function(String name) onSubmit;

  @override
  State<_LayerNameDialog> createState() => _LayerNameDialogState();
}

class _LayerNameDialogState extends State<_LayerNameDialog> {
  late final _text = TextEditingController(
    text: widget.name,
  )..selection = TextSelection(baseOffset: 0, extentOffset: widget.name.length);
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.onSubmit(_text.text)) {
      Navigator.pop(context);
    } else {
      final s = cadL10n(context);
      setState(
        () => _error = _text.text.trim().isEmpty
            ? s.layerNameEmpty
            : s.layerNameTaken,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = cadL10n(context);
    return CadAlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _text,
        autofocus: true,
        decoration: InputDecoration(
          labelText: s.layerNameLabel,
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}

/// The next free `LayerN` name. Drawing data rather than UI, so it stays
/// English (as AutoCAD names new layers in every language).
String _nextName(CadViewController c) {
  for (var i = 1; ; i++) {
    final n = 'Layer$i';
    if (c.drawing.layer(n) == null) return n;
  }
}

/// AutoCAD's first colours, for the layer colour menu.
const _layerColors = [1, 2, 3, 4, 5, 6, 7, 8, 9];

class _LayerRow extends StatefulWidget {
  const _LayerRow({super.key, required this.controller, required this.name});
  final CadViewController controller;
  final String name;

  @override
  State<_LayerRow> createState() => _LayerRowState();
}

class _LayerRowState extends State<_LayerRow> {
  bool _hover = false;
  final _menu = MenuController();

  /// What the row's button and a right-click on it offer.
  List<Widget> _items(BuildContext context) {
    final c = widget.controller;
    final name = widget.name;
    final s = cadL10n(context);
    final find = [
      if (c.editable)
        MenuItemButton(
          leadingIcon: const Icon(Icons.select_all, size: 18),
          onPressed: () => c.selectLayer(name),
          child: Text(s.selectLayerObjects),
        ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.zoom_in, size: 18),
        onPressed: () => c.zoomToLayer(name),
        child: Text(s.zoomToLayer),
      ),
    ];
    if (!c.editable) {
      return [
        ...find,
        CadMenuItem(
          s.showOnlyThisLayer,
          () => c.soloLayer(name),
          icon: Icons.center_focus_strong,
        ),
      ];
    }
    final current = c.currentLayer.toUpperCase() == name.toUpperCase();
    final locked = c.isLayerLocked(name);
    final frozen = c.isLayerFrozen(name);
    final hidden = c.isFrozenInViewport(name);
    return [
      ...find,
      MenuItemButton(
        leadingIcon: const Icon(Icons.check_circle_outline, size: 18),
        onPressed: current ? null : () => c.currentLayer = name,
        child: Text(s.makeLayerCurrent),
      ),
      MenuItemButton(
        leadingIcon: Icon(
          locked ? Icons.lock_open : Icons.lock_outline,
          size: 18,
        ),
        onPressed: () => c.setLayerLocked(name, !locked),
        child: Text(locked ? s.unlockLayer : s.lockLayer),
      ),
      MenuItemButton(
        leadingIcon: Icon(
          frozen ? Icons.wb_sunny_outlined : Icons.ac_unit,
          size: 18,
        ),
        onPressed: current && !frozen
            ? null
            : () => c.setLayerFrozen(name, !frozen),
        child: Text(frozen ? s.thawLayer : s.freezeLayer),
      ),
      if (c.layersViewport != null) ...[
        MenuItemButton(
          leadingIcon: Icon(
            hidden ? Icons.wb_sunny_outlined : Icons.ac_unit,
            size: 18,
          ),
          onPressed: () => c.setFrozenInViewport(name, !hidden),
          child: Text(hidden ? s.thawInViewport : s.freezeInViewport),
        ),
        SubmenuButton(
          leadingIcon: const Icon(Icons.palette_outlined, size: 18),
          menuChildren: _viewportColors(context, c, name),
          child: Text(s.colorInViewport),
        ),
      ],
      SubmenuButton(
        leadingIcon: const Icon(Icons.palette_outlined, size: 18),
        menuChildren: [
          for (final aci in _layerColors)
            MenuItemButton(
              leadingIcon: _Swatch(CadIndexColor(aci)),
              onPressed: () => c.setLayerColor(name, CadIndexColor(aci)),
              child: Text(colorLabel(CadIndexColor(aci), s)!),
            ),
        ],
        child: Text(s.layerColor),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.center_focus_strong, size: 18),
        onPressed: () => c.soloLayer(name),
        child: Text(s.showOnlyThisLayer),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.edit_outlined, size: 18),
        onPressed: c.canRenameLayer(name)
            ? () => _renameLayer(context, c, name)
            : null,
        child: Text(s.renameLayer),
      ),
      _DeleteLayerItem(controller: c, name: name),
    ];
  }

  Widget _options(Widget Function(VoidCallback toggle) button) => MenuAnchor(
    controller: _menu,
    onClose: () => setState(() {}),
    menuChildren: _items(context),
    builder: (context, menu, _) =>
        button(() => menu.isOpen ? menu.close() : menu.open()),
  );

  /// With a mouse, [row] with [buttons] over its end while the pointer is on
  /// it. They take no room of their own, so that nothing moves.
  Widget _under(
    List<Widget> buttons, {
    required bool current,
    required Widget row,
  }) {
    final theme = Theme.of(context);
    if (!CadDensity.of(context).dense) return row;
    // As the row behind looks, to hide the end of a long name.
    var color = theme.colorScheme.surfaceContainerLow;
    if (current) color = Color.alphaBlend(_currentColor(theme), color);
    if (_hover) color = Color.alphaBlend(theme.hoverColor, color);
    return Stack(
      alignment: AlignmentDirectional.centerStart,
      children: [
        row,
        if (_hover || _menu.isOpen)
          PositionedDirectional(
            end: 0,
            top: 0,
            bottom: 0,
            child: Material(
              color: color,
              child: Row(children: buttons),
            ),
          ),
      ],
    );
  }

  static Color _currentColor(ThemeData theme) =>
      theme.colorScheme.primaryContainer.withValues(alpha: 0.45);

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final name = widget.name;
    final visible = c.isLayerVisible(name);
    final layer = c.drawing.layer(name);
    final theme = Theme.of(context);
    final current =
        c.editable && c.currentLayer.toUpperCase() == name.toUpperCase();
    final locked = c.isLayerLocked(name);
    final frozen = c.isLayerFrozen(name);
    final sizes = CadDensity.of(context);
    final s = cadL10n(context);
    // A drawing can have many layers in sight, and all are built when the
    // panel comes to the front. So the menu is the list's, and with a mouse
    // only the row it is on has tips and highlights.
    return CadHighlightRegion(
      controller: c,
      highlight: () => CadHighlight(matching: matchLayer(name)),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: InkWell(
          onSecondaryTapUp: (d) => context
              .findAncestorStateOfType<CadContextMenuState>()
              ?.open(d.globalPosition, _items(context)),
          // With a mouse each state has its own button.
          onTap: sizes.dense ? null : () => c.setLayerVisible(name, !visible),
          onLongPress: () => c.soloLayer(name),
          child: Container(
            constraints: BoxConstraints(minHeight: sizes.dense ? sizes.row : 0),
            color: current && sizes.dense ? _currentColor(theme) : null,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _under(
              [
                _State(
                  icon: Icons.center_focus_strong,
                  tooltip: s.showOnlyThisLayer,
                  on: true,
                  onTap: () => c.soloLayer(name),
                ),
                if (c.editable)
                  _options(
                    (toggle) => _State(
                      icon: Icons.more_vert,
                      tooltip: s.layerOptions,
                      on: true,
                      onTap: toggle,
                    ),
                  ),
              ],
              current: current,
              row: Row(
                children: [
                  if (sizes.dense) ...[
                    _State(
                      live: _hover,
                      icon: Icons.check,
                      tooltip: current
                          ? s.currentLayerTooltip
                          : s.makeLayerCurrent,
                      on: current,
                      faint: _hover ? 0.4 : 0,
                      color: theme.colorScheme.primary,
                      onTap: c.editable ? () => c.currentLayer = name : null,
                    ),
                    _State(
                      live: _hover,
                      icon: visible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      tooltip: s.undoLayerVisibility,
                      on: visible,
                      onTap: () => c.setLayerVisible(name, !visible),
                    ),
                    if (c.editable) ...[
                      _State(
                        live: _hover,
                        icon: frozen ? Icons.ac_unit : Icons.wb_sunny_outlined,
                        tooltip: frozen ? s.thawLayer : s.freezeLayer,
                        on: frozen,
                        onTap: current && !frozen
                            ? null
                            : () => c.setLayerFrozen(name, !frozen),
                      ),
                      _State(
                        live: _hover,
                        icon: locked ? Icons.lock_outline : Icons.lock_open,
                        tooltip: locked ? s.unlockLayer : s.lockLayer,
                        on: locked,
                        onTap: () => c.setLayerLocked(name, !locked),
                      ),
                    ],
                    if (c.editable && c.layersViewport != null)
                      ..._inViewport(context, c, name, live: _hover),
                    const SizedBox(width: 4),
                  ] else
                    Checkbox(
                      value: visible,
                      onChanged: (v) => c.setLayerVisible(name, v ?? true),
                      visualDensity: VisualDensity.compact,
                    ),
                  _Swatch(layer?.color ?? const CadIndexColor(7)),
                  SizedBox(width: sizes.dense ? 6 : 10),
                  Expanded(
                    // Makes the layer current, as in AutoCAD. Only here, as
                    // the buttons would wait to see if a second click comes.
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onDoubleTap: sizes.dense && c.editable
                          ? () => c.currentLayer = name
                          : null,
                      child: _Tip(
                        on: _hover || !sizes.dense,
                        name: name,
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: current ? FontWeight.w700 : null,
                            color: visible
                                ? null
                                : theme.colorScheme.onSurface.withValues(
                                    alpha: 0.5,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (current && !sizes.dense)
                    Tooltip(
                      message: s.currentLayerTooltip,
                      child: Icon(
                        Icons.check_circle,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  if (locked && !sizes.dense)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: Tooltip(
                        message: s.lockedLayerTooltip,
                        child: Icon(
                          Icons.lock_outline,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (frozen && !sizes.dense)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: Tooltip(
                        message: s.frozenLayerTooltip,
                        child: Icon(
                          Icons.ac_unit,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (!sizes.dense) ...[
                    Opacity(
                      opacity: _hover ? 1 : 0,
                      child: IconButton(
                        tooltip: s.showOnlyThisLayer,
                        icon: const Icon(Icons.center_focus_strong, size: 18),
                        visualDensity: sizes.tight,
                        onPressed: () => c.soloLayer(name),
                      ),
                    ),
                    if (c.editable)
                      _options(
                        (toggle) => IconButton(
                          tooltip: s.layerOptions,
                          icon: const Icon(Icons.more_vert, size: 18),
                          visualDensity: sizes.tight,
                          onPressed: toggle,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The buttons for what [name] is in one viewport only.
List<Widget> _inViewport(
  BuildContext context,
  CadViewController c,
  String name, {
  required bool live,
}) {
  final s = cadL10n(context);
  final color = Theme.of(context).colorScheme.primary;
  final hidden = c.isFrozenInViewport(name);
  final own = c.lookInViewport(name)?.color;
  return [
    _State(
      live: live,
      icon: hidden ? Icons.ac_unit : Icons.wb_sunny_outlined,
      tooltip: hidden ? s.thawInViewport : s.freezeInViewport,
      on: hidden,
      color: color,
      onTap: () => c.setFrozenInViewport(name, !hidden),
    ),
    MenuAnchor(
      menuChildren: _viewportColors(context, c, name),
      builder: (context, menu, _) => own == null
          ? _State(
              live: live,
              icon: Icons.palette_outlined,
              tooltip: s.colorInViewport,
              on: false,
              color: color,
              onTap: menu.open,
            )
          : Tooltip(
              message: s.colorInViewport,
              child: InkWell(
                canRequestFocus: false,
                onTap: menu.open,
                child: SizedBox.square(
                  dimension: 20,
                  child: Center(child: _Swatch(own, border: color)),
                ),
              ),
            ),
    ),
  ];
}

/// The colours [name] can have in one viewport only.
List<Widget> _viewportColors(
  BuildContext context,
  CadViewController c,
  String name,
) {
  final s = cadL10n(context);
  final look = c.lookInViewport(name) ?? const CadLayerLook();
  return [
    MenuItemButton(
      onPressed: look.color == null
          ? null
          : () => c.setLookInViewport(name, look.withColor(null)),
      child: Text(s.colorAsLayer),
    ),
    for (final aci in _layerColors)
      MenuItemButton(
        leadingIcon: _Swatch(CadIndexColor(aci)),
        onPressed: () =>
            c.setLookInViewport(name, look.withColor(CadIndexColor(aci))),
        child: Text(colorLabel(CadIndexColor(aci), s)!),
      ),
  ];
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.color, {this.border});

  final CadColor color;
  final Color? border;

  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      color: Color(0xFF000000 | (color.rgb ?? 0xFFFFFF)),
      borderRadius: BorderRadius.circular(2),
      border: Border.all(
        color: border ?? Theme.of(context).colorScheme.outline,
      ),
    ),
  );
}

/// One state of a layer as a small button: bright when it is [on].
class _State extends StatelessWidget {
  const _State({
    required this.icon,
    required this.tooltip,
    required this.on,
    required this.onTap,
    this.faint = 0.4,
    this.color,
    this.live = true,
  });

  final IconData icon;
  final String tooltip;
  final bool on;
  final VoidCallback? onTap;

  /// How much of it shows when it isn't on.
  final double faint;
  final Color? color;

  /// Whether the pointer is near enough for its tip and highlight.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final icon = SizedBox.square(
      dimension: 20,
      child: Icon(
        this.icon,
        size: 14,
        color: (color ?? Theme.of(context).colorScheme.onSurface).withValues(
          alpha: on ? 1 : faint,
        ),
      ),
    );
    return live
        ? Tooltip(
            message: tooltip,
            child: InkWell(canRequestFocus: false, onTap: onTap, child: icon),
          )
        : Semantics(
            tooltip: tooltip,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: icon,
            ),
          );
  }
}

/// The whole of a [name] that may be cut off, when it is [on].
class _Tip extends StatelessWidget {
  const _Tip({required this.on, required this.name, required this.child});

  final bool on;
  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) => on
      ? Tooltip(
          message: name,
          waitDuration: const Duration(milliseconds: 600),
          // Long-press solos the layer on touch screens.
          triggerMode: TooltipTriggerMode.manual,
          child: child,
        )
      : child;
}

/// A widget of its own so that looking for objects on the layer waits
/// until the menu opens.
class _DeleteLayerItem extends StatelessWidget {
  const _DeleteLayerItem({required this.controller, required this.name});
  final CadViewController controller;
  final String name;

  @override
  Widget build(BuildContext context) {
    final s = cadL10n(context);
    final can = controller.canDeleteLayer(name);
    final item = MenuItemButton(
      leadingIcon: const Icon(Icons.delete_outline, size: 18),
      onPressed: can ? () => controller.deleteLayer(name) : null,
      child: Text(s.deleteLayer),
    );
    return can ? item : Tooltip(message: s.deleteLayerBlocked, child: item);
  }
}

/// Convenience for [CadLayer] colours in UI.
extension CadLayerColor on CadLayer {
  Color get uiColor => Color(0xFF000000 | (color.rgb ?? 0xFFFFFF));
}
