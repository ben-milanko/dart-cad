import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';

void main(List<String> args) {
  if (args.length != 1) {
    print('Pass the path to a DWG drawing.');
    return;
  }
  final bytes = File(args.single).readAsBytesSync();
  final drawing = readDwg(bytes);
  print(
    '${drawing.modelSpace.length} entities on ${drawing.layers.length} layers',
  );
  for (final diagnostic in drawing.diagnostics) {
    print(diagnostic);
  }
}
