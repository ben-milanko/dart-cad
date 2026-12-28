import 'dart:math' as math;

import 'color.dart';
import 'view_style.dart';
import 'dim_style.dart';
import 'dimension_link.dart';
import 'drawing.dart';
import 'geometry.dart';

/// Linetype reference on an entity: by layer, by block, or a named type.
class CadLinetypeRef {
  const CadLinetypeRef._(this.name, this._kind);
  const CadLinetypeRef.named(String name) : this._(name, 2);

  static const byLayer = CadLinetypeRef._(null, 0);
  static const byBlock = CadLinetypeRef._(null, 1);

  final String? name;
  final int _kind;

  bool get isByLayer => _kind == 0;
  bool get isByBlock => _kind == 1;

  @override
  String toString() => isByLayer
      ? 'ByLayer'
      : isByBlock
      ? 'ByBlock'
      : name!;
}

/// Lineweight in hundredths of a millimetre, or one of the logical values.
abstract final class CadLineweight {
  static const byLayer = -1;
  static const byBlock = -2;
  static const byDefault = -3;
}

/// How solid something is drawn, from 0 (invisible) to [opaque], or one of
/// the logical values.
abstract final class CadOpacity {
  static const byLayer = -1;
  static const byBlock = -2;
  static const opaque = 255;
}

/// Properties every entity carries.
class CadEntityProps {
  const CadEntityProps({
    this.layer = '0',
    this.color = CadColor.byLayer,
    this.linetype = CadLinetypeRef.byLayer,
    this.linetypeScale = 1,
    this.lineweight = CadLineweight.byLayer,
    this.opacity = CadOpacity.byLayer,
    this.visible = true,
  });

  /// Layer name. Resolved by name so the model stays format-neutral.
  final String layer;
  final CadColor color;
  final CadLinetypeRef linetype;
  final double linetypeScale;
  final int lineweight;

  /// See [CadOpacity].
  final int opacity;
  final bool visible;

  CadEntityProps copyWith({
    String? layer,
    CadColor? color,
    CadLinetypeRef? linetype,
    double? linetypeScale,
    int? lineweight,
    int? opacity,
    bool? visible,
  }) => CadEntityProps(
    layer: layer ?? this.layer,
    color: color ?? this.color,
    linetype: linetype ?? this.linetype,
    linetypeScale: linetypeScale ?? this.linetypeScale,
    lineweight: lineweight ?? this.lineweight,
    opacity: opacity ?? this.opacity,
    visible: visible ?? this.visible,
  );
}

/// Base of all drawable entities.
///
/// Planar entities carry an [normal] (the DWG extrusion / DGN plane). Points
/// documented as OCS are in the entity's object coordinate system defined by
/// that normal; the display-list builder transforms them to WCS.
sealed class CadEntity {
  const CadEntity(this.props);
  final CadEntityProps props;
}

class CadLine extends CadEntity {
  const CadLine(super.props, {required this.start, required this.end});

  /// WCS.
  final CadVec3 start, end;
}

class CadPoint extends CadEntity {
  const CadPoint(super.props, {required this.position});

  /// WCS.
  final CadVec3 position;
}

class CadCircle extends CadEntity {
  const CadCircle(
    super.props, {
    required this.center,
    required this.radius,
    this.normal = CadVec3.unitZ,
  });

  /// OCS.
  final CadVec3 center;
  final double radius;
  final CadVec3 normal;
}

class CadArc extends CadEntity {
  const CadArc(
    super.props, {
    required this.center,
    required this.radius,
    required this.startAngle,
    required this.endAngle,
    this.normal = CadVec3.unitZ,
  });

  /// OCS.
  final CadVec3 center;
  final double radius;

  /// Radians, counter-clockwise about [normal].
  final double startAngle, endAngle;
  final CadVec3 normal;
}

class CadEllipse extends CadEntity {
  const CadEllipse(
    super.props, {
    required this.center,
    required this.majorAxis,
    required this.ratio,
    this.startParam = 0,
    this.endParam = 6.283185307179586,
    this.normal = CadVec3.unitZ,
  });

  /// WCS (unlike circles and arcs).
  final CadVec3 center;

  /// Semi-major axis vector, WCS.
  final CadVec3 majorAxis;

  /// Minor/major axis ratio.
  final double ratio;

  /// Eccentric-anomaly parameters, radians.
  final double startParam, endParam;
  final CadVec3 normal;
}

