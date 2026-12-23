import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'cad_ghost.dart';

/// How a drawing is seen while it is turned in space: what stands between
/// the screen and the coordinates of the drawing then, instead of the centre
/// and scale of the plan. Positions on the screen are from the top left
/// corner of the view. Tells its listeners when that changes.
abstract interface class CadLens implements Listenable {
  /// Pixels per drawing unit, at the middle of the view.
  double get scale;

  /// Whether there are parts with faces.
  bool get hasParts;

  /// Where [p] is on the screen.
  Offset project(CadVec3 p);

  /// The point at [height] under [screen], or null when the drawing is seen
  /// from so near its edge that there is no telling.
  Offset? onPlane(Offset screen, double height);

  /// The point under [screen] on the plane that faces the viewer in the
  /// middle of the view, which [project] takes back there.
  CadVec3 facing(Offset screen);

  /// Towards the viewer, from the middle of the view.
  CadVec3 get towardsViewer;

  /// What is seen at [screen], at most [reach] pixels away; with [lines], a
  /// line before the face it is on.
  CadSceneHit? pick(Offset screen, {double reach, bool lines});

  /// The whole face of a part that the face [hit] is a piece of, unless it
  /// is curved in another way than round.
  CadSceneFace? faceOf(CadSceneHit hit);

  /// The round edge of a part that the line [hit] is a piece of, if it is.
  CadSceneCircle? circleOf(CadSceneHit hit);

  /// The object seen at [screen], text included.
  CadEntity? entityAt(Offset screen, double reach);

  /// The visible objects with all of what they show in the polygon [shape]
  /// on the screen, or with any of it when [crossing]. With [open] it is a
  /// line, and they cross it.
  List<CadEntity> within(
    List<Offset> shape, {
    bool crossing = false,
    bool open = false,
  });

  /// The edges of [es] on the screen, two ends each, as if moved by [by].
  Float32List edgesOf(Iterable<CadEntity> es, [CadMatrix? by]);

  /// The edges of [es] that aren't in the drawing (yet).
  Float32List edgesOfNew(List<CadEntity> es);

  /// Shows [ghost] moved by [by], in the style of the view, before
  /// everything in it.
  void paintGhost(Canvas canvas, CadGhost ghost, CadMatrix by);

  /// How high [e] is at its point nearest to [x], [y].
  double heightOf(CadEntity e, double x, double y);

  void panBy(Offset delta);
  void zoomAt(Offset focus, double factor);
  void zoomToRect(Rect rect);
  void zoomExtents();

  /// Turns as if dragging by [delta] with what is seen at [about].
  void turnBy(Offset delta, Offset about);

  /// The drag that turned the drawing has ended.
  void stopTurning();
}
