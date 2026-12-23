import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'solid.dart';
import 'solid_feature.dart';

/// One step in how a solid is made, see [SolidHistory.history].
class SolidStep {
  const SolidStep._(this.path, this.feature, this.combined, this.onStep);

  /// Where it is in the solid: its index in [SolidFeature.parts], then in the
  /// parts of that, and so on. Empty for the solid itself.
  final List<int> path;

  /// What it adds, takes away or has in common with what came before, or for
  /// a blend that with everything before in it.
  final SolidFeature feature;

  /// How it is combined with what came before. Null for the first step and
  /// for a blend.
  final SolidKind? combined;

  /// The step it is sketched on, when that is one alone.
  final int? onStep;

  bool get _isBlend => combined == null && feature.kind.isBlend;

  /// Where its [name] and [suppressed] are kept. Not at [path] for a solid
  /// with a blend of its own, which has those too.
  List<int> get owner {
    if (_isBlend) return path;
    final out = [...path];
    for (var f = feature; f.kind.isBlend; f = f.parts.single) {
      out.add(0);
    }
    return out;
  }

  SolidFeature get _owner {
    var f = feature;
    if (_isBlend) return f;
    while (f.kind.isBlend) {
      f = f.parts.single;
    }
    return f;
  }

  String get name => _owner.name;
  bool get suppressed => _owner.suppressed;

  /// Why it was left out, in English, or null.
  String? get problem => _owner.problem;
}

/// A solid as steps one after another, the way it was made. The first makes a
/// solid, and each of the others combines another with it or blends its
/// edges.
///
/// The methods leave marks on faces and edges to be found again: call
/// [SolidFeature.fitted] on what they return.
extension SolidHistory on SolidFeature {
  List<SolidStep> get history {
    final all = _stepsOf(this);
    return [
      for (final s in all)
        SolidStep._(
          s.path,
          s.path.fold(this, (f, i) => f.parts[i]),
          s.combined,
          s.on,
        ),
    ];
  }

  /// This as it was after its first [count] steps.
  SolidFeature rolledBack(int count) {
    final all = _stepsOf(this);
    return count >= all.length ? this : _made(all.sublist(0, count));
  }

  /// This with its first [count] steps replaced by those of [start], which is
  /// [rolledBack] to them with more steps added.
  SolidFeature continued(int count, SolidFeature start) {
    final all = _stepsOf(this);
    final same = start.position == position && start.rotation == rotation;
    final begun = _stepsOf(
      start,
      by: same ? null : frame.inverse.moveFrame(start.frame),
      // Those that are new need numbers that no other has.
      idOf: (i) => i < count ? i : all.length + i,
    );
    return _made([...begun, ...all.skip(count)]);
  }

  /// The first and last place in [history] that step [index] can have: after
  /// the one it is sketched on, and before those sketched on it. The first
  /// step stays the first.
  (int, int) stepRange(int index) {
    if (index == 0) return (0, 0);
    final all = _stepsOf(this);
    final next = all.indexWhere((s) => s.on == index);
    return (
      math.max(1, (all[index].on ?? 0) + 1),
      (next < 0 ? all.length : next) - 1,
    );
  }

  /// This with step [from] at place [to] instead, or as near to it as it can
  /// go.
  SolidFeature withStepMoved(int from, int to) {
    final (first, last) = stepRange(from);
    final at = to.clamp(first, last);
    if (at == from) return this;
    final all = _stepsOf(this);
    return _made(all..insert(at, all.removeAt(from)));
  }

  /// This without step [index]. What was sketched on it loses its face.
  /// Throws a [SolidException] for the first step, unless the next one can
  /// take its place.
  SolidFeature withoutStep(int index) {
    final all = _stepsOf(this)..removeAt(index);
    if (index == 0 && (all.isEmpty || all.first.combined != SolidKind.union)) {
      throw const SolidException(
        'The other steps need the first one. Delete the whole solid instead.',
      );
    }
    return _made(all);
  }

  SolidFeature _made(List<_Step> steps) {
    final made = _join(steps);
    if (!made.kind.hasParts) return made.moved(frame);
    final top = kind.operation != null && made.kind.operation != null;
    return made.copyWith(
      position: position,
      rotation: rotation,
      name: top ? name : null,
      suppressed: top ? suppressed : null,
    );
  }
}

/// A step in the coordinates of the solid it is in, without that one's place.
class _Step {
  _Step(this.id, this.path, this.feature, this.combined, this.on, this.whole);

