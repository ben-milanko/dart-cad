import 'scene_drawer.dart';

/// Makes a [SceneDrawer]; null where there is no way to a graphics card.
Future<SceneDrawer? Function()?> openSceneGpu() async => null;
