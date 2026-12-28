import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'viewport.dart';

/// Transforms for the edit commands. All are similarity transforms
/// (translation, rotation, uniform scale, mirror), which is what keeps
/// circles circular and lets every entity type follow exactly.
abstract final class CadTransforms {
  static CadMatrix move(double dx, double dy) => CadMatrix.translation(dx, dy);

  /// Rotation by [radians] about (cx, cy).
  static CadMatrix rotate(double cx, double cy, double radians) =>
      CadMatrix.translation(cx, cy) *
      CadMatrix.rotationZ(radians) *
      CadMatrix.translation(-cx, -cy);

  /// Uniform scale by [factor] about (cx, cy).
  static CadMatrix scale(double cx, double cy, double factor) =>
      CadMatrix.translation(cx, cy) *
      CadMatrix.scale(factor, factor, factor) *
      CadMatrix.translation(-cx, -cy);

  /// Reflection in the line through (x0, y0) and (x1, y1).
  static CadMatrix mirror(double x0, double y0, double x1, double y1) {
    final phi = math.atan2(y1 - y0, x1 - x0);
    final c = math.cos(2 * phi), s = math.sin(2 * phi);
    return CadMatrix.translation(x0, y0) *
        CadMatrix(c, s, 0, 0, s, -c, 0, 0, 0, 0, 1, 0) *
        CadMatrix.translation(-x0, -y0);
  }

  /// Rotation by [radians] about the line through [at] along [axis],
  /// anticlockwise seen from where [axis] points.
  static CadMatrix turn(CadVec3 at, CadVec3 axis, double radians) {
    final u = axis.normalized();
    final c = math.cos(radians), s = math.sin(radians), k = 1 - c;
    return about(
      at,
      CadMatrix(
        c + u.x * u.x * k,
        u.x * u.y * k - u.z * s,
        u.x * u.z * k + u.y * s,
        0,
        u.y * u.x * k + u.z * s,
        c + u.y * u.y * k,
        u.y * u.z * k - u.x * s,
        0,
        u.z * u.x * k - u.y * s,
        u.z * u.y * k + u.x * s,
        c + u.z * u.z * k,
        0,
      ),
    );
  }

  /// Uniform scale by [factor] about [at].
  static CadMatrix resize(CadVec3 at, double factor) =>
      about(at, CadMatrix.scale(factor, factor, factor));

  /// Reflection in the plane through [at] with the normal [normal].
  static CadMatrix reflect(CadVec3 at, CadVec3 normal) {
    final n = normal.normalized();
    return about(
      at,
      CadMatrix(
        1 - 2 * n.x * n.x,
        -2 * n.x * n.y,
        -2 * n.x * n.z,
        0,
        -2 * n.y * n.x,
        1 - 2 * n.y * n.y,
        -2 * n.y * n.z,
        0,
        -2 * n.z * n.x,
        -2 * n.z * n.y,
        1 - 2 * n.z * n.z,
        0,
      ),
    );
  }

  /// [m] with [at] in the place of the origin.
  static CadMatrix about(CadVec3 at, CadMatrix m) =>
      CadMatrix.translation(at.x, at.y, at.z) *
      m *
      CadMatrix.translation(-at.x, -at.y, -at.z);
}

/// Whether [m] keeps level things level and the right way up.
bool _level(CadMatrix m) =>
    m.c == 0 && m.f == 0 && m.g == 0 && m.h == 0 && m.i > 0;

/// How much [m] scales, and whether it mirrors.
({double s, bool mirror}) _size(CadMatrix m) => _level(m)
    ? (s: m.planarScale, mirror: m.mirrors)
    : (s: m.spatialScale, mirror: m.determinant < 0);

/// The 2D linear part of [m] as scale, rotation and whether it mirrors:
/// `L = s · R(theta) · (mirror ? diag(1, -1) : I)`.
({double s, double theta, bool mirror}) _decompose(CadMatrix m) {
  final det = m.a * m.e - m.b * m.d;
  return (
    s: math.sqrt(det.abs()),
    theta: math.atan2(m.d, m.a),
    mirror: det < 0,
  );
}

