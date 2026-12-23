import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'bend_rule.dart';
import 'frame.dart';
import 'sheet_metal.dart';

/// Which bends of a part the steps of another program's history made, found
/// by following the edges that each step bent.
class BendTrace {
  const BendTrace._(this.bends, this.base, this.motion);

  /// By the number of the step in the history.
  final Map<int, List<TracedBend>> bends;

  /// The path of the piece the history starts from.
  final List<int> base;

  /// From where the history has that piece to where it is now, as it may have
  /// been moved since.
  final Frame3 motion;
}

/// A bend that a step made: the [path] of its flange, and how it goes.
typedef TracedBend = ({List<int> path, bool down, double angle, double radius});

/// Follows the bends of [history] over [part], which is at [frame]. Null when
/// they don't lead anywhere.
///
/// Such a step keeps the edges of the sheet that it bent, where they were at
/// that time. It bends the sheet towards the side they are on, and moves the
/// bend out by its "Displacement". With [flat], the part is one that was
/// unfolded: its flanges are all unbent, and which way they go, how far and
/// how sharply comes from the steps. All of them have to be found then.
BendTrace? traceBends(
  SheetMetalPart part,
  Frame3 frame,
  List<CadFeature> history, {
  bool flat = false,
  double tolerance = 0.02,
}) {
  final steps = <(int, CadFeature, List<CadLine>)>[
    for (final (i, s) in history.indexed)
      if (s.kind == CadFeatureKind.bend && s.edges.isNotEmpty)
        // More than a few are the edges it gave the solid.
        if (s.edges.length <= 8 && s.edges.every((e) => e is CadLine))
          (i, s, s.edges.cast<CadLine>()),
  ];
  if (steps.isEmpty) return null;
  final pieces = <_Piece>[], joints = <_Joint>[];
  void visit(FoldedPiece piece, List<int> path) {
    final at = pieces.length;
    pieces.add(_Piece(path, piece.frame, frame.moveFrame(piece.frame)));
    for (final b in piece.bends.values) {
      final index = b.flange;
      if (index == null) continue;
      joints.add(_Joint(at, pieces.length, [...path, index], b));
      visit(b.beyond, joints.last.path);
    }
  }

  visit(part.folded(), const []);
  final tracer = _Tracer(part, pieces, joints, flat, tolerance);
  BendTrace? best;
  var most = 0;
  for (final turned in [false, true]) {
    for (var base = 0; base < pieces.length; base++) {
      for (final trace in tracer.from(base, steps, turned: turned)) {
        final found = trace.bends.values.fold(0, (n, b) => n + b.length);
        if (found == 0) continue;
        final moved = trace.motion.origin.length;
        // A single edge would be on any bend that way, if it was moved.
        if (!turned &&
            found == 1 &&
            found < joints.length &&
            moved > tolerance) {
          continue;
        }
        if (found > most ||
            found == most && moved < best!.motion.origin.length) {
          (best, most) = (trace, found);
        }
      }
    }
    if (most == joints.length) return best;
    // Other ways round, a part of it can fit by chance.
    if (!flat && !turned && best != null) return best;
    (best, most) = (null, 0);
  }
  return null;
}

/// The inside radius of a bend by [step] whose flat length is [allowance], or
/// null when it can't be from that step. The radius of the step can be that
/// of either side of the sheet.
double? unfoldedRadius(
  CadFeature step,
  double allowance,
  double thickness,
  double tolerance,
) {
  final angle = bendAngle(step), typed = step.size('Radius');
  if (angle == null || typed == null) return null;
  final k = step.size('K-factor') ?? const KFactorRule(0.4).k;
  final radius = allowance / angle - k * thickness;
  for (final r in [typed, typed - thickness]) {
    if (r > -tolerance && (radius - r).abs() <= tolerance) {
      return radius < 0 ? 0 : radius;
    }
  }
  return null;
}

/// In radians, or null when [step] has none that can be bent.
double? bendAngle(CadFeature step) {
  final a = step.size('Angle');
  return a == null || !(a > 0 && a < 180) ? null : a * math.pi / 180;
}

class _Piece {
  const _Piece(this.path, this.local, this.pose);
  final List<int> path;

  /// Where it is on the part.
  final Frame3 local;

  /// Where it is now.
  final Frame3 pose;
}

class _Joint {
  const _Joint(this.parent, this.child, this.path, this.bend);
  final int parent, child;
  final List<int> path;
  final FoldedBend bend;
}

/// A bend that an edge could be on.
class _Option {
  const _Option(this.joint, this.piece, this.middle, this.along, this.top);
  final _Joint joint;

  /// The piece it was found from.
  final int piece;

  /// Of the edge, as the bend has it.
  final CadVec3 middle, along;

  /// Whether the edge is on top of the sheet.
  final bool top;
}

class _Tracer {
  _Tracer(this.part, this.pieces, this.joints, this.flat, this.tolerance);

  final SheetMetalPart part;
  final List<_Piece> pieces;
  final List<_Joint> joints;
  final bool flat;
  final double tolerance;

