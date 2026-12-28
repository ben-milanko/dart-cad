import 'dart:io';

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_model/cad_model.dart';

void main(List<String> args) {
  final d = readDgn(File(args[0]).readAsBytesSync());
  print('${d.version} layers ${d.layers.keys.toList()} diag ${d.diagnostics}');
  String v(CadVec3 p) =>
      '(${p.x.toStringAsFixed(4)} ${p.y.toStringAsFixed(4)} ${p.z.toStringAsFixed(4)})';
  for (final e in d.modelSpace) {
    final c = e.props.color.rgb?.toRadixString(16).padLeft(6, '0');
    final s = switch (e) {
      CadLine l => 'LINE ${v(l.start)} ${v(l.end)}',
      CadPolyline p =>
        'POLY n=${p.vertices.length} closed=${p.closed} '
            'first=(${p.vertices.first.x.toStringAsFixed(4)} ${p.vertices.first.y.toStringAsFixed(4)})',
      CadEllipse el =>
        'ELLIPSE c=${v(el.center)} major=${v(el.majorAxis)} '
            'ratio=${el.ratio.toStringAsFixed(4)} t=${el.startParam.toStringAsFixed(3)}..${el.endParam.toStringAsFixed(3)}',
      CadText t =>
        'TEXT "${t.text}" ${v(t.position)} h=${t.height.toStringAsFixed(4)} '
            'rot=${t.rotation.toStringAsFixed(3)}',
      CadHatch h => 'FILL loops=${h.loops.length}',
      CadPoint pt => 'POINT ${v(pt.position)}',
      CadSpline sp => 'CURVE fit=${sp.fitPoints.length}',
      _ => '${e.runtimeType}',
    };
    print('${e.props.layer} #$c $s');
  }
}