class CadPolylineVertex {
  const CadPolylineVertex(
    this.x,
    this.y, {
    this.z = 0,
    this.bulge = 0,
    this.startWidth = 0,
    this.endWidth = 0,
  });

  final double x, y, z;

  /// tan(included angle / 4) of the arc to the next vertex; 0 is straight.
  final double bulge;
  final double startWidth, endWidth;
}

/// A 2D (lightweight or old-style) or 3D polyline.
class CadPolyline extends CadEntity {
  const CadPolyline(
    super.props, {
    required this.vertices,
    this.closed = false,
    this.is3d = false,
    this.elevation = 0,
    this.constantWidth = 0,
    this.normal = CadVec3.unitZ,
  });

  final List<CadPolylineVertex> vertices;
  final bool closed;

  /// When true vertices are WCS 3D points and bulges are ignored. Otherwise
  /// vertices are OCS 2D at [elevation].
  final bool is3d;
  final double elevation;
  final double constantWidth;
  final CadVec3 normal;
}

/// A filled triangle or quadrilateral (DWG SOLID/TRACE, DGN filled shape).
/// Corners are in DWG order (1, 2, 4, 3 is the drawing order).
class CadSolid extends CadEntity {
  const CadSolid(
    super.props, {
    required this.corners,
    this.normal = CadVec3.unitZ,
  });

  /// OCS, exactly four (the fourth may equal the third).
  final List<CadVec3> corners;
  final CadVec3 normal;
}

/// A 3D face drawn as its edge outline.
class CadFace extends CadEntity {
  const CadFace(super.props, {required this.corners, this.hiddenEdges = 0});

  /// WCS, exactly four.
  final List<CadVec3> corners;

  /// Bit n set hides edge n.
  final int hiddenEdges;
}

/// How the curve through the fit points of a spline is spaced between them:
/// in proportion to the distance, to its square root, or evenly.
enum CadSplineSpacing { chord, squareRoot, uniform }

class CadSpline extends CadEntity {
  const CadSpline(
    super.props, {
    required this.degree,
    this.knots = const [],
    this.controlPoints = const [],
    this.weights = const [],
    this.fitPoints = const [],
    this.startTangent,
    this.endTangent,
    this.spacing = CadSplineSpacing.chord,
    this.closed = false,
  });

  final int degree;
  final List<double> knots;

  /// WCS.
  final List<CadVec3> controlPoints;
  final List<double> weights;
  final List<CadVec3> fitPoints;

  /// The directions the curve leaves the first fit point and reaches the
  /// last one in, when they were set. Only the direction counts.
  final CadVec3? startTangent, endTangent;

  /// Only matters without [controlPoints].
  final CadSplineSpacing spacing;
  final bool closed;
}

/// Horizontal alignment of single-line text (DXF group 72).
enum CadTextHAlign { left, center, right, aligned, middle, fit }

/// Vertical alignment of single-line text (DXF group 73).
enum CadTextVAlign { baseline, bottom, middle, top }

class CadText extends CadEntity {
  const CadText(
    super.props, {
    required this.text,
    required this.position,
    required this.height,
    this.alignPoint,
    this.rotation = 0,
    this.widthFactor = 1,
    this.oblique = 0,
    this.hAlign = CadTextHAlign.left,
    this.vAlign = CadTextVAlign.baseline,
    this.style = 'Standard',
    this.normal = CadVec3.unitZ,
  });

  final String text;

  /// OCS insertion (first alignment) point.
  final CadVec3 position;

  /// OCS second alignment point, used unless left/baseline aligned.
  final CadVec3? alignPoint;
  final double height;

  /// Radians.
  final double rotation;
  final double widthFactor;
  final double oblique;
  final CadTextHAlign hAlign;
  final CadTextVAlign vAlign;
  final String style;
  final CadVec3 normal;
}

/// An attribute value on a block reference: text plus the tag that names it.
class CadAttribute extends CadText {
  const CadAttribute(
    super.props, {
    required this.tag,
    required super.text,
    required super.position,
    required super.height,
    super.alignPoint,
    super.rotation,
    super.widthFactor,
    super.oblique,
    super.hAlign,
    super.vAlign,
    super.style,
    super.normal,
    this.hidden = false,
    this.constant = false,
    this.verify = false,
    this.preset = false,
  });

  /// The attribute's name; empty when the file didn't give one.
  final String tag;

  /// Kept as data but not drawn.
  final bool hidden;

  /// Input modes of the definition this value came from.
  final bool constant, verify, preset;
}