CadMatrix _transpose(CadMatrix r) =>
    CadMatrix(r.a, r.d, r.g, 0, r.b, r.e, r.h, 0, r.c, r.f, r.i, 0);

/// The side that something written on a plane facing [normal] is read from
/// once [m] is applied, and whether it reads as before from there. Mirrored
/// in its own plane it is read from the other side than its plane faces then.
///
/// With [up] never from below.
(CadVec3, bool) _facing(CadMatrix m, CadVec3 normal, bool up) {
  final n = m.mapVector(normal).normalized();
  if (up && n.z < 0 && normal.z > 0) return (n * -1, m.determinant < 0);
  if (m.determinant < 0 && n.dot(normal) < 0) return (n * -1, true);
  return (_level(m) && normal.isUnitZ ? normal : n, false);
}

/// [m] expressed in the OCS of [normal] (before) and of the transformed
/// normal (after), or of [to], so OCS coordinates can be mapped directly.
(CadMatrix, CadVec3) _ocsMatrix(CadMatrix m, CadVec3 normal, [CadVec3? to]) {
  if (normal.isUnitZ && _level(m)) {
    return (m, normal);
  }
  var n2 = to ?? m.mapVector(normal).normalized();
  if ((n2.x).abs() < 1e-12 && n2.y.abs() < 1e-12 && n2.z > 0) {
    n2 = CadVec3.unitZ;
  }
  final mo = _transpose(CadMatrix.ocs(n2)) * m * CadMatrix.ocs(normal);
  return (mo, n2);
}

double _angleOf(CadVec3 v) => math.atan2(v.y, v.x);

/// Normalises an angle to [0, 2π).
double _norm(double a) {
  final t = a % (2 * math.pi);
  return t < 0 ? t + 2 * math.pi : t;
}

/// Picks the readable one of a mirrored text direction and its reverse:
/// whichever is closer to the original [before] direction. Returns the
/// direction and whether it was reversed.
(double, bool) _readable(double mirrored, double before) {
  double gap(double a) {
    final d = _norm(a - before);
    return d > math.pi ? 2 * math.pi - d : d;
  }

  final flipped = mirrored + math.pi;
  return gap(flipped) < gap(mirrored)
      ? (_norm(flipped), true)
      : (_norm(mirrored), false);
}

CadPolylineVertex _vertex(
  CadPolylineVertex v,
  CadMatrix mo,
  double z,
  double s,
  bool mirror,
) => CadPolylineVertex(
  mo.mapX(v.x, v.y, z),
  mo.mapY(v.x, v.y, z),
  z: v.z,
  bulge: mirror ? -v.bulge : v.bulge,
  startWidth: v.startWidth * s,
  endWidth: v.endWidth * s,
);

