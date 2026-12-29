import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'fold_profile.dart';
import 'formula.dart';
import 'frame.dart';
import 'profile.dart';
import 'sheet_fold.dart';
import 'sheet_form.dart';
import 'sheet_metal.dart';
import 'sheet_stiffener.dart';
import 'sheet_sizes.dart';
import 'sketch.dart';
import 'solid.dart';
import 'solid_mesh.dart';
import 'thread.dart';

/// What a step of a [SheetHistory] makes.
sealed class SheetShape {
  const SheetShape();
}

/// The flat plate everything grows from, with the part's thickness, radius
/// and rule. Always the first step.
class BaseShape extends SheetShape {
  /// Only [part]'s own values count, not what is on it.
  BaseShape(SheetMetalPart part)
    : part = part.copyWith(
        holes: const [],
        forms: const [],
        folds: const [],
        flanges: const [],
        cuts: const [],
        bodies: const [],
        taps: const [],
      );

  final SheetMetalPart part;
}

/// A flange, hem or jog, on the edge [SheetFlange.edge] of its piece.
class FlangeShape extends SheetShape {
  /// Only [flange]'s own values count, not what is on it.
  FlangeShape(SheetFlange flange)
    : flange = flange.copyWith(
        holes: const [],
        forms: const [],
        folds: const [],
        flanges: const [],
        stiffeners: const [],
      );

  final SheetFlange flange;
}

/// A cut-out, in the coordinates of its piece.
class HoleShape extends SheetShape {
  const HoleShape(this.outline, {this.thread});

  final Loop outline;

  /// The thread cut in it, which only a round one can have.
  final ThreadCut? thread;

  /// Another outline with the same thread.
  HoleShape withOutline(Loop outline) => HoleShape(outline, thread: thread);

  /// The hole drilled for [thread], in the same place, or without a thread
  /// the hole as it is.
  HoleShape withThread(ThreadCut? thread) {
    final size = HoleSize.of(outline);
    if (!size.round) {
      throw SheetMetalException('Only a round hole can have a thread');
    }
    return HoleShape(
      thread == null
          ? outline
          : size.apply(outline, width: thread.diameter - thread.pitch),
      thread: thread,
    );
  }

  /// Throws a [SheetMetalException] when the [thread] can't be in it.
  void _check() {
    final thread = this.thread;
    if (thread == null) return;
    final size = HoleSize.of(outline);
    if (!size.round ||
        !ThreadSeat.hole(
          Frame3.world,
          radius: size.width / 2,
        ).takes(thread.diameter, thread.pitch)) {
      throw SheetMetalException('The thread doesn\'t fit this hole');
    }
  }
}

/// A stamp, louvre or bead, in the coordinates of its piece.
class FormShape extends SheetShape {
  const FormShape(this.form);

  final SheetForm form;
}

/// A solid cut out of the folded part. It is on the base, but goes through
/// all that it meets, after every other step.
class CutShape extends SheetShape {
  const CutShape(this.cut);

  final SheetCut cut;
}

/// A solid joined to the piece it is on, after bending.
class BodyShape extends SheetShape {
  /// Only the solid and where it touches count: the step says what it is on,
  /// and the order of the steps which cuts come after it.
  BodyShape(SheetBody body) : body = body.copyWith(path: const [], after: 0);

  final SheetBody body;
}

/// A bend across a piece. What is past it stays on the piece.
class FoldShape extends SheetShape {
  /// Only [fold]'s own values count, not what is on it.
  FoldShape(SheetFold fold) : fold = fold.copyWith(stiffeners: const []);

  final SheetFold fold;
}

/// A rib across the bend of a flange, or across a [FoldShape].
class StiffenerShape extends SheetShape {
  const StiffenerShape(this.stiffener);

  final SheetStiffener stiffener;
}

/// Lays the whole part out flat, with every bend unbent.
class UnfoldShape extends SheetShape {
  const UnfoldShape();
}

/// A step known only by name, as another program or a later version made it.
/// It has no effect on the part, and [data] is kept as it is.
class OtherShape extends SheetShape {
  const OtherShape(this.type, {this.data});

  final String type;
  final Object? data;
}

/// A size of a step as another program names it, with the expression it was
/// typed as.
class SheetSize {
  const SheetSize(this.name, this.value, {this.expression});

  final String name;
  final double value;
  final String? expression;
}

/// One feature of a part.
class SheetStep {
  const SheetStep({
    required this.id,
    required this.shape,
    this.on,
    this.name = '',
    this.suppressed = false,
    this.group,
    this.sizes = const [],
    this.formulas = const {},
  });

  /// Its number in this history, which it keeps when steps move.
  final int id;
  final SheetShape shape;

  /// The base or flange it is on, or for a stiffener the flange or bend; null
  /// for the base itself.
  final int? on;

  /// As the user called it, or empty.
  final String name;

  /// Left out of the part, with everything on it.
  final bool suppressed;

  /// Shared by steps next to each other that the user sees as one, such as
  /// the holes of a pattern. The first of them has the [sizes], and all of
  /// them the [name].
  final int? group;

  /// As they came with a part from another program. They only describe the
  /// step, so changing its [shape] drops them.
  final List<SheetSize> sizes;

  /// What sizes of its [shape] are calculated from, by the names [sizesOf]
  /// gives them. One goes when its size is changed by itself.
  final Map<String, String> formulas;

  /// Whether steps other than stiffeners can be on it.
  bool get isPiece => shape is BaseShape || shape is FlangeShape;

  /// Whether a stiffener can be on it.
  bool get isBend => switch (shape) {
    FlangeShape(:final flange) => flange.jog == null,
    FoldShape() => true,
    _ => false,
  };