  final int id;
  final List<int> path;

  /// A blend has no parts here.
  final SolidFeature feature;
  final SolidKind? combined;

  /// Id of the step it is sketched on.
  final int? on;

  /// Ids of the steps that made what its marks count the faces or edges of,
  /// when it isn't [on] one alone.
  final List<int> whole;
}

/// The steps of [solid], moved [by] when that is given.
List<_Step> _stepsOf(
  SolidFeature solid, {
  Frame3? by,
  int Function(int index)? idOf,
}) {
  final out = <_Step>[];
  void add(
    List<int> path,
    SolidFeature f,
    SolidKind? combined, {
    int? on,
    List<int> whole = const [],
  }) {
    final i = out.length;
    out.add(_Step(idOf?.call(i) ?? i, path, f, combined, on, whole));
  }

  void visit(SolidFeature f, List<int> path, Frame3? by) {
    SolidFeature placed(SolidFeature f) => by == null ? f : f.moved(by);
    if (!f.kind.hasParts) return add(path, placed(f), null);
    final first = f.parts.first;
    final still =
        first.position == CadVec3.zero && first.rotation == CadVec3.zero;
    visit(
      first,
      [...path, 0],
      !first.kind.hasParts || still
          ? by
          : by == null
          ? first.frame
          : by.moveFrame(first.frame),
    );
    final before = [for (final s in out) s.id];
    if (f.kind.isBlend) {
      return add(
        path,
        f.copyWith(
          position: CadVec3.zero,
          rotation: CadVec3.zero,
          parts: const [],
          edges: [
            for (final e in f.edges)
              by == null
                  ? e
                  : EdgeMark(
                      by.movePoint(e.middle),
                      e.index,
                      e.count,
                      switch (e.side) {
                        final d? => by.moveVector(d),
                        null => null,
                      },
                    ),
          ],
        ),
        null,
        whole: before,
      );
    }
    for (final (i, p) in f.parts.indexed.skip(1)) {
      final at = p.face?.part ?? -1;
      add(
        [...path, i],
        placed(p),
        f.kind,
        on: at > 0
            ? out[before.length + at - 1].id
            : at == 0 && before.length == 1
            ? before.single
            : null,
        whole: before,
      );
    }
  }

  visit(solid, const [], by);
  return out;
}

/// The solid that [steps] make. Marks on what has changed are left to be
/// found by their place.
SolidFeature _join(List<_Step> steps) {
  var made = steps.first.feature.withProblem(null);
  final done = [steps.first.id];
  // Those that are parts of [made] on their own.
  var parts = <int, int>{};
  var whole = <int>[];

  bool same(List<int> a, List<int> b) =>
      a.length == b.length && a.indexed.every((e) => e.$2 == b[e.$1]);

  /// [f] with its mark on the part of [made] that it now belongs to.
  SolidFeature marked(_Step s) {
    final mark = s.feature.face;
    if (mark == null || mark.part < 0) return s.feature;
    FaceMark on(int part, {bool known = true, bool? lost}) => FaceMark(
      part,
      mark.index,
      known ? mark.count : -1,
      mark.place,
      lost: lost ?? mark.lost,
    );
    final alone = s.on;
    return s.feature.copyWith(
      face: alone == null
          ? on(0, known: same(whole, s.whole))
          : !done.contains(alone)
          ? on(-1, lost: true)
          : switch (parts[alone]) {
              final part? => on(part),
              null => on(0, known: false),
            },
    );
  }

  for (final s in steps.skip(1)) {
    if (s.combined case final how?) {
      // A pulled face is that of all there is before, not of a part.
      final more = parts.isNotEmpty && made.kind == how && !s.feature.pulled;
      if (!more) {
        whole = [...done];
        parts = {if (done.length == 1) done.single: 0};
      }
      final f = marked(s);
      made = more
          ? made.copyWith(parts: [...made.parts, f])
          : SolidFeature(kind: how, sizes: const {}, parts: [made, f]);
      parts[s.id] = made.parts.length - 1;
    } else {
      final known = same(done, s.whole);
      made = s.feature.copyWith(
        parts: [made],
        edges: known
            ? null
            : [
                for (final e in s.feature.edges)
                  EdgeMark(e.middle, e.index, -1, e.side),
              ],
      );
      parts = {};
    }
    done.add(s.id);
  }
  return made;
}
