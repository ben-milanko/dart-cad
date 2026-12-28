import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'cad_icons.dart';
import 'filter_dropdown.dart';
import 'named_sizes.dart';
import 'part_widgets.dart';
import 'solid_model.dart';
import 'text_prompt.dart';

CadGlyph _kindGlyph(SolidKind kind) => switch (kind) {
  SolidKind.box => CadGlyph.box,
  SolidKind.wedge => CadGlyph.wedge,
  SolidKind.cylinder => CadGlyph.cylinder,
  SolidKind.cone => CadGlyph.cone,
  SolidKind.sphere => CadGlyph.sphere,
  SolidKind.torus => CadGlyph.torus,
  SolidKind.extrusion => CadGlyph.extrude,
  SolidKind.revolution => CadGlyph.revolve,
  SolidKind.sweep => CadGlyph.sweep,
  SolidKind.loft => CadGlyph.loft,
  SolidKind.union => CadGlyph.union,
  SolidKind.subtraction => CadGlyph.subtract,
  SolidKind.intersection => CadGlyph.intersect,
  SolidKind.fillet => CadGlyph.filletEdge,
  SolidKind.chamfer => CadGlyph.chamferEdge,
  SolidKind.thread => CadGlyph.thread,
  SolidKind.shell => CadGlyph.shell,
};

/// What to call a solid of this [kind].
String solidKindName(BuildContext context, SolidKind kind) {
  final l = appL10n(context);
  return switch (kind) {
    SolidKind.box => l.solidBox,
    SolidKind.wedge => l.solidWedge,
    SolidKind.cylinder => l.solidCylinder,
    SolidKind.cone => l.solidCone,
    SolidKind.sphere => l.solidSphere,
    SolidKind.torus => l.solidTorus,
    SolidKind.extrusion => l.solidExtrusion,
    SolidKind.revolution => l.solidRevolution,
    SolidKind.sweep => cadL10n(context).commandSweep,
    SolidKind.loft => cadL10n(context).commandLoft,
    SolidKind.union => l.solidUnion,
    SolidKind.subtraction => l.solidSubtraction,
    SolidKind.intersection => l.solidIntersection,
    SolidKind.fillet => cadL10n(context).commandFillet,
    SolidKind.chamfer => cadL10n(context).commandChamfer,
    SolidKind.thread => l.toolThread,
    SolidKind.shell => cadL10n(context).commandShell,
  };
}

/// What to call [s] when it has no name: what was done to a face, or its kind.
String solidOwnName(BuildContext context, SolidFeature s) {
  if (!s.pulled) return solidKindName(context, s.kind);
  final l = appL10n(context);
  return s.sizes[SolidSize.height]! < 0 ? l.solidPushed : l.solidPulled;
}

/// The sizes and the place of [s] to change, each made by [field] from what it
/// is called on the page and among the [SolidFeature.numbers], and its value.
List<Widget> solidFields(
  BuildContext context,
  SolidFeature s,
  Widget Function(String label, String name, double value) field,
) {
  final l = appL10n(context);
  final numbers = s.numbers;
  Widget number(String label, String name) =>
      field(label, name, numbers[name]!);
  return [
    for (final size in SolidSize.values)
      if (s.sizes.containsKey(size) && !(s.through && size == SolidSize.height))
        number(switch (size) {
          SolidSize.diameter => l.propDiameter,
          SolidSize.pitch => l.threadPitch,
          SolidSize.length => l.propLength,
          SolidSize.width => l.sheetWidth,
          SolidSize.height when s.pulled => cadL10n(context).keywordDistance,
          SolidSize.height => l.propHeight,
          SolidSize.radius => l.propRadius,
          SolidSize.topRadius => l.solidTopRadius,
          SolidSize.tube => l.solidTubeRadius,
          SolidSize.angle => l.propAngle,
          SolidSize.distance => cadL10n(context).keywordDistance,
          SolidSize.secondDistance => l.chamferSecond,
          SolidSize.taper => cadL10n(context).keywordTaper,
          SolidSize.thickness => l.sheetThickness,
        }, size.name),
    if (s.kind == SolidKind.extrusion && !s.through) ...[
      number(l.solidSlant, 'slant'),
      if (numbers.containsKey('slantDirection'))
        number(l.solidSlantDirection, 'slantDirection'),
    ],
    if (s.coil != null) ...[
      number(l.propRadius, 'coilRadius'),
      number(l.solidTopRadius, 'coilTopRadius'),
      number(l.propHeight, 'coilHeight'),
      number(cadL10n(context).keywordTurns, 'coilTurns'),
    ],
    // The first outline of a loft is at the bottom.
    for (var i = 1; i < s.sections.length; i++)
      number('${l.propHeight} ${i + 1}', 'section$i'),
    // The face it is sketched on says where it is.
    if (s.face?.lost ?? true) ...[
      number('X', 'x'),
      number('Y', 'y'),
      number('Z', 'z'),
      number('${l.propRotation} X', 'rotationX'),
      number('${l.propRotation} Y', 'rotationY'),
      number('${l.propRotation} Z', 'rotationZ'),
    ],
  ];
}

