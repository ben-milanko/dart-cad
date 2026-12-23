import 'dart:math' as math;

import 'package:cad_solid/cad_solid.dart';

import '../l10n/app_localizations.dart';
import 'sheet_metal_model.dart';

const _degree = math.pi / 180;

/// A size of a step of a part, to show and to change.
class PartSize<M> {
  const PartSize(this.label, this.value, this.set);

  final String label;

  /// Lengths in drawing units, angles in degrees.
  final double value;

  /// Gives it another value in a model of the part.
  final void Function(M, double) set;
}

typedef _ShapeSize = ({
  String label,
  double value,
  SheetShape Function(SheetShape, double) set,
});

/// The sizes of the steps [run] of [m]: one step, or a group, of which those
/// that are the same in all of it.
List<PartSize<SheetMetalModel>> sheetSizes(
  AppLocalizations l,
  SheetMetalModel m,
  List<SheetStep> run,
) {
  final first = run.first;
  if (first.shape case BaseShape(:final part)) {
    return [
      PartSize(
        l.sheetThickness,
        part.thickness,
        (m, v) => m.change((p) => p.copyWith(thickness: v)),
      ),
      PartSize(
        l.sheetBendRadius,
        part.radius,
        (m, v) => m.change((p) => p.copyWith(radius: v)),
      ),
      if (part.rule case KFactorRule(:final k))
        PartSize(
          l.sheetKFactor,
          k,
          (m, v) => m.change((p) => p.copyWith(rule: KFactorRule(v))),
        ),
      if (part.profile case final p?)
        PartSize(
          l.sheetWidth,
          p.width,
          (m, v) => m.change((p) => p.withProfile(width: v)),
        ),
    ];
  }
  final all = [for (final s in run) _shapeSizes(l, m.part, s.shape)];
  bool same(_ShapeSize a) => all.every(
    (sizes) => sizes.any(
      (b) =>
          a.label == b.label &&
          (a.value - b.value).abs() <= 1e-6 * (1 + a.value.abs()),
    ),
  );
  return [
    for (final s in all.first)
      if (same(s))
        PartSize(s.label, s.value, (m, v) {
          m.step = m.history.step(first.id);
          if (run.length == 1) {
            m.reshape((shape) => s.set(shape, v));
          } else {
            m.updateGroup((shape) => s.set(shape, v));
          }
        }),
  ];
}

List<_ShapeSize> _shapeSizes(
  AppLocalizations l,
  SheetMetalPart part,
  SheetShape shape,
) => switch (shape) {
  FlangeShape(:final flange) => _flange(l, part, flange),
  HoleShape(:final outline) => _outline(
    l,
    outline,
    (_, loop) => HoleShape(loop),
  ),
  FoldShape(:final fold) => [
    for (final (label, value, set) in [
      (
        l.sheetFromEdge,
        fold.distance,
        (SheetFold f, double v) => f.copyWith(distance: v),
      ),
      (
        l.propRotation,
        fold.rotation / _degree,
        (SheetFold f, double v) => f.copyWith(rotation: v * _degree),
      ),
      (
        l.propAngle,
        fold.angle / _degree,
        (SheetFold f, double v) => f.copyWith(angle: v * _degree),
      ),
      (
        l.sheetBendRadius,
        fold.radius ?? part.radius,
        (SheetFold f, double v) => f.copyWith(radius: v),
      ),
    ])
      (
        label: label,
        value: value,
        set: (s, v) => FoldShape(set((s as FoldShape).fold, v)),
      ),
  ],
  FormShape(:final SheetStamp form) => [
    ..._outline(
      l,
      form.outline,
      (s, loop) => FormShape(
        ((s as FormShape).form as SheetStamp).copyWith(outline: loop),
      ),
    ),
    ..._press<SheetStamp>(l, part, form, [
      (l.sheetDepth, form.depth, (f, v) => f.copyWith(depth: v)),
      (
        l.propAngle,
        form.angle / _degree,
        (f, v) => f.copyWith(angle: v * _degree),
      ),
      (
        l.sheetBendRadius,
        form.radius ?? part.radius,
        (f, v) => f.copyWith(radius: v),
      ),
      if (!HoleSize.of(form.outline).round)
        (
          l.sheetCornerRadius,
          form.cornerRadius,
          (f, v) => f.copyWith(cornerRadius: v),
        ),
    ]),
  ],
  FormShape(:final SheetLouvre form) => _press<SheetLouvre>(l, part, form, [
    ('X', form.x, (f, v) => f.copyWith(x: v)),
    ('Y', form.y, (f, v) => f.copyWith(y: v)),
    (
      l.propRotation,
      form.rotation / _degree,
      (f, v) => f.copyWith(rotation: v * _degree),
    ),
    (l.propLength, form.length, (f, v) => f.copyWith(length: v)),
    (l.sheetWidth, form.width, (f, v) => f.copyWith(width: v)),
    (l.sheetDepth, form.depth, (f, v) => f.copyWith(depth: v)),
    (
      l.propAngle,
      form.angle / _degree,
      (f, v) => f.copyWith(angle: v * _degree),
    ),
    (
      l.sheetBendRadius,
      form.radius ?? part.radius,
      (f, v) => f.copyWith(radius: v),
    ),
    (
      l.sheetCornerRadius,
      form.cornerRadius,
      (f, v) => f.copyWith(cornerRadius: v),
    ),
  ]),
  FormShape(:final SheetBead form) => _press<SheetBead>(l, part, form, [
    if (form.straight case final s?) ...[
      ('X', s.x, (f, v) => f.place(x: v)),
      ('Y', s.y, (f, v) => f.place(y: v)),
      (
        l.propRotation,
        s.rotation / _degree,
        (f, v) => f.place(rotation: v * _degree),
      ),
      (l.propLength, s.length, (f, v) => f.place(length: v)),
    ],
    (l.sheetWidth, form.width, (f, v) => f.place(width: v)),
    (l.sheetDepth, form.depth, (f, v) => f.copyWith(depth: v)),
    if (form.section == BeadSection.flat)
      (
        l.propAngle,
        form.angle / _degree,
        (f, v) => f.copyWith(angle: v * _degree),
      ),
    (
      l.sheetBendRadius,
      form.radius ?? part.radius,
      (f, v) => f.copyWith(radius: v),
    ),
    if (form.path.length > 2)
      (
        l.sheetCornerRadius,
        form.cornerRadius,
        (f, v) => f.copyWith(cornerRadius: v),
      ),
  ]),
  StiffenerShape(:final stiffener) => [
    for (final (label, value, set) in [
      (
        l.sheetAlongBend,
        stiffener.position,
        (SheetStiffener s, double v) => s.copyWith(position: v),
      ),
      (
        l.sheetWidth,
        stiffener.width,
        (SheetStiffener s, double v) => s.copyWith(width: v),
      ),
      (
        l.sheetStiffenerLength,
        stiffener.length,
        (SheetStiffener s, double v) => s.copyWith(length: v),
      ),
    ])
      (
        label: label,
        value: value,
        set: (s, v) => StiffenerShape(set((s as StiffenerShape).stiffener, v)),
      ),
  ],
  // Its solid has more than one kind of size: see [HistoryTree].
  CutShape() || BaseShape() || UnfoldShape() || OtherShape() => const [],
};

