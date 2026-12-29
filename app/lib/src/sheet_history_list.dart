import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'part_widgets.dart' show panelInsets;
import 'cad_icons.dart';
import 'cut_text.dart';
import 'part_sizes.dart' show selectRun;
import 'sheet_metal_model.dart';
import 'solids_panel.dart';
import 'text_prompt.dart';

/// How a part was made: its features in order, to select, change, rename,
/// leave out, move, delete and roll back to.
class SheetHistoryList extends StatefulWidget {
  const SheetHistoryList(this.m, {super.key, required this.details});

  final SheetMetalModel m;

  /// What to change about the selected step, shown below it.
  final List<Widget> Function(SheetStep) details;

  @override
  State<SheetHistoryList> createState() => _SheetHistoryListState();
}

class _SheetHistoryListState extends State<SheetHistoryList> {
  SheetMetalModel get m => widget.m;

  /// Groups that show their steps, by [SheetStep.group].
  final _open = <int>{};

  /// The step that was selected when this was last built.
  int? _shown;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final steps = m.history.steps;
    final end = m.end;
    if (_shown != m.step.id) {
      _shown = m.step.id;
      // One picked in the view is to be seen, with its sizes.
      if (!m.wholeGroup) _open.addAll([?m.step.group]);
    }
    final runs = [
      for (var i = 0; i < steps.length;)
        () {
          final run = m.history.run(steps[i].id);
          i += run.length;
          return run;
        }(),
    ];
    List<Widget> row(SheetStep s, {int of = 1, bool inside = false}) => [
      _tile(context, l, theme, s, of: of, inside: inside),
      if (s.id == m.step.id && m.wholeGroup == (of > 1)) ...widget.details(s),
      if (end != null && of == 1 && steps[end - 1].id == s.id)
        Divider(color: theme.colorScheme.primary),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: runs.length,
          onReorderItem: (from, to) {
            // To where the runs before it end.
            final id = runs[from].first.id;
            final before = [...runs]..removeAt(from);
            m.move(id, before.take(to).fold(0, (n, r) => n + r.length));
          },
          itemBuilder: (context, i) {
            final run = runs[i];
            final first = run.first;
            return Column(
              key: ValueKey(first.id),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (run.length == 1)
                  ...row(first)
                else ...[
                  ...row(first, of: run.length),
                  if (_open.contains(first.group))
                    for (final s in run) ...row(s, inside: true)
                  else if (end != null && run.any((s) => steps[end - 1] == s))
                    Divider(color: theme.colorScheme.primary),
                ],
              ],
            );
          },
        ),
        if (end != null)
          Padding(
            padding: panelInsets(context),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.tonal(
                onPressed: () => m.rollBack(null),
                child: Text(l.sheetShowWhole),
              ),
            ),
          ),
      ],
    );
  }

  /// A row for [step], or for the group [of] so many that it starts.
  Widget _tile(
    BuildContext context,
    AppLocalizations l,
    ThemeData theme,
    SheetStep step, {
    required int of,
    required bool inside,
  }) {
    final group = of > 1;
    final run = group ? m.history.run(step.id) : [step];
    final problem = run.map((s) => m.problems[s.id]).nonNulls.firstOrNull;
    final sizes = group ? null : SheetStepLook.sizes(context, m, step.shape);
    final shown = run.any((s) => m.contains(s) || s.shape is OtherShape);
    final open = _open.contains(step.group);
    final name = sheetStepName(l, m, step, inside: inside);
    void select() => group ? m.selectGroup(step) : m.step = step;
    return CadContextMenu(
      items: () {
        select();
        return sheetStepItems(context, m, step, all: group, inside: inside);
      },
      child: ListTile(
        dense: true,
        visualDensity: const VisualDensity(vertical: -4),
        minVerticalPadding: 0,
        contentPadding: EdgeInsetsDirectional.only(
          start: inside ? 32 : 12,
          end: 4,
        ),
        horizontalTitleGap: 8,
        minLeadingWidth: 16,
        selected: step.id == m.step.id && m.wholeGroup == group,
        selectedTileColor: theme.colorScheme.secondaryContainer,
        leading: problem == null
            ? Opacity(
                opacity: shown ? 1 : 0.4,
                child: Icon(SheetStepLook.icon(step.shape), size: 16),
              )
            : Icon(
                Icons.error_outline,
                size: 16,
                color: theme.colorScheme.error,
              ),
        title: CutText(
          group ? '$name ×$of' : name,
          style: TextStyle(
            color: shown || problem != null ? null : theme.disabledColor,
            decoration: run.every((s) => s.suppressed)
                ? TextDecoration.lineThrough
                : null,
          ),
        ),
        subtitle: problem != null
            ? Text(problem, style: TextStyle(color: theme.colorScheme.error))
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (step.shape is OtherShape)
              Tooltip(
                message: l.sheetOtherStep,
                child: const Icon(Icons.lock_outline, size: 16),
              )
            else if (sizes != null)
              Text(sizes, style: theme.textTheme.bodySmall),
            if (group)
              IconButton(
                tooltip: open
                    ? MaterialLocalizations.of(context).expandedIconTapHint
                    : MaterialLocalizations.of(context).collapsedIconTapHint,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                icon: Icon(open ? Icons.expand_less : Icons.expand_more),
                onPressed: () => setState(
                  () =>
                      open ? _open.remove(step.group) : _open.add(step.group!),
                ),
              ),
            _menu(context, l, step, name, all: group, inside: inside),
            if (step.on != null && !inside)
              ReorderableDragStartListener(
                index: _rowOf(step),
                child: const MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.drag_indicator, size: 16),
                  ),
                ),
              ),
          ],
        ),
        onTap: select,
      ),
    );
  }

  /// Which row of the list [step] starts.
  int _rowOf(SheetStep step) {
    var n = 0;
    final steps = m.history.steps;
    for (var i = 0; steps[i].id != step.id; n++) {
      i += m.history.run(steps[i].id).length;
    }
    return n;
  }

  Widget _menu(
    BuildContext context,
    AppLocalizations l,
    SheetStep step,
    String name, {
    required bool all,
    required bool inside,
  }) {
    return MenuAnchor(
      menuChildren: sheetStepItems(context, m, step, all: all, inside: inside),
      builder: (context, menu, _) => IconButton(
        tooltip: '${l.sheetFeatureMenu}: $name',
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 28, height: 28),
        icon: const Icon(Icons.more_vert, size: 16),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}

/// How the steps of a part look, here and in the tree of the drawing.
abstract final class SheetStepLook {
  /// A name as people write it: nanoCAD has some steps under the names of
  /// its code, such as "McRectangularPatternFeature (3)".
  static String plain(String name) {
    final code = RegExp(r'^Mc([A-Z]\w*?)Feature\b').firstMatch(name);
    if (code == null) return name;
    final words = code[1]!.replaceAllMapped(
      RegExp('(?<=[a-z])[A-Z]'),
      (m) => ' ${m[0]!.toLowerCase()}',
    );
    return '$words${name.substring(code.end)}';
  }

  static IconData icon(SheetShape shape) => switch (shape) {
    BaseShape() => Icons.crop_landscape,
    FlangeShape(flange: SheetFlange(jog: _?)) => Icons.stairs_outlined,
    FlangeShape() => Icons.turn_left,
    HoleShape() => Icons.circle_outlined,
    FoldShape() => Icons.keyboard_return,
    StiffenerShape() => Icons.change_history,
    FormShape(form: SheetLouvre()) => Icons.blinds_outlined,
    FormShape(form: SheetBead()) => Icons.water_outlined,
    FormShape() => Icons.album_outlined,
    CutShape() => Icons.content_cut,
    BodyShape() => Icons.view_in_ar_outlined,
    UnfoldShape() => Icons.unfold_more,
    OtherShape() => Icons.extension_outlined,
  };

  /// The sizes that tell it from others, or null.
  static String? sizes(
    BuildContext context,
    SheetMetalModel m,
    SheetShape shape,
  ) {
    final l = appL10n(context);
    final number = NumberFormat.decimalPatternDigits(
      locale: l.localeName,
      decimalDigits: m.units == CadUnits.inches ? 4 : 2,
    );
    final angle = NumberFormat('0.#', l.localeName);
    String size(HoleSize s) => s.round
        ? '⌀${number.format(s.width)}'
        : '${number.format(s.width)} × ${number.format(s.height)}';
    return switch (shape) {
      BaseShape(:final part) => size(HoleSize.of(part.outline)),
      FlangeShape(:final flange) =>
        '${angle.format(flange.angle * 180 / math.pi)}° · '
            '${number.format(flange.jog ?? flange.length)}',
      StiffenerShape(:final stiffener) =>
        '${number.format(stiffener.width)} × '
            '${number.format(stiffener.length)}',
      FoldShape(:final fold) =>
        '${angle.format(fold.angle * 180 / math.pi)}° · '
            '${number.format(fold.distance)}',
      final HoleShape hole =>
        m.threadOf(hole)?.name ?? size(HoleSize.of(hole.outline)),
      FormShape(form: SheetStamp(:final outline)) => size(HoleSize.of(outline)),
      FormShape(form: SheetLouvre(:final length, :final width)) =>
        '${number.format(length)} × ${number.format(width)}',
      FormShape(form: final SheetBead bead) =>
        '${number.format(bead.length)} × ${number.format(bead.width)}',
      CutShape(cut: SheetCut(:final solid)) ||
      BodyShape(
        body: SheetBody(:final solid),
      ) => solidKindName(context, solid.kind),
      UnfoldShape() || OtherShape() => null,
    };
  }
}

/// What to call [step] of [m]; [inside] its group, not by the group's name.
String sheetStepName(
  AppLocalizations l,
  SheetMetalModel m,
  SheetStep step, {
  bool inside = false,
}) {
  if (step.name.isNotEmpty && !inside) return SheetStepLook.plain(step.name);
  final n = m.numberOf(step);
  return switch (step.shape) {
    BaseShape() => l.sheetBase,
    FlangeShape(flange: SheetFlange(jog: _?)) => l.sheetJog(n),
    FlangeShape() => l.sheetFlange(n),
    HoleShape() => l.sheetHole(n),
    FoldShape() => l.sheetBend(n),
    StiffenerShape() => l.sheetStiffener(n),
    FormShape(form: SheetLouvre()) => l.sheetLouvre(n),
    FormShape(form: SheetBead()) => l.sheetBead(n),
    FormShape() => l.sheetStamp(n),
    CutShape() => l.sheetCut(n),
    BodyShape() => l.sheetBody(n),
    UnfoldShape() => l.sheetFlat,
    OtherShape(:final type) => type,
  };
}

/// What a menu offers for [step] of [m], or for its group when [all].
/// [inside] when it is shown within that.
List<Widget> sheetStepItems(
  BuildContext context,
  SheetMetalModel m,
  SheetStep step, {
  required bool all,
  bool inside = false,
}) {
  final l = appL10n(context);
  final name = sheetStepName(l, m, step, inside: inside);
  final run = all ? m.history.run(step.id) : [step];
  final suppressed = run.every((s) => s.suppressed);
  final last = m.history.indexOf(run.last.id) + 1;
  return [
    if (!inside)
      MenuItemButton(
        leadingIcon: const Icon(Icons.edit_outlined, size: 16),
        onPressed: () async {
          final typed = await promptText(
            context,
            title: l.sheetRename,
            initial: name,
          );
          if (typed != null && typed != name) m.rename(step.id, typed);
        },
        child: Text(l.sheetRename),
      ),
    MenuItemButton(
      leadingIcon: const Icon(Icons.history, size: 16),
      onPressed: last == (m.end ?? m.history.steps.length)
          ? null
          : () => m.rollBack(run.last.id),
      child: Text(l.sheetRollBack),
    ),
    if (step.shape case HoleShape(:final outline, :final thread)
        when HoleSize.of(outline).round)
      MenuItemButton(
        leadingIcon: const CadIcon(CadGlyph.thread),
        onPressed: () {
          selectRun(m, run);
          if (m.canThread) thread == null ? m.addThread() : m.setThread(null);
        },
        child: Text(thread == null ? l.toolThread : l.threadRemove),
      ),
    if (step.on != null) ...[
      if (step.shape is! OtherShape)
        MenuItemButton(
          leadingIcon: Icon(
            suppressed
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 18,
          ),
          onPressed: () => m.suppress(step.id, !suppressed, all: all),
          child: Text(suppressed ? l.sheetPutBack : l.sheetLeaveOut),
        ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.delete_outline, size: 16),
        onPressed: () => m.remove(step.id, all: all),
        child: Text(l.sheetDeleteForm),
      ),
    ],
  ];
}
