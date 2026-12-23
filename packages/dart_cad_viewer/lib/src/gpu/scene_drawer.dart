import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

/// Draws a [CadScene] on the graphics card. It looks as [CadSceneRenderer]
/// draws it, but tells nothing about what is where on the picture.
abstract class SceneDrawer {
  /// A picture of [shot], which belongs to the caller. It is there at once:
  /// nothing waits for the graphics card.
  ui.Image draw(SceneShot shot);

  /// Gives back the memory it holds.
  void dispose();
}

/// What a [SceneDrawer] draws. See [CadSceneRenderer.render] for what isn't
/// explained here.
class SceneShot {
  const SceneShot({
    required this.scene,
    required this.view,
    required this.width,
    required this.height,
    required this.look,
    this.style = CadViewStyle.shadedWithEdges,
    this.colors = const CadSceneColors(),
    this.visible,
    this.selected,
    this.tints,
    this.materials,
    this.light = CadLight.usual,
    this.lineWidth = 1,
    this.marks = const [],
    this.eye,
    this.standIn,
  });

  final CadScene scene;
  final CadMatrix view;
  final int width, height;

  /// Equal for as long as [colors], [visible], [selected], [tints] and
  /// [materials] stay as they are.
  final Object look;
  final CadViewStyle style;
  final CadSceneColors colors;
  final Uint8List? visible, selected;
  final Int32List? tints;
  final List<CadMaterial?>? materials;
  final CadLight light;
  final int lineWidth;
  final List<CadSceneMark> marks;
  final double? eye;

  /// Drawn as well: a part shown another way than [scene] has it, which
  /// changes while that doesn't. Its marks aren't drawn.
  final SceneShot? standIn;

  /// Whether a [SceneDrawer] can draw this. Scans are left to
  /// [CadSceneRenderer], which thins them out.
  static bool canDraw(CadScene scene) =>
      !scene.items.any((i) => i.primitive is CadScanSkin);
}