/// [e] with [m] applied. [m] must be a similarity transform (see
/// [CadTransforms]). With [textUp], text that would face down is written to
/// be read from above instead. Text and MTEXT stay readable when mirrored, as
/// AutoCAD does with MIRRTEXT off.
CadEntity transformEntity(CadEntity e, CadMatrix m, {bool textUp = false}) {
  final p = e.props;
  switch (e) {
    case CadLine(:final start, :final end):
      return CadLine(p, start: m.map(start), end: m.map(end));
    case CadPoint(:final position):
      return CadPoint(p, position: m.map(position));
    case CadCircle(:final center, :final radius, :final normal):
      final (mo, n) = _ocsMatrix(m, normal);
      return CadCircle(
        p,
        center: mo.map(center),
        radius: radius * _decompose(mo).s,
        normal: n,
      );
    case CadArc(
      :final center,
      :final radius,
      :final startAngle,
      :final endAngle,
      :final normal,
    ):
      final (mo, n) = _ocsMatrix(m, normal);
      final d = _decompose(mo);
      final c2 = mo.map(center);
      double angleAt(double a) {
        final q = mo.map(
          CadVec3(
            center.x + radius * math.cos(a),
            center.y + radius * math.sin(a),
            center.z,
          ),
        );
        return _norm(math.atan2(q.y - c2.y, q.x - c2.x));
      }

      final a0 = angleAt(startAngle), a1 = angleAt(endAngle);
      return CadArc(
        p,
        center: c2,
        radius: radius * d.s,
        startAngle: d.mirror ? a1 : a0,
        endAngle: d.mirror ? a0 : a1,
        normal: n,
      );
    case CadEllipse(
      :final center,
      :final majorAxis,
      :final ratio,
      :final startParam,
      :final endParam,
      :final normal,
    ):
      final mirror = _size(m).mirror;
      return CadEllipse(
        p,
        center: m.map(center),
        majorAxis: m.mapVector(majorAxis),
        ratio: ratio,
        startParam: mirror ? -endParam : startParam,
        endParam: mirror ? -startParam : endParam,
        normal: m.mapVector(normal).normalized(),
      );
    case CadPolyline(:final vertices, :final is3d) when is3d:
      return CadPolyline(
        p,
        vertices: [
          for (final v in vertices)
            () {
              final q = m.map(CadVec3(v.x, v.y, v.z));
              return CadPolylineVertex(q.x, q.y, z: q.z);
            }(),
        ],
        closed: e.closed,
        is3d: true,
      );
    case CadPolyline(:final vertices, :final elevation, :final normal):
      final (mo, n) = _ocsMatrix(m, normal);
      final d = _decompose(mo);
      return CadPolyline(
        p,
        vertices: [
          for (final v in vertices) _vertex(v, mo, elevation, d.s, d.mirror),
        ],
        closed: e.closed,
        elevation: mo.map(CadVec3(0, 0, elevation)).z,
        constantWidth: e.constantWidth * d.s,
        normal: n,
      );
    case CadSolid(:final corners, :final normal):
      final (mo, n) = _ocsMatrix(m, normal);
      return CadSolid(
        p,
        corners: [for (final c in corners) mo.map(c)],
        normal: n,
      );
    case CadFace(:final corners, :final hiddenEdges):
      return CadFace(
        p,
        corners: [for (final c in corners) m.map(c)],
        hiddenEdges: hiddenEdges,
      );
    case CadSpline():
      return CadSpline(
        p,
        degree: e.degree,
        knots: e.knots,
        controlPoints: [for (final c in e.controlPoints) m.map(c)],
        weights: e.weights,
        fitPoints: [for (final c in e.fitPoints) m.map(c)],
        startTangent: switch (e.startTangent) {
          final t? => m.mapVector(t),
          null => null,
        },
        endTangent: switch (e.endTangent) {
          final t? => m.mapVector(t),
          null => null,
        },
        spacing: e.spacing,
        closed: e.closed,
      );
    case CadText():
      return _text(e, m, up: textUp);
    case CadMText():
      final (:s, :mirror) = _size(m);
      final (normal, reads) = _facing(m, e.normal, textUp);
      // Seen from the other side it is mirrored too.
      final turned = normal.dot(m.mapVector(e.normal)) < 0;
      var x = m.mapVector(e.xAxis).normalized();
      var attachment = e.attachment;
      if (mirror != turned && !reads && x.dot(e.xAxis) < 0) {
        x = x * -1;
        final col = (attachment - 1) % 3;
        attachment = attachment - col + (2 - col);
      }
      return CadMText(
        p,
        text: e.text,
        position: m.map(e.position),
        height: e.height * s,
        xAxis: x,
        width: e.width * s,
        attachment: attachment,
        style: e.style,
        normal: normal,
      );
    case CadInsert():
      final (mo, n) = _ocsMatrix(m, e.normal);
      final d = _decompose(mo);
      final sc = e.scale;
      return CadInsert(
        p,
        block: e.block,
        position: mo.map(e.position),
        scale: d.mirror
            ? CadVec3(sc.x * d.s, -sc.y * d.s, sc.z * d.s)
            : CadVec3(sc.x * d.s, sc.y * d.s, sc.z * d.s),
        rotation: _norm(d.mirror ? d.theta - e.rotation : d.theta + e.rotation),
        columns: e.columns,
        rows: e.rows,
        columnSpacing: e.columnSpacing * d.s,
        rowSpacing: e.rowSpacing * (d.mirror ? -d.s : d.s),
        attributes: [for (final a in e.attributes) _text(a, m, up: textUp)],
        normal: n,
        clip: [for (final c in e.clip) mo.map(c)],
      );
    case CadDimension():
      return _dimension(e, m);
    case CadViewport():
      final s = _decompose(m).s;
      final moved = copyViewport(
        e,
        center: m.map(e.center),
        width: e.width * s,
        height: e.height * s,
      );
      final shape = e.boundary;
      // Turned, a shape takes another box.
      return shape == null
          ? moved
          : cutViewport(moved, transformEntity(shape, m));
    case CadHatch():
      final (mo, n) = _ocsMatrix(m, e.normal);
      final d = _decompose(mo);
      final z = e.elevation;
      return CadHatch(
        p,
        loops: [
          for (final loop in e.loops)
            [for (final v in loop) _vertex(v, mo, z, d.s, d.mirror)],
        ],
        solid: e.solid,
        pattern: e.pattern,
        patternLines: [
          for (final l in e.patternLines)
            CadHatchLine(
              angle: _norm(
                _angleOf(
                  mo.mapVector(CadVec3(math.cos(l.angle), math.sin(l.angle))),
                ),
              ),
              base: mo.map(CadVec3(l.base.x, l.base.y, z)),
              offset: mo.mapVector(l.offset),
              dashes: [for (final x in l.dashes) x * d.s],
            ),
        ],
        elevation: mo.map(CadVec3(0, 0, z)).z,
        normal: n,
        // No longer where its boundary is; see [linkCopies].
        seed: e.seed == null ? null : m.map(e.seed!),
      );
    case CadLeader():
      return e.copyWith(
        props: p,
        vertices: [for (final v in e.vertices) m.map(v)],
        normal: m.mapVector(e.normal).normalized(),
        horizontal: m.mapVector(e.horizontal).normalized(),
        arrowSize: e.arrowSize * _size(m).s,
      );
    case CadImage():
      return _image(
        e,
        p,
        position: m.map(e.position),
        u: m.mapVector(e.u),
        v: m.mapVector(e.v),
      );
    case CadRay():
      return CadRay(
        p,
        start: m.map(e.start),
        direction: m.mapVector(e.direction).normalized(),
        bothWays: e.bothWays,
      );
    case CadWipeout():
      return CadWipeout(
        p,
        boundary: [for (final c in e.boundary) m.map(c)],
        frame: e.frame,
      );
    case CadMLine():
      final (:s, :mirror) = _size(m);
      return copyMLine(
        e,
        // Mirrored, the elements are on the other side of the path.
        scale: e.scale * (mirror ? -s : s),
        normal: m.mapVector(e.normal).normalized(),
        vertices: [
          for (final v in e.vertices)
            () {
              final along = m.mapVector(v.direction);
              final across = m.mapVector(v.miter);
              final a = along.length, c = across.length;
              return CadMLineVertex(
                m.map(v.point),
                direction: along.normalized(),
                miter: across.normalized(),
                params: [
                  for (final p in v.params)
                    [
                      for (var i = 0; i < p.length; i++)
                        p[i] * (i == 0 ? c : a),
                    ],
                ],
              );
            }(),
        ],
      );
    case CadTolerance():
      final (:s, :mirror) = _size(m);
      var x = m.mapVector(e.xAxis).normalized();
      var position = m.map(e.position);
      final (normal, reads) = _facing(m, e.normal, textUp);
      if (mirror && !reads && x.dot(e.xAxis) < 0) {
        // Reads the other way, so it starts from what was its far end.
        position = position + x * (e.frameWidth * s);
        x = x * -1;
      }
      return _tolerance(
        e,
        p,
        position: position,
        xAxis: x,
        normal: normal,
        textHeight: e.textHeight * s,
        gap: e.gap * s,
      );
  }
}

