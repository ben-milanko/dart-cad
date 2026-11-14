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
        final all = c.layers;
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
                      color: visible
                          ? null
                          : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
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
