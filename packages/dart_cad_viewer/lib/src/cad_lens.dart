import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show Frame3, OrbitCamera;

import 'cad_ghost.dart';
import 'cad_highlight.dart';

extension FrameMatrix on Frame3 {
  /// What takes the world's axes to these.
  CadMatrix get matrix => CadMatrix(
    x.x,
    y.x,
    z.x,
    origin.x, //
    x.y,
    y.y,
    z.y,
    origin.y,
    x.z,
    y.z,
    z.z,
    origin.z,
  );
}

/// A box in space.
class CadBox {
  const CadBox(this.low, this.high);

  final CadVec3 low, high;

  CadVec3 get center => (low + high) * 0.5;
  CadVec3 get size => high - low;

  CadBox operator |(CadBox o) => CadBox(
    CadVec3(
      math.min(low.x, o.low.x),
      math.min(low.y, o.low.y),
      math.min(low.z, o.low.z),
    ),
    CadVec3(
      math.max(high.x, o.high.x),
      math.max(high.y, o.high.y),
      math.max(high.z, o.high.z),
    ),
  );
}

/// How a drawing is seen while it is turned in space: what stands between
/// the screen and the coordinates of the drawing then, instead of the centre
/// and scale of the plan. Positions on the screen are from the top left
/// corner of the view. Tells its listeners when that changes.
abstract interface class CadLens implements Listenable {
  /// Pixels per drawing unit, at the middle of the view.
  double get scale;

  /// Whether what is under this takes the pointer itself.
  bool get taken;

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

  /// What is under [screen] is on the line through the first of these, in
  /// the direction of the second, which points to the viewer and has length
  /// 1.
  (CadVec3, CadVec3) ray(Offset screen);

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

  /// The edges of all that [match] accepts, on hidden layers too. Boxes in
  /// their place when there are too many to draw at once.
  Float32List edgesMatching(CadMatch match);

  /// The edges of [es] that aren't in the drawing (yet).
  Float32List edgesOfNew(List<CadEntity> es);

  /// The box in space round what [es] show, or null for nothing.
  CadBox? boxOf(Iterable<CadEntity> es);

  /// Shows [ghost] moved by [by], in the style of the view, before
  /// everything in it.
  void paintGhost(Canvas canvas, CadGhost ghost, CadMatrix by);

  /// How high [e] is at its point nearest to [x], [y].
  double heightOf(CadEntity e, double x, double y);

  /// The plane that the drawing is cut open with, to look inside; null for
  /// none. What is past it doesn't show and can't be picked. The drawing
  /// itself stays as it is.
  CadSceneCut? get cut;
  set cut(CadSceneCut? cut);

  /// Where the light on the parts comes from.
  CadLight get light;
  set light(CadLight light);

  /// The box round everything that shows, cut away or not: of the parts, if
  /// there are any. Null for nothing.
  CadBox? get modelBox;

  /// Where it is looked from, and how near.
  OrbitCamera get camera;
  set camera(OrbitCamera camera);

  void panBy(Offset delta);
  void zoomAt(Offset focus, double factor);
  void zoomToRect(Rect rect);
  void zoomExtents();

  /// Moves and zooms to show [es].
  void zoomTo(Iterable<CadEntity> es);

  /// Turns as if dragging by [delta] with what is seen at [about].
  void turnBy(Offset delta, Offset about);

  /// The drag that turned the drawing has ended.
  void stopTurning();
}