/// Moved, a dimension keeps its picture. Turned, scaled or mirrored it is
/// drawn again: what it measures may have changed, while the size of its
/// text and arrowheads comes from its style.
CadDimension _dimension(CadDimension e, CadMatrix m) {
  final position = e.textPosition;
  final moved = e.copyWith(
    points: [for (final q in e.points) m.map(q)],
    textPosition: position == null ? null : m.map(position),
  );
  List<CadEntity> picture() => [
    for (final part in e.picture) transformEntity(part, m),
  ];
  if (m.a == 1 && m.e == 1 && m.b == 0 && m.c == 0 && m.d == 0 && m.f == 0) {
    return moved.copyWith(picture: picture());
  }
  final (mo, n) = _ocsMatrix(m, e.normal);
  double turned(double a) =>
      _angleOf(mo.mapVector(CadVec3(math.cos(a), math.sin(a))));
  final mirror = _decompose(mo).mirror;
  final placed = moved.copyWith(
    angle: turned(e.angle),
    oblique: e.oblique == 0 ? 0 : turned(e.oblique),
    // Level text stays readable in a mirrored drawing.
    horizontal: mirror
        ? _readable(turned(e.horizontal), e.horizontal).$1
        : turned(e.horizontal),
    textRotation: mirror ? -e.textRotation : e.textRotation,
    leaderLength: e.leaderLength * _decompose(mo).s,
    normal: n,
  );
  return placed.redrawn() ?? placed.copyWith(picture: picture());
}

