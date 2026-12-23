import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show Uint8List;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'export_file.dart';
import 'filter_dropdown.dart';
import 'part_widgets.dart';

/// Edits the measured bends of [rule], or null when cancelled. A new row
/// starts as the first of [suggest] that the table doesn't cover yet.
Future<List<BendTableRow>?> editBendTable(
  BuildContext context,
  BendTableRule rule, {
  List<BendTableRow> suggest = const [],
}) => showDialog<List<BendTableRow>>(
  context: context,
  builder: (context) => _BendTableDialog(rule, suggest),
);

class _BendTableDialog extends StatefulWidget {
  const _BendTableDialog(this.rule, this.suggest);

  final BendTableRule rule;
  final List<BendTableRow> suggest;

  @override
  State<_BendTableDialog> createState() => _BendTableDialogState();
}

class _BendTableDialogState extends State<_BendTableDialog> {
  /// Each with a key, so that its fields stay its own when others go.
  late List<(Key, BendTableRow)> _rows = _keyed(widget.rule.rows);
  String? _problem;

  static List<(Key, BendTableRow)> _keyed(List<BendTableRow> rows) => [
    for (final r in rows) (UniqueKey(), r),
  ];

  List<BendTableRow> get _table => [for (final (_, r) in _rows) r];

  /// Changes a row, unless there can't be such a bend.
  void _set(Key key, BendTableRow? to) {
    if (to == null || !to.isValid) return;
    setState(() {
      _rows = [
        for (final r in _rows)
          if (r.$1 == key) (key, to) else r,
      ];
    });
  }

  void _add() {
    final table = BendTableRule(_table);
    final last = _rows.lastOrNull?.$2;
    final next =
        widget.suggest
            .where(
              (r) => !table.covers(
                angle: r.angle,
                radius: r.radius,
                thickness: r.thickness,
              ),
            )
            .firstOrNull ??
        last;
    if (next == null) return;
    setState(() {
      _rows = [
        ..._rows,
        // In what the others are given by.
        (UniqueKey(), next.as(last?.by ?? BendValue.kFactor) ?? next),
      ];
    });
  }

  Future<void> _import() async {
    final l = appL10n(context);
    XFile? file;
    String? problem;
    try {
      file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'CSV',
            extensions: ['csv', 'txt'],
            mimeTypes: ['text/csv', 'text/plain'],
            uniformTypeIdentifiers: ['public.text'],
          ),
        ],
      );
      if (file == null) return;
      final rows = BendTableRule.rowsFromCsv(
        utf8.decode(await file.readAsBytes(), allowMalformed: true),
      );
      _rows = _keyed(rows);
    } on BendTableException catch (e) {
      problem = l.couldNotRead(file!.name, switch (e.line) {
        null => l.sheetBendTableColumns,
        final n => l.sheetBendTableLine(n),
      });
    } catch (e) {
      problem = l.couldNotRead(file?.name ?? 'CSV', '$e');
    }
    if (mounted) setState(() => _problem = problem);
  }

  Future<void> _export() async {
    // A number still being typed counts.
    _finishTyping();
    final l = appL10n(context);
    String? problem;
    try {
      await exportFile(
        context,
        Uint8List.fromList(utf8.encode(BendTableRule(_table).toCsv())),
        name: 'bend-table.csv',
        label: 'CSV',
        mimeType: 'text/csv',
      );
    } catch (e) {
      problem = l.couldNotSave('bend-table.csv', '$e');
    }
    if (mounted) setState(() => _problem = problem);
  }

  void _finishTyping() {
    FocusManager.instance
      ..primaryFocus?.unfocus()
      ..applyFocusChangesIfNeeded();
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final gap = CadDensity.of(context).gap;
    return CadAlertDialog(
      title: Text(l.sheetBendTable),
      content: SizedBox(
        width: 560,
        height: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.sheetBendTableHelp, style: theme.textTheme.bodySmall),
            if (_problem case final p?)
              Padding(
                padding: EdgeInsets.only(top: gap),
                child: Text(
                  p,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            SizedBox(height: gap),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    // Phones scroll sideways.
                    width: math.max(box.maxWidth, 460),
                    child: _list(l, theme, gap),
                  ),
                ),
              ),
            ),
            SizedBox(height: gap),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                OutlinedButton.icon(
                  onPressed: _add,
                  icon: const Icon(Icons.add),
                  label: Text(l.sheetAddBend),
                ),
                OutlinedButton(onPressed: _import, child: Text(l.importCsv)),
                OutlinedButton(
                  onPressed: _rows.isEmpty ? null : _export,
                  child: Text(l.exportCsv),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () {
            _finishTyping();
            Navigator.pop(context, _table);
          },
          child: Text(l.ok),
        ),
      ],
    );
  }

  Widget _list(AppLocalizations l, ThemeData theme, double gap) {
    Widget line(List<Widget> cells, Widget end) => Padding(
      padding: EdgeInsets.symmetric(vertical: gap / 2),
      child: Row(
        children: [
          for (final (i, c) in cells.indexed) ...[
            Expanded(flex: i == 3 ? 3 : 2, child: c),
            SizedBox(width: gap),
          ],
          SizedBox(width: CadDensity.of(context).button, child: end),
        ],
      ),
    );
    const degree = math.pi / 180;
    return Column(
      children: [
        line([
          for (final t in [
            l.sheetThickness,
            l.sheetBendRadius,
            l.propAngle,
            '',
            '',
          ])
            Text(t, style: theme.textTheme.labelMedium),
        ], const SizedBox()),
        Expanded(
          child: ListView(
            children: [
              for (final (key, r) in _rows)
                KeyedSubtree(
                  key: key,
                  child: line(
                    [
                      NumberField(
                        label: l.sheetThickness,
                        value: r.thickness,
                        onSubmit: (v) => _set(key, r.copyWith(thickness: v)),
                      ),
                      NumberField(
                        label: l.sheetBendRadius,
                        value: r.radius,
                        onSubmit: (v) => _set(key, r.copyWith(radius: v)),
                      ),
                      NumberField(
                        label: l.propAngle,
                        value: r.angle / degree,
                        onSubmit: (v) =>
                            _set(key, r.copyWith(angle: v * degree)),
                      ),
                      FilterDropdown<BendValue>(
                        value: r.by,
                        choices: [
                          for (final by in BendValue.values)
                            DropdownChoice(by, switch (by) {
                              BendValue.kFactor => l.sheetKFactor,
                              BendValue.allowance => l.sheetAllowance,
                              BendValue.deduction => l.sheetDeduction,
                            }),
                        ],
                        // The same bend, given another way.
                        onChanged: (by) => _set(key, r.as(by)),
                      ),
                      NumberField(
                        label: l.sheetAllowance,
                        value: r.value,
                        onSubmit: (v) => _set(key, r.copyWith(value: v)),
                      ),
                    ],
                    IconButton(
                      onPressed: () => setState(
                        () => _rows = [
                          for (final row in _rows)
                            if (row.$1 != key) row,
                        ],
                      ),
                      icon: const Icon(Icons.close),
                      tooltip: l.sheetDeleteForm,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