  SheetStep copyWith({
    SheetShape? shape,
    int? on,
    String? name,
    bool? suppressed,
    Map<String, String>? formulas,
  }) => SheetStep(
    id: id,
    shape: shape ?? this.shape,
    on: on ?? this.on,
    name: name ?? this.name,
    suppressed: suppressed ?? this.suppressed,
    group: group,
    sizes: shape == null ? sizes : const [],
    formulas:
        formulas ??
        (shape == null || this.formulas.isEmpty
            ? this.formulas
            : _still(shape)),
  );

  SheetStep _in(int group) => SheetStep(
    id: id,
    shape: shape,
    on: on,
    name: name,
    suppressed: suppressed,
    group: group,
    sizes: sizes,
    formulas: formulas,
  );

  /// The [formulas] of sizes that [now] still has as they are.
  Map<String, String> _still(SheetShape now) {
    final before = sizesOf(shape), after = sizesOf(now);
    return {
      for (final MapEntry(:key, value: formula) in formulas.entries)
        if ((before[key]?.value, after[key]?.value)
            case (final double a, final double b) when (a - b).abs() < 1e-9)
          key: formula,
    };
  }

  Sketch? get _sketch => switch (shape) {
    BaseShape(:final part) => part.sketch,
    FlangeShape(:final flange) => flange.sketch,
    _ => null,
  };

  Sketch? get _profile => switch (shape) {
    BaseShape(:final part) => part.profile?.sketch,
    _ => null,
  };

  /// All formulas in it, also those of its sketch.
  Iterable<String> get _all => [
    ...formulas.values,
    ...?_sketch?.formulas,
    ...?_profile?.formulas,
  ];

  Map<String, Object?> toJson() => {
    'id': id,
    ...switch (shape) {
      BaseShape(:final part) => {'type': 'base', 'item': part.toJson()},
      FlangeShape(:final flange) => {'type': 'flange', 'item': flange.toJson()},
      HoleShape(:final outline, :final thread) => {
        'type': 'hole',
        'item': loopToJson(outline),
        if (thread case (:final diameter, :final pitch)?)
          'thread': [diameter, pitch],
      },
      FormShape(:final form) => {'type': 'form', 'item': form.toJson()},
      CutShape(:final cut) => {'type': 'cut', 'item': cut.toJson()},
      BodyShape(:final body) => {'type': 'body', 'item': body.toJson()},
      FoldShape(:final fold) => {'type': 'fold', 'item': fold.toJson()},
      StiffenerShape(:final stiffener) => {
        'type': 'stiffener',
        'item': stiffener.toJson(),
      },
      UnfoldShape() => {'type': 'unfold'},
      OtherShape(:final type, :final data) => {'type': type, 'item': ?data},
    },
    'on': ?on,
    if (name.isNotEmpty) 'name': name,
    if (suppressed) 'suppressed': true,
    'group': ?group,
    if (sizes.isNotEmpty)
      'sizes': [
        for (final s in sizes)
          {'name': s.name, 'value': s.value, 'expression': ?s.expression},
      ],
    if (formulas.isNotEmpty) 'formulas': formulas,
  };

  static SheetStep _from(Object? json) {
    final m = json as Map<String, Object?>;
    final item = m['item'];
    return SheetStep(
      id: m['id'] as int,
      shape: switch (m['type'] as String) {
        'base' => BaseShape(SheetMetalPart.fromJson(item)),
        'flange' => FlangeShape(SheetFlange.fromJson(item)),
        'hole' => HoleShape(
          loopFromJson(item),
          thread: threadFromJson(m['thread']),
        ),
        'form' => FormShape(SheetForm.fromJson(item)),
        'cut' => CutShape(SheetCut.fromJson(item)),
        'body' => BodyShape(SheetBody.fromJson(item)),
        'fold' => FoldShape(SheetFold.fromJson(item)),
        'stiffener' => StiffenerShape(SheetStiffener.fromJson(item)),
        'unfold' => const UnfoldShape(),
        final type => OtherShape(type, data: item),
      },
      on: m['on'] as int?,
      name: m['name'] as String? ?? '',
      suppressed: m['suppressed'] as bool? ?? false,
      group: m['group'] as int?,
      sizes: [
        for (final s in m['sizes'] as List? ?? const [])
          SheetSize(
            (s as Map)['name'] as String,
            (s['value'] as num).toDouble(),
            expression: s['expression'] as String?,
          ),
      ],
      formulas: {...?(m['formulas'] as Map?)?.cast<String, String>()},
    );
  }
}

/// Where a step is in a built part: the piece it made or is on, and for a
/// hole, stamp, louvre, bend across it, cut or joined solid its place in the
/// list of those.
/// A stiffener has that of its flange or of the piece its bend is across, and
/// its place among those of the bend.
typedef SheetPlace = ({List<int> path, int? index});

/// What is on a piece.
typedef _Items = ({
  List<Loop> holes,
  List<SheetForm> forms,
  List<SheetFold> folds,
  List<SheetFlange> flanges,
});

_Items _onBase(SheetMetalPart p) =>
    (holes: p.holes, forms: p.forms, folds: p.folds, flanges: p.flanges);

_Items _onFlange(SheetFlange f) =>
    (holes: f.holes, forms: f.forms, folds: f.folds, flanges: f.flanges);

/// A part made from a [SheetHistory].
class SheetBuild {
  const SheetBuild._(
    this.part,
    this.places,
    this.unfolds,
    this._across,
    this.errors,
    this._kinds,
  );

  final SheetMetalPart part;

  /// The steps that are in the part, by [SheetStep.id].
  final Map<int, SheetPlace> places;

  /// The bends across a piece, by step, with their place in the piece's list.
  final Map<int, int> _across;

  /// The steps that laid the part out flat.
  final Set<int> unfolds;

  /// Why the steps that no longer fit were left out.
  final Map<int, String> errors;

  /// The class of each step's shape.
  final Map<int, Type> _kinds;

