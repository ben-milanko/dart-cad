import 'package:cad_model/cad_model.dart';

import 'part_source.dart';

/// The drawing that another program's 3D file becomes: each part a block, and
/// a note of what was left out.
class ImportedParts {
  ImportedParts(this.from, CadUnits units) : drawing = CadDrawing(units: units);

  /// The kind of file, as [PartSource.imported] keeps it.
  final String from;
  final CadDrawing drawing;

  final _taken = <String>{};
  final _missed = <String, int>{};

  /// Counts something that is left out.
  void miss(String what) => _missed[what] = (_missed[what] ?? 0) + 1;

  /// Adds a block of [entities] called [name], or something close to it that
  /// is free, and returns what it became. A part has the [sizes] of its faces,
  /// in triangles; an assembly has none.
  String block(String name, List<CadEntity> entities, {List<int>? sizes}) {
    final free = _free(name);
    drawing.blocks[free] = CadBlock(
      free,
      entities: entities,
      source: sizes == null
          ? null
          : PartSource.imported(
              from: from,
              faces: sizes,
              name: free,
              units: drawing.units,
            ).encode(),
    );
    return free;
  }

  /// The drawing, which then says what is missing from it.
  CadDrawing finish() {
    for (final MapEntry(key: what, value: n) in _missed.entries) {
      drawing.diagnostics.add(
        CadDiagnostic(CadDiagnosticLevel.warning, '$n x $what left out'),
      );
    }
    if (drawing.modelSpace.isEmpty) {
      drawing.diagnostics.add(
        const CadDiagnostic(
          CadDiagnosticLevel.error,
          'There are no solids or surfaces in the file.',
        ),
      );
    }
    return drawing;
  }

  /// [name] as a block can have it, and none has yet.
  String _free(String name) {
    var clean = name
        .replaceAll(RegExp(r'[<>/\\":;?*|,=`\x00-\x1f]'), '_')
        .trim();
    if (clean.isEmpty) clean = 'Part';
    if (clean.length > 200) clean = clean.substring(0, 200);
    var out = clean;
    for (var i = 2; !_taken.add(out.toUpperCase()); i++) {
      out = '$clean ($i)';
    }
    return out;
  }
}
