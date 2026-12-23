import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'cad_icons.dart';
import 'named_sizes.dart';
import 'part_widgets.dart';
import 'shortcuts.dart';
import 'sketch_model.dart';
import 'view_styles.dart';

List<(SketchTool, CadGlyph, String)> _tools(
  AppLocalizations l,
  DartCadViewerLocalizations cad,
) => [
  (SketchTool.select, CadGlyph.select, l.toolSelect),
  (SketchTool.line, CadGlyph.line, cad.commandLine),
  (SketchTool.rectangle, CadGlyph.rectangle, cad.commandRectangle),
  (SketchTool.circle, CadGlyph.circle, cad.commandCircle),
  (SketchTool.arc, CadGlyph.arc, cad.commandArc),
  (SketchTool.fillet, CadGlyph.fillet, cad.commandFillet),
  (SketchTool.trim, CadGlyph.trim, cad.commandTrim),
  (SketchTool.dimension, CadGlyph.dimension, cad.commandDimension),
];

/// What a right-click offers: what can hold between what is selected, or
/// the tools when nothing is.
List<Widget> sketchMenuItems(
  BuildContext context,
  SketchModel m, {
  required void Function(SketchTool) onTool,
  required VoidCallback onFit,
}) {
  final l = appL10n(context);
  final curves = m.selected.where(m.sketch.hasCurve);
  return [
    if (m.selected.isNotEmpty) ...[
      for (final rule in SketchRule.values)
        if (!rule.isDimension && m.canConstrain(rule))
          CadMenuItem(
            _ruleName(context, rule),
            () => m.constrain(rule),
            leading: CadIcon(_ruleGlyph(rule)),
          ),
      if (curves.isNotEmpty)
        CadMenuItem(
          l.sketchConstruction,
          m.toggleConstruction,
          icon: curves.every((i) => m.sketch.curve(i).construction)
              ? Icons.check
              : null,
        ),
      CadMenuItem(
        l.sheetDeleteForm,
        m.deleteSelected,
        icon: Icons.delete_outline,
      ),
    ] else
      for (final (tool, glyph, label) in _tools(l, cadL10n(context)))
        CadMenuItem(label, () => onTool(tool), leading: CadIcon(glyph)),
    const CadMenuDivider(),
    CadMenuItem(
      l.undo,
      m.canUndo ? m.undo : null,
      icon: Icons.undo,
      shortcut: platformShortcut(LogicalKeyboardKey.keyZ),
    ),
    CadMenuItem(
      l.redo,
      m.canRedo ? m.redo : null,
      icon: Icons.redo,
      shortcut: platformShortcut(LogicalKeyboardKey.keyZ, shift: true),
    ),
    CadMenuItem(l.zoomExtents, onFit, icon: Icons.fit_screen_outlined),
  ];
}

CadGlyph _ruleGlyph(SketchRule rule) => switch (rule) {
  SketchRule.coincident => CadGlyph.coincident,
  SketchRule.horizontal => CadGlyph.horizontal,
  SketchRule.vertical => CadGlyph.vertical,
  SketchRule.parallel => CadGlyph.parallel,
  SketchRule.perpendicular => CadGlyph.perpendicular,
  SketchRule.collinear => CadGlyph.collinear,
  SketchRule.tangent => CadGlyph.tangent,
  SketchRule.equal => CadGlyph.equal,
  SketchRule.symmetric => CadGlyph.symmetric,
  SketchRule.concentric => CadGlyph.concentric,
  SketchRule.midpoint => CadGlyph.midpoint,
  SketchRule.fixed => CadGlyph.fixed,
  SketchRule.radius => CadGlyph.dimRadius,
  SketchRule.diameter => CadGlyph.dimDiameter,
  SketchRule.angle => CadGlyph.dimAngular,
  SketchRule.distance ||
  SketchRule.distanceX ||
  SketchRule.distanceY => CadGlyph.dimension,
};

String _ruleName(BuildContext context, SketchRule rule) {
  final l = appL10n(context);
  final cad = cadL10n(context);
  return switch (rule) {
    SketchRule.coincident => l.sketchCoincident,
    SketchRule.horizontal => cad.keywordHorizontal,
    SketchRule.vertical => cad.keywordVertical,
    SketchRule.parallel => l.sketchParallel,
    SketchRule.perpendicular => cad.osnapPerpendicular,
    SketchRule.collinear => l.sketchCollinear,
    SketchRule.tangent => cad.osnapTangent,
    SketchRule.equal => l.sketchEqual,
    SketchRule.symmetric => l.sketchSymmetric,
    SketchRule.concentric => l.sketchConcentric,
    SketchRule.midpoint => cad.osnapMidpoint,
    SketchRule.fixed => l.sketchFixed,
    SketchRule.distance => l.propLength,
    SketchRule.distanceX => 'X',
    SketchRule.distanceY => 'Y',
    SketchRule.radius => l.propRadius,
    SketchRule.diameter => l.propDiameter,
    SketchRule.angle => l.propAngle,
  };
}

/// The text of a dimension's size.
String sketchSize(BuildContext context, SketchConstraint c) {
  final number = NumberFormat('0.####', appL10n(context).localeName);
  return switch (c.rule) {
    SketchRule.angle => '${number.format(c.value! * 180 / math.pi)}°',
    SketchRule.radius => 'R${number.format(c.value)}',
    SketchRule.diameter => '⌀${number.format(c.value)}',
    _ => number.format(c.value),
  };
}

/// Why finishing was refused, which is [problem], or else the last change.
String? sketchMessage(BuildContext context, SketchModel m, {String? problem}) {
  final l = appL10n(context);
  final why = problem ?? m.error;
  return why != null
      ? l.sheetCantMake(why)
      : switch (m.refusal) {
          SketchRefusal.conflict => l.sketchConflict,
          SketchRefusal.needless => l.sketchNeedless,
          null => null,
        };
}

