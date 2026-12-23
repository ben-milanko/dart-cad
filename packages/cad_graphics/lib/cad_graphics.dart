/// Turns a cad_model drawing into a resolved display list: block
/// expansion, ByLayer/ByBlock resolution, OCS transforms and curve
/// tessellation. Pure Dart.
library;

export 'package:cad_model/cad_model.dart' show splinePoints;

export 'src/arc_span.dart';
export 'src/area_triangles.dart';
export 'src/builder.dart';
export 'src/builtin_shx.dart' show builtInShxFonts;
export 'src/display_list.dart';
export 'src/fonts.dart';
export 'src/hatch.dart';
export 'src/grid_axis.dart';
export 'src/scene.dart';
export 'src/scene_circle.dart';
export 'src/scene_face.dart';
export 'src/scene_keeper.dart';
export 'src/scene_measure.dart';
export 'src/scene_render.dart';
export 'src/shade.dart' show faceBrightness;
export 'src/shx.dart';
export 'src/snap.dart';
export 'src/tessellate.dart' show bulgeSegment, arcPoints;
export 'src/viewport_outline.dart';
export 'src/text_codes.dart';
export 'src/text_format.dart';
export 'src/transform.dart';
