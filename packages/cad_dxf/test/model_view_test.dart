import 'dart:convert';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

CadDrawing _again(CadDrawing d) => readDxf(encodeDxf(d));

CadDrawing _of(String records, [String objects = '']) => readDxf(
  utf8.encode(
    '0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nVPORT\n$records'
    '0\nENDTAB\n0\nENDSEC\n'
    '0\nSECTION\n2\nOBJECTS\n${objects}0\nENDSEC\n0\nEOF\n',
  ),
);

void main() {
  test('every style and view comes back', () {
    for (final style in CadViewStyle.values) {
      final d = CadDrawing(
        modelView: CadModelView(
          target: const CadVec3(1, 2, 3),
          direction: const CadVec3(1, -1, 0.5),
          twist: 0.25,
          center: const CadVec3(4, 5),
          height: 60,
          aspect: 1.25,
          style: style,
          perspective: style == CadViewStyle.xRay,
        ),
      );
      final v = _again(d).modelView!;
      expect(v.target, const CadVec3(1, 2, 3));
      expect(v.direction, const CadVec3(1, -1, 0.5));
      expect(v.twist, closeTo(0.25, 1e-9));
      expect(v.center, const CadVec3(4, 5));
      expect((v.height, v.aspect), (60, 1.25));
      expect(v.style, style);
      expect(v.perspective, style == CadViewStyle.xRay);
    }
    // One that was never looked at opens as a plan.
    expect(_again(CadDrawing()).modelView!.isPlan, isTrue);
  });

  test('of several, the first active one', () {
    const saved = '0\nVPORT\n2\nSaved\n40\n5\n';
    const none = '0\nVPORT\n2\n*Active\n40\n0\n';
    expect(_of(saved + none).modelView, isNull);
    final v = _of(
      '$saved${none}0\nVPORT\n2\n*ACTIVE\n40\n7\n'
      '0\nVPORT\n2\n*ACTIVE\n40\n8\n',
    ).modelView!;
    expect(v.height, 7);
    expect(v.aspect, 1.5);
  });

  test('a visual style says more than the render mode', () {
    const style = '0\nVISUALSTYLE\n5\n9F\n2\nX\n70\n25\n';
    const view = '0\nVPORT\n2\n*Active\n40\n5\n281\n2\n348\n';
    expect(_of('${view}9f\n', style).modelView!.style, CadViewStyle.xRay);
    expect(_of('${view}77\n', style).modelView!.style, CadViewStyle.hidden);
  });
}
