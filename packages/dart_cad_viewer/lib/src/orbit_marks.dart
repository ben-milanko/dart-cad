import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show OrbitCamera;

import 'view_compass.dart';

/// Sizes in pixels, wherever it is and however far the view is zoomed.
const _ball = 6.0, _ring = 24.0, _wide = 1.2;

/// A ball at [centre] with a ring about each axis, to see what [camera] turns
/// about: a thing in the drawing, which other things can be in front of.
/// Where they are it is faint. [eye] is as in [CadSceneRenderer.render].
List<CadSceneMark> orbitMarks(
  CadVec3 centre,
  OrbitCamera camera, {
  double? eye,
}) {
  final back = camera.backAxis;
  final depth = (centre - camera.target).dot(back) * camera.scale;
  final away = eye == null ? 1.0 : 1 - depth / eye;
  // At or behind the eye.
  if (away < 0.05) return const [];
  final pixel = away / camera.scale;
  final toEye = eye == null
      ? back
      : (camera.target + back * (eye / camera.scale) - centre).normalized();

  final ball = <CadVec3>[], shades = <int>[];
  final far = <CadVec3>[], farColors = <int>[];
  final near = <CadVec3>[], nearColors = <int>[];
  const rows = 8, columns = 16;
  final orange = sceneHighlight.toARGB32() & 0xFFFFFF;
  CadVec3 on(int row, int column) {
    final a = math.pi * row / rows, b = 2 * math.pi * column / columns;
    return CadVec3(
      math.sin(a) * math.cos(b),
      math.sin(a) * math.sin(b),
      math.cos(a),
    );
  }

  for (var i = 0; i < rows; i++) {
    for (var j = 0; j < columns; j++) {
      final a = on(i, j), b = on(i + 1, j);
      final c = on(i + 1, j + 1), d = on(i, j + 1);
      final n = (a + b + c + d).normalized();
      if (n.dot(toEye) <= 0) continue;
      final shade = CadViewStyle.realistic.lit(
        orange,
        faceBrightness(
          n.dot(camera.rightAxis),
          n.dot(camera.upAxis),
          n.dot(back),
        ),
      );
      void add(CadVec3 p, CadVec3 q, CadVec3 r) {
        ball.addAll([
          for (final v in [p, q, r]) centre + v * (_ball * pixel),
        ]);
        shades.add(shade);
      }

      if (i > 0) add(a, b, d);
      if (i < rows - 1) add(b, c, d);
    }
  }

  const steps = 64;
  const axes = [CadVec3(1, 0), CadVec3(0, 1), CadVec3.unitZ];
  for (var k = 0; k < 3; k++) {
    final u = axes[(k + 1) % 3], v = axes[(k + 2) % 3];
    final color = axisColors[k].toARGB32() & 0xFFFFFF;
    CadVec3 at(int i, double side) {
      final a = 2 * math.pi * i / steps;
      final p = u * math.cos(a) + v * math.sin(a);
      final along = v * math.cos(a) - u * math.sin(a);
      // A band that faces the viewer, whichever way the ring does.
      final across = along.cross(toEye);
      final l = across.length;
      return centre +
          p * (_ring * pixel) +
          across * (l > 0.05 ? side * _wide * pixel / l : 0);
    }

    for (var i = 0; i < steps; i++) {
      final a = at(i, -1), b = at(i, 1);
      final c = at(i + 1, 1), d = at(i + 1, -1);
      final front = ((a + c) * 0.5 - centre).dot(toEye) > 0;
      (front ? near : far).addAll([a, b, c, a, c, d]);
      (front ? nearColors : farColors).addAll([color, color]);
    }
  }

  CadSceneMark mark(
    List<CadVec3> triangles,
    List<int> colors,
    double opacity, {
    bool through = false,
  }) => CadSceneMark(
    triangles: triangles,
    color: orange,
    colors: colors,
    opacity: opacity,
    through: through,
  );
  return [
    mark(
      [...far, ...ball, ...near],
      [...farColors, ...shades, ...nearColors],
      0.25,
      through: true,
    ),
    // From back to front, as these don't cover one another by depth.
    mark(far, farColors, 0.6),
    mark(ball, shades, 1),
    mark(near, nearColors, 1),
  ];
}