/// The attribute a block asks for when it is inserted. In the space it was
/// drawn in it shows its tag, where the value would go. References of its
/// block don't show it, unless it is [constant]: then they show its text,
/// as no reference has a value of its own.
class CadAttributeDefinition extends CadAttribute {
  /// [text] is the default value.
  const CadAttributeDefinition(
    super.props, {
    required super.tag,
    required super.text,
    required super.position,
    required super.height,
    this.prompt = '',
    super.alignPoint,
    super.rotation,
    super.widthFactor,
    super.oblique,
    super.hAlign,
    super.vAlign,
    super.style,
    super.normal,
    super.hidden,
    super.constant,
    super.verify,
    super.preset,
  });

  /// Placed and named like [a], with its text as the default.
  CadAttributeDefinition.of(CadAttribute a, {this.prompt = ''})
    : super(
        a.props,
        tag: a.tag,
        text: a.text,
        position: a.position,
        height: a.height,
        alignPoint: a.alignPoint,
        rotation: a.rotation,
        widthFactor: a.widthFactor,
        oblique: a.oblique,
        hAlign: a.hAlign,
        vAlign: a.vAlign,
        style: a.style,
        normal: a.normal,
        hidden: a.hidden,
        constant: a.constant,
        verify: a.verify,
        preset: a.preset,
      );

  /// What to ask for; empty when the tag says enough.
  final String prompt;

  /// The value a reference gets: [text], or another one.
  CadAttribute value([String? text]) => CadAttribute(
    props,
    tag: tag,
    text: text ?? this.text,
    position: position,
    height: height,
    alignPoint: alignPoint,
    rotation: rotation,
    widthFactor: widthFactor,
    oblique: oblique,
    hAlign: hAlign,
    vAlign: vAlign,
    style: style,
    normal: normal,
    hidden: hidden,
    constant: constant,
    verify: verify,
    preset: preset,
  );
}

class CadMText extends CadEntity {
  const CadMText(
    super.props, {
    required this.text,
    required this.position,
    required this.height,
    this.xAxis = const CadVec3(1, 0, 0),
    this.width = 0,
    this.attachment = 1,
    this.style = 'Standard',
    this.normal = CadVec3.unitZ,
  });

  /// Raw MTEXT string including inline formatting codes (`\P`, `{\f...;}`).
  final String text;

  /// WCS.
  final CadVec3 position;
  final double height;

  /// WCS text direction.
  final CadVec3 xAxis;

  /// Reference rectangle width (0 means no wrapping).
  final double width;

  /// 1 top-left ... 9 bottom-right.
  final int attachment;
  final String style;
  final CadVec3 normal;
}

/// A block reference.
class CadInsert extends CadEntity {
  const CadInsert(
    super.props, {
    required this.block,
    required this.position,
    this.scale = const CadVec3(1, 1, 1),
    this.rotation = 0,
    this.columns = 1,
    this.rows = 1,
    this.columnSpacing = 0,
    this.rowSpacing = 0,
    this.attributes = const [],
    this.normal = CadVec3.unitZ,
    this.clip = const [],
  });

  /// Block name, looked up in [CadDrawing.blocks].
  final String block;

  /// OCS.
  final CadVec3 position;
  final CadVec3 scale;

  /// Radians.
  final double rotation;
  final int columns, rows;
  final double columnSpacing, rowSpacing;

  /// Attribute values as text in WCS (not transformed by the insert),
  /// including the ones that don't draw. [CadAttribute]s where the format
  /// names them.
  final List<CadText> attributes;

  /// The [attributes] that draw.
  Iterable<CadText> get shownAttributes => attributes.where(
    (a) => a.props.visible && !(a is CadAttribute && a.hidden),
  );
  final CadVec3 normal;

  /// Optional clip polygon in the same coordinates as [position] (a
  /// clipped reference or xref); only the block content inside it draws.
  final List<CadVec3> clip;
}

/// A paper-space window onto model space.
class CadViewport extends CadEntity {
  const CadViewport(
    super.props, {
    required this.center,
    required this.width,
    required this.height,
    required this.viewCenter,
    required this.viewHeight,
    this.viewTarget = CadVec3.zero,
    this.viewDirection = CadVec3.unitZ,
    this.twist = 0,
    this.frozenLayers = const [],
    this.on = true,
    this.locked = false,
    this.style = CadViewStyle.wireframe,
    this.boundary,
    this.name = '',
    this.layerLooks = const {},
  });

  /// Whether [e] is of a kind that can be the [boundary] of a viewport.
  static bool canBeBoundary(CadEntity e) =>
      e is CadPolyline || e is CadCircle || e is CadEllipse || e is CadSpline;