/// [e] with some fields replaced.
CadMLine copyMLine(
  CadMLine e, {
  CadEntityProps? props,
  CadMLineStyle? style,
  List<CadMLineVertex>? vertices,
  double? scale,
  CadVec3? normal,
}) => CadMLine(
  props ?? e.props,
  style: style ?? e.style,
  vertices: vertices ?? e.vertices,
  scale: scale ?? e.scale,
  justification: e.justification,
  closed: e.closed,
  startCap: e.startCap,
  endCap: e.endCap,
  normal: normal ?? e.normal,
);

CadTolerance _tolerance(
  CadTolerance e,
  CadEntityProps p, {
  CadVec3? position,
  CadVec3? xAxis,
  CadVec3? normal,
  double? textHeight,
  double? gap,
  String? textStyle,
}) => CadTolerance(
  p,
  text: e.text,
  position: position ?? e.position,
  xAxis: xAxis ?? e.xAxis,
  normal: normal ?? e.normal,
  style: e.style,
  textHeight: textHeight ?? e.textHeight,
  gap: gap ?? e.gap,
  textStyle: textStyle ?? e.textStyle,
  lineColor: e.lineColor,
  textColor: e.textColor,
);

/// [e] with its text in another style.
CadTolerance toleranceWithTextStyle(
  CadTolerance e,
  CadEntityProps p,
  String style,
) => _tolerance(e, p, textStyle: style);

CadImage _image(
  CadImage e,
  CadEntityProps p, {
  CadVec3? position,
  CadVec3? u,
  CadVec3? v,
}) => CadImage(
  p,
  path: e.path,
  position: position ?? e.position,
  u: u ?? e.u,
  v: v ?? e.v,
  pixelWidth: e.pixelWidth,
  pixelHeight: e.pixelHeight,
  clip: e.clip,
  clipped: e.clipped,
  displayFlags: e.displayFlags,
  brightness: e.brightness,
  contrast: e.contrast,
  fade: e.fade,
  frame: e.frame,
);