/// What to do with the tool; [start] instead until something is drawn.
String sketchHint(BuildContext context, SketchModel m, {String? start}) {
  final l = appL10n(context);
  return switch (m.tool) {
    _ when start != null && m.sketch.curves.every((c) => c.construction) =>
      start,
    SketchTool.select => l.sketchHintSelect,
    SketchTool.line => l.sketchHintLine,
    SketchTool.rectangle => l.sketchHintRectangle,
    SketchTool.circle => l.sketchHintCircle,
    SketchTool.arc => l.sketchHintArc,
    SketchTool.fillet => l.sketchHintFillet,
    SketchTool.trim => l.sketchHintTrim,
    SketchTool.dimension => l.sketchHintDimension,
  };
}

/// The tools of a sketch in a row.
class SketchToolBar extends StatelessWidget {
  const SketchToolBar({
    super.key,
    required this.model,
    required this.onTool,
    required this.onFit,
  });

  final SketchModel model;
  final void Function(SketchTool) onTool;
  final VoidCallback onFit;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final l = appL10n(context);
      final theme = Theme.of(context);
      return FloatingBar(
        children: [
          for (final (tool, glyph, label) in _tools(l, cadL10n(context)))
            IconButton(
              tooltip: label,
              style: model.tool == tool
                  ? IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: theme.colorScheme.onPrimaryContainer,
                    )
                  : null,
              isSelected: model.tool == tool,
              icon: CadIcon(glyph),
              onPressed: () => onTool(tool),
            ),
          IconButton(
            tooltip: l.zoomExtents,
            icon: const Icon(Icons.fit_screen_outlined),
            onPressed: onFit,
          ),
        ],
      );
    },
  );
}

/// What holds in a sketch and its dimensions.
class SketchPanel extends StatelessWidget {
  const SketchPanel(this._m, {super.key});

  final SketchModel _m;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _m,
    builder: (context, _) => _panel(context),
  );

  Widget _panel(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final s = _m.sketch;
    final picked = _m.selected.where((i) => !s.hasConstraint(i)).toSet();
    final curves = picked.where(s.hasCurve).toList();
    final sizes = [
      for (final c in s.constraints)
        if (c.rule.isDimension) c,
    ];
    // A point's constraints include those of joined points only by name, so
    // a curve lists those of its points as well.
    final near = {...picked, for (final c in curves) ...s.curve(c).points};
    final held = [
      for (final c in s.constraints)
        if (!c.rule.isDimension &&
            (_m.selected.contains(c.id) || c.of.any(near.contains)))
          c,
    ];
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (_m.sketch.curves.any((c) => !c.construction))
            ListTile(
              dense: true,
              minLeadingWidth: 0,
              horizontalTitleGap: 8,
              leading: Icon(
                _m.freedom == 0 ? Icons.lock_outline : Icons.open_with,
                color: theme.colorScheme.primary,
              ),
              title: Text(
                _m.freedom == 0 ? l.sketchDefined : l.sketchFree(_m.freedom),
              ),
            ),
          PanelHeader(l.sketchConstraints),
          Padding(
            padding: panelInsets(context),
            child: picked.isEmpty
                ? Text(
                    l.sketchPickFirst,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final rule in SketchRule.values)
                        if (!rule.isDimension && _m.canConstrain(rule))
                          OutlinedButton.icon(
                            onPressed: () => _m.constrain(rule),
                            icon: CadIcon(_ruleGlyph(rule)),
                            label: Text(_ruleName(context, rule)),
                          ),
                      if (curves.isNotEmpty)
                        FilterChip(
                          label: Text(l.sketchConstruction),
                          selected: curves.every(
                            (i) => s.curve(i).construction,
                          ),
                          onSelected: (_) => _m.toggleConstruction(),
                        ),
                      OutlinedButton.icon(
                        onPressed: _m.deleteSelected,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(l.sheetDeleteForm),
                      ),
                    ],
                  ),
          ),
          for (final c in held)
            ListTile(
              key: ValueKey('constraint ${c.id}'),
              dense: true,
              selected: _m.selected.contains(c.id),
              leading: CadIcon(_ruleGlyph(c.rule)),
              title: Text(_ruleName(context, c.rule)),
              trailing: IconButton(
                tooltip: l.sheetDeleteForm,
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => _m.remove(c.id),
              ),
              onTap: () => _m.select(c.id),
            ),
          if (sizes.isNotEmpty) PanelHeader(l.sketchDimensions),
          for (final c in sizes)
            Material(
              key: ValueKey('size ${c.id}'),
              color: _m.selected.contains(c.id)
                  ? theme.colorScheme.secondaryContainer
                  : Colors.transparent,
              child: Row(
                children: [
                  Expanded(
                    child: PanelNumber(
                      _ruleName(context, c.rule),
                      c.rule == SketchRule.angle
                          ? c.value! * 180 / math.pi
                          : c.value!,
                      (v) => _m.setValue(
                        c.id,
                        c.rule == SketchRule.angle ? v * math.pi / 180 : v,
                      ),
                      // Taking the focus, so that a new size can be typed
                      // over at once.
                      key: ValueKey((c.id, _m.selected.contains(c.id))),
                      formula: c.formula,
                      onFormula: (typed) => _m.setFormula(c.id, typed),
                      autofocus: _m.selected.contains(c.id),
                    ),
                  ),
                  IconButton(
                    tooltip: l.sheetDeleteForm,
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => _m.remove(c.id),
                  ),
                ],
              ),
            ),
          NamedSizesButton(_m),
        ],
      ),
    );
  }
}
