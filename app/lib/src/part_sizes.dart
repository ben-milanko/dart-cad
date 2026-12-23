import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';

import '../l10n/app_localizations.dart';
import 'sheet_metal_model.dart';
import 'sketch_model.dart';

/// A size of a step of a part, to show and to change.
class PartSize<M> {
  const PartSize(
    this.label,
    this.value,
    this.set, {
    this.formula,
    this.setFormula,
  });

  final String label;

  /// Lengths in drawing units, angles in degrees.
  final double value;

  /// Gives it another value in a model of the part.
  final void Function(M, double) set;

  /// What it is calculated from, and what has a model calculate it from what
  /// was typed.
  final String? formula;
  final void Function(M, String)? setFormula;
}

/// The sizes of the steps [run] of [m]: one step, or a group, of which those
/// that are the same in all of it. Those of a cut are its solid's.
List<PartSize<SheetMetalModel>> sheetSizes(
  AppLocalizations l,
  SheetMetalModel m,
  List<SheetStep> run,
) {
  final first = run.first;
  final part = m.part;
  final all = [for (final s in run) sizesOf(s.shape)];
  double? value(Map<String, ShapeSize> sizes, String name) {
    final size = sizes[name];
    return size == null
        ? null
        : size.value ?? (name == 'radius' ? part.radius : null);
  }

  return [
    for (final (name, label) in _names(l, first.shape, part))
      if (value(all.first, name) case final v?)
        if (all.every((sizes) {
          final other = value(sizes, name);
          return other != null && (v - other).abs() <= 1e-6 * (1 + v.abs());
        }))
          PartSize(
            label,
            v,
            (m, v) {
              _select(m, run);
              SheetShape set(SheetShape s) => sizesOf(s)[name]!.apply(v);
              run.length > 1 ? m.updateGroup(set) : m.reshape(set);
            },
            formula: run.every((s) => s.formulas[name] == first.formulas[name])
                ? first.formulas[name]
                : null,
            setFormula: (m, typed) {
              _select(m, run);
              m.setFormula(name, typed);
            },
          ),
  ];
}

void _select(SheetMetalModel m, List<SheetStep> run) {
  final step = m.history.step(run.first.id);
  run.length > 1 ? m.selectGroup(step) : m.step = step;
}

/// The sizes to show of [shape], by their names in [sizesOf], and what to
/// call them.
List<(String, String)> _names(
  AppLocalizations l,
  SheetShape shape,
  SheetMetalPart part,
) {
  // Where a hole or a stamp is and how large.
  List<(String, String)> outline(Loop loop) => [
    ('x', 'X'),
    ('y', 'Y'),
    ('width', HoleSize.of(loop).round ? l.propDiameter : l.sheetWidth),
    ('height', l.propHeight),
  ];
  return switch (shape) {
    BaseShape() => [
      ('thickness', l.sheetThickness),
      ('radius', l.sheetBendRadius),
      ('kFactor', l.sheetKFactor),
      ('width', l.sheetWidth),
    ],
    // Its insets and so on only when it has any: they are given on its own
    // panel.
    FlangeShape(:final flange) => [
      ('jog', l.propHeight),
      ('length', l.propLength),
      ('angle', l.propAngle),
      // Its profile says the rest.
      if (flange.line == null || part.profile?.rounds(flange.line!) != true)
        ('radius', l.propRadius),
      if (flange.startInset != 0) ('startInset', l.sheetStartInset),
      if (flange.endInset != 0) ('endInset', l.sheetEndInset),
      if (flange.cornerRadius != 0) ('cornerRadius', l.sheetCornerRadius),
    ],
    HoleShape(outline: final loop) => outline(loop),
    FoldShape() => [
      ('distance', l.sheetFromEdge),
      ('rotation', l.propRotation),
      ('angle', l.propAngle),
      ('radius', l.sheetBendRadius),
    ],
    FormShape(:final form) => [
      ...switch (form) {
        SheetStamp(outline: final loop) => outline(loop),
        SheetLouvre() || SheetBead() => [
          ('x', 'X'),
          ('y', 'Y'),
          ('rotation', l.propRotation),
          ('length', l.propLength),
          ('width', l.sheetWidth),
        ],
      },
      ('depth', l.sheetDepth),
      if (form is! SheetBead || form.section == BeadSection.flat)
        ('angle', l.propAngle),
      ('radius', l.sheetBendRadius),
      if (switch (form) {
        SheetStamp(outline: final loop) => !HoleSize.of(loop).round,
        SheetLouvre() => true,
        SheetBead(:final path) => path.length > 2,
      })
        ('cornerRadius', l.sheetCornerRadius),
    ],
    StiffenerShape() => [
      ('position', l.sheetAlongBend),
      ('width', l.sheetWidth),
      ('length', l.sheetStiffenerLength),
    ],
    CutShape() || UnfoldShape() || OtherShape() => const [],
  };
}

/// The dimensions of the sketch that shapes the piece [step] makes, or null
/// when it has none.
List<PartSize<SheetMetalModel>>? sketchSizes(
  AppLocalizations l,
  SheetMetalModel m,
  SheetStep step,
) {
  final sketch = switch (step.shape) {
    BaseShape(:final part) => part.sketch,
    FlangeShape(:final flange) => flange.sketch,
    _ => null,
  };
  if (sketch == null) return null;
  return _dimensions(l, sketch, (m, change) {
    m.step = m.history.step(step.id);
    final (drawn, names) = change(m.parameters);
    m.applySketch(drawn, parameters: names);
  });
}

/// The dimensions of the sketch of [solid], or null when it has none.
/// [apply] gives a model another version of it, with the named sizes there
/// are then.
List<PartSize<M>>? solidSketchSizes<M>(
  AppLocalizations l,
  SolidFeature solid, {
  required Parameters Function(M) names,
  required void Function(M, Sketch, Parameters?) apply,
}) => switch (solid.sketch) {
  null => null,
  final sketch => _dimensions(l, sketch, (m, change) {
    final (drawn, next) = change(names(m));
    apply(m, drawn, next);
  }),
};

/// Another version of a sketch, and the named sizes when those change too.
typedef _SketchChange = (Sketch, Parameters?) Function(Parameters names);

List<PartSize<M>> _dimensions<M>(
  AppLocalizations l,
  Sketch sketch,
  void Function(M, _SketchChange) change,
) {
  const degree = math.pi / 180;
  return [
    for (final c in sketch.constraints)
      if (c.rule.isDimension && c.value != null)
        PartSize(
          switch (c.rule) {
            SketchRule.distanceX => 'X',
            SketchRule.distanceY => 'Y',
            SketchRule.radius => l.propRadius,
            SketchRule.diameter => l.propDiameter,
            SketchRule.angle => l.propAngle,
            _ => l.propLength,
          },
          c.rule == SketchRule.angle ? c.value! / degree : c.value!,
          (m, v) => change(
            m,
            (_) => (
              sketch.setValue(
                c.id,
                c.rule == SketchRule.angle ? v * degree : v,
              ),
              null,
            ),
          ),
          formula: c.formula,
          setFormula: (m, typed) => change(m, (names) {
            final s = SketchModel(sketch, parameters: names);
            if (!s.setFormula(c.id, typed)) {
              throw SketchException(s.error ?? l.sketchConflict);
            }
            return (s.sketch, s.parameters);
          }),
        ),
  ];
}
