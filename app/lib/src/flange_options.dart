import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../l10n/app_localizations.dart';
import 'part_sizes.dart';
import 'sheet_metal_model.dart';

/// Something to set about a flange, or about all in a group of them, in the
/// panel of the part and in the tree. Changes go to a model of the part,
/// which needn't be the one that it was read from.
sealed class FlangeOption {
  const FlangeOption(this.label, {this.main = false});

  final String label;

  /// One of the few that tell a flange from others.
  final bool main;
}

/// A size, which has no value where the flanges differ.
class FlangeNumber extends FlangeOption {
  FlangeNumber(this.size, this.name, {super.main}) : super(size.label);

  final PartSize<SheetMetalModel> size;

  /// What tells it from the others.
  final String name;
}

/// One of a few choices, by their labels.
class FlangeChoice extends FlangeOption {
  const FlangeChoice(super.label, this.choices, this.chosen, this.set);

  final List<String> choices;

  /// Null where the flanges differ.
  final int? chosen;
  final void Function(SheetMetalModel, int) set;
}

class FlangeToggle extends FlangeOption {
  const FlangeToggle(super.label, this.value, this.set);

  final bool value;
  final void Function(SheetMetalModel, bool) set;
}

/// The options of the flanges that the steps [run] of [m] make: one, or all
/// in a group. None for flanges too different to be changed together.
List<FlangeOption> flangeOptions(
  AppLocalizations l,
  SheetMetalModel m,
  List<SheetStep> run,
) {
  final part = m.part;
  final flanges = [for (final s in run) (s.shape as FlangeShape).flange];
  final many = run.length > 1;
  final jog = flanges.first.jog != null, line = flanges.first.line;
  if (many && flanges.any((f) => f.line != null || (f.jog != null) != jog)) {
    return const [];
  }
  final driven = line != null;

  void update(SheetMetalModel m, SheetFlange Function(SheetFlange) f) {
    selectRun(m, run);
    many
        ? m.updateGroup((s) => FlangeShape(f((s as FlangeShape).flange)))
        : m.updateSelected(f);
  }

  // What all of [of] have, or null.
  T? common<T extends Object>(
    T Function(SheetFlange) value,
    List<SheetFlange> of,
  ) {
    final first = value(of.first);
    bool same(T v) => first is double && v is double
        ? (v - first).abs() <= 1e-6 * (1 + first.abs())
        : v == first;
    return of.every((f) => same(value(f))) ? first : null;
  }

  FlangeNumber number(
    String label,
    String name,
    double Function(SheetFlange) value,
    SheetFlange Function(SheetFlange, double) apply, {
    List<SheetFlange>? of,
    bool main = false,
  }) => FlangeNumber(
    PartSize(
      label,
      common(value, of ?? flanges),
      (m, v) => update(m, (f) => apply(f, v)),
      formula: run.every((s) => s.formulas[name] == run.first.formulas[name])
          ? run.first.formulas[name]
          : null,
      setFormula: (m, typed) {
        selectRun(m, run);
        m.setFormula(name, typed);
      },
    ),
    name,
    main: main,
  );

  FlangeChoice choice<T extends Object>(
    String label,
    T Function(SheetFlange) value,
    Map<T, String> choices,
    SheetFlange Function(SheetFlange, T) apply, {
    List<SheetFlange>? of,
  }) {
    final values = choices.keys.toList();
    final now = common(value, of ?? flanges);
    return FlangeChoice(
      label,
      choices.values.toList(),
      now == null ? null : values.indexOf(now),
      (m, i) => update(m, (f) => apply(f, values[i])),
    );
  }

  // Empty for one that isn't in the part, and so in no corner.
  final paths = [for (final s in run) ?m.pathOf(s)];
  List<SheetCorner> cornersOf(SheetMetalPart part, {required bool first}) => [
    for (final c in part.corners)
      if (paths.any((p) => listEquals(first ? c.first : c.second, p))) c,
  ];
  // How the flanges meet their neighbours, where they are the [first] or the
  // second of the two.
  List<FlangeOption> corner({required bool first}) {
    final at = cornersOf(part, first: first);
    if (at.isEmpty) return const [];
    void join(SheetMetalModel m, CornerJoint Function(CornerJoint) joint) {
      selectRun(m, run);
      m.joinCorners(cornersOf(m.part, first: first), joint);
    }

    final style = at.first.joint.style, gap = at.first.joint.gap;
    const open = CornerStyle.open;
    final styles = {
      open: l.sheetCornerOpen,
      CornerStyle.meet: l.sheetCornerMeet,
      (first ? CornerStyle.firstOver : CornerStyle.secondOver):
          l.sheetCornerCovers,
      (first ? CornerStyle.secondOver : CornerStyle.firstOver):
          l.sheetCornerCovered,
    };
    final values = styles.keys.toList();
    return [
      FlangeChoice(
        first ? l.sheetEndCorner : l.sheetStartCorner,
        styles.values.toList(),
        at.every((c) => c.joint.style == style) ? values.indexOf(style) : null,
        (m, i) => join(m, (j) => CornerJoint(style: values[i], gap: j.gap)),
      ),
      if (at.any((c) => c.joint.style != open))
        FlangeNumber(
          PartSize(
            l.sheetGap,
            at.every((c) => c.joint.gap == gap) ? gap : null,
            (m, v) => join(m, (j) => CornerJoint(style: j.style, gap: v)),
          ),
          'gap $first',
        ),
    ];
  }

  // A closed corner sets the angle of the side in place of the miter.
  bool closed({required bool first}) {
    final at = cornersOf(part, first: first);
    return at.length == run.length &&
        at.every((c) => c.joint.style != CornerStyle.open);
  }

  // A shape of its own has no miters, and one way to measure it. Drawn in
  // its sketch, it follows the sizes it has without one.
  final plain = [
    for (final f in flanges)
      if (f.outline == null || f.sketched) f,
  ];
  final shaped = plain.isEmpty;
  BendRelief relief(
    SheetFlange f, {
    ReliefShape? shape,
    double? width,
    double? depth,
  }) => BendRelief(
    shape: shape ?? f.relief.shape,
    width: width ?? f.relief.width,
    depth: depth ?? f.relief.depth,
  );
  const degree = math.pi / 180;
  double inside(SheetFlange f) => f.insideRadius(part.thickness) ?? part.radius;
  // The K-factor that a flange bends by without one of its own.
  double usual(SheetFlange f) {
    if (part.rule case KFactorRule(:final k)) return k;
    final r = inside(f), t = part.thickness;
    final flat = part.rule.allowance(angle: f.angle, radius: r, thickness: t);
    final k = (flat / f.angle - r) / t;
    return (k.clamp(0, 1) * 1000).round() / 1000;
  }

  // Degrees to radians, for an angle that narrows or widens a flange.
  double miter(double degrees) {
    if (!(degrees.abs() < 90)) {
      throw SheetMetalException('A miter is less than 90 degrees');
    }
    return degrees * degree;
  }

  return [
    if (jog)
      number(
        l.propHeight,
        'jog',
        (f) => f.jog!,
        (f, v) => f.copyWith(jog: v),
        main: true,
      ),
    if (!driven)
      number(
        l.propLength,
        'length',
        (f) => f.length,
        (f, v) => f.withLength(v),
        main: true,
      ),
    if (!jog && !shaped && !driven)
      choice(
        l.sheetMeasure,
        (f) => f.measure,
        {
          FlangeLength.outside: l.sheetMeasureOutside,
          FlangeLength.inside: l.sheetMeasureInside,
          FlangeLength.tangent: l.sheetMeasureTangent,
        },
        (f, v) => f.copyWith(measure: v),
        of: plain,
      ),
    if (!driven)
      number(
        l.propAngle,
        'angle',
        (f) => f.shownAngle / degree,
        (f, v) => f.withShownAngle(v * degree),
        main: true,
      ),
    if (!driven && !jog)
      choice(l.sheetAngleType, (f) => f.angleIncluded, {
        false: l.sheetAngleBend,
        true: l.sheetAngleIncluded,
      }, (f, v) => f.copyWith(angleIncluded: v)),
    // Its profile says the rest.
    if (line == null || part.profile?.rounds(line) != true) ...[
      number(
        l.propRadius,
        'radius',
        (f) => inside(f) + (f.radiusOutside ? part.thickness : 0),
        (f, v) => f.copyWith(radius: v),
        main: true,
      ),
      choice(l.sheetRadiusType, (f) => f.radiusOutside, {
        false: l.sheetRadiusInside,
        true: l.sheetRadiusOutside,
      }, (f, v) => f.measuredOutside(v, part.thickness)),
    ],
    choice(l.sheetBendRule, (f) => f.kFactor != null, {
      false: l.sheetAsPart,
      true: l.sheetKFactor,
    }, (f, v) => f.copyWith(kFactor: () => v ? f.kFactor ?? usual(f) : null)),
    if (flanges.any((f) => f.kFactor != null))
      number(
        l.sheetKFactor,
        'kFactor',
        (f) => f.kFactor ?? usual(f),
        (f, v) => f.copyWith(kFactor: () => v),
      ),
    if (!driven)
      choice(l.sheetDirection, (f) => f.down, {
        false: l.sheetUp,
        true: l.sheetDown,
      }, (f, v) => f.copyWith(down: v)),
    if (jog)
      choice(
        l.propPosition,
        (f) => f.position == FlangePosition.bendOutside,
        {false: l.sheetJogKeeps, true: l.sheetJogAdds},
        (f, v) => f.copyWith(
          position: v
              ? FlangePosition.bendOutside
              : FlangePosition.materialInside,
        ),
      )
    else if (!driven) ...[
      choice(l.propPosition, (f) => f.position, {
        FlangePosition.bendOutside: l.sheetBendOutside,
        FlangePosition.materialOutside: l.sheetMaterialOutside,
        FlangePosition.materialInside: l.sheetMaterialInside,
        FlangePosition.tangent: l.sheetBendTangent,
      }, (f, v) => f.copyWith(position: v)),
      number(
        l.sheetBendOffset,
        'offset',
        (f) => f.offset,
        (f, v) => f.copyWith(offset: v),
      ),
    ],
    number(
      l.sheetStartInset,
      'startInset',
      (f) => f.startInset,
      (f, v) => f.copyWith(startInset: v),
    ),
    number(
      l.sheetEndInset,
      'endInset',
      (f) => f.endInset,
      (f, v) => f.copyWith(endInset: v),
    ),
    // Within a group each corner is at the end of one of them.
    if (!many) ...corner(first: false),
    if (!jog && !shaped && !closed(first: false)) ...[
      number(
        l.sheetStartMiter,
        'startMiter',
        (f) => f.startMiter / degree,
        (f, v) => f.copyWith(startMiter: miter(v)),
        of: plain,
      ),
      number(
        l.sheetStartExtension,
        'startExtension',
        (f) => f.startExtension,
        (f, v) => f.copyWith(startExtension: v),
        of: plain,
      ),
    ],
    ...corner(first: true),
    if (!jog && !shaped && !closed(first: true)) ...[
      number(
        l.sheetEndMiter,
        'endMiter',
        (f) => f.endMiter / degree,
        (f, v) => f.copyWith(endMiter: miter(v)),
        of: plain,
      ),
      number(
        l.sheetEndExtension,
        'endExtension',
        (f) => f.endExtension,
        (f, v) => f.copyWith(endExtension: v),
        of: plain,
      ),
    ],
    if (!shaped)
      number(
        l.sheetCornerRadius,
        'cornerRadius',
        (f) => f.cornerRadius,
        (f, v) => f.copyWith(cornerRadius: v),
        of: plain,
      ),
    choice(l.sheetRelief, (f) => f.relief.shape, {
      ReliefShape.none: l.sheetReliefNone,
      ReliefShape.rectangular: l.sheetReliefRectangular,
      ReliefShape.obround: l.sheetReliefRound,
    }, (f, v) => f.copyWith(relief: relief(f, shape: v))),
    if (flanges.any((f) => f.relief.shape != ReliefShape.none)) ...[
      number(
        l.sheetReliefWidth,
        'reliefWidth',
        (f) => f.relief.width ?? part.thickness,
        (f, v) => f.copyWith(relief: relief(f, width: v)),
      ),
      number(
        l.sheetReliefDepth,
        'reliefDepth',
        (f) => f.relief.depth ?? part.thickness + inside(f),
        (f, v) => f.copyWith(relief: relief(f, depth: v)),
      ),
    ],
    FlangeToggle(
      l.sheetUnbend,
      flanges.every((f) => f.unbent),
      (m, v) => update(m, (f) => f.copyWith(unbent: v)),
    ),
  ];
}
