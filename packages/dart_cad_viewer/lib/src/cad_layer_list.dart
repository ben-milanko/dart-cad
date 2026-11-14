import 'package:cad_model/cad_model.dart';
import 'package:material_ui/material_ui.dart';

import 'cad_view_controller.dart';

/// Layers used by the current space: visibility checkboxes, a filter
/// field, show all/none, and solo (long-press a row, or its solo button).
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
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Layers ',
                            style: theme.textTheme.titleSmall,
                          ),
                          TextSpan(
                            text: '${c.visibleLayerCount}/${all.length}',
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
                      tooltip: 'New layer',
                      icon: const Icon(Icons.add, size: 20),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _newLayer(context, c),
                    ),
                  TextButton(
                    onPressed: () => c.setAllLayersVisible(true),
                    child: const Text('All'),
                  ),
                  TextButton(
                    onPressed: () => c.setAllLayersVisible(false),
                    child: const Text('None'),
                  ),
                ],
              ),
            ),
            if (all.length > 8)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: TextField(
                  controller: _filter,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Filter layers',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: q.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: _filter.clear,
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            Expanded(
              child: layers.isEmpty
                  ? Center(
                      child: Text(
                        all.isEmpty ? 'No layers' : 'No layers match',
                        style: theme.textTheme.bodySmall,
                      ),
                    )
                  : ListView.builder(
                      itemCount: layers.length,
                      itemBuilder: (context, i) =>
                          _LayerRow(controller: c, name: layers[i]),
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
      builder: (context) => _NewLayerDialog(controller: c),
    );

/// Owns its text controller, so it outlives the closing animation.
class _NewLayerDialog extends StatefulWidget {
  const _NewLayerDialog({required this.controller});
  final CadViewController controller;

  @override
  State<_NewLayerDialog> createState() => _NewLayerDialogState();
}

class _NewLayerDialogState extends State<_NewLayerDialog> {
  late final _text = TextEditingController(text: _nextName(widget.controller))
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: _nextName(widget.controller).length,
    );
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.controller.addLayer(_text.text)) {
      Navigator.pop(context);
    } else {
      setState(
        () => _error = _text.text.trim().isEmpty
            ? 'Enter a name'
            : 'A layer with that name exists',
      );
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New layer'),
    content: TextField(
      controller: _text,
      autofocus: true,
      decoration: InputDecoration(labelText: 'Name', errorText: _error),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Create')),
    ],
  );
}

String _nextName(CadViewController c) {
  for (var i = 1; ; i++) {
    final n = 'Layer$i';
    if (c.drawing.layer(n) == null) return n;
  }
}

/// AutoCAD's first colours, for the layer colour menu.
const _layerColors = <(int, String)>[
  (1, 'Red'),
  (2, 'Yellow'),
  (3, 'Green'),
  (4, 'Cyan'),
  (5, 'Blue'),
  (6, 'Magenta'),
  (7, 'White'),
  (8, 'Grey'),
  (9, 'Light grey'),
];

class _LayerRow extends StatefulWidget {
  const _LayerRow({required this.controller, required this.name});
  final CadViewController controller;
  final String name;

  @override
  State<_LayerRow> createState() => _LayerRowState();
}

class _LayerRowState extends State<_LayerRow> {
  bool _hover = false;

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
    return MouseRegion(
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
                visualDensity: VisualDensity.compact,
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
              const SizedBox(width: 10),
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
                          : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
              if (current)
                Tooltip(
                  message: 'Current layer: new objects go here',
                  child: Icon(
                    Icons.check_circle,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                ),
              if (locked)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Tooltip(
                    message: 'Locked: can\'t be selected',
                    child: Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              Opacity(
                opacity: _hover ? 1 : 0,
                child: IconButton(
                  tooltip: 'Show only this layer',
                  icon: const Icon(Icons.center_focus_strong, size: 18),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => c.soloLayer(name),
                ),
              ),
              if (c.editable)
                MenuAnchor(
                  menuChildren: [
                    MenuItemButton(
                      leadingIcon: const Icon(
                        Icons.check_circle_outline,
                        size: 18,
                      ),
                      onPressed: current ? null : () => c.currentLayer = name,
                      child: const Text('Make current'),
                    ),
                    MenuItemButton(
                      leadingIcon: Icon(
                        locked ? Icons.lock_open : Icons.lock_outline,
                        size: 18,
                      ),
                      onPressed: () => c.setLayerLocked(name, !locked),
                      child: Text(locked ? 'Unlock' : 'Lock'),
                    ),
                    SubmenuButton(
                      leadingIcon: const Icon(Icons.palette_outlined, size: 18),
                      menuChildren: [
                        for (final (aci, label) in _layerColors)
                          MenuItemButton(
                            leadingIcon: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Color(
                                  0xFF000000 | CadIndexColor(aci).rgb,
                                ),
                                border: Border.all(
                                  color: theme.colorScheme.outline,
                                ),
                              ),
                            ),
                            onPressed: () =>
                                c.setLayerColor(name, CadIndexColor(aci)),
                            child: Text(label),
                          ),
                      ],
                      child: const Text('Colour'),
                    ),
                    MenuItemButton(
                      leadingIcon: const Icon(
                        Icons.center_focus_strong,
                        size: 18,
                      ),
                      onPressed: () => c.soloLayer(name),
                      child: const Text('Show only this layer'),
                    ),
                  ],
                  builder: (context, menu, _) => IconButton(
                    tooltip: 'Layer options',
                    icon: const Icon(Icons.more_vert, size: 18),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Convenience for [CadLayer] colours in UI.
extension CadLayerColor on CadLayer {
  Color get uiColor => Color(0xFF000000 | (color.rgb ?? 0xFFFFFF));
}
