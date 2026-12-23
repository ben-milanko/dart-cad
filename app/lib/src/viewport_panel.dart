import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'filter_dropdown.dart';
import 'properties_panel.dart';
import 'property_grid.dart';
import 'view_styles.dart';

/// What looking from [view] is called.
String standardViewName(AppLocalizations l, CadStandardView? view) =>
    switch (view) {
      null => l.viewportOtherView,
      CadStandardView.top => l.sheetViewTop,
      CadStandardView.bottom => l.viewBottom,
      CadStandardView.front => l.sheetViewFront,
      CadStandardView.back => l.viewBack,
      CadStandardView.left => l.viewLeft,
      CadStandardView.right => l.sheetViewRight,
      CadStandardView.southWest => l.viewSouthwest,
      CadStandardView.southEast => l.viewSoutheast,
      CadStandardView.northEast => l.viewNortheast,
      CadStandardView.northWest => l.viewNorthwest,
    };

/// The scale of [v] as a fraction of true size, on the layout of [c].
double _scaleOf(CadViewController c, CadViewport v) => v.scale / _fullSize(c);

double _fullSize(CadViewController c) => switch (c.layout) {
  final layout? => fullSizeScale(c.drawing, layout),
  null => 1,
};

/// The settings of the viewport [v], as rows for a panel. While it is
/// locked, what it shows is only to be read.
List<Widget> viewportRows(
  AppLocalizations l,
  CadViewController c,
  CadViewport v,
) {
  void change(CadViewport next, String label) =>
      c.changeViewport(v, next, label: label);
  final view = CadStandardView.of(v);
  Widget toggle(String label, bool value, CadViewport Function(bool) next) =>
      PropertyRow(
        label,
        OnOff(value: value, onChanged: (on) => change(next(on), label)),
        onLabelTap: () => change(next(!value), label),
      );
  final viewName = standardViewName(l, view);
  return [
    PropertyRow(
      l.propName,
      PropertyTextField(
        // Not to give one viewport the name typed for another.
        key: ValueKey(c.viewports.indexWhere((e) => identical(e, v))),
        value: v.name,
        onSubmit: (t) => change(copyViewport(v, name: t.trim()), l.propName),
      ),
    ),
    PropertyRow(
      l.viewFrom,
      v.locked
          ? Text(viewName)
          : FilterDropdown<(CadStandardView?,)>(
              value: view == null ? null : (view,),
              hint: viewName,
              choices: [
                for (final s in CadStandardView.values)
                  DropdownChoice((s,), standardViewName(l, s)),
                if (c.drawing.modelView != null)
                  DropdownChoice((null,), l.viewportCurrentView),
              ],
              onChanged: (s) => change(c.viewportFrom(v, s.$1), l.viewFrom),
            ),
      fixed: v.locked,
    ),
    PropertyRow(
      l.propScale,
      PlotScaleField(
        scale: _scaleOf(c, v),
        locked: v.locked,
        onSubmit: (s) =>
            change(scaleViewport(v, s * _fullSize(c)), l.propScale),
      ),
      fixed: v.locked,
    ),
    PropertyRow(
      l.visualStyle,
      FilterDropdown<CadViewStyle>(
        value: v.style,
        choices: [
          for (final s in viewStyles) DropdownChoice(s, viewStyleName(l, s)),
        ],
        onChanged: (s) => change(copyViewport(v, style: s), l.visualStyle),
      ),
    ),
    toggle(l.propViewLocked, v.locked, (on) => copyViewport(v, locked: on)),
    toggle(l.propViewOn, v.on, (on) => copyViewport(v, on: on)),
  ];
}

/// Every viewport of the layout on screen, with a field to find one. A click
/// selects it on the sheet and opens its settings here, and selecting one on
/// the sheet does too.
class ViewportPanel extends StatefulWidget {
  const ViewportPanel({super.key, required this.controller});

  final CadViewController controller;

  @override
  State<ViewportPanel> createState() => _ViewportPanelState();
}