  /// Whether a file that cuts this to [shape] can mean it. The window is the
  /// box round its shape, but drawings converted from MicroStation name
  /// shapes that are nowhere near it, which would hide all it shows.
  bool canBeCutTo(CadEntity shape) {
    if (!canBeBoundary(shape)) return false;
    var minX = double.infinity, minY = double.infinity;
    var maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    void add(CadVec3 p, [double r = 0]) {
      if (p.x - r < minX) minX = p.x - r;
      if (p.y - r < minY) minY = p.y - r;
      if (p.x + r > maxX) maxX = p.x + r;
      if (p.y + r > maxY) maxY = p.y + r;
    }

    switch (shape) {
      // Seen from behind, their coordinates are mirrored.
      case CadPolyline(:final normal, :final is3d) when !is3d && normal.z <= 0:
      case CadCircle(:final normal) when normal.z <= 0:
        return true;
      case CadPolyline(:final vertices):
        for (final v in vertices) {
          add(CadVec3(v.x, v.y));
        }
      case CadCircle(:final center, :final radius):
        add(center, radius);
      case CadEllipse(:final center, :final majorAxis):
        add(center, majorAxis.length);
      case CadSpline(:final controlPoints, :final fitPoints):
        controlPoints.forEach(add);
        fitPoints.forEach(add);
      default:
    }
    // Nothing to go by when it has no points.
    return minX > maxX ||
        minX <= center.x + width / 2 &&
            maxX >= center.x - width / 2 &&
            minY <= center.y + height / 2 &&
            maxY >= center.y - height / 2;
  }

  /// Paper-space centre and size of the window.
  final CadVec3 center;
  final double width, height;

  /// Model-space point (in view coordinates, relative to [viewTarget])
  /// shown at the window centre.
  final CadVec3 viewCenter;

  /// Model-space height shown in the window; sets the scale.
  final double viewHeight;
  final CadVec3 viewTarget;
  final CadVec3 viewDirection;

  /// How far the model is turned counter-clockwise on the sheet, in radians.
  final double twist;

  /// Layers frozen in this viewport only.
  final List<String> frozenLayers;
  final bool on;

  /// Zooming and panning inside it leaves its view alone.
  final bool locked;
  final CadViewStyle style;

  /// The closed shape on the sheet the window is cut to, drawn in place of
  /// its border; null for a rectangle. The window is the box round it. It
  /// belongs to the viewport, so the layout doesn't list it as well.
  final CadEntity? boundary;

  /// What the user calls it, to find it in a list; empty for nothing.
  final String name;

  /// Layers this viewport alone shows in another colour, linetype, lineweight
  /// or opacity, by their names.
  final Map<String, CadLayerLook> layerLooks;

  /// This viewport cut to [shape], or to a rectangle for null. Its window
  /// stays as it is.
  CadViewport withBoundary(CadEntity? shape) => CadViewport(
    props,
    center: center,
    width: width,
    height: height,
    viewCenter: viewCenter,
    viewHeight: viewHeight,
    viewTarget: viewTarget,
    viewDirection: viewDirection,
    twist: twist,
    frozenLayers: frozenLayers,
    on: on,
    locked: locked,
    style: style,
    boundary: shape,
    name: name,
    layerLooks: layerLooks,
  );

  /// Paper units per model unit.
  double get scale => viewHeight == 0 ? 1 : height / viewHeight;

  /// Unit vectors in the model: right on the sheet, up it, and towards the
  /// viewer.
  (CadVec3, CadVec3, CadVec3) get axes {
    final (x, y, z) = viewDirection.isUnitZ
        ? (const CadVec3(1, 0), const CadVec3(0, 1), CadVec3.unitZ)
        : ocsAxes(viewDirection);
    final c = math.cos(twist), s = math.sin(twist);
    return (x * c - y * s, x * s + y * c, z);
  }

  /// Where the sheet point [p] is in the model: at height 0 for a view from
  /// above, and for another in the plane through [viewTarget] square to it.
  CadVec3 toModel(CadVec3 p) {
    final u = (p.x - center.x) / scale + viewCenter.x;
    final w = (p.y - center.y) / scale + viewCenter.y;
    final (right, up, _) = axes;
    final at = right * u + up * w + viewTarget;
    return viewDirection.isUnitZ ? CadVec3(at.x, at.y) : at;
  }