  /// The step that made the piece at [path].
  int pieceAt(List<int> path) => places.entries
      .firstWhere(
        (e) =>
            e.value.index == null && e.value.path.join('.') == path.join('.'),
      )
      .key;

  /// The step that made what is at [p] on the surface of the folded part, or
  /// up to [reach] from it; the hole when it is in one. Null when nothing is.
  int? stepAt(CadVec3 p, {double reach = 1e-3}) {
    final t = part.thickness;
    for (final MapEntry(key: id, value: (path: _, :index)) in places.entries) {
      if (_kinds[id] != BodyShape) continue;
      final solid = part.solidOfBody(index!);
      if (solid.bounds.contains(p, reach) &&
          solid.locate(p, tolerance: reach) == Containment.boundary) {
        return id;
      }
    }
    // Then holes and forms: they are in a piece.
    for (final MapEntry(key: id, value: (:path, :index)) in places.entries) {
      if (index == null) continue;
      final items = path.isEmpty
          ? _onBase(part)
          : _onFlange(part.flangeAt(path));
      final kind = _kinds[id];
      final loop = switch (kind) {
        const (HoleShape) => items.holes[index],
        const (FormShape) => items.forms[index].footprint,
        _ => null,
      };
      if (loop == null) continue;
      final flat = flattenLoop(loop, tolerance: reach);
      final q = part.frameAt(path, near: flat.first).local(p);
      final high = kind == HoleShape ? 0.0 : items.forms[index].depth;
      if (q.z < -reach - high || q.z > t + high + reach) continue;
      final (inside, away) = _to(flat, q);
      if (inside || away <= reach) return id;
    }
    int? visit(FoldedPiece piece, List<int> path) {
      final q = piece.frame.local(p);
      if (q.z >= -reach && q.z <= t + reach) {
        final (inside, away) = _to(
          flattenLoop(piece.outline, tolerance: reach),
          q,
        );
        if (inside || away <= reach) return pieceAt(path);
      }
      for (final b in piece.bends.values) {
        final to = [...path, ?b.flange];
        final q = b.from.local(p);
        if (q.x >= -reach && q.x <= b.width + reach && !b.flat) {
          // From the middle of the bend.
          final h = b.down ? q.z + b.radius : t + b.radius - q.z;
          final r = math.sqrt(q.y * q.y + h * h);
          final turned = math.atan2(q.y, h);
          if (r >= b.radius - reach &&
              r <= b.radius + t + reach &&
              turned * r >= -reach &&
              (turned - b.angle) * r <= reach) {
            return switch (b.fold) {
              null => pieceAt(to),
              // Those of a ruled shell are the base's own.
              final i when path.isEmpty && i >= part.folds.length => pieceAt(
                path,
              ),
              final i =>
                places.entries
                    .firstWhere(
                      (e) =>
                          _kinds[e.key] == FoldShape &&
                          e.value.index == i &&
                          e.value.path.join('.') == path.join('.'),
                    )
                    .key,
            };
          }
        }
        if (visit(b.beyond, to) case final id?) return id;
      }
      return null;
    }

    return visit(part.folded(), const []);
  }

  /// Whether [p] is in [loop] of straight lines, and how far it is from it.
  static (bool, double) _to(Loop loop, CadVec3 p) {
    var inside = false;
    var least = double.infinity;
    for (final (i, a) in loop.indexed) {
      final b = loop[(i + 1) % loop.length];
      if ((a.y > p.y) != (b.y > p.y) &&
          p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
        inside = !inside;
      }
      final dx = b.x - a.x, dy = b.y - a.y;
      final n = dx * dx + dy * dy;
      final u = n == 0
          ? 0.0
          : (((p.x - a.x) * dx + (p.y - a.y) * dy) / n).clamp(0.0, 1.0);
      final ex = a.x + dx * u - p.x, ey = a.y + dy * u - p.y;
      least = math.min(least, math.sqrt(ex * ex + ey * ey));
    }
    return (inside, least);
  }

  /// Lines around what [step] made, on both faces of the sheet, with the
  /// part at [fold] (see [SheetMetalPart.mesh]). None when it isn't in the
  /// part.
  List<List<CadVec3>> outline(
    SheetStep step, {
    double fold = 1,
    double tolerance = 0.05,
  }) {
    final place = places[step.id];
    if (place == null) return const [];
    if (step.shape is StiffenerShape) {
      return part.stiffenerOutline(
        place.path,
        place.index!,
        across: _across[step.on],
        fold: fold,
        tolerance: tolerance,
      );
    }
    if (step.shape is BodyShape) {
      final mesh = meshSolid(
        part.solidOfBody(place.index!, fold: fold),
        tolerance: tolerance,
      );
      return [
        for (final (a, b) in mesh.creases()) [mesh.points[a], mesh.points[b]],
      ];
    }
    if (step.shape is CutShape) {
      return part.cutOutlines(place.index!, fold: fold, tolerance: tolerance);
    }
    if (step.shape is FoldShape) {
      final loop = part.foldedAt(place.path, place.index!, fold: fold);
      final up = (loop[1] - loop[0]).cross(loop[2] - loop[1]);
      return [
        for (final z in [0.0, part.thickness / up.length])
          [
            for (final p in [...loop, loop.first]) p + up * z,
          ],
      ];
    }
    if (step.shape is BaseShape && part.shell != null) {
      return part.shellOutlines(fold: fold);
    }
    final loop = flattenLoop(switch (step.shape) {
      HoleShape(:final outline) => outline,
      FormShape(:final form) => form.footprint,
      _ => part.outlineAt(place.path),
    }, tolerance: tolerance);
    final frame = part.frameAt(
      place.path,
      fold: fold,
      near: place.index == null ? null : loop.first,
    );
    return [
      for (final z in [0.0, part.thickness])
        [
          for (final v in [...loop, loop.first]) frame.at(v.x, v.y, z),
        ],
    ];
  }
}