  /// The ways that start from piece [base], one for each place where the
  /// first edge can be. The part can also have been [turned] since.
  Iterable<BendTrace> from(
    int base,
    List<(int, CadFeature, List<CadLine>)> steps, {
    required bool turned,
  }) sync* {
    final poses = {base: pieces[base].pose};
    final (_, first, edges) = steps.first;
    final up = pieces[base].pose.z, edge = edges.first;
    for (final o in _options(poses, const {}, first)) {
      final moves = <Frame3>[];
      if (turned) {
        // It was drawn level, and either side can be the top now.
        final along = (edge.end - edge.start).normalized();
        if (along.z.abs() > 1e-6) return;
        final was = _upright(_middle(edge), along, CadVec3.unitZ).inverse;
        for (final x in [o.along, o.along * -1]) {
          for (final z in [up, up * -1]) {
            moves.add(_upright(o.middle, x, z).moveFrame(was));
          }
        }
      } else {
        // It can only have been moved along itself.
        final shift = o.middle - _middle(edge);
        if (shift.dot(up).abs() > tolerance) continue;
        moves.add(
          Frame3(shift, Frame3.world.x, Frame3.world.y, Frame3.world.z),
        );
      }
      for (final motion in moves) {
        if (_follow(base, steps, motion) case final bends?) {
          yield BendTrace._(bends, pieces[base].path, motion);
        }
      }
    }
  }

  Map<int, List<TracedBend>>? _follow(
    int base,
    List<(int, CadFeature, List<CadLine>)> steps,
    Frame3 motion,
  ) {
    final poses = {base: pieces[base].pose};
    final used = <_Joint>{};
    final out = <int, List<TracedBend>>{};
    for (final (i, step, edges) in steps) {
      final options = _options(poses, used, step);
      for (final e in edges) {
        final middle = motion.movePoint(_middle(e));
        final way = motion.moveVector(e.end - e.start);
        final o = options.where((o) {
          final d = middle - o.middle;
          final apart = d.dot(o.along);
          return !used.contains(o.joint) &&
              _parallel(o.along, way) &&
              (d - o.along * apart).length <= tolerance &&
              apart.abs() < way.length / 2;
        }).firstOrNull;
        if (o == null) {
          if (flat) return null;
          continue;
        }
        used.add(o.joint);
        final bend = _bend(o, step);
        (out[i] ??= []).add(bend);
        final between = _between(o.joint, bend);
        final here = poses[o.piece]!;
        if (o.piece == o.joint.parent) {
          poses[o.joint.child] = here.moveFrame(between);
        } else {
          poses[o.joint.parent] = here.moveFrame(between.inverse);
        }
      }
    }
    return out;
  }

  /// The edges that [step] could have bent, on the pieces that [poses] has.
  List<_Option> _options(
    Map<int, Frame3> poses,
    Set<_Joint> used,
    CadFeature step,
  ) {
    final out = <_Option>[];
    final shift = step.size('Displacement') ?? 0;
    for (final j in joints) {
      if (used.contains(j) ||
          poses.containsKey(j.parent) == poses.containsKey(j.child)) {
        continue;
      }
      if (flat && _radius(j, step) == null) continue;
      final onParent = poses.containsKey(j.parent);
      final piece = onParent ? j.parent : j.child;
      final pose = poses[piece]!;
      // Its side of the bend, with Y outwards.
      final side = onParent
          ? _local(j.parent, j.bend.from)
          : const Frame3(
              CadVec3.zero,
              CadVec3(1, 0, 0),
              CadVec3(0, -1, 0),
              CadVec3.unitZ,
            );
      for (final top in [false, true]) {
        if (!flat && top == j.bend.down) continue;
        out.add(
          _Option(
            j,
            piece,
            pose.movePoint(
              side.at(j.bend.width / 2, shift, top ? part.thickness : 0),
            ),
            pose.moveVector(side.x),
            top,
          ),
        );
      }
    }
    return out;
  }

  double? _radius(_Joint j, CadFeature step) =>
      unfoldedRadius(step, j.bend.allowance, part.thickness, tolerance);

  TracedBend _bend(_Option o, CadFeature step) => flat
      ? (
          path: o.joint.path,
          down: !o.top,
          angle: bendAngle(step)!,
          radius: _radius(o.joint, step)!,
        )
      : (
          path: o.joint.path,
          down: o.joint.bend.down,
          angle: o.joint.bend.angle,
          radius: o.joint.bend.radius,
        );

  /// [f], which is on the part, as piece [i] has it.
  Frame3 _local(int i, Frame3 f) => pieces[i].local.inverse.moveFrame(f);

  /// From the piece that [j] is on to the one beyond it, bent as [bend].
  Frame3 _between(_Joint j, TracedBend bend) {
    final from = _local(j.parent, j.bend.from);
    if (!flat) return _local(j.parent, j.bend.beyond.frame);
    // About an axis along the bend, above the sheet or below it.
    final r = bend.radius;
    final z = bend.down ? -r : part.thickness + r;
    return turnAbout(
      from.at(0, 0, z),
      from.x,
      bend.down ? -bend.angle : bend.angle,
    ).moveFrame(from);
  }
}

CadVec3 _middle(CadLine e) => (e.start + e.end) * 0.5;

Frame3 _upright(CadVec3 at, CadVec3 x, CadVec3 z) =>
    Frame3(at, x, z.cross(x), z);

bool _parallel(CadVec3 along, CadVec3 way) =>
    way.length > 1e-9 && along.cross(way).length < 1e-5 * way.length;