  /// Where the model point [p] shows on the sheet, whatever side it is seen
  /// from.
  CadVec3 toSheet(CadVec3 p) {
    final d = p - viewTarget;
    final (right, up, _) = axes;
    return CadVec3(
      (d.dot(right) - viewCenter.x) * scale + center.x,
      (d.dot(up) - viewCenter.y) * scale + center.y,
    );
  }

  /// Whether this shows the model from a corner, as an isometric view does:
  /// lengths on the sheet are then those of nothing, along any axis.
  bool get isPictorial {
    final d = viewDirection.normalized();
    return [d.x, d.y, d.z].every((v) => v.abs() > 1e-6);
  }

  /// Whether this shows the model from straight above, or did when it was
  /// on.
  bool get isPlan => height > 0 && viewHeight > 0 && viewDirection.isUnitZ;
}

/// One family of parallel hatch lines (DXF groups 53/43/44/45/46/49),
/// already scaled and rotated by the hatch's pattern scale and angle.
class CadHatchLine {
  const CadHatchLine({
    required this.angle,
    required this.base,
    required this.offset,
    this.dashes = const [],
  });

  /// Line direction, radians.
  final double angle;

  /// A point the first line passes through (OCS).
  final CadVec3 base;

  /// Displacement from one line of the family to the next (OCS).
  final CadVec3 offset;

  /// Dash lengths: positive draws, negative is a gap, zero is a dot.
  /// Empty means continuous.
  final List<double> dashes;
}

/// A hatch or fill region. Boundary loops are OCS polylines; curved edges
/// are already tessellated or carry bulges.
class CadHatch extends CadEntity {
  const CadHatch(
    super.props, {
    required this.loops,
    this.solid = false,
    this.pattern = '',
    this.patternLines = const [],
    this.elevation = 0,
    this.normal = CadVec3.unitZ,
    this.boundary = const [],
    this.loopSources = const [],
    this.seed,
  });

  final List<List<CadPolylineVertex>> loops;
  final bool solid;
  final String pattern;
  final List<CadHatchLine> patternLines;
  final double elevation;
  final CadVec3 normal;

  /// The objects around the area and its holes, by identity, when the hatch
  /// follows them as they are edited. Empty when it stands on its own.
  final List<CadEntity> boundary;

  /// For each of [loops], where in [boundary] the objects along it are. An
  /// object in none of them, such as an island moved out of the area, is
  /// still watched. Files keep the link by this; without it they lose it.
  final List<List<int>> loopSources;

  /// The point (WCS) that was picked to hatch the area around it, or another
  /// one inside.
  final CadVec3? seed;
}

/// A leader: a line or curve from an arrowhead to a note.
class CadLeader extends CadEntity {
  const CadLeader(
    super.props, {
    required this.vertices,
    this.arrow = true,
    this.splined = false,
    this.style = 'Standard',
    this.normal = CadVec3.unitZ,
    this.horizontal = const CadVec3(1, 0, 0),
    this.arrowSize = defaultArrowSize,
    this.arrowBlock = '',
    this.note,
    this.underlined = false,
  });

  /// Arrowhead length where nothing gives one (AutoCAD's own default).
  static const defaultArrowSize = 0.18;

  /// WCS, arrowhead first.
  final List<CadVec3> vertices;
  final bool arrow;

  /// A spline through [vertices] instead of straight segments.
  final bool splined;

  /// Dimension style name.
  final String style;
  final CadVec3 normal;

  /// WCS direction of the landing next to the note.
  final CadVec3 horizontal;

  /// Length of the arrowhead in drawing units, with the style, its scale
  /// and any override applied.
  final double arrowSize;

  /// Block drawn as the arrowhead, one unit long and pointing along +X with
  /// its tip at the origin. Empty is the usual filled triangle.
  final String arrowBlock;

  /// The text, tolerance or block reference this leads to: an entity of the
  /// same space by identity, so that one follows when the other moves.
  final CadEntity? note;

  /// Whether the last of [vertices] ends a line under the [note] (see
  /// [underNote]), so that the leader arrives at the one before it.
  final bool underlined;

  /// Where the leader arrives at its note.
  CadVec3 get end => vertices[vertices.length - (underlined ? 2 : 1)];

  /// Whether [e] can be the [note] of a leader.
  static bool canBeNote(CadEntity? e) =>
      e is CadMText || e is CadTolerance || e is CadInsert;

