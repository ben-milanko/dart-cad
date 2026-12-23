import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'bend_rule_fields.dart';
import 'cad_icons.dart';
import 'filter_dropdown.dart';
import 'lasercut.dart';
import 'named_sizes.dart';
import 'part_widgets.dart';
import 'sheet_history_list.dart';
import 'sheet_metal_model.dart';
import 'solids_panel.dart';

/// Makes a row for a number: its label, value, what to do with a new one, and
/// which of [sizesOf] a formula typed there is for.
typedef _NumberRow = Widget Function(
  String label,
  double value,
  ValueChanged<double> set, {
  Object? key,
  String? size,
});

/// The part's numbers.
class SheetMetalPanel extends StatelessWidget {
  const SheetMetalPanel(
    this.m, {
    super.key,
    required this.onSketch,
    required this.onProfile,
  });

  final SheetMetalModel m;
  final VoidCallback onSketch, onProfile;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final part = m.part;
    final flat = m.flat;
    final corners = part.corners;
    final number = NumberFormat.decimalPatternDigits(
      locale: l.localeName,
      decimalDigits: m.units == CadUnits.inches ? 4 : 2,
    );
    String deg(double a) =>
        '${NumberFormat('0.#', l.localeName).format(a * 180 / math.pi)}°';

    Widget header(String text) => PanelHeader(text);
    Widget row(String label, Widget child) => PanelRow(label, child);
    final base = m.history.steps.first;
    Widget field(
      String label,
      double value,
      ValueChanged<double> set, {
      Object? key,
      String? size,
      SheetStep? of,
    }) => PanelNumber(
      label,
      value,
      set,
      key: ValueKey((label, key)),
      formula: (of ?? m.step).formulas[size],
      onFormula: size == null
          ? null
          : (typed) => m.setFormula(size, typed, of: of?.id),
    );