CadText _text(CadText t, CadMatrix m, {bool up = false}) {
  final (mo, n) = _ocsMatrix(m, t.normal, _facing(m, t.normal, up).$1);
  final d = _decompose(mo);
  final dir = CadVec3(math.cos(t.rotation), math.sin(t.rotation));
  final mapped = _angleOf(mo.mapVector(dir));
  var rotation = _norm(mapped);
  var h = t.hAlign;
  var position = mo.map(t.position);
  var align = t.alignPoint == null ? null : mo.map(t.alignPoint!);
  if (d.mirror) {
    final before = CadMatrix.ocs(t.normal).mapVector(dir);
    if (before.dot(m.mapVector(before)) < 0) {
      rotation = _norm(mapped + math.pi);
      switch (h) {
        case CadTextHAlign.left:
          // Anchor the end that sat at the insertion point.
          h = CadTextHAlign.right;
          align = position;
        case CadTextHAlign.right:
          h = CadTextHAlign.left;
          position = align ?? position;
          align = null;
        case CadTextHAlign.aligned || CadTextHAlign.fit:
          if (align != null) (position, align) = (align, position);
        case CadTextHAlign.center || CadTextHAlign.middle:
          break;
      }
    }
  }
  return _rebuild(
    t,
    t.props,
    text: t.text,
    position: position,
    alignPoint: align,
    height: t.height * d.s,
    rotation: rotation,
    hAlign: h,
    normal: n,
  );
}

/// [t] with new placement; an attribute or a definition stays one.
CadText _rebuild(
  CadText t,
  CadEntityProps props, {
  required String text,
  required CadVec3 position,
  required CadVec3? alignPoint,
  required double height,
  required double rotation,
  required CadTextHAlign hAlign,
  required CadVec3 normal,
  double? widthFactor,
  double? oblique,
  String? style,
}) {
  final placed = CadText(
    props,
    text: text,
    position: position,
    alignPoint: alignPoint,
    height: height,
    rotation: rotation,
    widthFactor: widthFactor ?? t.widthFactor,
    oblique: oblique ?? t.oblique,
    hAlign: hAlign,
    vAlign: t.vAlign,
    style: style ?? t.style,
    normal: normal,
  );
  return t is CadAttribute ? _attribute(t, placed) : placed;
}

/// The attribute or definition [a] with the text and placement of [t], and
/// the given fields replaced.
CadAttribute _attribute(
  CadAttribute a,
  CadText t, {
  String? tag,
  String? prompt,
  bool? hidden,
  bool? constant,
}) {
  final out = CadAttribute(
    t.props,
    tag: tag ?? a.tag,
    hidden: hidden ?? a.hidden,
    constant: constant ?? a.constant,
    verify: a.verify,
    preset: a.preset,
    text: t.text,
    position: t.position,
    alignPoint: t.alignPoint,
    height: t.height,
    rotation: t.rotation,
    widthFactor: t.widthFactor,
    oblique: t.oblique,
    hAlign: t.hAlign,
    vAlign: t.vAlign,
    style: t.style,
    normal: t.normal,
  );
  return a is CadAttributeDefinition
      ? CadAttributeDefinition.of(out, prompt: prompt ?? a.prompt)
      : out;
}

/// [d] with some fields replaced ([copyText] does the rest).
CadAttributeDefinition copyDefinition(
  CadAttributeDefinition d, {
  String? tag,
  String? prompt,
  bool? hidden,
  bool? constant,
}) => _attribute(
  d,
  d,
  tag: tag,
  prompt: prompt,
  hidden: hidden,
  constant: constant,
) as CadAttributeDefinition;