  CadLeader copyWith({
    CadEntityProps? props,
    List<CadVec3>? vertices,
    CadVec3? normal,
    CadVec3? horizontal,
    double? arrowSize,
    String? arrowBlock,
  }) => CadLeader(
    props ?? this.props,
    vertices: vertices ?? this.vertices,
    arrow: arrow,
    splined: splined,
    style: style,
    normal: normal ?? this.normal,
    horizontal: horizontal ?? this.horizontal,
    arrowSize: arrowSize ?? this.arrowSize,
    arrowBlock: arrowBlock ?? this.arrowBlock,
    note: note,
    underlined: underlined,
  );

  /// This leading to [note]. Without one there is nothing to underline.
  CadLeader withNote(CadEntity? note) => CadLeader(
    props,
    vertices: note == null && underlined
        ? vertices.sublist(0, vertices.length - 1)
        : vertices,
    arrow: arrow,
    splined: splined,
    style: style,
    normal: normal,
    horizontal: horizontal,
    arrowSize: arrowSize,
    arrowBlock: arrowBlock,
    note: note,
    underlined: underlined && note != null,
  );

  /// [vertices] with the line AutoCAD continues underneath a note that sits
  /// above it, [length] long. Files don't store its end as a vertex. It
  /// runs along [horizontal], away from where the leader comes from;
  /// [backwards] decides when the leader arrives at a right angle.
  static List<CadVec3> underNote(
    List<CadVec3> vertices,
    CadVec3 horizontal,
    double length, {
    bool backwards = false,
  }) {
    if (vertices.length < 2 || length <= 0) return vertices;
    final end = vertices.last;
    final along = horizontal.normalized();
    final came = (end - vertices[vertices.length - 2]).normalized().dot(along);
    final back = came.abs() < 1e-6 ? backwards : came < 0;
    return [...vertices, end + along * (back ? -length : length)];
  }

  /// Whether the arrowhead draws: like AutoCAD, not when the first segment
  /// is too short to carry it.
  bool get drawsArrow =>
      arrow &&
      arrowSize > 0 &&
      vertices.length > 1 &&
      (vertices[1] - vertices[0]).length > arrowSize * 2;
}

/// A raster image placed in the drawing. The pixels stay in their own file.
class CadImage extends CadEntity {
  const CadImage(
    super.props, {
    required this.path,
    required this.position,
    required this.u,
    required this.v,
    required this.pixelWidth,
    required this.pixelHeight,
    this.clip = const [],
    this.clipped = false,
    this.displayFlags = 7,
    this.brightness = 50,
    this.contrast = 50,
    this.fade = 0,
    this.frame = true,
  });

  /// The image file as the drawing names it.
  final String path;

  /// [path] without its folder, whichever slash it uses.
  String get fileName => path.split(RegExp(r'[/\\]')).last.trim();

  /// WCS position of the lower-left corner.
  final CadVec3 position;

  /// WCS size and direction of one pixel along a row and up a column.
  final CadVec3 u, v;
  final double pixelWidth, pixelHeight;

  /// Clip boundary in pixels: two opposite corners of a rectangle, or a
  /// polygon. Applied only when [clipped]. It counts from the middle of the
  /// top left pixel, down as well as across.
  final List<CadVec3> clip;

  /// The corners [clip] stands for, in pixels right and up from the lower
  /// left corner of an image [width] by [height]; all of it without a clip.
  static List<CadVec3> clipCorners(
    List<CadVec3> clip,
    double width,
    double height,
  ) {
    final c = [for (final p in clip) CadVec3(p.x + 0.5, height - p.y - 0.5)];
    return switch (c.length) {
      0 || 1 => [
        CadVec3.zero,
        CadVec3(width, 0),
        CadVec3(width, height),
        CadVec3(0, height),
      ],
      2 => [c[0], CadVec3(c[1].x, c[0].y), c[1], CadVec3(c[0].x, c[1].y)],
      _ => c,
    };
  }

  final bool clipped;

  /// Bits: 1 show, 2 show when not aligned with the screen, 4 use the clip
  /// boundary, 8 transparency.
  final int displayFlags;

  /// 0 to 100.
  final int brightness, contrast, fade;

  /// Whether the edge shows (one setting for the whole drawing in AutoCAD:
  /// IMAGEFRAME).
  final bool frame;
}

/// A line without an end: a construction line (XLINE) runs both ways from
/// [start], a RAY only along [direction].
class CadRay extends CadEntity {
  const CadRay(
    super.props, {
    required this.start,
    required this.direction,
    this.bothWays = false,
  });

  /// WCS.
  final CadVec3 start, direction;
  final bool bothWays;
}

/// An area blanked out in the background colour, hiding what was drawn
/// before it.
class CadWipeout extends CadEntity {
  const CadWipeout(super.props, {required this.boundary, this.frame = true});

