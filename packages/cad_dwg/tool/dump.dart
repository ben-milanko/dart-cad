import 'dart:convert';
import 'dart:io';

import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_model/cad_model.dart';

/// Dumps every entity (model space and blocks) as JSON lines for oracle
/// comparison.
void main(List<String> args) {
  final d = readDwg(File(args[0]).readAsBytesSync());
  List<double> v(CadVec3 p) => [p.x, p.y, p.z];
  Map<String, Object?> e2j(CadEntity e) => switch (e) {
        CadLine l => {'t': 'LINE', 'a': v(l.start), 'b': v(l.end)},
        CadCircle c => {'t': 'CIRCLE', 'c': v(c.center), 'r': c.radius},
        CadArc a => {
            't': 'ARC',
            'c': v(a.center),
            'r': a.radius,
            's': a.startAngle,
            'e': a.endAngle
          },
        CadText t => {
            't': 'TEXT',
            'v': t.text,
            'p': v(t.position),
            'h': t.height
          },
        CadMText t => {
            't': 'MTEXT',
            'v': t.text,
            'p': v(t.position),
            'h': t.height
          },
        CadInsert i => {
            't': 'INSERT',
            'b': i.block,
            'p': v(i.position),
            's': v(i.scale),
            'r': i.rotation,
            'attribs': [for (final a in i.attributes) a.text]
          },
        CadPolyline p => {
            't': 'POLYLINE',
            'n': p.vertices.length,
            'closed': p.closed,
            'v0':
                p.vertices.isEmpty ? null : [p.vertices[0].x, p.vertices[0].y],
            'bulges': [for (final x in p.vertices) x.bulge],
          },
        CadSpline s => {
            't': 'SPLINE',
            'deg': s.degree,
            'k': s.knots.length,
            'c': s.controlPoints.length,
            'f': s.fitPoints.length
          },
        CadEllipse e => {
            't': 'ELLIPSE',
            'c': v(e.center),
            'm': v(e.majorAxis),
            'r': e.ratio
          },
        CadHatch h => {
            't': 'HATCH',
            'name': h.pattern,
            'solid': h.solid,
            'loops': [for (final l in h.loops) l.length],
            'lines': h.patternLines.length,
            'first': h.patternLines.isEmpty
                ? null
                : [
                    h.patternLines.first.angle,
                    h.patternLines.first.offset.x,
                    h.patternLines.first.offset.y,
                    h.patternLines.first.dashes
                  ]
          },
        CadViewport v => {
            't': 'VIEWPORT',
            'c': [v.center.x, v.center.y],
            'w': v.width,
            'h': v.height,
            'vc': [v.viewCenter.x, v.viewCenter.y],
            'vh': v.viewHeight,
            'tw': v.twist,
            'on': v.on,
            'frozen': v.frozenLayers
          },
        _ => {'t': e.runtimeType.toString()},
      };
  for (final e in d.modelSpace) {
    print(jsonEncode({
      'owner': '*MODEL',
      ...e2j(e),
      'layer': e.props.layer,
      'color': '${e.props.color}'
    }));
  }
  for (final b in d.blocks.values) {
    for (final e in b.entities) {
      print(jsonEncode({
        'owner': b.name,
        ...e2j(e),
        'layer': e.props.layer,
        'color': '${e.props.color}'
      }));
    }
  }
}
