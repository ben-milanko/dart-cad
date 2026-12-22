import 'color.dart';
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

/// Properties every entity carries.
class CadEntityProps {
  const CadEntityProps({
    this.layer = '0',
    this.color = CadColor.byLayer,
    this.linetype = CadLinetypeRef.byLayer,
    this.linetypeScale = 1,
    this.lineweight = CadLineweight.byLayer,
    this.visible = true,
  });

  /// Layer name. Resolved by name so the model stays format-neutral.
  final String layer;
  final CadColor color;
  final CadLinetypeRef linetype;
  final double linetypeScale;
  final int lineweight;
  final bool visible;

  CadEntityProps copyWith({
    String? layer,
    CadColor? color,
    CadLinetypeRef? linetype,
    double? linetypeScale,
    int? lineweight,
    bool? visible,
  }) => CadEntityProps(
    layer: layer ?? this.layer,
    color: color ?? this.color,
    linetype: linetype ?? this.linetype,
    linetypeScale: linetypeScale ?? this.linetypeScale,
    lineweight: lineweight ?? this.lineweight,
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

class CadSpline extends CadEntity {
  const CadSpline(
    super.props, {
    required this.degree,
    this.knots = const [],
    this.controlPoints = const [],
    this.weights = const [],
    this.fitPoints = const [],
    this.closed = false,
  });

  final int degree;
  final List<double> knots;

  /// WCS.
  final List<CadVec3> controlPoints;
  final List<double> weights;
  final List<CadVec3> fitPoints;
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

/// The attribute a block asks for when it is inserted. Not an entity: it
/// draws nothing in the references of its block.
class CadAttributeDefinition {
  const CadAttributeDefinition(this.attribute, {this.prompt = ''});

  /// Tag, placement and default value.
  final CadAttribute attribute;
  final String prompt;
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

/// A block reference. DWG dimensions also become inserts of their
/// anonymous `*D` blocks, since that block is what AutoCAD displays.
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
  });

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

  /// Radians.
  final double twist;

  /// Layers frozen in this viewport only.
  final List<String> frozenLayers;
  final bool on;

  /// Paper units per model unit.
  double get scale => viewHeight == 0 ? 1 : height / viewHeight;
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
  });

  final List<List<CadPolylineVertex>> loops;
  final bool solid;
  final String pattern;
  final List<CadHatchLine> patternLines;
  final double elevation;
  final CadVec3 normal;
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
  /// polygon. Applied only when [clipped].
  final List<CadVec3> clip;
  final bool clipped;

  /// Bits: 1 show, 2 show when not aligned with the screen, 4 use the clip
  /// boundary, 8 transparency.
  final int displayFlags;

  /// 0 to 100.
  final int brightness, contrast, fade;
}