  /// The boundary as DWG and DXF store it, like the clip boundary of an
  /// image [width] by [height] pixels: see [CadImage.clip].
  static List<CadVec3> imageBoundary({
    required CadVec3 position,
    required CadVec3 u,
    required CadVec3 v,
    required double width,
    required double height,
    required List<CadVec3> clip,
  }) {
    // Polygons are stored with their first corner again at the end.
    final open = clip.length > 3 && clip.first == clip.last
        ? clip.sublist(0, clip.length - 1)
        : clip;
    return [
      for (final c in CadImage.clipCorners(open, width, height))
        position + u * c.x + v * c.y,
    ];
  }

  /// WCS corners, implicitly closed.
  final List<CadVec3> boundary;

  /// Whether the outline shows (one setting for the whole drawing in
  /// AutoCAD: WIPEOUTFRAME).
  final bool frame;
}

/// One of the parallel lines of a [CadMLineStyle].
class CadMLineElement {
  const CadMLineElement({
    this.offset = 0,
    this.color = CadColor.byLayer,
    this.linetype = CadLinetypeRef.byLayer,
  });

  /// From the middle of the style, for a scale of 1.
  final double offset;
  final CadColor color;
  final CadLinetypeRef linetype;
}

/// The look of a multiline.
class CadMLineStyle {
  const CadMLineStyle(
    this.name, {
    this.description = '',
    this.flags = 0,
    this.fillColor = CadColor.byLayer,
    this.startAngle = 1.5707963267948966,
    this.endAngle = 1.5707963267948966,
    this.elements = const [
      CadMLineElement(offset: 0.5),
      CadMLineElement(offset: -0.5),
    ],
  });

  /// Bits of [flags].
  static const filled = 1, joints = 2;
  static const startLine = 16, startInnerArcs = 32, startArc = 64;
  static const endLine = 256, endInnerArcs = 512, endArc = 1024;

  final String name;
  final String description;
  final int flags;
  final CadColor fillColor;

  /// Radians between the caps and the lines.
  final double startAngle, endAngle;
  final List<CadMLineElement> elements;

  CadMLineStyle copyWith({String? name, List<CadMLineElement>? elements}) =>
      CadMLineStyle(
        name ?? this.name,
        description: description,
        flags: flags,
        fillColor: fillColor,
        startAngle: startAngle,
        endAngle: endAngle,
        elements: elements ?? this.elements,
      );
}

/// A corner of a multiline, with where its lines pass.
class CadMLineVertex {
  const CadMLineVertex(
    this.point, {
    required this.direction,
    required this.miter,
    required this.params,
  });

  /// WCS.
  final CadVec3 point;

  /// WCS unit vectors along the segment that starts here, and across the
  /// lines where they turn.
  final CadVec3 direction, miter;

  /// For each element of the style: how far along [miter] it passes, then
  /// how far along [direction] from there it starts, stops, starts again
  /// and so on (it is cut where other lines cross).
  final List<List<double>> params;
}

/// Several parallel lines along one path (MLINE).
class CadMLine extends CadEntity {
  const CadMLine(
    super.props, {
    required this.style,
    required this.vertices,
    this.scale = 1,
    this.justification = 0,
    this.closed = false,
    this.startCap = true,
    this.endCap = true,
    this.normal = CadVec3.unitZ,
  });

  final CadMLineStyle style;
  final List<CadMLineVertex> vertices;
  final double scale;

  /// 0 the path is the top line, 1 the middle, 2 the bottom line.
  final int justification;
  final bool closed;

  /// Whether the ends get the caps of the style.
  final bool startCap, endCap;
  final CadVec3 normal;
}

/// A geometric tolerance: a feature control frame (TOLERANCE).
class CadTolerance extends CadEntity {
  const CadTolerance(
    super.props, {
    required this.text,
    required this.position,
    this.xAxis = const CadVec3(1, 0, 0),
    this.normal = CadVec3.unitZ,
    this.style = 'Standard',
    this.textHeight = 0.18,
    this.gap = 0.09,
    this.textStyle = 'Standard',
    this.lineColor = CadColor.byBlock,
    this.textColor = CadColor.byBlock,
  });

  /// AutoCAD's own notation: rows on lines of their own, boxes separated
  /// by `%%v`, symbols as letters of the `gdt` font (`{\Fgdt;j}`).
  final String text;

  /// WCS, the middle of the left edge of the first row.
  final CadVec3 position;
  final CadVec3 xAxis, normal;

