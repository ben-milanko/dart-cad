import 'dart:math' as math;
import 'dart:ui';

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:flutter/foundation.dart';

import 'cad_scans.dart';

/// A finished or in-progress distance measurement.
@immutable
class CadMeasurement {
  const CadMeasurement(
    this.from,
    this.to, {
    this.fromHeight = 0,
    this.toHeight = 0,
    this.gap,
    this.angle,
    this.isApart = true,
  });

  /// From what is at [a] to what is at [b], in space: the shortest way
  /// between them. On a scan the ends stay where they were clicked, as what
  /// is around them is only known roughly.
  factory CadMeasurement.between(CadMeasureSpot a, CadMeasureSpot b) {
    CadMeasurement ends(
      CadVec3 p,
      CadVec3 q, {
      double? gap,
      double? angle,
      bool isApart = true,
    }) => CadMeasurement(
      Offset(p.x, p.y),
      Offset(q.x, q.y),
      fromHeight: p.z,
      toHeight: q.z,
      gap: gap,
      angle: angle,
      isApart: isApart,
    );

    if (a.isScan || b.isScan) {
      if ((a.gauge, b.gauge) case (
        final CadGaugePlane f,
        final CadGaugePlane g,
      )) {
        // Real walls and floors are no more exact than this: two degrees.
        final m = measureInSpace(f, g, parallel: 0.035);
        return ends(a.at, b.at, gap: m.distance, angle: m.angle);
      }
      return ends(a.at, b.at);
    }
    final m = measureInSpace(a.gauge, b.gauge);
    return ends(
      m.from ?? a.at,
      m.to ?? b.at,
      angle: m.angle,
      isApart: m.distance != null,
    );
  }

  final Offset from, to;
  final double fromHeight, toHeight;

  /// How far apart the two surfaces of a scan the ends are on are, when
  /// those are flat and face the same or opposite ways.
  final double? gap;

  /// Between two edges or faces in space that aren't parallel, in radians.
  final double? angle;

  /// Whether there is a distance between them: faces at an angle have none.
  final bool isApart;

  double get dx => to.dx - from.dx;
  double get dy => to.dy - from.dy;
  double get dz => toHeight - fromHeight;
  double get distance => math.sqrt(dx * dx + dy * dy + dz * dz);

  /// Counter-clockwise from +X, in degrees, 0 to 360.
  double get angleDegrees {
    final a = math.atan2(dy, dx) * 180 / math.pi;
    return a < 0 ? a + 360 : a;
  }
}

/// What is measured from or to at one place on the screen, while a drawing
/// is turned in space.
@immutable
class CadMeasureSpot {
  const CadMeasureSpot(
    this.at, {
    this.surface,
    this.hit,
    this.mode,
    this.edge,
    this.face,
    this.radius,
    this.isWhole = false,
  });

  /// The point there, or the middle of the round edge there.
  final CadVec3 at;

  /// The edge, axis or flat face to measure from; null for just the point.
  final CadGauge? surface;
  CadGauge get gauge => surface ?? CadGaugePoint(at);

  /// What is seen there; null for nothing.
  final CadSceneHit? hit;

  /// What kind of point [at] is, if it is a special one.
  final CadOsnapMode? mode;

  /// The straight edge it stands for, all of it.
  final (CadVec3, CadVec3)? edge;

  /// The face of a part it stands for.
  final CadSceneFace? face;

  /// Of the round edge or face it stands for.
  final double? radius;

  /// Whether that goes all the way round, or half way, as two halves often
  /// make a hole. Otherwise it is a rounded corner or a bend.
  final bool isWhole;

  bool get isScan => hit?.item.primitive is CadScanSkin;

  /// With the flat surface of the scan here, which takes a while to find.
  CadMeasureSpot withSurface() {
    if (!isScan) return this;
    final found = surfaceOf(hit!);
    if (found == null) return this;
    return CadMeasureSpot(
      at,
      hit: hit,
      surface: CadGaugePlane(found.$1, found.$2),
    );
  }
}
