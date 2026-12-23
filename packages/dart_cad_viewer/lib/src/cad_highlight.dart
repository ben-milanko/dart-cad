import 'package:cad_model/cad_model.dart';

/// Something to light up in the view: see [CadViewController.highlight].
class CadHighlight {
  const CadHighlight({
    this.triangles = const [],
    this.areas = const [],
    this.lines = const [],
    this.objects = const [],
  });

  /// Filled, three corners each. Like the [areas] and [lines] in coordinates
  /// of the model, and not shown on a sheet.
  final List<CadVec3> triangles;

  /// Filled too: closed outlines, each flat.
  final List<List<CadVec3>> areas;

  final List<List<CadVec3>> lines;

  /// Objects of the space that is shown, a sheet too: their lines.
  final Iterable<CadEntity> objects;

  bool get isEmpty =>
      triangles.isEmpty && areas.isEmpty && lines.isEmpty && objects.isEmpty;
}
