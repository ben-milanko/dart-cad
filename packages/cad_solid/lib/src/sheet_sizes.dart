import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'bend_rule.dart';
import 'fold_profile.dart';
import 'profile.dart';
import 'ruled_shell.dart';
import 'sheet_fold.dart';
import 'sheet_form.dart';
import 'sheet_history.dart';
import 'sheet_metal.dart';
import 'thread.dart';

/// A hole as its position and size, for editing.
class HoleSize {
  const HoleSize._(
    this.x,
    this.y,
    this.width,
    this.height, {
    required this.round,
    required this.resizable,
  });

  factory HoleSize.of(Loop loop) {
    if (loop.length == 2 && loop.every((v) => v.bulge.abs() == 1)) {
      final [a, b] = loop;
      final dx = b.x - a.x, dy = b.y - a.y;
      final d = math.sqrt(dx * dx + dy * dy);
      return HoleSize._(
        (a.x + b.x) / 2,
        (a.y + b.y) / 2,
        d,
        d,
        round: true,
        resizable: true,
      );
    }
    final b = CadBounds();
    for (final v in flattenLoop(loop)) {
      b.add(v.x, v.y);
    }
    return HoleSize._(
      (b.minX + b.maxX) / 2,
      (b.minY + b.maxY) / 2,
      b.width,
      b.height,
      round: false,
      resizable: loop.every((v) => v.bulge == 0),
    );
  }

  /// The middle, and the overall size.
  final double x, y, width, height;

  /// A circle, of diameter [width].
  final bool round;

  /// False for a shape with arcs, which stretching would distort.
  final bool resizable;

  /// [loop], which this is the size of, moved or stretched.
  Loop apply(Loop loop, {double? x, double? y, double? width, double? height}) {
    final w = width ?? this.width, h = height ?? this.height;
    if (!(w > 0) || !(h > 0)) {
      throw SheetMetalException('A hole must be larger than zero');
    }
    if (round) return circleLoop(x ?? this.x, y ?? this.y, w / 2);
    final sx = w / this.width, sy = h / this.height;
    return [
      for (final v in loop)
        CadPolylineVertex(
          (x ?? this.x) + (v.x - this.x) * sx,
          (y ?? this.y) + (v.y - this.y) * sy,
          bulge: v.bulge,
        ),
    ];
  }
}

/// A size of a [SheetShape] that a formula can set.
class ShapeSize {
  const ShapeSize(this.value, this.apply);

  /// As the user sees it, with angles in degrees. Null where the shape leaves
  /// it to the part.
  final double? value;

  /// The shape with another one. Throws a [SheetMetalException] for one that
  /// can't be.
  final SheetShape Function(double value) apply;
}

const _degree = math.pi / 180;

typedef _SetShell = RuledShell Function(double value);