List<_ShapeSize> _press<F extends SheetForm>(
  AppLocalizations l,
  SheetMetalPart part,
  F form,
  List<(String, double, SheetForm Function(F, double))> sizes,
) => [
  for (final (label, value, set) in sizes)
    (
      label: label,
      value: value,
      set: (s, v) => FormShape(set((s as FormShape).form as F, v)),
    ),
];

/// Where a hole or a stamp is and how large.
List<_ShapeSize> _outline(
  AppLocalizations l,
  Loop outline,
  SheetShape Function(SheetShape, Loop) into,
) {
  final size = HoleSize.of(outline);
  _ShapeSize one(
    String label,
    double value,
    Loop Function(HoleSize, Loop, double) set,
  ) => (
    label: label,
    value: value,
    set: (s, v) {
      final own = switch (s) {
        HoleShape(:final outline) => outline,
        FormShape(form: SheetStamp(:final outline)) => outline,
        _ => outline,
      };
      return into(s, set(HoleSize.of(own), own, v));
    },
  );
  return [
    one('X', size.x, (h, o, v) => h.apply(o, x: v)),
    one('Y', size.y, (h, o, v) => h.apply(o, y: v)),
    if (size.round)
      one(l.propDiameter, size.width, (h, o, v) => h.apply(o, width: v))
    else if (size.resizable) ...[
      one(l.sheetWidth, size.width, (h, o, v) => h.apply(o, width: v)),
      one(l.propHeight, size.height, (h, o, v) => h.apply(o, height: v)),
    ],
  ];
}

/// What a flange has. Its insets and so on only when it has any: they are
/// given on its own panel.
List<_ShapeSize> _flange(
  AppLocalizations l,
  SheetMetalPart part,
  SheetFlange f,
) {
  // Its profile says the rest.
  final line = f.line;
  return [
    for (final (label, value, set) in [
      if (f.jog case final jog?)
        (l.propHeight, jog, (SheetFlange f, double v) => f.copyWith(jog: v)),
      if (line == null) ...[
        (l.propLength, f.length, (SheetFlange f, double v) => f.withLength(v)),
        (
          l.propAngle,
          f.angle / _degree,
          (SheetFlange f, double v) => f.copyWith(angle: v * _degree),
        ),
      ],
      if (line == null || part.profile?.rounds(line) != true)
        (
          l.propRadius,
          f.radius ?? part.radius,
          (SheetFlange f, double v) => f.copyWith(radius: v),
        ),
      if (f.startInset != 0)
        (
          l.sheetStartInset,
          f.startInset,
          (SheetFlange f, double v) => f.copyWith(startInset: v),
        ),
      if (f.endInset != 0)
        (
          l.sheetEndInset,
          f.endInset,
          (SheetFlange f, double v) => f.copyWith(endInset: v),
        ),
      if (f.cornerRadius != 0)
        (
          l.sheetCornerRadius,
          f.cornerRadius,
          (SheetFlange f, double v) => f.copyWith(cornerRadius: v),
        ),
    ])
      (
        label: label,
        value: value,
        set: (s, v) => FlangeShape(set((s as FlangeShape).flange, v)),
      ),
  ];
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
  return _dimensions(l, sketch, (m, id, v) {
    m.step = m.history.step(step.id);
    m.applySketch(m.sketch.setValue(id, v));
  });
}

List<PartSize<M>> _dimensions<M>(
  AppLocalizations l,
  Sketch sketch,
  void Function(M, int id, double v) set,
) => [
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
        c.rule == SketchRule.angle ? c.value! / _degree : c.value!,
        (m, v) => set(m, c.id, c.rule == SketchRule.angle ? v * _degree : v),
      ),
];

/// The dimensions of the sketch of [solid], or null when it has none.
/// [change] gives a model another version of it.
List<PartSize<M>>? solidSketchSizes<M>(
  AppLocalizations l,
  SolidFeature solid,
  void Function(M, Sketch) change,
) => switch (solid.sketch) {
  null => null,
  final sketch => _dimensions(
    l,
    sketch,
    (m, id, v) => change(m, sketch.setValue(id, v)),
  ),
};
