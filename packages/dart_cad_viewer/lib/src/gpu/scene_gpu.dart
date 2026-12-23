// Flutter GPU isn't there on the web, nor does it compile for it.
export 'scene_gpu_none.dart' if (dart.library.io) 'scene_gpu_flutter.dart';