/// The sizes of [shape] by the names that [SheetStep.formulas] gives them.
Map<String, ShapeSize> sizesOf(SheetShape shape) => switch (shape) {
  BaseShape(:final part) => {
    'thickness': ShapeSize(
      part.thickness,
      (v) => BaseShape(part.copyWith(thickness: v)),
    ),
    'radius': ShapeSize(
      part.radius,
      (v) => BaseShape(part.copyWith(radius: v)),
    ),
    if (part.rule case KFactorRule(:final k))
      'kFactor': ShapeSize(
        k,
        (v) => BaseShape(part.copyWith(rule: KFactorRule(v))),
      ),
    if (part.profile case final p?)
      'width': ShapeSize(p.width, (v) {
        if (!(v > 0)) {
          throw SheetMetalException('The width must be more than zero');
        }
        return BaseShape(
          part.copyWith(
            profile: FoldProfile(
              sketch: p.sketch,
              width: v,
              base: p.base,
              length: p.length,
              flip: p.flip,
            ),
          ),
        );
      }),
    if (part.shell case final s?) ...{
      for (final (name, value, set) in <(String, double?, _SetShell)>[
        ('height', s.height, (v) => s.copyWith(height: v)),
        ('bendStep', s.step / _degree, (v) => s.copyWith(step: v * _degree)),
        if (s.closed) ...[
          ('gap', s.gap, (v) => s.copyWith(gap: v)),
          (
            'seam',
            switch (s.seam ?? part.shellSeam) {
              final a? => (a / _degree * 1e6).round() / 1e6,
              null => null,
            },
            (v) => s.copyWith(seam: v * _degree),
          ),
        ],
      ])
        name: ShapeSize(value, (v) => BaseShape(part.copyWith(shell: set(v)))),
    },
  },
  FlangeShape(:final flange) => _flange(flange),
  final HoleShape hole => {
    ..._loop(hole.outline, hole.withOutline),
    if (HoleSize.of(hole.outline).round) ..._thread(hole),
  },
  FormShape(:final form) => _form(form),
  FoldShape(:final fold) => _fold(fold),
  StiffenerShape(:final stiffener) => {
    'position': ShapeSize(
      stiffener.position,
      (v) => StiffenerShape(stiffener.copyWith(position: v)),
    ),
    'width': ShapeSize(
      stiffener.width,
      (v) => StiffenerShape(stiffener.copyWith(width: v)),
    ),
    'length': ShapeSize(
      stiffener.length,
      (v) => StiffenerShape(stiffener.copyWith(length: v)),
    ),
  },
  CutShape(:final cut) => {
    for (final MapEntry(key: name, :value) in cut.solid.numbers.entries)
      name: ShapeSize(
        value,
        (v) => CutShape(SheetCut(cut.solid.withNumber(name, v))),
      ),
  },
  BodyShape(:final body) => {
    for (final MapEntry(key: name, :value) in body.solid.numbers.entries)
      name: ShapeSize(
        value,
        (v) => BodyShape(body.copyWith(solid: body.solid.withNumber(name, v))),
      ),
  },
  _ => const {},
};

/// The diameter of the thread in [hole], or 0 without one, and its pitch.
/// Another diameter has the usual pitch, and the hole becomes as large as is
/// drilled for it.
Map<String, ShapeSize> _thread(HoleShape hole) {
  final now = hole.thread;
  return {
    'thread': ShapeSize(now?.diameter ?? 0, (v) {
      if (v == 0) return hole.withThread(null);
      final found = ThreadSize.coarseOf(v);
      if (found == null) {
        throw SheetMetalException('There is no metric thread of this diameter');
      }
      final (size, mm) = found;
      return hole.withThread((
        diameter: size.diameter * mm,
        pitch: size.pitch * mm,
      ));
    }),
    if (now != null)
      'pitch': ShapeSize(now.pitch, (v) {
        if (!(v > 0 && v < now.diameter / 2)) {
          throw SheetMetalException('The pitch doesn\'t suit this thread');
        }
        return hole.withThread((diameter: now.diameter, pitch: v));
      }),
  };
}

Map<String, ShapeSize> _flange(SheetFlange f) {
  ShapeSize size(double? value, SheetFlange Function(double) apply) =>
      ShapeSize(value, (v) => FlangeShape(apply(v)));
  double miter(double v) {
    if (!(v.abs() < 90)) {
      throw SheetMetalException('A miter is less than 90 degrees');
    }
    return v * _degree;
  }

  final driven = f.line != null;
  return {
    if (!driven) ...{
      'length': size(f.length, f.withLength),
      'angle': size(
        f.shownAngle / _degree,
        (v) => f.withShownAngle(v * _degree),
      ),
    },
    if (f.jog case final jog?) 'jog': size(jog, (v) => f.copyWith(jog: v)),
    'radius': size(f.radius, (v) => f.copyWith(radius: v)),
    'kFactor': size(f.kFactor, (v) => f.copyWith(kFactor: () => v)),
    'cornerRadius': size(f.cornerRadius, (v) => f.copyWith(cornerRadius: v)),
    if (!driven && f.jog == null)
      'offset': size(f.offset, (v) => f.copyWith(offset: v)),
    'startInset': size(f.startInset, (v) => f.copyWith(startInset: v)),
    'endInset': size(f.endInset, (v) => f.copyWith(endInset: v)),
    'startMiter': size(
      f.startMiter / _degree,
      (v) => f.copyWith(startMiter: miter(v)),
    ),
    'endMiter': size(
      f.endMiter / _degree,
      (v) => f.copyWith(endMiter: miter(v)),
    ),
    'startExtension': size(
      f.startExtension,
      (v) => f.copyWith(startExtension: v),
    ),
    'endExtension': size(f.endExtension, (v) => f.copyWith(endExtension: v)),
    'reliefWidth': size(
      f.relief.width,
      (v) => f.copyWith(
        relief: BendRelief(
          shape: f.relief.shape,
          width: v,
          depth: f.relief.depth,
        ),
      ),
    ),
    'reliefDepth': size(
      f.relief.depth,
      (v) => f.copyWith(
        relief: BendRelief(
          shape: f.relief.shape,
          width: f.relief.width,
          depth: v,
        ),
      ),
    ),
  };
}