/// [e] with its common properties replaced.
CadEntity withProps(CadEntity e, CadEntityProps p) => switch (e) {
  CadLine() => CadLine(p, start: e.start, end: e.end),
  CadPoint() => CadPoint(p, position: e.position),
  CadCircle() => CadCircle(
    p,
    center: e.center,
    radius: e.radius,
    normal: e.normal,
  ),
  CadArc() => CadArc(
    p,
    center: e.center,
    radius: e.radius,
    startAngle: e.startAngle,
    endAngle: e.endAngle,
    normal: e.normal,
  ),
  CadEllipse() => CadEllipse(
    p,
    center: e.center,
    majorAxis: e.majorAxis,
    ratio: e.ratio,
    startParam: e.startParam,
    endParam: e.endParam,
    normal: e.normal,
  ),
  CadPolyline() => CadPolyline(
    p,
    vertices: e.vertices,
    closed: e.closed,
    is3d: e.is3d,
    elevation: e.elevation,
    constantWidth: e.constantWidth,
    normal: e.normal,
  ),
  CadSolid() => CadSolid(p, corners: e.corners, normal: e.normal),
  CadFace() => CadFace(p, corners: e.corners, hiddenEdges: e.hiddenEdges),
  CadSpline() => CadSpline(
    p,
    degree: e.degree,
    knots: e.knots,
    controlPoints: e.controlPoints,
    weights: e.weights,
    fitPoints: e.fitPoints,
    startTangent: e.startTangent,
    endTangent: e.endTangent,
    spacing: e.spacing,
    closed: e.closed,
  ),
  CadText() => copyText(e, props: p),
  CadMText() => CadMText(
    p,
    text: e.text,
    position: e.position,
    height: e.height,
    xAxis: e.xAxis,
    width: e.width,
    attachment: e.attachment,
    style: e.style,
    normal: e.normal,
  ),
  CadInsert() => _insert(e, p, e.attributes),
  CadDimension() => e.copyWith(props: p),
  // One object to look at, so its shape goes with it.
  CadViewport(:final boundary) => copyViewport(
    e,
    props: p,
    boundary: boundary == null ? null : withProps(boundary, p),
  ),
  CadHatch() => CadHatch(
    p,
    loops: e.loops,
    solid: e.solid,
    pattern: e.pattern,
    patternLines: e.patternLines,
    elevation: e.elevation,
    normal: e.normal,
    boundary: e.boundary,
    loopSources: e.loopSources,
    seed: e.seed,
  ),
  CadLeader() => e.copyWith(props: p),
  CadImage() => _image(e, p),
  CadRay() => CadRay(
    p,
    start: e.start,
    direction: e.direction,
    bothWays: e.bothWays,
  ),
  CadWipeout() => CadWipeout(p, boundary: e.boundary, frame: e.frame),
  CadMLine() => copyMLine(e, props: p),
  CadTolerance() => _tolerance(e, p),
};

CadInsert _insert(CadInsert e, CadEntityProps p, List<CadText> attributes) =>
    CadInsert(
      p,
      block: e.block,
      position: e.position,
      scale: e.scale,
      rotation: e.rotation,
      columns: e.columns,
      rows: e.rows,
      columnSpacing: e.columnSpacing,
      rowSpacing: e.rowSpacing,
      attributes: attributes,
      normal: e.normal,
      clip: e.clip,
    );

/// [e] with other attributes.
CadInsert withAttributes(CadInsert e, List<CadText> attributes) =>
    _insert(e, e.props, attributes);

/// Layers [e] itself has objects on: its own, and those of a block
/// reference's attributes, a dimension's picture or a viewport's boundary.
Iterable<String> layersOf(CadEntity e) => [
  e.props.layer,
  if (e is CadInsert)
    for (final a in e.attributes) a.props.layer,
  if (e is CadDimension)
    for (final part in e.picture) ...layersOf(part),
  if (e case CadViewport(:final boundary?)) boundary.props.layer,
];