class _ViewportPanelState extends State<ViewportPanel> {
  final _filter = TextEditingController();

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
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
        final all = c.viewports;
        Widget message(String text) => Padding(
          padding: EdgeInsets.all(sizes.padding),
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        );
        if (c.layout == null) return message(l.viewportsOnLayout);
        if (all.isEmpty) return message(l.viewportsNone);
        final words = _filter.text.toLowerCase().split(' ');
        final rows = [
          for (final (i, v) in all.indexed)
            if (words.every(_words(l, c, v, i).toLowerCase().contains))
              _ViewportRow(
                key: ValueKey(i),
                controller: c,
                viewport: v,
                number: i + 1,
              ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (all.length > 1)
              Padding(
                padding: EdgeInsets.all(sizes.dense ? 4 : 12),
                child: TextField(
                  controller: _filter,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l.viewportsFilter,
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
              child: rows.isEmpty
                  ? message(l.viewportsNoMatch)
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 16),
                      children: rows,
                    ),
            ),
          ],
        );
      },
    );
  }

  /// All that finds [v].
  String _words(
    AppLocalizations l,
    CadViewController c,
    CadViewport v,
    int i,
  ) =>
      '${i + 1} ${v.name} ${standardViewName(l, CadStandardView.of(v))} '
      '${formatPlotScale(_scaleOf(c, v))} ${viewStyleName(l, v.style)}';
}

final _twice = SecondClick();

class _ViewportRow extends StatelessWidget {
  const _ViewportRow({
    super.key,
    required this.controller,
    required this.viewport,
    required this.number,
  });

  final CadViewController controller;
  final CadViewport viewport;
  final int number;

  @override
  Widget build(BuildContext context) {
    final c = controller, v = viewport;
    final l = appL10n(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sizes = CadDensity.of(context);
    final inside = c.activeViewport;
    final chosen = inside == null
        ? c.selection.any((e) => identical(e, v))
        : identical(inside, v);
    final view = standardViewName(l, CadStandardView.of(v));
    Widget button(IconData icon, String tip, bool on, CadViewport next) =>
        IconButton(
          tooltip: tip,
          isSelected: on,
          visualDensity: sizes.tight,
          icon: Icon(
            icon,
            size: sizes.icon,
            color: on ? scheme.onSurface : scheme.outline,
          ),
          onPressed: c.editable
              ? () => c.changeViewport(v, next, label: tip)
              : null,
        );
    void click() {
      // Zooming on the second click, so that the first needn't wait.
      if (_twice((c, number))) {
        if (inside == null) c.zoomToObjects([v]);
        return;
      }
      if (identical(inside, v)) return;
      c.leaveViewport();
      c.select([v]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CadHighlightRegion(
          controller: c,
          highlight: () => CadHighlight(objects: [v]),
          child: Material(
            color: chosen ? scheme.secondaryContainer : Colors.transparent,
            child: InkWell(
              onTap: click,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: sizes.row),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(start: sizes.padding),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        child: Text(
                          '$number',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: v.name.isEmpty ? view : v.name,
                            children: [
                              if (v.name.isNotEmpty)
                                TextSpan(
                                  text: '  $view',
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: v.on ? null : scheme.outline,
                          ),
                        ),
                      ),
                      SizedBox(width: sizes.gap),
                      Text(
                        formatPlotScale(_scaleOf(c, v)),
                        style: theme.textTheme.bodySmall,
                      ),
                      button(
                        v.locked ? Icons.lock_outline : Icons.lock_open,
                        l.propViewLocked,
                        v.locked,
                        copyViewport(v, locked: !v.locked),
                      ),
                      button(
                        v.on
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        l.propViewOn,
                        v.on,
                        copyViewport(v, on: !v.on),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (chosen && c.editable) ...[
          ...viewportRows(l, c, v),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sizes.gap),
            child: Wrap(
              children: [
                if (!v.locked)
                  TextButton.icon(
                    icon: Icon(Icons.fit_screen_outlined, size: sizes.icon),
                    label: Text(l.viewportShowAll),
                    onPressed: () {
                      final next = c.viewportFitted(v);
                      if (next != null) {
                        c.changeViewport(v, next, label: l.viewportShowAll);
                      }
                    },
                  ),
                if (isPlanViewport(v))
                  TextButton.icon(
                    icon: Icon(
                      inside == null ? Icons.login : Icons.logout,
                      size: sizes.icon,
                    ),
                    label: Text(
                      inside == null ? l.viewportWorkInside : l.viewportLeave,
                    ),
                    onPressed: inside == null
                        ? () => c.enterViewport(v)
                        : c.leaveViewport,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