Map<String, ShapeSize> _fold(SheetFold f) {
  ShapeSize size(double? value, SheetFold Function(double) apply) =>
      ShapeSize(value, (v) => FoldShape(apply(v)));
  return {
    'distance': size(f.distance, (v) => f.copyWith(distance: v)),
    'rotation': size(
      f.rotation / _degree,
      (v) => f.copyWith(rotation: v * _degree),
    ),
    'angle': size(f.angle / _degree, (v) => f.copyWith(angle: v * _degree)),
    'radius': size(f.radius, (v) => f.copyWith(radius: v)),
  };
}

/// Where [loop] is and how large, for the shape that [make] makes of it.
Map<String, ShapeSize> _loop(Loop loop, SheetShape Function(Loop) make) {
  final h = HoleSize.of(loop);
  return {
    'x': ShapeSize(h.x, (v) => make(h.apply(loop, x: v))),
    'y': ShapeSize(h.y, (v) => make(h.apply(loop, y: v))),
    if (h.resizable)
      'width': ShapeSize(h.width, (v) => make(h.apply(loop, width: v))),
    if (h.resizable && !h.round)
      'height': ShapeSize(h.height, (v) => make(h.apply(loop, height: v))),
  };
}

Map<String, ShapeSize> _form(SheetForm form) {
  ShapeSize size(double? value, SheetForm Function(double) apply) =>
      ShapeSize(value, (v) => FormShape(apply(v)));
  return switch (form) {
    SheetStamp() => {
      ..._loop(form.outline, (loop) => FormShape(form.copyWith(outline: loop))),
      'depth': size(form.depth, (v) => form.copyWith(depth: v)),
      'angle': size(
        form.angle / _degree,
        (v) => form.copyWith(angle: v * _degree),
      ),
      'radius': size(form.radius, (v) => form.copyWith(radius: v)),
      'cornerRadius': size(
        form.cornerRadius,
        (v) => form.copyWith(cornerRadius: v),
      ),
    },
    SheetLouvre() => {
      'x': size(form.x, (v) => form.copyWith(x: v)),
      'y': size(form.y, (v) => form.copyWith(y: v)),
      'rotation': size(
        form.rotation / _degree,
        (v) => form.copyWith(rotation: v * _degree),
      ),
      'length': size(form.length, (v) => form.copyWith(length: v)),
      'width': size(form.width, (v) => form.copyWith(width: v)),
      'depth': size(form.depth, (v) => form.copyWith(depth: v)),
      'angle': size(
        form.angle / _degree,
        (v) => form.copyWith(angle: v * _degree),
      ),
      'radius': size(form.radius, (v) => form.copyWith(radius: v)),
      'cornerRadius': size(
        form.cornerRadius,
        (v) => form.copyWith(cornerRadius: v),
      ),
    },
    SheetBead() => {
      if (form.straight case final s?) ...{
        'x': size(s.x, (v) => form.place(x: v)),
        'y': size(s.y, (v) => form.place(y: v)),
        'rotation': size(
          s.rotation / _degree,
          (v) => form.place(rotation: v * _degree),
        ),
        'length': size(s.length, (v) => form.place(length: v)),
      },
      'width': size(form.width, (v) => form.place(width: v)),
      'depth': size(form.depth, (v) => form.copyWith(depth: v)),
      'angle': size(
        form.angle / _degree,
        (v) => form.copyWith(angle: v * _degree),
      ),
      'radius': size(form.radius, (v) => form.copyWith(radius: v)),
      'cornerRadius': size(
        form.cornerRadius,
        (v) => form.copyWith(cornerRadius: v),
      ),
    },
  };
}
