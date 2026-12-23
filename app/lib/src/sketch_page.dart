import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'cad_icons.dart';
import 'dock.dart';
import 'dock_layout.dart';
import 'named_sizes.dart';
import 'part_widgets.dart';
import 'preferences.dart';
import 'shortcuts.dart';
import 'sketch_model.dart';
import 'sketch_view.dart';
import 'view_styles.dart';

/// Draws and constrains the sketch behind a part.
class SketchPage extends StatefulWidget {
  const SketchPage({
    super.key,
    required this.model,
    required this.onFinish,
    this.startHint,
    this.ground = const [],
  });

  final SketchModel model;

  /// Takes the finished sketch. Returns why it can't be used, or null, which
  /// closes the page.
  final String? Function(Sketch) onFinish;

  /// What to draw, shown until something is, where something new starts from
  /// the sketch.
  final String? startHint;

  /// What it is drawn on, shown behind it: lines through these points.
  final List<List<(double, double)>> ground;

  @override
  State<SketchPage> createState() => _SketchPageState();
}

class _SketchPageState extends State<SketchPage> {
  final _view = GlobalKey<SketchViewState>();
  final _menu = GlobalKey<CadContextMenuState>();
  final _focus = FocusNode();
  late final DockLayout _dock;
  SketchModel get _m => widget.model;

  /// Why finishing was refused, until something changes.
  String? _problem;

  @override
  void initState() {
    super.initState();
    _dock = DockLayout(
      key: 'dockSketch',
      preferences: Preferences.of(context),
      defaults: const {
        DockSide.end: [
          ['constraints'],
        ],
      },
    );
    _m.addListener(_changed);
  }

  @override
  void dispose() {
    _m.removeListener(_changed);
    _focus.dispose();
    _dock.dispose();
    super.dispose();
  }

  void _changed() => setState(() => _problem = null);

  void _finish() {
    final problem = widget.onFinish(_m.sketch);
    if (problem == null) {
      Navigator.pop(context);
    } else {
      setState(() => _problem = problem);
    }
  }

  void _tool(SketchTool t) {
    _m.tool = t;
    _focus.requestFocus();
  }

