import 'package:flutter/foundation.dart' show visibleForTesting;

import '../cad_diagnostics.dart';
import 'scene_drawer.dart';

/// Makes a [SceneDrawer]; null where there is no way to a graphics card.
Future<SceneDrawer? Function()?> openSceneGpu() async {
  CadDiagnostics.noGpu = 'there is no Flutter GPU on the web';
  return null;
}

@visibleForTesting
(int, int, int) sceneGpuLastStats() => (0, 0, 0);