/// What to call the ways to say how large a chamfer is, by its
/// [SolidFeature.extra].
Map<SolidSize?, String> _chamferWays(AppLocalizations l) => {
  null: l.chamferEqual,
  SolidSize.secondDistance: l.chamferTwo,
  SolidSize.angle: l.chamferAngle,
};

/// What a menu offers for the chamfer [s], done with [change].
List<Widget> chamferItems(
  BuildContext context,
  SolidFeature s,
  void Function(SolidFeature Function(SolidFeature)) change,
) {
  final l = appL10n(context);
  return [
    for (final MapEntry(key: way, value: label) in _chamferWays(l).entries)
      CadMenuItem(
        label,
        () => change((s) => s.withExtra(way)),
        icon: s.extra == way ? Icons.check : null,
      ),
    if (s.extra != null)
      CadMenuItem(
        l.chamferSwap,
        () => change((s) => s.withOtherSide()),
        icon: Icons.swap_horiz,
      ),
    const CadMenuDivider(),
  ];
}

/// What to call taking apart what is of this [kind].
String _separateLabel(AppLocalizations l, SolidKind kind) => switch (kind) {
  SolidKind.thread => l.threadRemove,
  SolidKind.shell => l.shellRemove,
  _ when kind.isBlend => l.solidRestoreEdges,
  _ => l.solidSeparate,
};

/// The metric sizes that the thread [s] can have, or none where its part
/// can't be made.
List<ThreadSize> _threadSizes(SolidFeature s, double mm) {
  try {
    return s.threadSizes(mm);
  } on SolidException {
    return const [];
  }
}

/// This long to start with, for a thread that doesn't go all the way.
SolidFeature _withLength(SolidFeature s, bool whole) =>
    s.withThreadLength(whole ? null : 2 * s.sizes[SolidSize.diameter]!);

/// What a menu offers for the thread [s], done with [change]. [mm] is a
/// millimetre in its units.
List<Widget> threadItems(
  BuildContext context,
  SolidFeature s,
  double mm,
  void Function(SolidFeature Function(SolidFeature)) change,
) {
  final now = s.threadSize(mm), whole = s.extra == null;
  return [
    for (final size in _threadSizes(s, mm))
      CadMenuItem(
        size.name,
        () => change((s) => s.withThreadSize(size, mm)),
        icon: size == now ? Icons.check : null,
      ),
    CadMenuItem(
      appL10n(context).threadWhole,
      () => change((s) => _withLength(s, !whole)),
      icon: whole ? Icons.check : null,
    ),
    const CadMenuDivider(),
  ];
}

/// The edges of the selected solid that are picked, and what tells when
/// others are.
typedef EdgePicks = ({Listenable changes, Set<int> Function() picked});

/// The name of what is at [path], or its kind and place in the whole list.
String solidRowName(BuildContext context, SolidModel m, List<int> path) {
  final i = m.rows.indexWhere((r) => listEquals(r.$1, path));
  final s = m.rows[i].$2;
  return s.name.isEmpty ? '${solidOwnName(context, s)} ${i + 1}' : s.name;
}