    final (lo, hi) = _extents(flat.outline);

    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          NamedSizesButton(m),
          header(l.sheetPart),
          field(
            l.sheetThickness,
            part.thickness,
            (v) => m.change((p) => p.copyWith(thickness: v)),
            size: 'thickness',
            of: base,
          ),
          field(
            l.sheetBendRadius,
            part.radius,
            (v) => m.change((p) => p.copyWith(radius: v)),
            size: 'radius',
            of: base,
          ),
          BendRuleFields(
            part: part,
            bends: flat.bends,
            onChanged: (rule) => m.change((p) => p.copyWith(rule: rule)),
            formula: base.formulas['kFactor'],
            onFormula: (typed) => m.setFormula('kFactor', typed, of: base.id),
          ),
          if (part.profile case final p?) ...[
            header(l.sheetProfile),
            Padding(
              padding: panelInsets(context),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonalIcon(
                  onPressed: onProfile,
                  icon: const CadIcon(CadGlyph.sheetSketch),
                  label: Text(l.sheetEditProfile),
                ),
              ),
            ),
            field(
              l.sheetWidth,
              p.width,
              (v) => m.change((part) => part.withProfile(width: v)),
              key: 'profile',
              size: 'width',
              of: base,
            ),
            PanelToggle(
              l.sheetProfileFlip,
              p.flip,
              (v) => m.change((part) => part.withProfile(flip: v)),
            ),
          ],
          header(l.sheetHistory),
          SheetHistoryList(
            m,
            details: (step) => switch (step.shape) {
              _ when m.wholeGroup => _group(l, step, number, field, row),
              BaseShape() => [_sketchButton(context, l)],
              FlangeShape(:final flange) => [
                ..._flange(context, flange, corners, field, row),
                if (m.contains(step)) _sketchButton(context, l),
              ],
              HoleShape(:final outline) => _hole(
                context,
                HoleSize.of(outline),
                field,
              ),
              FoldShape(:final fold) => _bend(l, fold, field, row),
              FormShape(:final form) => _form(context, form, field, row),
              StiffenerShape(:final stiffener) => [
                for (final (label, name, value, apply) in [
                  (
                    l.sheetAlongBend,
                    'position',
                    stiffener.position,
                    (double v) => stiffener.copyWith(position: v),
                  ),
                  (
                    l.sheetWidth,
                    'width',
                    stiffener.width,
                    (double v) => stiffener.copyWith(width: v),
                  ),
                  (
                    l.sheetStiffenerLength,
                    'length',
                    stiffener.length,
                    (double v) => stiffener.copyWith(length: v),
                  ),
                ])
                  field(
                    label,
                    value,
                    (v) => m.updateStiffener((_) => apply(v)),
                    key: m.step.id,
                    size: name,
                  ),
              ],
              CutShape(:final cut) => solidFields(
                context,
                cut.solid,
                (label, name, value) => field(
                  label,
                  value,
                  (v) => m.updateCut(cut.solid.withNumber(name, v)),
                  key: step.id,
                  size: name,
                ),
              ),
              UnfoldShape() || OtherShape() => _named(step, number, row),
            },
          ),
          header(l.sheetFlatPattern),
          row(
            l.sheetFlatSize,
            Text(
              '${number.format(hi.x - lo.x)} × ${number.format(hi.y - lo.y)}',
            ),
          ),
          for (final p in flat.problems)
            ListTile(
              dense: true,
              leading: Icon(
                Icons.warning_amber,
                color: theme.colorScheme.error,
              ),
              title: Text(flatProblemText(l, p)),
            ),
          if (flat.bends.isNotEmpty) ...[
            header(l.sheetBendTable),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 36,
                dataRowMinHeight: 32,
                dataRowMaxHeight: 32,
                columnSpacing: 10,
                horizontalMargin: 16,
                columns: [
                  const DataColumn(label: Text('#')),
                  DataColumn(label: Text(l.propAngle)),
                  DataColumn(label: Text(l.propRadius)),
                  DataColumn(label: Text(l.propLength)),
                  DataColumn(label: Text(l.sheetAllowance)),
                  DataColumn(label: Text(l.sheetDeduction)),
                ],
                rows: [
                  for (final b in flat.bends)
                    DataRow(
                      cells: [
                        DataCell(
                          Text(switch (m.numberOf(m.stepOfBend(b))) {
                            final n when b.fold != null => l.sheetBend(n),
                            final n => '$n',
                          }),
                        ),
                        DataCell(
                          Text(
                            '${deg(b.angle)} ${b.down ? l.sheetDown : l.sheetUp}',
                          ),
                        ),
                        DataCell(Text(number.format(b.radius))),
                        DataCell(Text(number.format(b.length))),
                        DataCell(Text(number.format(b.allowance))),
                        DataCell(
                          Text(
                            b.deduction == null
                                ? '-'
                                : number.format(b.deduction),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The sizes another program gave a step, to read.
  static List<Widget> _named(
    SheetStep step,
    NumberFormat number,
    Widget Function(String, Widget) row,
  ) => [
    for (final s in step.sizes)
      row(
        s.name,
        Text(switch (s.expression) {
          null => number.format(s.value),
          final e => '${number.format(s.value)} ($e)',
        }),
      ),
  ];

  /// The sizes that everything in the selected group has in common, to change
  /// all of them at once, and those that came with [step] to read.
  List<Widget> _group(
    AppLocalizations l,
    SheetStep step,
    NumberFormat format,
    _NumberRow field,
    Widget Function(String, Widget) row,
  ) {
    final given = _named(step, format, row);
    final shapes = [for (final s in m.history.run(step.id)) s.shape];
    final fields = <Widget>[];
    void number<T>(
      String label,
      String size,
      Iterable<T> all,
      double Function(T) value,
      SheetShape Function(SheetShape, double) apply,
    ) {
      final v = value(all.first);
      if (all.any((a) => (value(a) - v).abs() > 1e-6 * (1 + v.abs()))) return;
      fields.add(
        field(
          label,
          v,
          (v) => m.updateGroup((s) => apply(s, v)),
          key: 'group ${step.id}',
          size: size,
        ),
      );
    }

    if (shapes.every((s) => s is FlangeShape)) {
      final flanges = [for (final s in shapes.cast<FlangeShape>()) s.flange];
      if (flanges.any((f) => f.jog != null || f.line != null)) return given;
      SheetShape Function(SheetShape, double) flange(
        SheetFlange Function(SheetFlange, double) apply,
      ) =>
          (s, v) => FlangeShape(apply((s as FlangeShape).flange, v));
      if (flanges.every((f) => f.measure == flanges.first.measure)) {
        number(
          l.propLength,
          'length',
          flanges,
          (f) => f.length,
          flange((f, v) => f.withLength(v)),
        );
      }
      number(
        l.propAngle,
        'angle',
        flanges,
        (f) => f.angle * 180 / math.pi,
        flange((f, v) => f.copyWith(angle: v * math.pi / 180)),
      );
      number(
        l.propRadius,
        'radius',
        flanges,
        (f) => f.radius ?? m.part.radius,
        flange((f, v) => f.copyWith(radius: v)),
      );
      // They have the same names as those that can be changed.
      return fields.isEmpty ? given : fields;
    } else if (shapes.every((s) => s is HoleShape)) {
      final sizes = [
        for (final s in shapes.cast<HoleShape>()) HoleSize.of(s.outline),
      ];
      SheetShape hole(SheetShape s, {double? width, double? height}) {
        final outline = (s as HoleShape).outline;
        return HoleShape(
          HoleSize.of(outline).apply(outline, width: width, height: height),
        );
      }

      if (sizes.every((s) => s.round)) {
        number(
          l.propDiameter,
          'width',
          sizes,
          (s) => s.width,
          (s, v) => hole(s, width: v),
        );
      } else if (sizes.every((s) => s.resizable && !s.round)) {
        number(
          l.sheetWidth,
          'width',
          sizes,
          (s) => s.width,
          (s, v) => hole(s, width: v),
        );
        number(
          l.propHeight,
          'height',
          sizes,
          (s) => s.height,
          (s, v) => hole(s, height: v),
        );
      }
    }
    return [...fields, ...given];
  }

  Widget _sketchButton(BuildContext context, AppLocalizations l) => Padding(
    padding: panelInsets(context),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        onPressed: onSketch,
        icon: const CadIcon(CadGlyph.sheetSketch),
        label: Text(l.sketchEdit),
      ),
    ),
  );

  List<Widget> _hole(BuildContext context, HoleSize h, _NumberRow field) {
    final l = appL10n(context);
    final key = m.step.id;
    return [
      field(
        'X',
        h.x,
        (v) => m.updateHole(x: v),
        key: key,
        size: 'x',
      ),
      field(
        'Y',
        h.y,
        (v) => m.updateHole(y: v),
        key: key,
        size: 'y',
      ),
      if (h.round)
        field(
          l.propDiameter,
          h.width,
          (v) => m.updateHole(width: v),
          key: key,
          size: 'width',
        )
      else if (h.resizable) ...[
        field(
          l.sheetWidth,
          h.width,
          (v) => m.updateHole(width: v),
          key: key,
          size: 'width',
        ),
        field(
          l.propHeight,
          h.height,
          (v) => m.updateHole(height: v),
          key: key,
          size: 'height',
        ),
      ],
      Padding(
        padding: panelInsets(context),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            onPressed: m.stampHole,
            child: Text(l.sheetMakeStamp),
          ),
        ),
      ),
    ];
  }

  /// The numbers of a stamp, louvre or bead.
  List<Widget> _form(
    BuildContext context,
    SheetForm form,
    _NumberRow field,
    Widget Function(String, Widget) row,
  ) {
    final l = appL10n(context);
    final key = m.step.id;
    Widget number(
      String label,
      String name,
      double value,
      SheetForm Function(double) apply,
    ) => field(
      label,
      value,
      (v) => m.updateForm((_) => apply(v)),
      key: key,
      size: name,
    );
    const degree = math.pi / 180;
    final size = switch (form) {
      SheetStamp(:final outline) => HoleSize.of(outline),
      SheetLouvre() || SheetBead() => null,
    };
    final radius = form.radius ?? m.part.radius;
    return [
      ...switch (form) {
        SheetStamp() => [
          for (final (label, name, value, apply) in [
            ('X', 'x', size!.x, (double v) => size.apply(form.outline, x: v)),
            ('Y', 'y', size.y, (double v) => size.apply(form.outline, y: v)),
            if (size.round)
              (
                l.propDiameter,
                'width',
                size.width,
                (double v) => size.apply(form.outline, width: v),
              )
            else if (size.resizable) ...[
              (
                l.sheetWidth,
                'width',
                size.width,
                (double v) => size.apply(form.outline, width: v),
              ),
              (
                l.propHeight,
                'height',
                size.height,
                (double v) => size.apply(form.outline, height: v),
              ),
            ],
          ])
            number(label, name, value, (v) => form.copyWith(outline: apply(v))),
          number(
            l.sheetDepth,
            'depth',
            form.depth,
            (v) => form.copyWith(depth: v),
          ),
          number(
            l.propAngle,
            'angle',
            form.angle / degree,
            (v) => form.copyWith(angle: v * degree),
          ),
          number(
            l.sheetBendRadius,
            'radius',
            radius,
            (v) => form.copyWith(radius: v),
          ),
          if (!size.round)
            number(
              l.sheetCornerRadius,
              'cornerRadius',
              form.cornerRadius,
              (v) => form.copyWith(cornerRadius: v),
            ),
        ],
        SheetLouvre() => [
          number('X', 'x', form.x, (v) => form.copyWith(x: v)),
          number('Y', 'y', form.y, (v) => form.copyWith(y: v)),
          number(
            l.propRotation,
            'rotation',
            form.rotation / degree,
            (v) => form.copyWith(rotation: v * degree),
          ),
          number(
            l.propLength,
            'length',
            form.length,
            (v) => form.copyWith(length: v),
          ),
          number(
            l.sheetWidth,
            'width',
            form.width,
            (v) => form.copyWith(width: v),
          ),
          number(
            l.sheetDepth,
            'depth',
            form.depth,
            (v) => form.copyWith(depth: v),
          ),
          number(
            l.propAngle,
            'angle',
            form.angle / degree,
            (v) => form.copyWith(angle: v * degree),
          ),
          number(
            l.sheetBendRadius,
            'radius',
            radius,
            (v) => form.copyWith(radius: v),
          ),
          number(
            l.sheetCornerRadius,
            'cornerRadius',
            form.cornerRadius,
            (v) => form.copyWith(cornerRadius: v),
          ),
        ],
        SheetBead() => [
          if (form.straight case final s?) ...[
            number('X', 'x', s.x, (v) => form.place(x: v)),
            number('Y', 'y', s.y, (v) => form.place(y: v)),
            number(
              l.propRotation,
              'rotation',
              s.rotation / degree,
              (v) => form.place(rotation: v * degree),
            ),
            number(
              l.propLength,
              'length',
              s.length,
              (v) => form.place(length: v),
            ),
          ],
          row(
            l.sheetSection,
            FilterDropdown<BeadSection>(
              value: form.section,
              choices: [
                DropdownChoice(BeadSection.round, l.sheetSectionRound),
                DropdownChoice(BeadSection.flat, l.sheetSectionFlat),
                DropdownChoice(BeadSection.v, l.sheetSectionV),
              ],
              onChanged: (v) => m.updateForm((_) => form.copyWith(section: v)),
            ),
          ),
          number(
            l.sheetWidth,
            'width',
            form.width,
            (v) => form.place(width: v),
          ),
          number(
            l.sheetDepth,
            'depth',
            form.depth,
            (v) => form.copyWith(depth: v),
          ),
          if (form.section == BeadSection.flat)
            number(
              l.propAngle,
              'angle',
              form.angle / degree,
              (v) => form.copyWith(angle: v * degree),
            ),
          number(
            l.sheetBendRadius,
            'radius',
            radius,
            (v) => form.copyWith(radius: v),
          ),
          if (form.path.length > 2)
            number(
              l.sheetCornerRadius,
              'cornerRadius',
              form.cornerRadius,
              (v) => form.copyWith(cornerRadius: v),
            ),
        ],
      },
      row(
        l.sheetDirection,
        _upOrDown(
          l,
          form.down,
          (v) => m.updateForm(
            (_) => switch (form) {
              SheetStamp() => form.copyWith(down: v),
              SheetLouvre() => form.copyWith(down: v),
              SheetBead() => form.copyWith(down: v),
            },
          ),
        ),
      ),
      if (form is SheetStamp)
        PanelToggle(
          l.sheetOpenBottom,
          form.open,
          (v) => m.updateForm((_) => form.copyWith(open: v)),
        ),
    ];
  }

  static Widget _upOrDown(
    AppLocalizations l,
    bool down,
    ValueChanged<bool> set,
  ) => FilterDropdown<bool>(
    value: down,
    choices: [
      DropdownChoice(false, l.sheetUp),
      DropdownChoice(true, l.sheetDown),
    ],
    onChanged: set,
  );

  /// The sizes of a bend across a piece.
  List<Widget> _bend(
    AppLocalizations l,
    SheetFold f,
    _NumberRow field,
    Widget Function(String, Widget) row,
  ) {
    const degree = math.pi / 180;
    Widget number(
      String label,
      String size,
      double value,
      SheetFold Function(double) apply,
    ) => field(
      label,
      value,
      (v) => m.updateBend((_) => apply(v)),
      key: m.step.id,
      size: size,
    );
    return [
      number(
        l.sheetFromEdge,
        'distance',
        f.distance,
        (v) => f.copyWith(distance: v),
      ),
      number(
        l.propRotation,
        'rotation',
        f.rotation / degree,
        (v) => f.copyWith(rotation: v * degree),
      ),
      number(
        l.propAngle,
        'angle',
        f.angle / degree,
        (v) => f.copyWith(angle: v * degree),
      ),
      number(
        l.sheetBendRadius,
        'radius',
        f.radius ?? m.part.radius,
        (v) => f.copyWith(radius: v),
      ),
      row(
        l.sheetDirection,
        _upOrDown(l, f.down, (v) => m.updateBend((_) => f.copyWith(down: v))),
      ),
      PanelToggle(
        l.sheetUnbend,
        f.unbent,
        (v) => m.updateBend((_) => f.copyWith(unbent: v)),
      ),
    ];
  }

  List<Widget> _flange(
    BuildContext context,
    SheetFlange f,
    List<SheetCorner> corners,
    _NumberRow field,
    Widget Function(String, Widget) row,
  ) {
    final l = appL10n(context);
    // Empty while it isn't in the part, and so in no corner.
    final path = m.selected;
    final key = m.step.id;
    Widget number(
      String label,
      String size,
      double value,
      SheetFlange Function(double) apply,
    ) => field(
      label,
      value,
      (v) => m.updateSelected((_) => apply(v)),
      key: key,
      size: size,
    );
    Widget pick<T>(
      String label,
      T value,
      Map<T, String> options,
      ValueChanged<T> set,
    ) => row(
      label,
      FilterDropdown<T>(
        value: value,
        choices: [
          for (final MapEntry(key: v, value: text) in options.entries)
            DropdownChoice(v, text),
        ],
        onChanged: set,
      ),
    );
    Widget choice<T>(
      String label,
      T value,
      Map<T, String> options,
      SheetFlange Function(T) apply,
    ) => pick(label, value, options, (v) => m.updateSelected((_) => apply(v)));

    // How this flange meets its neighbor, where it is the [first] or the
    // second of the two.
    List<Widget> corner(SheetCorner c, {required bool first}) => [
      pick(first ? l.sheetEndCorner : l.sheetStartCorner, c.joint.style, {
        CornerStyle.open: l.sheetCornerOpen,
        CornerStyle.meet: l.sheetCornerMeet,
        (first ? CornerStyle.firstOver : CornerStyle.secondOver):
            l.sheetCornerCovers,
        (first ? CornerStyle.secondOver : CornerStyle.firstOver):
            l.sheetCornerCovered,
      }, (v) => m.joinCorner(c, CornerJoint(style: v, gap: c.joint.gap))),
      if (c.joint.style != CornerStyle.open)
        field(
          l.sheetGap,
          c.joint.gap,
          (v) => m.joinCorner(c, CornerJoint(style: c.joint.style, gap: v)),
          key: '$key $first',
        ),
    ];
    // A closed corner sets the angle of the side in place of the miter.
    bool closed(bool first) => corners.any(
      (c) =>
          _same(first ? c.first : c.second, path) &&
          c.joint.style != CornerStyle.open,
    );

    final jog = f.jog;
    // A shape of its own has no miters, and one way to measure it.
    // Drawn in its sketch, it follows the sizes it has without one.
    final shaped = f.outline != null && !f.sketched;
    final line = f.line;
    final driven = line != null;
    return [
      if (driven)
        Padding(
          padding: panelInsets(context),
          child: Text(
            l.sheetProfileDrives,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      if (jog != null)
        number(l.propHeight, 'jog', jog, (v) => f.copyWith(jog: v)),
      if (!driven) number(l.propLength, 'length', f.length, f.withLength),
      if (jog == null && !shaped && !driven)
        choice(l.sheetMeasure, f.measure, {
          FlangeLength.outside: l.sheetMeasureOutside,
          FlangeLength.tangent: l.sheetMeasureTangent,
        }, (v) => f.copyWith(measure: v)),
      if (!driven)
        number(
          l.propAngle,
          'angle',
          f.angle * 180 / math.pi,
          (v) => f.copyWith(angle: v * math.pi / 180),
        ),
      if (line == null || m.part.profile?.rounds(line) != true)
        number(
          l.propRadius,
          'radius',
          f.radius ?? m.part.radius,
          (v) => f.copyWith(radius: v),
        ),
      if (!driven)
        choice(l.sheetDirection, f.down, {
          false: l.sheetUp,
          true: l.sheetDown,
        }, (v) => f.copyWith(down: v)),
      if (jog != null)
        choice(
          l.propPosition,
          f.position == FlangePosition.bendOutside,
          {false: l.sheetJogKeeps, true: l.sheetJogAdds},
          (v) => f.copyWith(
            position: v
                ? FlangePosition.bendOutside
                : FlangePosition.materialInside,
          ),
        )
      else if (!driven)
        choice(l.propPosition, f.position, {
          FlangePosition.bendOutside: l.sheetBendOutside,
          FlangePosition.materialOutside: l.sheetMaterialOutside,
          FlangePosition.materialInside: l.sheetMaterialInside,
        }, (v) => f.copyWith(position: v)),
      number(
        l.sheetStartInset,
        'startInset',
        f.startInset,
        (v) => f.copyWith(startInset: v),
      ),
      number(
        l.sheetEndInset,
        'endInset',
        f.endInset,
        (v) => f.copyWith(endInset: v),
      ),
      for (final c in corners)
        if (_same(c.second, path)) ...corner(c, first: false),
      if (jog == null && !shaped && !closed(false))
        number(
          l.sheetStartMiter,
          'startMiter',
          f.startMiter * 180 / math.pi,
          (v) => f.copyWith(startMiter: _miter(v)),
        ),
      for (final c in corners)
        if (_same(c.first, path)) ...corner(c, first: true),
      if (jog == null && !shaped && !closed(true))
        number(
          l.sheetEndMiter,
          'endMiter',
          f.endMiter * 180 / math.pi,
          (v) => f.copyWith(endMiter: _miter(v)),
        ),
      if (!shaped)
        number(
          l.sheetCornerRadius,
          'cornerRadius',
          f.cornerRadius,
          (v) => f.copyWith(cornerRadius: v),
        ),
      choice(
        l.sheetRelief,
        f.relief.shape,
        {
          ReliefShape.none: l.sheetReliefNone,
          ReliefShape.rectangular: l.sheetReliefRectangular,
          ReliefShape.obround: l.sheetReliefRound,
        },
        (v) => f.copyWith(
          relief: BendRelief(
            shape: v,
            width: f.relief.width,
            depth: f.relief.depth,
          ),
        ),
      ),
      if (f.relief.shape != ReliefShape.none) ...[
        number(
          l.sheetReliefWidth,
          'reliefWidth',
          f.relief.width ?? m.part.thickness,
          (v) => f.copyWith(
            relief: BendRelief(
              shape: f.relief.shape,
              width: v,
              depth: f.relief.depth,
            ),
          ),
        ),
        number(
          l.sheetReliefDepth,
          'reliefDepth',
          f.relief.depth ?? m.part.thickness + (f.radius ?? m.part.radius),
          (v) => f.copyWith(
            relief: BendRelief(
              shape: f.relief.shape,
              width: f.relief.width,
              depth: v,
            ),
          ),
        ),
      ],
      PanelToggle(
        l.sheetUnbend,
        f.unbent,
        (v) => m.updateSelected((f) => f.copyWith(unbent: v)),
      ),
    ];
  }

  /// Degrees to radians, for an angle that narrows or widens a flange.
  static double _miter(double degrees) {
    if (!(degrees.abs() < 90)) {
      throw SheetMetalException('A miter is less than 90 degrees');
    }
    return degrees * math.pi / 180;
  }

  static bool _same(List<int> a, List<int> b) => listEquals(a, b);

  static (CadVec3, CadVec3) _extents(Loop loop) {
    final b = CadBounds();
    for (final v in flattenLoop(loop)) {
      b.add(v.x, v.y);
    }
    return (CadVec3(b.minX, b.minY), CadVec3(b.maxX, b.maxY));
  }
}

/// How far [model] is folded in the view, from flat to folded.
class FoldSlider extends StatelessWidget {
  const FoldSlider(this.model, {super.key});

  final SheetMetalModel model;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: model.folding,
    builder: (context, fold, _) =>
        Slider(value: fold, onChanged: (v) => model.fold = v),
  );
}