  /// Dimension style name. What it says is applied below.
  final String style;
  final double textHeight, gap;
  final String textStyle;

  /// ByBlock is the colour of the entity.
  final CadColor lineColor, textColor;
}

/// What a [CadDimension] measures, and so what its points are.
enum CadDimensionKind {
  /// The distance between two points along [CadDimension.angle]: first
  /// origin, second origin, a point on the dimension line.
  linear,

  /// The distance between two points, with the points of [linear].
  aligned,

  /// The angle between two lines: start and end of the first, start and end
  /// of the second, a point on the dimension arc.
  angularLines,

  /// The two ends of the diameter.
  diameter,

  /// The centre, and a point on the curve.
  radius,

  /// The angle at a vertex: the vertex, a point on each side, a point on
  /// the dimension arc.
  angularPoints,

  /// How far a point is from a datum along one axis: the datum, the point,
  /// the end of its leader.
  ordinate;

  /// How many points a dimension of this kind has.
  int get pointCount => switch (this) {
    diameter || radius => 2,
    linear || aligned || ordinate => 3,
    angularPoints => 4,
    angularLines => 5,
  };
}

/// A dimension: what it measures, and how that is drawn.
///
/// [picture] is what shows. A file brings its own, which stays as it is
/// until the dimension is edited; `redrawn` makes a new one from the rest.
class CadDimension extends CadEntity {
  const CadDimension(
    super.props, {
    required this.kind,
    required this.points,
    this.angle = 0,
    this.oblique = 0,
    this.text = '',
    this.textPosition,
    this.textMoved = false,
    this.textRotation = 0,
    this.horizontal = 0,
    this.alongX = false,
    this.leaderLength = 0,
    this.style = const CadDimStyle('Standard'),
    this.normal = CadVec3.unitZ,
    this.picture = const [],
    this.links = const [],
  });

  final CadDimensionKind kind;

  /// WCS, as many as [CadDimensionKind.pointCount] says.
  final List<CadVec3> points;

  /// Radians, in the OCS of [normal]: the measured direction of a linear
  /// dimension, whatever the order of its points.
  final double angle;

  /// Direction of slanted extension lines in the OCS, radians; 0 for ones
  /// at a right angle to the dimension line.
  final double oblique;

  /// What was typed in place of the measurement, where `<>` stands for it.
  /// Empty is the measurement alone, a single space no text at all.
  final String text;

  /// WCS middle of the text; null when the file doesn't say.
  final CadVec3? textPosition;

  /// Whether someone put the text at [textPosition], instead of it being
  /// where the style places it.
  final bool textMoved;

  /// Turn of the text from where the style has it, radians.
  final double textRotation;

  /// What counts as horizontal, radians in the OCS: for text the style
  /// keeps level, and the X axis of an ordinate dimension.
  final double horizontal;

  /// Whether an ordinate dimension measures along X rather than Y.
  final bool alongX;

  /// Length of the leader of a radius or diameter dimension.
  final double leaderLength;

  /// The dimension style with this dimension's own overrides applied.
  final CadDimStyle style;
  final CadVec3 normal;

  /// The lines, arrowheads and text that show, in WCS. Layer 0 and ByBlock
  /// in them mean those of this dimension, as in a block.
  final List<CadEntity> picture;

  /// What each of [points] is attached to, or null for those that are not.
  /// Empty when none is, which also goes for a list of another length.
  final List<CadDimensionLink?> links;

  CadDimension copyWith({
    CadEntityProps? props,
    List<CadVec3>? points,
    double? angle,
    double? oblique,
    String? text,
    CadVec3? textPosition,
    bool? textMoved,
    double? textRotation,
    double? horizontal,
    double? leaderLength,
    CadDimStyle? style,
    CadVec3? normal,
    List<CadEntity>? picture,
    List<CadDimensionLink?>? links,
  }) => CadDimension(
    props ?? this.props,
    kind: kind,
    points: points ?? this.points,
    angle: angle ?? this.angle,
    oblique: oblique ?? this.oblique,
    text: text ?? this.text,
    textPosition: textPosition ?? this.textPosition,
    textMoved: textMoved ?? this.textMoved,
    textRotation: textRotation ?? this.textRotation,
    horizontal: horizontal ?? this.horizontal,
    alongX: alongX,
    leaderLength: leaderLength ?? this.leaderLength,
    style: style ?? this.style,
    normal: normal ?? this.normal,
    picture: picture ?? this.picture,
    links: links ?? this.links,
  );
}