/// What can be done to the selected solid, or what can be added when there
/// is none.
List<Widget> solidContextItems(
  BuildContext context,
  SolidModel m,
  EdgePicks edges,
) {
  final l = appL10n(context);
  final path = m.selected;
  if (path == null) {
    return [
      for (final kind in SolidKind.values)
        if (!kind.hasOutline && !kind.hasParts)
          CadMenuItem(
            solidKindName(context, kind),
            () => m.add(kind),
            leading: CadIcon(_kindGlyph(kind)),
          ),
    ];
  }
  final whole = path.length == 1;
  final on = m.at(path);
  final history = m.solids[path.first].history;
  final step = history.indexWhere((s) => listEquals(s.path, path.sublist(1)));
  final rolled = m.rolled?.$1 == path.first;
  return [
    if (on.kind == SolidKind.chamfer) ...chamferItems(context, on, m.update),
    if (on.kind == SolidKind.thread)
      ...threadItems(context, on, unitsPerMm(m.units), m.update),
    if (whole)
      for (final kind in const [
        SolidKind.fillet,
        SolidKind.chamfer,
        SolidKind.thread,
      ])
        CadMenuItem(
          solidKindName(context, kind),
          edges.picked().isEmpty ? null : () => m.blend(kind, edges.picked()),
          leading: CadIcon(_kindGlyph(kind)),
        ),
    if (whole && m.solids.length > 1)
      for (final kind in SolidKind.values)
        if (kind.operation != null)
          CadMenuItem(
            solidKindName(context, kind),
            () => m.pending = kind,
            leading: CadIcon(_kindGlyph(kind)),
          ),
    if (m.canSeparate) CadMenuItem(_separateLabel(l, on.kind), m.separate),
    CadMenuItem(l.sheetRename, () async {
      final name = solidRowName(context, m, path);
      final typed = await promptText(
        context,
        title: l.sheetRename,
        initial: name,
      );
      if (typed != null && typed != name) m.rename(path, typed);
    }),
    if (whole || on.kind.isBlend || path.last > 0)
      CadMenuItem(
        on.suppressed ? l.sheetPutBack : l.sheetLeaveOut,
        () => m.suppress(path, !on.suppressed),
      ),
    if (step >= 0 && history.length > 1)
      CadMenuItem(
        l.sheetRollBack,
        step + 1 == (rolled ? m.rolled!.$2 : history.length)
            ? null
            : () => m.rollBack(path.first, step + 1),
      ),
    if (rolled)
      CadMenuItem(l.sheetShowWhole, () => m.rollBack(path.first, null)),
    CadMenuItem(l.solidDelete, m.deleteSelected, icon: Icons.delete_outline),
  ];
}

/// The solids' numbers.
class SolidsPanel extends StatelessWidget {
  const SolidsPanel(
    this.m, {
    super.key,
    required this.edges,
    this.sketch,
    this.adds = true,
    required this.onNewSketch,
    required this.onEditSketch,
    required this.onSketchOnFace,
    this.onPull,
    this.onShell,
  });

  final SolidModel m;
  final EdgePicks edges;

  /// What was selected in the drawing, if it can be extruded.
  final SolidSketch? sketch;

  /// Whether it has what can be added.
  final bool adds;
  final VoidCallback onNewSketch, onEditSketch;

  /// Adds to the picked face, or cuts from it when told so. Null when none
  /// is picked.
  final ValueChanged<bool>? onSketchOnFace;

  /// Pulls the picked face out, or pushes it in. Null where that can't be
  /// done.
  final VoidCallback? onPull;