/// How a part was made: its features in order. Immutable, like the parts.
///
/// A step can only be on a piece made before it. Holes and flanges are laid
/// out on the piece, not on what the steps between made of it, so the order
/// decides what can be rolled back and which of two steps in each other's
/// way counts as the one that doesn't fit.
class SheetHistory {
  /// Throws a [FormatException] when a step is not on a piece before it.
  SheetHistory(List<SheetStep> steps, {this.parameters = Parameters.none})
    : steps = List.unmodifiable(steps) {
    final pieces = <int>{}, bends = <int>{}, ids = <int>{};
    bool fits(SheetStep s) =>
        (s.shape is StiffenerShape ? bends : pieces).contains(s.on);
    for (final (i, s) in steps.indexed) {
      if ((i == 0) != (s.shape is BaseShape) ||
          (i == 0 ? s.on != null || s.suppressed : !fits(s)) ||
          !ids.add(s.id)) {
        throw const FormatException('The history of the part is damaged');
      }
      if (s.isPiece) pieces.add(s.id);
      if (s.shape is FlangeShape || s.shape is FoldShape) bends.add(s.id);
    }
    if (steps.isEmpty) {
      throw const FormatException('The history of the part is empty');
    }
  }

  /// A history that makes [part]: every piece, followed by what is on it.
  factory SheetHistory.of(SheetMetalPart part) {
    final steps = <SheetStep>[SheetStep(id: 0, shape: BaseShape(part))];
    final pieces = <String, int>{};
    void fill(int on, _Items items, List<int> path) {
      pieces[path.join('.')] = on;
      void add(SheetShape shape) =>
          steps.add(SheetStep(id: steps.length, on: on, shape: shape));
      for (final h in items.holes) {
        final HoleSize(:x, :y, :width) = HoleSize.of(h);
        final tap = part.taps
            .where(
              (t) =>
                  t.path.join('.') == path.join('.') &&
                  (t.x - x).abs() + (t.y - y).abs() < 1e-6 * width,
            )
            .firstOrNull;
        add(HoleShape(h, thread: tap?.thread));
      }
      for (final f in items.forms) {
        add(FormShape(f));
      }
      // On the step just made. Gives its number.
      int ribs(List<SheetStiffener> list) {
        final bend = steps.last.id;
        for (final s in list) {
          steps.add(
            SheetStep(id: steps.length, on: bend, shape: StiffenerShape(s)),
          );
        }
        return bend;
      }

      for (final f in items.folds) {
        add(FoldShape(f));
        ribs(f.stiffeners);
      }
      for (final (i, f) in items.flanges.indexed) {
        add(FlangeShape(f));
        fill(ribs(f.stiffeners), _onFlange(f), [...path, i]);
      }
    }

    fill(0, _onBase(part), const []);
    void join(int cuts) {
      for (final b in part.bodies) {
        if (b.after.clamp(0, part.cuts.length) != cuts) continue;
        steps.add(
          SheetStep(
            id: steps.length,
            on:
                pieces[b.path.join('.')] ??
                (throw const FormatException(
                  'A solid is on a flange that isn\'t there',
                )),
            shape: BodyShape(b),
          ),
        );
      }
    }

    join(0);
    for (final (i, c) in part.cuts.indexed) {
      steps.add(SheetStep(id: steps.length, on: 0, shape: CutShape(c)));
      join(i + 1);
    }
    return SheetHistory(steps);
  }

  final List<SheetStep> steps;

  /// The named sizes that formulas can use.
  final Parameters parameters;

  SheetHistory _of(List<SheetStep> steps) =>
      SheetHistory(steps, parameters: parameters);

  SheetMetalPart get _base => (steps.first.shape as BaseShape).part;

  /// The history of [SheetMetalPart.mirrored], step for step.
  SheetHistory get mirrored => _of([
    for (final s in steps)
      s.copyWith(
        shape: switch (s.shape) {
          BaseShape(:final part) => BaseShape(part.mirrored),
          FlangeShape(:final flange) => FlangeShape(flange.turnedOver),
          FormShape(:final form) => FormShape(form.turnedOver),
          FoldShape(:final fold) => FoldShape(fold.turnedOver),
          CutShape(:final cut) => CutShape(cut.mirrored(_base.thickness)),
          BodyShape(:final body) => BodyShape(body.mirrored(_base.thickness)),
          HoleShape() ||
          StiffenerShape() ||
          UnfoldShape() ||
          OtherShape() => s.shape,
        },
      ),
  ]);

  int indexOf(int id) => steps.indexWhere((s) => s.id == id);

  SheetStep step(int id) => steps[indexOf(id)];

  /// The step [id] and all that is on it, directly or not.
  Set<int> family(int id) {
    final out = {id};
    for (final s in steps) {
      if (out.contains(s.on)) out.add(s.id);
    }
    return out;
  }

  /// Makes the part, or only its first [count] steps. Steps that don't fit
  /// are left out, with what is on them, and named in [SheetBuild.errors].
  /// Throws a [SheetMetalException] when not even the base can be made.
  SheetBuild build({int? count, double tolerance = 0.05}) {
    final active = <int>[];
    for (final s in steps.take(count ?? steps.length)) {
      if (s.suppressed || s.shape is OtherShape) continue;
      if (s.on == null || active.contains(s.on)) active.add(s.id);
    }
    try {
      return _assemble(active.toSet(), tolerance);
    } on SheetMetalException {
      // Find out which.
    }
    final fit = {active.first};
    final errors = <int, String>{};
    var made = _assemble(fit, tolerance);
    for (final id in active.skip(1)) {
      if (!fit.contains(step(id).on)) continue;
      try {
        made = _assemble({...fit, id}, tolerance);
        fit.add(id);
      } on SheetMetalException catch (e) {
        errors[id] = e.message;
      }
    }
    return SheetBuild._(
      made.part,
      made.places,
      made.unfolds,
      made._across,
      errors,
      made._kinds,
    );
  }

