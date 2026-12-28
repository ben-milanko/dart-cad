import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_graphics/cad_graphics.dart';

/// Prints the primitives furthest from the drawing's median centre.
void main(List<String> args) {
  final d = readDwg(File(args[0]).readAsBytesSync());
  final dl = CadDisplayListBuilder(d).buildModel();
  print('bounds ${dl.bounds}\nrobust ${dl.robustBounds()}');
  final r = dl.robustBounds();
  final cx = (r.minX + r.maxX) / 2, cy = (r.minY + r.maxY) / 2;
  final far = [...dl.primitives]
    ..sort((a, b) {
      double dist(CadPrimitive p) {
        final b = p.bounds;
        return [
          b.minX - cx,
          b.maxX - cx,
          b.minY - cy,
          b.maxY - cy,
        ].map((v) => v.abs()).reduce((a, b) => a > b ? a : b);
      }

      return dist(b).compareTo(dist(a));
    });
  for (final p in far.take(5)) {
    print(
      '${p.runtimeType} layer=${p.layer} ${p.bounds}'
      '${p is CadTextRun ? ' "${p.text}" h=${p.height}' : ''}',
    );
  }
}