/// [e] with every mention of the layer [from] (in any case) changed to
/// [to], or [e] itself when there is none. A null [to] only drops the
/// layer from the ones a viewport freezes: an object has to be on some
/// layer.
CadEntity withLayerRenamed(CadEntity e, String from, String? to) {
  final key = from.toUpperCase();
  bool named(String layer) => layer == from || layer.toUpperCase() == key;
  var out = e;
  if (to != null && named(e.props.layer)) {
    final props = e.props.copyWith(layer: to);
    out = e is CadViewport
        ? copyViewport(e, props: props)
        : withProps(e, props);
  }
  if (out case CadViewport(:final boundary?)) {
    final renamed = withLayerRenamed(boundary, from, to);
    if (!identical(renamed, boundary)) {
      out = copyViewport(out, boundary: renamed);
    }
  }
  if (out is CadInsert &&
      to != null &&
      out.attributes.any((a) => named(a.props.layer))) {
    out = _insert(out, out.props, [
      for (final a in out.attributes)
        named(a.props.layer)
            ? copyText(a, props: a.props.copyWith(layer: to))
            : a,
    ]);
  }
  if (out is CadDimension && to != null) {
    final before = out.picture;
    final picture = [
      for (final part in before) withLayerRenamed(part, from, to),
    ];
    if (picture.indexed.any((x) => !identical(x.$2, before[x.$1]))) {
      out = out.copyWith(picture: picture);
    }
  }
  if (out is CadViewport && out.frozenLayers.any(named)) {
    out = copyViewport(
      out,
      frozenLayers: [for (final l in out.frozenLayers) ?(named(l) ? to : l)],
    );
  }
  if (out is CadViewport && out.layerLooks.keys.any(named)) {
    out = copyViewport(
      out,
      layerLooks: {
        for (final MapEntry(:key, :value) in out.layerLooks.entries)
          ?(named(key) ? to : key): value,
      },
    );
  }
  return out;
}

/// [t] with some fields replaced. An attribute stays one, with its tag and
/// flags.
CadText copyText(
  CadText t, {
  CadEntityProps? props,
  String? text,
  CadVec3? position,
  CadVec3? alignPoint,
  double? height,
  double? rotation,
  double? widthFactor,
  double? oblique,
  String? style,
}) => _rebuild(
  t,
  props ?? t.props,
  text: text ?? t.text,
  position: position ?? t.position,
  alignPoint: alignPoint ?? t.alignPoint,
  height: height ?? t.height,
  rotation: rotation ?? t.rotation,
  hAlign: t.hAlign,
  normal: t.normal,
  widthFactor: widthFactor,
  oblique: oblique,
  style: style,
);

/// [t] with some fields replaced.
CadMText copyMText(
  CadMText t, {
  String? text,
  double? height,
  double? width,
  String? style,
}) => CadMText(
  t.props,
  text: text ?? t.text,
  position: t.position,
  height: height ?? t.height,
  xAxis: t.xAxis,
  width: width ?? t.width,
  attachment: t.attachment,
  style: style ?? t.style,
  normal: t.normal,
);

/// A short type name for property panels ("Line", "Polyline", ...).
String entityTypeName(CadEntity e) => switch (e) {
  CadLine() => 'Line',
  CadPoint() => 'Point',
  CadCircle() => 'Circle',
  CadArc() => 'Arc',
  CadEllipse() => 'Ellipse',
  CadPolyline(:final is3d) => is3d ? '3D Polyline' : 'Polyline',
  CadSolid() => 'Solid',
  CadFace() => '3D Face',
  CadSpline() => 'Spline',
  CadAttributeDefinition() => 'Attribute Definition',
  CadText() => 'Text',
  CadMText() => 'MText',
  CadInsert(:final block) =>
    block.startsWith('*D') || block.startsWith('*d')
        ? 'Dimension'
        : 'Block Reference',
  CadDimension() => 'Dimension',
  CadViewport() => 'Viewport',
  CadHatch() => 'Hatch',
  CadLeader() => 'Leader',
  CadImage() => 'Image',
  CadRay(:final bothWays) => bothWays ? 'Construction Line' : 'Ray',
  CadWipeout() => 'Wipeout',
  CadMLine() => 'Multiline',
  CadTolerance() => 'Tolerance',
};
