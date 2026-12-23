import 'package:cad_model/cad_model.dart';
import 'package:material_ui/material_ui.dart';

import 'cad_context_menu.dart';
import 'cad_density.dart';
import 'cad_dialog.dart';
import 'cad_l10n.dart';
import 'cad_view_controller.dart';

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
    return ListenableBuilder(
      listenable: Listenable.merge([c, _filter]),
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
                        itemCount: layers.length,
                        itemBuilder: (context, i) =>
                            _LayerRow(controller: c, name: layers[i]),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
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
  const _LayerRow({required this.controller, required this.name});
  final CadViewController controller;
  final String name;

  @override
  State<_LayerRow> createState() => _LayerRowState();
}

class _LayerRowState extends State<_LayerRow> {
  bool _hover = false;

  /// What the row's button and a right-click on it offer.
  List<Widget> _items(BuildContext context) {
    final c = widget.controller;
    final name = widget.name;
    final theme = Theme.of(context);
    final s = cadL10n(context);
    if (!c.editable) {
      return [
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
      if (c.activeViewport != null)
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
        menuChildren: [
          for (final aci in _layerColors)
            MenuItemButton(
              leadingIcon: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: Color(0xFF000000 | CadIndexColor(aci).rgb),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
              ),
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
    return CadContextMenu(
      items: () => _items(context),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: InkWell(
          onTap: () => c.setLayerVisible(name, !visible),
          onLongPress: () => c.soloLayer(name),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Checkbox(
                  value: visible,
                  onChanged: (v) => c.setLayerVisible(name, v ?? true),
                  visualDensity: sizes.dense ? null : VisualDensity.compact,
                ),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: layer?.uiColor ?? const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(2),
                    border: Border.all(color: theme.colorScheme.outline),
                  ),
                ),
                SizedBox(width: sizes.dense ? 6 : 10),
                Expanded(
                  child: Tooltip(
                    message: name,
                    waitDuration: const Duration(milliseconds: 600),
                    // Long-press solos the layer on touch screens.
                    triggerMode: TooltipTriggerMode.manual,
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
                if (current)
                  Tooltip(
                    message: s.currentLayerTooltip,
                    child: Icon(
                      Icons.check_circle,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                if (locked)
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
                if (frozen)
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
                // With a mouse the name has the room until it is wanted.
                if (_hover || !sizes.dense)
                  Opacity(
                    opacity: _hover ? 1 : 0,
                    child: IconButton(
                      tooltip: s.showOnlyThisLayer,
                      icon: const Icon(Icons.center_focus_strong, size: 18),
                      visualDensity: CadDensity.of(context).tight,
                      onPressed: () => c.soloLayer(name),
                    ),
                  ),
                if (c.editable)
                  MenuAnchor(
                    menuChildren: _items(context),
                    builder: (context, menu, _) => IconButton(
                      tooltip: s.layerOptions,
                      icon: const Icon(Icons.more_vert, size: 18),
                      visualDensity: CadDensity.of(context).tight,
                      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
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