  static List<(SketchTool, CadGlyph, String)> _tools(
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
  List<Widget> _items() {
    final l = appL10n(context);
    final curves = _m.selected.where(_m.sketch.hasCurve);
    return [
      if (_m.selected.isNotEmpty) ...[
        for (final rule in SketchRule.values)
          if (!rule.isDimension && _m.canConstrain(rule))
            CadMenuItem(
              _ruleName(rule),
              () => _m.constrain(rule),
              leading: CadIcon(_ruleGlyph(rule)),
            ),
        if (curves.isNotEmpty)
          CadMenuItem(
            l.sketchConstruction,
            _m.toggleConstruction,
            icon: curves.every((i) => _m.sketch.curve(i).construction)
                ? Icons.check
                : null,
          ),
        CadMenuItem(
          l.sheetDeleteForm,
          _m.deleteSelected,
          icon: Icons.delete_outline,
        ),
      ] else
        for (final (tool, glyph, label) in _tools(l, cadL10n(context)))
          CadMenuItem(label, () => _tool(tool), leading: CadIcon(glyph)),
      const CadMenuDivider(),
      CadMenuItem(
        l.undo,
        _m.canUndo ? _m.undo : null,
        icon: Icons.undo,
        shortcut: platformShortcut(LogicalKeyboardKey.keyZ),
      ),
      CadMenuItem(
        l.redo,
        _m.canRedo ? _m.redo : null,
        icon: Icons.redo,
        shortcut: platformShortcut(LogicalKeyboardKey.keyZ, shift: true),
      ),
      CadMenuItem(
        l.zoomExtents,
        () => _view.currentState?.fit(),
        icon: Icons.fit_screen_outlined,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final cad = cadL10n(context);
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final number = NumberFormat('0.####', l.localeName);
    String format(SketchConstraint c) => switch (c.rule) {
      SketchRule.angle => '${number.format(c.value! * 180 / math.pi)}°',
      SketchRule.radius => 'R${number.format(c.value)}',
      SketchRule.diameter => '⌀${number.format(c.value)}',
      _ => number.format(c.value),
    };
    final problem = _problem ?? _m.error;
    final message = problem != null
        ? l.sheetCantMake(problem)
        : switch (_m.refusal) {
            SketchRefusal.conflict => l.sketchConflict,
            SketchRefusal.needless => l.sketchNeedless,
            null => null,
          };
    final hint = switch (_m.tool) {
      _
          when widget.startHint != null &&
              _m.sketch.curves.every((c) => c.construction) =>
        widget.startHint!,
      SketchTool.select => l.sketchHintSelect,
      SketchTool.line => l.sketchHintLine,
      SketchTool.rectangle => l.sketchHintRectangle,
      SketchTool.circle => l.sketchHintCircle,
      SketchTool.arc => l.sketchHintArc,
      SketchTool.fillet => l.sketchHintFillet,
      SketchTool.trim => l.sketchHintTrim,
      SketchTool.dimension => l.sketchHintDimension,
    };

    final canvas = Stack(
      children: [
        Positioned.fill(
          child: SketchView(
            key: _view,
            model: _m,
            format: format,
            ground: widget.ground,
            focusNode: _focus,
            onContextMenu: (at) => _menu.currentState?.open(at, _items()),
          ),
        ),
        PositionedDirectional(
          top: 8,
          start: 8,
          end: 8,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: FloatingBar(
              children: [
                for (final (tool, glyph, label) in _tools(l, cad))
                  IconButton(
                    tooltip: label,
                    style: _m.tool == tool
                        ? IconButton.styleFrom(
                            backgroundColor: theme.colorScheme.primaryContainer,
                            foregroundColor:
                                theme.colorScheme.onPrimaryContainer,
                          )
                        : null,
                    isSelected: _m.tool == tool,
                    icon: CadIcon(glyph),
                    onPressed: () => _tool(tool),
                  ),
                IconButton(
                  tooltip: l.zoomExtents,
                  icon: const Icon(Icons.fit_screen_outlined),
                  onPressed: () => _view.currentState?.fit(),
                ),
              ],
            ),
          ),
        ),
        PositionedDirectional(
          bottom: 8,
          start: 16,
          end: 16,
          child: IgnorePointer(
            child: Text(
              hint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CadContextMenu(key: _menu, child: const SizedBox.expand()),
        ),
      ],
    );

    final panels = [
      DockPanel(id: 'constraints', title: l.sketchConstraints, builder: _panel),
    ];
    return CallbackShortcuts(
      bindings: undoShortcuts(_m.undo, _m.redo),
      child: PopScope(
        canPop: !_m.dirty,
        onPopInvokedWithResult: (popped, _) async {
          if (popped) return;
          if (await askDiscard(context) && context.mounted) {
            Navigator.pop(context);
          }
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(l.sketch),
            actions: [
              IconButton(
                tooltip: tipWithShortcut(l.undo, LogicalKeyboardKey.keyZ),
                icon: const Icon(Icons.undo),
                onPressed: _m.canUndo ? _m.undo : null,
              ),
              IconButton(
                tooltip: tipWithShortcut(
                  l.redo,
                  LogicalKeyboardKey.keyZ,
                  shift: true,
                ),
                icon: const Icon(Icons.redo),
                onPressed: _m.canRedo ? _m.redo : null,
              ),
              if (wide) DockMenuButton(layout: _dock, panels: panels),
              const SizedBox(width: 8),
              FilledButton(onPressed: _finish, child: Text(l.sketchFinish)),
              const SizedBox(width: 12),
            ],
          ),
          body: Column(
            children: [
              if (message != null)
                Material(
                  color: theme.colorScheme.errorContainer,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Text(
                      message,
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: wide
                    ? DockArea(
                        layout: _dock,
                        sideWidth: CadDensity.of(context).dense ? 270 : 320,
                        panels: panels,
                        child: canvas,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 3, child: canvas),
                          const Divider(height: 1),
                          Expanded(flex: 2, child: _panel(context)),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static CadGlyph _ruleGlyph(SketchRule rule) => switch (rule) {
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

  String _ruleName(SketchRule rule) {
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
                            label: Text(_ruleName(rule)),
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
              title: Text(_ruleName(c.rule)),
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
                      _ruleName(c.rule),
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
