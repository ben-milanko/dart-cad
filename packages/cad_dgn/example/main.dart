import 'dart:io';

import 'package:cad_dgn/cad_dgn.dart';

void main(List<String> args) {
  if (args.length != 1) {
    print('Pass the path to a DGN drawing.');
    return;
  }
  final bytes = File(args.single).readAsBytesSync();
  final drawing = readDgn(bytes);
  print(
    '${drawing.modelSpace.length} entities on ${drawing.layers.length} layers',
  );
  for (final diagnostic in drawing.diagnostics) {
    print(diagnostic);
  }
}
