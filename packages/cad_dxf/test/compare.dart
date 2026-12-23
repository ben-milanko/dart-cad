import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

/// Angles go through degrees in DXF, so they come back within rounding.
Matcher angle(double v) => closeTo(v, 1e-12);

void expectVec(CadVec3 a, CadVec3 b, [String what = '']) {
  expect(a.x, closeTo(b.x, 1e-9), reason: '$what.x');
  expect(a.y, closeTo(b.y, 1e-9), reason: '$what.y');
  expect(a.z, closeTo(b.z, 1e-9), reason: '$what.z');
}

void expectProps(CadEntityProps a, CadEntityProps b) {
  expect(a.layer, b.layer);
  expect(a.color, b.color);
  expect(a.linetype.toString(), b.linetype.toString());
  expect(a.linetypeScale, b.linetypeScale);
  expect(a.lineweight, b.lineweight);
  expect(a.opacity, b.opacity);
  expect(a.visible, b.visible);
}

void expectVertices(List<CadPolylineVertex> a, List<CadPolylineVertex> b) {
  expect(a.length, b.length);
  for (var i = 0; i < a.length; i++) {
    expect(a[i].x, b[i].x);
    expect(a[i].y, b[i].y);
    expect(a[i].z, b[i].z);
    expect(a[i].bulge, b[i].bulge);
    expect(a[i].startWidth, b[i].startWidth);
    expect(a[i].endWidth, b[i].endWidth);
  }
}

void expectText(CadText a, CadText b) {
  expectProps(a.props, b.props);
  expect(a.text, b.text);
  expect(a.position, b.position);
  expect(a.alignPoint, b.alignPoint);
  expect(a.height, b.height);
  expect(a.rotation, angle(b.rotation));
  expect(a.widthFactor, b.widthFactor);
  expect(a.oblique, angle(b.oblique));
  expect(a.hAlign, b.hAlign);
  expect(a.vAlign, b.vAlign);
  expect(a.style, b.style);
  expect(a.normal, b.normal);
}

/// Field-by-field equality of two entities of the same type.
void expectEntity(CadEntity a, CadEntity b) {
  expect(a.runtimeType, b.runtimeType);
  expectProps(a.props, b.props);
  switch ((a, b)) {
    case (CadLine a, CadLine b):
      expect(a.start, b.start);
      expect(a.end, b.end);
    case (CadPoint a, CadPoint b):
      expect(a.position, b.position);
    case (CadCircle a, CadCircle b):
      expect(a.center, b.center);
      expect(a.radius, b.radius);
      expect(a.normal, b.normal);
    case (CadArc a, CadArc b):
      expect(a.center, b.center);
      expect(a.radius, b.radius);
      expect(a.startAngle, angle(b.startAngle));
      expect(a.endAngle, angle(b.endAngle));
      expect(a.normal, b.normal);
    case (CadEllipse a, CadEllipse b):
      expect(a.center, b.center);
      expect(a.majorAxis, b.majorAxis);
      expect(a.ratio, b.ratio);
      expect(a.startParam, b.startParam);
      expect(a.endParam, b.endParam);
      expect(a.normal, b.normal);
    case (CadPolyline a, CadPolyline b):
      expectVertices(a.vertices, b.vertices);
      expect(a.closed, b.closed);
      expect(a.is3d, b.is3d);
      expect(a.elevation, b.elevation);
      expect(a.constantWidth, b.constantWidth);
      expect(a.normal, b.normal);
    case (CadSolid a, CadSolid b):
      expect(a.corners, b.corners);
      expect(a.normal, b.normal);
    case (CadFace a, CadFace b):
      expect(a.corners, b.corners);
      expect(a.hiddenEdges, b.hiddenEdges);
    case (CadSpline a, CadSpline b) when b.controlPoints.isEmpty:
      // Fit-point-only splines gain the control points of a curve
      // through their fit points.
      final curve = splineThroughFitPoints(b)!;
      expect(a.degree, curve.degree);
      expect(a.knots, curve.knots);
      expect(a.controlPoints, curve.controlPoints);
      expect(a.startTangent, b.startTangent);
      expect(a.endTangent, b.endTangent);
      expect(a.fitPoints, b.fitPoints);
      expect(a.closed, b.closed);
    case (CadSpline a, CadSpline b):
      expect(a.degree, b.degree);
      expect(a.knots, b.knots);
      expect(a.controlPoints, b.controlPoints);
      expect(a.weights, b.weights);
      expect(a.fitPoints, b.fitPoints);
      expect(a.closed, b.closed);
    case (CadText a, CadText b):
      expectText(a, b);
    case (CadMText a, CadMText b):
      expect(a.text, b.text);
      expect(a.position, b.position);
      expect(a.height, b.height);
      expect(a.xAxis, b.xAxis);
      expect(a.width, b.width);
      expect(a.attachment, b.attachment);
      expect(a.style, b.style);
      expect(a.normal, b.normal);
    case (CadInsert a, CadInsert b):
      expect(a.block, b.block);
      expect(a.position, b.position);
      expect(a.scale, b.scale);
      expect(a.rotation, angle(b.rotation));
      expect(a.columns, b.columns);
      expect(a.rows, b.rows);
      expect(a.columnSpacing, b.columnSpacing);
      expect(a.rowSpacing, b.rowSpacing);
      expect(a.normal, b.normal);
      expect(a.attributes.length, b.attributes.length);
      for (var i = 0; i < a.attributes.length; i++) {
        expectText(a.attributes[i], b.attributes[i]);
      }
    case (CadViewport a, CadViewport b):
      expect(a.center, b.center);
      expect(a.width, b.width);
      expect(a.height, b.height);
      expect(a.viewCenter, b.viewCenter);
      expect(a.viewHeight, b.viewHeight);
      expect(a.viewTarget, b.viewTarget);
      expect(a.viewDirection, b.viewDirection);
      expect(a.twist, angle(b.twist));
      expect(a.frozenLayers, b.frozenLayers);
      expect(a.layerLooks.keys, unorderedEquals(b.layerLooks.keys));
      for (final MapEntry(:key, :value) in b.layerLooks.entries) {
        final look = a.layerLooks[key]!;
        expect(look.color, value.color);
        expect(look.linetype, value.linetype);
        expect(look.lineweight, value.lineweight);
        expect(look.opacity, value.opacity);
      }
      expect(a.on, b.on);
      expect(a.style, b.style);
      expect(a.boundary == null, b.boundary == null);
      if (b.boundary case final shape?) expectEntity(a.boundary!, shape);
    case (CadHatch a, CadHatch b):
      expect(a.loops.length, b.loops.length);
      for (var i = 0; i < a.loops.length; i++) {
        expectVertices(a.loops[i], b.loops[i]);
      }
      expect(a.solid, b.solid);
      expect(a.pattern, b.pattern);
      expect(a.elevation, b.elevation);
      expect(a.normal, b.normal);
      expect(a.patternLines.length, b.patternLines.length);
      for (var i = 0; i < a.patternLines.length; i++) {
        final x = a.patternLines[i], y = b.patternLines[i];
        expect(x.angle, angle(y.angle));
        expect(x.base, y.base);
        expect(x.offset, y.offset);
        expect(x.dashes, y.dashes);
      }
    default:
      fail('unexpected pair ${a.runtimeType} / ${b.runtimeType}');
  }
}

void expectEntities(List<CadEntity> a, List<CadEntity> b) {
  expect(
    a.map((e) => e.runtimeType).toList(),
    b.map((e) => e.runtimeType).toList(),
  );
  for (var i = 0; i < a.length; i++) {
    expectEntity(a[i], b[i]);
  }
}
