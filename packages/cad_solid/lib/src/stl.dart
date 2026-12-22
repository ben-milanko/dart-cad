import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'mesh.dart';

/// [mesh] as a binary STL file, for 3D printing and other CAD programs.
///
/// STL stores no units; most programs assume millimetres, so scale the part
/// with [scale] when the drawing uses something else.
Uint8List encodeStl(TriMesh mesh, {double scale = 1}) {
  final out = ByteData(84 + 50 * mesh.triangleCount);
  // The header must not begin with "solid", which marks a text STL.
  const header = 'DartCAD binary STL';
  for (var i = 0; i < header.length; i++) {
    out.setUint8(i, header.codeUnitAt(i));
  }
  out.setUint32(80, mesh.triangleCount, Endian.little);
  var at = 84;
  void vector(CadVec3 v) {
    for (final n in [v.x, v.y, v.z]) {
      out.setFloat32(at, n, Endian.little);
      at += 4;
    }
  }

  for (var i = 0; i < mesh.triangleCount; i++) {
    final (a, b, c) = mesh.triangle(i);
    vector(mesh.normal(i));
    vector(a * scale);
    vector(b * scale);
    vector(c * scale);
    at += 2; // attribute byte count, always 0
  }
  return out.buffer.asUint8List();
}
