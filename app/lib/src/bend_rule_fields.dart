import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'bend_table_dialog.dart';
import 'filter_dropdown.dart';
import 'part_widgets.dart';

enum _Rule { kFactor, din6935, table }

_Rule _ruleOf(BendRule rule) => switch (rule) {
  KFactorRule() => _Rule.kFactor,
  Din6935Rule() => _Rule.din6935,
  BendTableRule() => _Rule.table,
};

/// How the bends of [part] unfold: by a K-factor, DIN 6935 or a table of
/// measured bends. Rows for a panel.
class BendRuleFields extends StatelessWidget {
  const BendRuleFields({
    super.key,
    required this.part,
    required this.bends,
    required this.onChanged,
    this.formula,
    this.onFormula,
  });

  final SheetMetalPart part;

  /// Those of the part, to tell which ones a table leaves out.
  final List<FlatBend> bends;

  final ValueChanged<BendRule> onChanged;

  /// What the part's K-factor is calculated from, and what to do with a
  /// formula typed for it (see [NumberField.formula]).
  final String? formula;
  final ValueChanged<String>? onFormula;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final rule = part.rule;
    Widget choose(
      String label,
      BendRule rule,
      List<_Rule> of,
      ValueChanged<_Rule> set,
    ) => PanelRow(
      label,
      FilterDropdown<_Rule>(
        value: _ruleOf(rule),
        choices: [
          for (final r in of)
            DropdownChoice(r, switch (r) {
              _Rule.kFactor => l.sheetKFactor,
              _Rule.din6935 => 'DIN 6935',
              _Rule.table => l.sheetBendTable,
            }),
        ],
        onChanged: (r) {
          if (r != _ruleOf(rule)) set(r);
        },
      ),
    );
    Widget kFactor(
      double k,
      ValueChanged<BendRule> set, {
      String? formula,
      ValueChanged<String>? onFormula,
    }) => PanelNumber(
      l.sheetKFactor,
      k,
      (v) => set(KFactorRule(v)),
      key: const ValueKey('K-factor'),
      formula: formula,
      onFormula: onFormula,
    );
    BendRule simple(_Rule r) => r == _Rule.din6935
        ? const Din6935Rule()
        // What the part had for the bends beyond its table.
        : switch (rule) {
            BendTableRule(:final KFactorRule otherwise) => otherwise,
            _ => const KFactorRule(0.4),
          };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        choose(
          l.sheetBendRule,
          rule,
          _Rule.values,
          (r) => onChanged(
            r == _Rule.table
                ? BendTableRule(const [], otherwise: rule)
                : simple(r),
          ),
        ),
        ...switch (rule) {
          KFactorRule(:final k) => [
            kFactor(k, onChanged, formula: formula, onFormula: onFormula),
          ],
          Din6935Rule() => const [],
          BendTableRule(:final otherwise) => [
            choose(
              l.sheetOtherBends,
              otherwise,
              const [_Rule.kFactor, _Rule.din6935],
              (r) => onChanged(
                rule.copyWith(
                  otherwise: r == _Rule.din6935
                      ? const Din6935Rule()
                      : const KFactorRule(0.4),
                ),
              ),
            ),
            if (otherwise case KFactorRule(:final k))
              kFactor(k, (v) => onChanged(rule.copyWith(otherwise: v))),
            Padding(
              padding: panelInsets(context),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  onPressed: () => _edit(context, rule),
                  icon: const Icon(Icons.table_rows_outlined),
                  label: Text(l.sheetEditBendTable(rule.rows.length)),
                ),
              ),
            ),
            if (_beyond(rule) case final n when n > 0)
              ListTile(
                dense: true,
                leading: Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(l.sheetBendsNotInTable(n)),
              ),
          ],
        },
      ],
    );
  }

  /// Whether [bend] has a flat length or a K-factor of its own.
  bool _given(FlatBend bend) => switch (bend.fold) {
    final i? when bend.path.isEmpty && i >= part.folds.length => false,
    final i? =>
      (bend.path.isEmpty ? part.folds : part.flangeAt(bend.path).folds)[i]
              .allowance !=
          null,
    null => switch (part.flangeAt(bend.path)) {
      final f => f.allowance != null || f.kFactor != null,
    },
  };

  bool _covers(BendTableRule rule, FlatBend b) =>
      rule.covers(angle: b.angle, radius: b.radius, thickness: part.thickness);

  int _beyond(BendTableRule rule) =>
      bends.where((b) => !_given(b) && !_covers(rule, b)).length;

  Future<void> _edit(BuildContext context, BendTableRule rule) async {
    final rows = await editBendTable(
      context,
      rule,
      // The bends to measure come first.
      suggest: [
        for (final b in bends)
          if (!_given(b))
            BendTableRow.of(
              BendValue.allowance,
              b.allowance,
              thickness: part.thickness,
              radius: b.radius,
              angle: b.angle,
            ),
        BendTableRow.of(
          BendValue.kFactor,
          0.4,
          thickness: part.thickness,
          radius: part.radius,
          angle: math.pi / 2,
        ),
      ],
    );
    if (rows != null) onChanged(rule.copyWith(rows: rows));
  }
}