  SheetBuild _assemble(Set<int> use, double tolerance) {
    final places = <int, SheetPlace>{};
    final taps = <SheetTap>[];
    final unfolds = {
      for (final s in steps)
        if (s.shape is UnfoldShape && use.contains(s.id)) s.id,
    };
    List<SheetStiffener> ribs(int bend, List<int> path) {
      final out = <SheetStiffener>[];
      for (final s in steps) {
        if (s.on != bend || !use.contains(s.id)) continue;
        if (s.shape case StiffenerShape(:final stiffener)) {
          places[s.id] = (path: path, index: out.length);
          out.add(stiffener);
        }
      }
      return out;
    }

    _Items on(int piece, List<int> path) {
      final holes = <Loop>[], forms = <SheetForm>[];
      final folds = <SheetFold>[], flanges = <SheetFlange>[];
      places[piece] = (path: path, index: null);
      for (final s in steps) {
        if (s.on != piece || !use.contains(s.id)) continue;
        switch (s.shape) {
          case final HoleShape hole:
            final HoleShape(:outline, :thread) = hole.._check();
            if (thread != null) {
              final HoleSize(:x, :y) = HoleSize.of(outline);
              taps.add(SheetTap(thread, x: x, y: y, path: path));
            }
            places[s.id] = (path: path, index: holes.length);
            holes.add(outline);
          case FormShape(:final form):
            places[s.id] = (path: path, index: forms.length);
            forms.add(form);
          case FoldShape(:final fold):
            if (fold.edge < 0) {
              throw SheetMetalException('The edge it was on is gone');
            }
            places[s.id] = (path: path, index: folds.length);
            folds.add(
              fold.copyWith(
                unbent: unfolds.isEmpty ? null : true,
                stiffeners: ribs(s.id, path),
              ),
            );
          case FlangeShape(:final flange):
            if (flange.edge < 0) {
              throw SheetMetalException('The edge it was on is gone');
            }
            final to = [...path, flanges.length];
            final own = on(s.id, to);
            flanges.add(
              flange.copyWith(
                holes: own.holes,
                forms: own.forms,
                folds: own.folds,
                flanges: own.flanges,
                stiffeners: ribs(s.id, to),
                unbent: unfolds.isEmpty ? null : true,
              ),
            );
          case BaseShape() ||
              CutShape() ||
              BodyShape() ||
              StiffenerShape() ||
              UnfoldShape() ||
              OtherShape():
        }
      }
      return (holes: holes, forms: forms, folds: folds, flanges: flanges);
    }

    final own = on(steps.first.id, const []);
    final cuts = <SheetCut>[], bodies = <SheetBody>[];
    for (final s in steps) {
      if (s.shape case CutShape(:final cut) when use.contains(s.id)) {
        places[s.id] = (path: const [], index: cuts.length);
        cuts.add(cut);
      }
      if (s.shape case BodyShape(:final body) when use.contains(s.id)) {
        final path = places[s.on]!.path;
        places[s.id] = (path: path, index: bodies.length);
        bodies.add(body.copyWith(path: path, after: cuts.length));
      }
    }
    final whole = _base.copyWith(
      holes: own.holes,
      forms: own.forms,
      folds: own.folds,
      flanges: own.flanges,
      cuts: cuts,
      bodies: bodies,
      taps: taps,
    );
    // A profile only drives the part while all its flanges are there: without
    // some, it would drop their lines.
    final part = _hasLines(whole.profile, use)
        ? whole.followProfile()
        : whole.followSketches();
    part.check(tolerance: tolerance);
    return SheetBuild._(
      part,
      places,
      unfolds,
      {
        for (final s in steps)
          if (s.shape is FoldShape) s.id: ?places[s.id]?.index,
      },
      const {},
      {
        for (final s in steps)
          if (use.contains(s.id)) s.id: s.shape.runtimeType,
      },
    );
  }

  /// Whether the steps in [use] make all that [profile] draws.
  bool _hasLines(FoldProfile? profile, Set<int> use) =>
      profile != null &&
      profile.lines.difference({
        profile.base,
        for (final s in steps)
          if (use.contains(s.id))
            if (s.shape case FlangeShape(:final flange)) ?flange.line,
      }).isEmpty;