  /// Hollows the solid out, with the picked face open. Null where that can't
  /// be done.
  final VoidCallback? onShell;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final sketch = this.sketch;
    final number = NumberFormat.decimalPatternDigits(
      locale: l.localeName,
      decimalDigits: m.units == CadUnits.inches ? 4 : 2,
    );
    final rolledOff = {
      if (m.rolled case (final solid, final count)?)
        for (final s in m.solids[solid].history.skip(count))
          [solid, ...s.path].join('.'),
    };
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          NamedSizesButton(m),
          if (adds) ...[
            PanelHeader(l.solidAdd),
            Padding(
              padding: panelInsets(context),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final kind in SolidKind.values)
                    if (!kind.hasOutline && !kind.hasParts)
                      OutlinedButton.icon(
                        onPressed: () => m.add(kind),
                        icon: CadIcon(_kindGlyph(kind)),
                        label: Text(solidKindName(context, kind)),
                      ),
                  OutlinedButton.icon(
                    onPressed: onNewSketch,
                    icon: const CadIcon(CadGlyph.sketch),
                    label: Text(l.sketch),
                  ),
                  if (sketch != null) ...[
                    FilledButton(
                      onPressed: () => m.extrude(sketch),
                      child: Text(l.solidExtrude),
                    ),
                    FilledButton(
                      onPressed: () => m.revolve(sketch),
                      child: Text(l.solidRevolve),
                    ),
                  ],
                ],
              ),
            ),
            if (sketch == null)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: CadDensity.of(context).padding,
                ),
                child: Text(
                  l.solidOutlineHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
          if (m.solids.isNotEmpty) PanelHeader(l.solids),
          for (final (i, (path, s)) in m.rows.indexed) ...[
            CadContextMenu(
              key: ValueKey('solid $i'),
              items: () {
                if (!listEquals(path, m.selected)) m.selected = path;
                return solidContextItems(context, m, edges);
              },
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsetsDirectional.only(
                  start: 16.0 * path.length,
                  end: 16,
                ),
                selected: listEquals(path, m.selected),
                title: Text(
                  solidRowName(context, m, path),
                  style: TextStyle(
                    color: s.isOut || rolledOff.contains(path.join('.'))
                        ? theme.disabledColor
                        : null,
                    decoration: s.suppressed
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                subtitle: switch (s.problem) {
                  final why? => Text(
                    why,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  null => null,
                },
                trailing: listEquals(path, m.selected)
                    ? IconButton(
                        tooltip: l.solidDelete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: m.deleteSelected,
                      )
                    : null,
                onTap: () => m.pending != null && path.length == 1
                    ? m.combineWith(path.single)
                    : m.selected = path,
              ),
            ),
            if (listEquals(path, m.selected)) ...[
              if (path.length == 1 && m.solids.length > 1 || m.canSeparate)
                _combine(context, theme, path, s),
              if (path.length == 1 && m.pending == null) ...[
                _edges(context, theme),
                _faces(context, theme),
              ],
              if (s.canSketch)
                Padding(
                  padding: panelInsets(context),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton(
                      onPressed: onEditSketch,
                      child: Text(l.sketchEdit),
                    ),
                  ),
                ),
              if (s.face?.lost ?? false)
                Padding(
                  padding: panelInsets(context),
                  child: Text(
                    l.solidFaceGone,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ..._solid(context, path, s, number),
            ],
          ],
          if (m.rolled case (final solid, _)?)
            Padding(
              padding: panelInsets(context),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonal(
                  onPressed: () => m.rollBack(solid, null),
                  child: Text(l.sheetShowWhole),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Buttons to round the picked edges or cut them off.
  Widget _edges(BuildContext context, ThemeData theme) => Padding(
    padding: panelInsets(context),
    child: ListenableBuilder(
      listenable: edges.changes,
      builder: (context, _) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final kind in const [
            SolidKind.fillet,
            SolidKind.chamfer,
            SolidKind.thread,
          ])
            OutlinedButton.icon(
              onPressed: edges.picked().isEmpty
                  ? null
                  : () => m.blend(kind, edges.picked()),
              icon: CadIcon(_kindGlyph(kind)),
              label: Text(solidKindName(context, kind)),
            ),
          if (edges.picked().isEmpty)
            Text(
              appL10n(context).solidPickEdges,
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    ),
  );

  /// Buttons to sketch on the picked face.
  Widget _faces(BuildContext context, ThemeData theme) {
    final l = appL10n(context);
    final sketch = onSketchOnFace;
    return Padding(
      padding: panelInsets(context),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (cut, label) in [
            (false, l.solidFaceAdd),
            (true, l.solidFaceCut),
          ])
            OutlinedButton(
              onPressed: sketch == null ? null : () => sketch(cut),
              child: Text(label),
            ),
          if (onPull case final pull?)
            OutlinedButton(
              onPressed: sketch == null ? null : pull,
              child: Text(cadL10n(context).commandPull),
            ),
          if (onShell case final shell?)
            OutlinedButton(
              onPressed: shell,
              child: Text(cadL10n(context).commandShell),
            ),
          if (sketch == null)
            Text(l.solidPickFace, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }

  /// Buttons to combine [s] with another solid, or to take it apart.
  Widget _combine(
    BuildContext context,
    ThemeData theme,
    List<int> path,
    SolidFeature s,
  ) => Padding(
    padding: panelInsets(context),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (path.length == 1 && m.solids.length > 1)
          for (final kind in SolidKind.values)
            if (kind.operation != null)
              ChoiceChip(
                avatar: CadIcon(_kindGlyph(kind)),
                showCheckmark: false,
                label: Text(solidKindName(context, kind)),
                selected: m.pending == kind,
                onSelected: (on) => m.pending = on ? kind : null,
              ),
        if (m.canSeparate)
          OutlinedButton(
            onPressed: m.separate,
            child: Text(_separateLabel(appL10n(context), s.kind)),
          ),
        if (m.pending case final kind?)
          Text(
            kind == SolidKind.subtraction
                ? appL10n(context).solidPickTool
                : appL10n(context).solidPickOther,
            style: theme.textTheme.bodySmall,
          ),
      ],
    ),
  );

  List<Widget> _solid(
    BuildContext context,
    List<int> path,
    SolidFeature s,
    NumberFormat number,
  ) {
    Widget field(String label, String name, double value) => PanelNumber(
      label,
      value,
      (v) => m.update((s) => s.withNumber(name, v)),
      key: ValueKey((label, path.join('.'), s.kind)),
      formula: s.formulas[name],
      onFormula: (typed) => m.setFormula(name, typed),
    );
    Widget choice(String label, bool on, SolidFeature Function(bool) make) =>
        PanelToggle(label, on, (v) => m.update((_) => make(v)));
    final l = appL10n(context);
    final mm = unitsPerMm(m.units);
    return [
      if (s.face != null &&
          !s.pulled &&
          m.at(path.sublist(0, path.length - 1)).kind == SolidKind.subtraction)
        choice(l.solidThroughAll, s.through, (v) => s.copyWith(through: v)),
      if (s.kind == SolidKind.thread) ...[
        PanelRow(
          l.threadSize,
          FilterDropdown<ThreadSize?>(
            key: ValueKey('thread ${path.join('.')}'),
            value: s.threadSize(mm),
            hint: '',
            choices: [
              for (final size in _threadSizes(s, mm))
                DropdownChoice(size, size.name),
            ],
            onChanged: (size) => m.update((s) => s.withThreadSize(size!, mm)),
          ),
        ),
        choice(l.threadWhole, s.extra == null, (v) => _withLength(s, v)),
      ],
      if (s.kind == SolidKind.chamfer)
        PanelRow(
          l.chamferBy,
          Row(
            children: [
              Expanded(
                child: FilterDropdown<SolidSize?>(
                  key: ValueKey('chamfer ${path.join('.')}'),
                  value: s.extra,
                  choices: [
                    for (final MapEntry(:key, :value) in _chamferWays(
                      l,
                    ).entries)
                      DropdownChoice(key, value),
                  ],
                  onChanged: (way) => m.update((s) => s.withExtra(way)),
                ),
              ),
              if (s.extra != null)
                IconButton(
                  tooltip: l.chamferSwap,
                  icon: const Icon(Icons.swap_horiz),
                  onPressed: () => m.update((s) => s.withOtherSide()),
                ),
            ],
          ),
        ),
      ...solidFields(context, s, field),
      if (s.coil case final coil?)
        choice(
          cadL10n(context).keywordLeftHand,
          coil.leftHand,
          (_) => s.copyWith(coil: coil.mirrored),
        ),
      if (s.kind == SolidKind.loft) ...[
        choice(l.solidSmooth, s.smooth, (v) => s.copyWith(smooth: v)),
        if (s.smooth) ...[
          choice(
            l.solidSquareStart,
            s.upright.$1,
            (v) => s.copyWith(upright: (v, s.upright.$2)),
          ),
          choice(
            l.solidSquareEnd,
            s.upright.$2,
            (v) => s.copyWith(upright: (s.upright.$1, v)),
          ),
        ],
      ],
      if (!s.isOut)
        PanelRow(
          l.solidVolume,
          Text(
            s.isVolumeExact
                ? number.format(s.volume)
                // As many digits as are right.
                : '≈ ${NumberFormat('#,##0.####', l.localeName).format(double.parse(s.volume.toStringAsPrecision(4)))}',
          ),
        ),
    ];
  }
}