  /// The history after [before], which it made, was changed into [after]:
  /// pieces, holes, forms and cuts may have changed in place, been added at the
  /// end of their list or been removed, as the methods of [SheetMetalPart]
  /// do. Joined solids only change as steps. What is new becomes steps after the first [count]. Throws a
  /// [SheetMetalException] for another profile while flanges that come from
  /// it are left out, as it would make them twice.
  SheetHistory edited(SheetBuild before, SheetMetalPart after, {int? count}) {
    final profile = before.part.profile;
    if (profile != null &&
        !identical(profile, after.profile) &&
        !_hasLines(profile, before.places.keys.toSet())) {
      throw SheetMetalException(
        'Put the flanges that come from the profile back first',
      );
    }
    final byPlace = <(String, String), int>{};
    for (final MapEntry(key: id, value: p) in before.places.entries) {
      final kind = switch (step(id).shape) {
        HoleShape() => 'hole ${p.index}',
        FormShape() => 'form ${p.index}',
        CutShape() => 'cut ${p.index}',
        BodyShape() => 'body ${p.index}',
        FoldShape() => 'fold ${p.index}',
        StiffenerShape() =>
          'rib ${before._across[step(id).on] ?? ''} ${p.index}',
        _ => '',
      };
      byPlace[(p.path.join('.'), kind)] = id;
    }
    final now = {for (final s in steps) s.id: s};
    final gone = <int>{}, moved = <int>[];
    final added = <SheetStep>[];
    final lost = <SheetStep>[];
    var next = steps.fold(0, (m, s) => s.id > m ? s.id : m) + 1;

    // [shape] as [was] is bent, when it is only unbent as the whole part is.
    // A hole keeps its thread.
    SheetShape bent(SheetShape shape, [SheetShape? was]) {
      if ((shape, was) case (HoleShape(:final outline), final HoleShape was)) {
        return was.withOutline(outline);
      }
      if (before.unfolds.isEmpty) return shape;
      return switch (shape) {
        FlangeShape(:final flange) => FlangeShape(
          flange.copyWith(unbent: was is FlangeShape && was.flange.unbent),
        ),
        FoldShape(:final fold) => FoldShape(
          fold.copyWith(unbent: was is FoldShape && was.fold.unbent),
        ),
        _ => shape,
      };
    }

    void set(int id, SheetShape made) {
      final s = now[id]!;
      final shape = bent(made, s.shape);
      if (jsonEncode(s.toJson()['item']) !=
          jsonEncode(s.copyWith(shape: shape).toJson()['item'])) {
        now[id] = s.copyWith(shape: shape);
      }
    }

    // Holes, forms and folds: [ids] of those there were, beside what is there now.
    void match<T>(
      List<T> old,
      List<T> list,
      List<int> ids,
      int on,
      SheetShape Function(T) shape,
    ) {
      if (list.length >= old.length) {
        for (var i = 0; i < old.length; i++) {
          set(ids[i], shape(list[i]));
        }
        for (final v in list.skip(old.length)) {
          added.add(SheetStep(id: next++, on: on, shape: bent(shape(v))));
        }
        return;
      }
      for (final (i, v) in old.indexed) {
        if (list.any((w) => identical(v, w))) continue;
        gone.addAll(family(ids[i]));
        lost.add(now[ids[i]]!);
      }
    }

    void ribs(int bend, List<SheetStiffener> list) => match<SheetStiffener>(
      const [],
      list,
      const [],
      bend,
      StiffenerShape.new,
    );

    // What is on a new flange. A jog takes what was beyond its edge along,
    // in the order it was in.
    void fill(int on, SheetFlange f) {
      // The number of the step, unless it was there before.
      int? add(SheetShape shape) {
        final from = f.jog == null
            ? null
            : lost
                  .where((s) => s.shape.runtimeType == shape.runtimeType)
                  .firstOrNull;
        if (from == null) {
          added.add(SheetStep(id: next, on: on, shape: bent(shape)));
          return next++;
        }
        final all = family(from.id);
        lost.remove(from);
        gone.removeAll(all);
        moved.addAll(all);
        added
          ..add(from.copyWith(on: on, shape: bent(shape, from.shape)))
          ..addAll(steps.where((s) => s.on == from.id));
        return null;
      }

      for (final h in f.holes) {
        add(HoleShape(h));
      }
      for (final g in f.forms) {
        add(FormShape(g));
      }
      for (final g in f.folds) {
        if (add(FoldShape(g)) case final id?) ribs(id, g.stiffeners);
      }
      for (final g in f.flanges) {
        final id = next++;
        added.add(SheetStep(id: id, on: on, shape: bent(FlangeShape(g))));
        ribs(id, g.stiffeners);
        fill(id, g);
      }
    }

    void piece(List<int> path, _Items old, _Items list) {
      final at = path.join('.');
      final id = byPlace[(at, '')]!;
      List<int> ids(String kind, List<Object> of) => [
        for (var i = 0; i < of.length; i++) byPlace[(at, '$kind $i')]!,
      ];
      match(old.holes, list.holes, ids('hole', old.holes), id, HoleShape.new);
      match(old.forms, list.forms, ids('form', old.forms), id, FormShape.new);
      final folds = ids('fold', old.folds), fresh = next;
      match(old.folds, list.folds, folds, id, FoldShape.new);
      if (list.folds.length >= old.folds.length) {
        for (final (i, f) in list.folds.indexed) {
          if (i >= folds.length) {
            ribs(fresh + i - folds.length, f.stiffeners);
            continue;
          }
          final was = old.folds[i].stiffeners;
          match(
            was,
            f.stiffeners,
            ids('rib $i', was),
            folds[i],
            StiffenerShape.new,
          );
        }
      }
      final removing = list.flanges.length < old.flanges.length;
      for (final (i, f) in old.flanges.indexed) {
        final to = [...path, i];
        final flange = byPlace[(to.join('.'), '')]!;
        final now = removing
            ? list.flanges.where((g) => identical(f, g)).firstOrNull
            : list.flanges[i];
        if (now == null) {
          gone.addAll(family(flange));
        } else {
          // Also when it only followed a profile or a sketch.
          set(flange, FlangeShape(now));
          if (identical(now, f)) continue;
          match(
            f.stiffeners,
            now.stiffeners,
            [
              for (var k = 0; k < f.stiffeners.length; k++)
                byPlace[(to.join('.'), 'rib  $k')]!,
            ],
            flange,
            StiffenerShape.new,
          );
          piece(to, _onFlange(f), _onFlange(now));
        }
      }
      if (removing) return;
      for (final f in list.flanges.skip(old.flanges.length)) {
        final step = SheetStep(id: next++, on: id, shape: bent(FlangeShape(f)));
        added.add(step);
        ribs(step.id, f.stiffeners);
        fill(step.id, f);
      }
    }

    final part = before.part;
    set(steps.first.id, BaseShape(after));
    _followEdges(part, after, before, now);
    piece(const [], _onBase(part), _onBase(after));
    match(
      part.cuts,
      after.cuts,
      [for (var i = 0; i < part.cuts.length; i++) byPlace[('', 'cut $i')]!],
      steps.first.id,
      CutShape.new,
    );
    // Steps on a hole's new piece have to come after it.
    final at = count ?? steps.length;
    return _of([
      for (final (i, s) in steps.indexed) ...[
        if (i == at) ...added,
        if (!gone.contains(s.id) && !moved.contains(s.id)) now[s.id]!,
      ],
      if (at >= steps.length) ...added,
    ]);
  }

  /// Keeps flanges and bends that aren't in the part on their lines, when
  /// the sketch of the base changed.
  void _followEdges(
    SheetMetalPart before,
    SheetMetalPart after,
    SheetBuild build,
    Map<int, SheetStep> now,
  ) {
    final sketch = after.sketch;
    if (sketch == null || identical(sketch, before.sketch)) return;
    final old = before.sketchAt(const []).loops().first.curves;
    final lines = sketch.loops().first.curves;
    for (final s in steps) {
      if (s.on != steps.first.id || build.places.containsKey(s.id)) continue;
      int moved(int edge) =>
          edge < 0 || edge >= old.length ? -1 : lines.indexOf(old[edge]);
      final shape = switch (s.shape) {
        FlangeShape(:final flange) => FlangeShape(
          flange.copyWith(edge: moved(flange.edge)),
        ),
        FoldShape(:final fold) => FoldShape(
          fold.copyWith(edge: moved(fold.edge)),
        ),
        _ => null,
      };
      if (shape != null) now[s.id] = s.copyWith(shape: shape);
    }
  }

  /// The steps next to [id] that share its [SheetStep.group], with itself.
  List<SheetStep> run(int id) {
    final i = indexOf(id);
    final group = steps[i].group;
    if (group == null) return [steps[i]];
    var first = i, last = i;
    while (first > 0 && steps[first - 1].group == group) {
      first--;
    }
    while (last + 1 < steps.length && steps[last + 1].group == group) {
      last++;
    }
    return steps.sublist(first, last + 1);
  }

  /// The ids that a change to [id] is for: with [all], those of its [run].
  Set<int> _ids(int id, bool all) => {
    if (all)
      for (final s in run(id)) s.id
    else
      id,
  };

  SheetHistory _with(Set<int> ids, SheetStep Function(SheetStep) change) =>
      _of([for (final s in steps) ids.contains(s.id) ? change(s) : s]);

  /// Names the step [id], and those it shares its group with.
  SheetHistory rename(int id, String name) =>
      _with(_ids(id, true), (s) => s.copyWith(name: name.trim()));

  /// Leaves the step [id], or [all] of its [run], out of the part, or puts it
  /// back. Not the base.
  SheetHistory suppress(int id, bool suppressed, {bool all = false}) {
    final next = _with(
      _ids(id, all),
      (s) => s.copyWith(suppressed: suppressed),
    );
    if (suppressed) return next;
    try {
      // Its sketch may have missed a change.
      return next.recalculated();
    } on SheetMetalException {
      return next;
    }
  }

  /// Calculates the size called [size] of step [id], see [sizesOf], from
  /// [formula] from now on. A plain number takes its formula away. Throws a
  /// [FormulaException] when that can't be, and a [SheetMetalException] for a
  /// size that can't.
  SheetHistory withFormula(int id, String size, String formula) {
    final value = parameters.evaluate(formula);
    final s = step(id);
    final next = s.copyWith(shape: sizesOf(s.shape)[size]!.apply(value));
    return _with(
      {id},
      (_) => next.copyWith(
        formulas: Formula.isNumber(formula)
            ? ({...next.formulas}..remove(size))
            : {...next.formulas, size: formula},
      ),
    );
  }

  /// This with [next] for [parameters], and all that is calculated from them
  /// anew. Throws a [FormulaException] when a formula in use would lose its
  /// value, and a [SheetMetalException] when a sketch can't be solved.
  SheetHistory withParameters(Parameters next, {double tolerance = 0.05}) {
    next.checkFor(steps.expand((s) => s._all), before: parameters);
    return SheetHistory(
      steps,
      parameters: next,
    ).recalculated(tolerance: tolerance);
  }

  /// This with the named size [from] called [to] everywhere. Throws a
  /// [FormulaException] when that can't be.
  SheetHistory withNameChanged(String from, String to) {
    String change(String formula) => Formula.rename(formula, from, to);
    Sketch? drawn(Sketch? s) => s?.withFormulas(change);
    return SheetHistory([
      for (final s in steps)
        if (!s._all.any((f) => change(f) != f))
          s
        else
          s.copyWith(
            shape: switch (s.shape) {
              _ when s._sketch == null && s._profile == null => null,
              BaseShape(:final part) => BaseShape(
                part.copyWith(
                  sketch: drawn(part.sketch),
                  profile: switch (part.profile) {
                    final p? => p.withSketch(drawn(p.sketch)!),
                    null => null,
                  },
                ),
              ),
              FlangeShape(:final flange) => FlangeShape(
                flange.copyWith(sketch: drawn(flange.sketch)),
              ),
              final other => other,
            },
            formulas: {
              for (final MapEntry(:key, :value) in s.formulas.entries)
                key: change(value),
            },
          ),
    ], parameters: parameters.rename(from, to));
  }

  /// This with every size that has a formula calculated again. Those that
  /// can't be calculated keep the size they have, and sketches of pieces that
  /// aren't in the part have to wait until they are.
  SheetHistory recalculated({double tolerance = 0.05}) {
    if (!steps.any((s) => s._all.isNotEmpty)) return this;
    var next = this;
    for (final s in steps) {
      for (final MapEntry(key: size, value: formula) in s.formulas.entries) {
        final double value;
        try {
          value = parameters.evaluate(formula);
        } on FormulaException {
          continue;
        }
        final has = sizesOf(next.step(s.id).shape)[size];
        if (has == null || sameSize(has.value, value)) continue;
        next = next.withFormula(s.id, size, formula);
      }
    }
    if (!steps.any(
      (s) => [...?s._sketch?.formulas, ...?s._profile?.formulas].isNotEmpty,
    )) {
      return next;
    }
    final build = next.build(tolerance: tolerance);
    var part = build.part;
    try {
      if (part.profile?.sketch case final old?) {
        final now = old.recalculated(parameters);
        if (!identical(now, old)) part = part.withProfile(sketch: now);
      }
      for (final (:path, :index) in build.places.values) {
        if (index != null) continue;
        final old = path.isEmpty ? part.sketch : part.flangeAt(path).sketch;
        final now = old?.recalculated(parameters);
        if (now != null && !identical(now, old)) {
          part = part.withSketch(now, path: path);
        }
      }
    } on SketchException catch (e) {
      throw SheetMetalException(e.message);
    }
    return identical(part, build.part) ? next : next.edited(build, part);
  }

  /// Changes what the step [id] makes, whether it fits or not.
  SheetHistory reshape(int id, SheetShape shape) =>
      _with({id}, (s) => s.copyWith(shape: shape));

  /// Has the flange step [id] bend [edge] of the piece that the step [on]
  /// made as well: a flange with the same sizes, set in by [startInset] and
  /// [endInset] more, that joins its [run] at the end. Throws a
  /// [SheetMetalException] for an edge that isn't there yet at that step.
  SheetHistory withEdge(
    int id, {
    required int on,
    required int edge,
    double startInset = 0,
    double endInset = 0,
  }) {
    final from = step(id), all = run(id);
    final flange = (from.shape as FlangeShape).flange;
    final at = indexOf(all.last.id) + 1;
    if (indexOf(on) >= at) {
      throw SheetMetalException(
        'That edge is on a piece made after this step; move the step down '
        'first',
      );
    }
    final group = from.group ?? id;
    final added = SheetStep(
      id: steps.fold(0, (m, s) => math.max(m, s.id)) + 1,
      shape: FlangeShape(
        flange.onEdge(edge, startInset: startInset, endInset: endInset),
      ),
      on: on,
      name: from.name,
      group: group,
      formulas: {
        for (final MapEntry(key: size, value: formula) in from.formulas.entries)
          if (!(size == 'startInset' && startInset != 0) &&
              !(size == 'endInset' && endInset != 0) &&
              !(size == 'length' && flange.outline != null))
            size: formula,
      },
    );
    return _of([
      for (final (i, s) in steps.indexed) ...[
        s.id == id ? s._in(group) : s,
        if (i + 1 == at) added,
      ],
    ]);
  }

  /// Removes the step [id], or [all] of its [run], and all that is on it.
  /// Not the base.
  SheetHistory remove(int id, {bool all = false}) {
    final gone = {for (final i in _ids(id, all)) ...family(i)};
    return _of([
      for (final s in steps)
        if (!gone.contains(s.id)) s,
    ])._dropLines(gone, this);
  }

  /// Takes the lines of the flanges that are [gone] from [before] out of the
  /// profile.
  SheetHistory _dropLines(Set<int> gone, SheetHistory before) {
    final base = (steps.first.shape as BaseShape).part;
    if (base.profile == null ||
        !before.steps.any(
          (s) =>
              gone.contains(s.id) &&
              switch (s.shape) {
                FlangeShape(:final flange) => flange.line != null,
                _ => false,
              },
        )) {
      return this;
    }
    // All the others count, in the part or not.
    SheetFlange whole(SheetStep s) => (s.shape as FlangeShape).flange.copyWith(
      flanges: [
        for (final t in steps)
          if (t.on == s.id && t.shape is FlangeShape) whole(t),
      ],
    );
    try {
      final left = base.copyWith(
        flanges: [
          for (final s in steps)
            if (s.on == steps.first.id && s.shape is FlangeShape) whole(s),
        ],
      );
      return reshape(steps.first.id, BaseShape(left.followProfile()));
    } on SheetMetalException {
      // It then no longer drives the part.
      return this;
    }
  }

  /// The first and last place in [steps] that the [run] of [id] can start
  /// at: after the pieces it is on, and before what is on it.
  (int, int) range(int id) {
    if (id == steps.first.id) return (0, 0);
    final all = run(id);
    final ids = {for (final s in all) s.id};
    var first = 0;
    for (final s in all) {
      if (!ids.contains(s.on)) first = math.max(first, indexOf(s.on!) + 1);
    }
    final next = steps.indexWhere(
      (s) => ids.contains(s.on) && !ids.contains(s.id),
    );
    return (first, (next < 0 ? steps.length : next) - all.length);
  }

  /// Moves the [run] of [id] to start at [index], or as near to it as it can
  /// go.
  SheetHistory move(int id, int index) {
    final (first, last) = range(id);
    final all = run(id);
    final rest = [
      for (final s in steps)
        if (!all.contains(s)) s,
    ];
    return _of(rest..insertAll(index.clamp(first, last), all));
  }

  /// The [SheetMetalPart.shellFrame] of the base.
  Frame3? get shellFrame => switch (steps.first.shape) {
    BaseShape(:final part) => part.shellFrame,
    _ => null,
  };

  static const _version = 2;

  Map<String, Object?> toJson() => {
    'version': _version,
    'steps': [for (final s in steps) s.toJson()],
    if (!parameters.isEmpty) 'parameters': parameters.toJson(),
  };

  /// Reads what [toJson] wrote, or [SheetMetalPart.toJson]. Throws a
  /// [FormatException] for anything else, and a [SheetMetalException] for a
  /// base that can't exist.
  factory SheetHistory.fromJson(Object? json) {
    if (json is! Map<String, Object?> || json['version'] != _version) {
      return SheetHistory.of(SheetMetalPart.fromJson(json));
    }
    try {
      return SheetHistory([
        for (final s in json['steps'] as List) SheetStep._from(s),
      ], parameters: Parameters.fromJson(json['parameters']));
    } on TypeError {
      throw const FormatException('The sheet metal part is damaged');
    } on ArgumentError {
      throw const FormatException('The sheet metal part is damaged');
    }
  }
}
