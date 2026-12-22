import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import '../l10n/dart_cad_viewer_localizations.dart';
import 'cad_l10n.dart';
import 'cad_view_controller.dart';

CadVec3 _v(Offset p) => CadVec3(p.dx, p.dy);

/// An AutoCAD-style command: a sequence of prompts answered with picked
/// points, typed values or keywords. Commands drive [CadViewController]
/// edits and supply previews for the cursor position.
abstract class CadCommand {
  CadCommand(this.c);

  final CadViewController c;

  /// The controller's strings: prompts, notes and Undo labels follow the
  /// UI language.
  DartCadViewerLocalizations get s => c.strings;

  /// Upper-case command name, shown on the command line. Command names
  /// stay English in every language, as AutoCAD's international editions
  /// accept them.
  String get name;

  /// What the command wants next, in the UI language.
  String get prompt;

  /// What the last step found out, for commands that measure. Shown by the
  /// cursor and with the prompt on phones; the history has it too.
  String? get result => null;

  /// The command's own options, by their English names (typed by their
  /// capital letters or in full); [keywordLabel] gives what to show.
  List<String> get keywords => const [];

  /// Everything the prompt offers now: [keywords], and while [selecting]
  /// the ways to select.
  List<String> get options => selecting
      ? [if (!c.placingSelection) ...keywords, ...c.selectionOptions]
      : keywords;

  /// Point rubber bands and ortho measure from, and typed relative
  /// coordinates are relative to.
  Offset? get base => null;

  /// True while the command is collecting a selection (clicks select).
  bool get selecting => false;

  /// True when the next input is free text (TEXT contents).
  bool get acceptsText => false;

  /// True when the next click picks an object rather than a point: no
  /// object snap, and the pick box shows.
  bool get picksObjects => false;

  bool _done = false;

  /// Finished or cancelled; the controller drops it.
  bool get done => _done;

  void finish() => _done = true;

  void point(Offset p) {}

  /// Called once the controller has made this the running command.
  void started() {}

  /// A bare number. Commands waiting for a point from [base] treat it as
  /// a distance along the cursor direction (direct distance entry).
  bool value(double v) {
    final b = base;
    final cur = c.cursorWorld;
    if (b == null || cur == null) return false;
    final d = cur - b;
    if (d.distance == 0) return false;
    point(b + d / d.distance * v);
    return true;
  }

  /// Picks an option by its capital letters (see [keywordKey]).
  bool keyword(String k) => false;

  void text(String t) {}

  /// Enter, Space or right-click: accept and finish by default.
  void enter() => finish();

  /// Entities to draw at the cursor (rubber band shapes).
  List<CadEntity> preview(Offset cursor) => const [];

  /// Transform to draw the selection with at the cursor (move, rotate...).
  CadMatrix? previewMatrix(Offset cursor) => null;

  /// Live value next to the cursor (length, angle, radius).
  String? readout(Offset cursor) {
    final b = base;
    if (b == null) return null;
    final d = cursor - b;
    final a = (math.atan2(d.dy, d.dx) * 180 / math.pi + 360) % 360;
    return '${c.formatLength(d.distance)} < ${a.toStringAsFixed(1)}°';
  }
}

/// What to type for option [keyword]: its capital letters (`eXit` is X,
/// `WPolygon` is WP).
String keywordKey(String keyword) => RegExp('[A-Z]+').firstMatch(keyword)![0]!;

/// Looks up a command by name or alias (AutoCAD's defaults).
CadCommand? commandFor(String name, CadViewController c) =>
    switch (name.trim().toUpperCase()) {
      'L' || 'LINE' => LineCommand(c),
      'PL' || 'PLINE' || 'POLYLINE' => PolylineCommand(c),
      'C' || 'CIRCLE' => CircleCommand(c),
      'A' || 'ARC' => ArcCommand(c),
      'REC' || 'RECTANG' || 'RECTANGLE' => RectangleCommand(c),
      'T' || 'DT' || 'TEXT' || 'DTEXT' => TextCommand(c),
      'EL' || 'ELLIPSE' => EllipseCommand(c),
      'POL' || 'POLYGON' => PolygonCommand(c),
      'MT' || 'MTEXT' => MTextCommand(c),
      'PO' || 'POINT' => PointCommand(c),
      'M' || 'MOVE' => MoveCommand(c),
      'CO' || 'CP' || 'COPY' => MoveCommand(c, copy: true),
      'RO' || 'ROTATE' => RotateCommand(c),
      'SC' || 'SCALE' => ScaleCommand(c),
      'MI' || 'MIRROR' => MirrorCommand(c),
      'E' || 'ERASE' || 'DEL' || 'DELETE' => EraseCommand(c),
      'O' || 'OFFSET' => OffsetCommand(c),
      'TR' || 'TRIM' => TrimCommand(c),
      'EX' || 'EXTEND' => TrimCommand(c, extend: true),
      'F' || 'FILLET' => FilletCommand(c),
      'CHA' || 'CHAMFER' => ChamferCommand(c),
      'BR' || 'BREAK' => BreakCommand(c),
      'X' || 'EXPLODE' => ExplodeCommand(c),
      'AR' || 'ARRAY' || 'ARRAYRECT' => ArrayCommand(c),
      'ARRAYPOLAR' || 'AP' => PolarArrayCommand(c),
      'H' || 'BH' || 'HATCH' => HatchCommand(c),
      'S' || 'STRETCH' => StretchCommand(c),
      'MA' || 'MATCHPROP' => MatchPropCommand(c),
      'J' || 'JOIN' => JoinCommand(c),
      'DLI' || 'DIMLINEAR' => DimensionCommand(c),
      'DAL' || 'DIMALIGNED' => DimensionCommand(c, aligned: true),
      'AA' || 'AREA' => AreaCommand(c),
      _ => null,
    };

/// Every command name and alias with a one-line English description, for
/// help and completion ([commandDescription] translates the description).
const commandHelp = <(String, String, String)>[
  ('LINE', 'L', 'Draw line segments'),
  ('PLINE', 'PL', 'Draw a polyline'),
  ('CIRCLE', 'C', 'Circle by center and radius'),
  ('ARC', 'A', 'Arc through three points'),
  ('RECTANG', 'REC', 'Rectangle by two corners'),
  ('ELLIPSE', 'EL', 'Ellipse by its axes'),
  ('POLYGON', 'POL', 'Regular polygon by center or edge'),
  ('TEXT', 'T', 'Single-line text'),
  ('MTEXT', 'MT', 'Text on several lines, wrapped in a box'),
  ('POINT', 'PO', 'Point'),
  ('DIMLINEAR', 'DLI', 'Horizontal or vertical dimension'),
  ('DIMALIGNED', 'DAL', 'Dimension aligned to two points'),
  ('HATCH', 'H', 'Fill closed polylines and circles'),
  ('STRETCH', 'S', 'Stretch the points inside a crossing window'),
  ('MATCHPROP', 'MA', 'Copy properties from one object to others'),
  ('JOIN', 'J', 'Join connected lines, arcs and polylines'),
  ('MOVE', 'M', 'Move objects'),
  ('COPY', 'CO', 'Copy objects'),
  ('ROTATE', 'RO', 'Rotate objects'),
  ('SCALE', 'SC', 'Scale objects'),
  ('MIRROR', 'MI', 'Mirror objects'),
  ('OFFSET', 'O', 'Offset lines, circles, arcs and polylines'),
  ('TRIM', 'TR', 'Trim objects at their intersections'),
  ('EXTEND', 'EX', 'Extend lines, arcs and polylines to the nearest boundary'),
  (
    'FILLET',
    'F',
    'Round or square the corner between lines, arcs, circles or polyline segments',
  ),
  ('CHAMFER', 'CHA', 'Bevel the corner between two lines'),
  ('BREAK', 'BR', 'Remove part of an object, or split it'),
  ('EXPLODE', 'X', 'Break blocks and polylines into their parts'),
  ('ARRAY', 'AR', 'Copy objects in rows and columns'),
  ('ARRAYPOLAR', 'AP', 'Copy objects around a center'),
  ('ERASE', 'E', 'Erase objects'),
  ('UNDO', 'U', 'Undo the last change'),
  ('REDO', '', 'Redo'),
  ('ZOOM', 'Z', 'Zoom extents or window'),
  ('DIST', 'DI', 'Measure a distance'),
  ('AREA', 'AA', 'Measure an area and its perimeter'),
  ('FIND', '', 'Find text in the drawing'),
];

// --- drawing ---

class LineCommand extends CadCommand {
  LineCommand(super.c);

  final _pts = <Offset>[];
  int _made = 0;

  @override
  String get name => 'LINE';

  @override
  String get prompt => _pts.isEmpty ? s.promptFirstPoint : s.promptNextPoint;

  @override
  List<String> get keywords => _made >= 2
      ? const ['Close', 'Undo']
      : (_made > 0 ? const ['Undo'] : const []);

  @override
  Offset? get base => _pts.isEmpty ? null : _pts.last;

  @override
  void point(Offset p) {
    if (_pts.isNotEmpty) {
      c.addEntities([
        CadLine(c.newProps, start: _v(_pts.last), end: _v(p)),
      ], label: s.commandLine);
      _made++;
    }
    _pts.add(p);
  }

  @override
  bool keyword(String k) {
    if (k == 'C' && _made >= 2) {
      point(_pts.first);
      finish();
      return true;
    }
    if (k == 'U' && _made > 0) {
      // Undo inside the command keeps it running (controller.undo()
      // would cancel it).
      c.session.undo();
      _pts.removeLast();
      _made--;
      return true;
    }
    return false;
  }

  @override
  List<CadEntity> preview(Offset cursor) => _pts.isEmpty
      ? const []
      : [CadLine(c.newProps, start: _v(_pts.last), end: _v(cursor))];
}

class PolylineCommand extends CadCommand {
  PolylineCommand(super.c);

  final _pts = <Offset>[];

  @override
  String get name => 'PLINE';

  @override
  String get prompt => _pts.isEmpty ? s.promptStartPoint : s.promptNextPoint;

  @override
  List<String> get keywords => _pts.length >= 3
      ? const ['Close', 'Undo']
      : (_pts.length > 1 ? const ['Undo'] : const []);

  @override
  Offset? get base => _pts.isEmpty ? null : _pts.last;

  @override
  void point(Offset p) => _pts.add(p);

  CadPolyline _make(List<Offset> pts, {bool closed = false}) => CadPolyline(
    c.newProps,
    vertices: [for (final p in pts) CadPolylineVertex(p.dx, p.dy)],
    closed: closed,
  );

  @override
  bool keyword(String k) {
    if (k == 'C' && _pts.length >= 3) {
      c.addEntities([_make(_pts, closed: true)], label: s.commandPolyline);
      finish();
      return true;
    }
    if (k == 'U' && _pts.length > 1) {
      _pts.removeLast();
      return true;
    }
    return false;
  }

  @override
  void enter() {
    if (_pts.length >= 2) {
      c.addEntities([_make(_pts)], label: s.commandPolyline);
    }
    finish();
  }

  @override
  List<CadEntity> preview(Offset cursor) => _pts.isEmpty
      ? const []
      : [
          _make([..._pts, cursor]),
        ];
}

class CircleCommand extends CadCommand {
  CircleCommand(super.c);

  Offset? _center;

  @override
  String get name => 'CIRCLE';

  @override
  String get prompt => _center == null ? s.promptCenterPoint : s.promptRadius;

  @override
  Offset? get base => _center;

  @override
  void point(Offset p) {
    final cen = _center;
    if (cen == null) {
      _center = p;
    } else {
      _make((p - cen).distance);
    }
  }

  void _make(double r) {
    if (r <= 0) return;
    c.addEntities([
      CadCircle(c.newProps, center: _v(_center!), radius: r),
    ], label: s.commandCircle);
    finish();
  }

  @override
  bool value(double v) {
    if (_center == null) return false;
    _make(v);
    return true;
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final cen = _center;
    if (cen == null) return const [];
    final r = (cursor - cen).distance;
    return [
      if (r > 0) CadCircle(c.newProps, center: _v(cen), radius: r),
      CadLine(c.newProps, start: _v(cen), end: _v(cursor)),
    ];
  }

  @override
  String? readout(Offset cursor) => _center == null
      ? null
      : 'R ${c.formatLength((cursor - _center!).distance)}';
}

/// The circle through three points, or null when they're collinear.
(Offset, double)? circleThrough(Offset a, Offset b, Offset p) {
  final d =
      2 * (a.dx * (b.dy - p.dy) + b.dx * (p.dy - a.dy) + p.dx * (a.dy - b.dy));
  if (d.abs() < 1e-12) return null;
  final a2 = a.dx * a.dx + a.dy * a.dy;
  final b2 = b.dx * b.dx + b.dy * b.dy;
  final p2 = p.dx * p.dx + p.dy * p.dy;
  final ux = (a2 * (b.dy - p.dy) + b2 * (p.dy - a.dy) + p2 * (a.dy - b.dy)) / d;
  final uy = (a2 * (p.dx - b.dx) + b2 * (a.dx - p.dx) + p2 * (b.dx - a.dx)) / d;
  final cen = Offset(ux, uy);
  return (cen, (a - cen).distance);
}

/// An arc from [a] through [b] to [p].
CadArc? arcThrough(CadEntityProps props, Offset a, Offset b, Offset p) {
  final circle = circleThrough(a, b, p);
  if (circle == null) return null;
  final (cen, r) = circle;
  double ang(Offset q) => math.atan2(q.dy - cen.dy, q.dx - cen.dx);
  final a0 = ang(a), a1 = ang(b), a2 = ang(p);
  // Counter-clockwise from a to p passes through b?
  double ccw(double from, double to) {
    final d = (to - from) % (2 * math.pi);
    return d < 0 ? d + 2 * math.pi : d;
  }

  final through = ccw(a0, a1) < ccw(a0, a2);
  return CadArc(
    props,
    center: _v(cen),
    radius: r,
    startAngle: through ? a0 : a2,
    endAngle: through ? a2 : a0,
  );
}

class ArcCommand extends CadCommand {
  ArcCommand(super.c);

  final _pts = <Offset>[];

  @override
  String get name => 'ARC';

  @override
  String get prompt => switch (_pts.length) {
    0 => s.promptArcStart,
    1 => s.promptArcSecond,
    _ => s.promptArcEnd,
  };

  @override
  Offset? get base => _pts.isEmpty ? null : _pts.last;

  @override
  void point(Offset p) {
    if (_pts.length < 2) {
      _pts.add(p);
      return;
    }
    final arc = arcThrough(c.newProps, _pts[0], _pts[1], p);
    if (arc == null) return;
    c.addEntities([arc], label: s.commandArc);
    finish();
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    if (_pts.length == 1) {
      return [CadLine(c.newProps, start: _v(_pts[0]), end: _v(cursor))];
    }
    if (_pts.length == 2) {
      final arc = arcThrough(c.newProps, _pts[0], _pts[1], cursor);
      return arc == null ? const [] : [arc];
    }
    return const [];
  }
}

class RectangleCommand extends CadCommand {
  RectangleCommand(super.c);

  Offset? _a;

  @override
  String get name => 'RECTANG';

  @override
  String get prompt => _a == null ? s.promptFirstCorner : s.promptOtherCorner;

  @override
  Offset? get base => _a;

  CadPolyline _make(Offset a, Offset b) => CadPolyline(
    c.newProps,
    vertices: [
      CadPolylineVertex(a.dx, a.dy),
      CadPolylineVertex(b.dx, a.dy),
      CadPolylineVertex(b.dx, b.dy),
      CadPolylineVertex(a.dx, b.dy),
    ],
    closed: true,
  );

  @override
  void point(Offset p) {
    final a = _a;
    if (a == null) {
      _a = p;
    } else if (p.dx != a.dx && p.dy != a.dy) {
      c.addEntities([_make(a, p)], label: s.commandRectangle);
      finish();
    }
  }

  @override
  bool value(double v) => false;

  @override
  List<CadEntity> preview(Offset cursor) =>
      _a == null ? const [] : [_make(_a!, cursor)];

  @override
  String? readout(Offset cursor) {
    final a = _a;
    if (a == null) return null;
    return '${c.formatLength((cursor.dx - a.dx).abs())} × '
        '${c.formatLength((cursor.dy - a.dy).abs())}';
  }
}

/// ELLIPSE by the ends of one axis, or its centre and one end, and the
/// distance from the centre to the other axis.
class EllipseCommand extends CadCommand {
  EllipseCommand(super.c);

  bool _byCenter = false;
  Offset? _first, _center, _axisEnd;

  @override
  String get name => 'ELLIPSE';

  @override
  String get prompt => _axisEnd != null
      ? s.promptEllipseOther
      : _first == null
      ? (_byCenter ? s.promptEllipseCenter : s.promptEllipseAxisStart)
      : (_byCenter ? s.promptEllipseAxisStart : s.promptEllipseAxisEnd);

  @override
  List<String> get keywords =>
      _first == null && !_byCenter ? const ['Center'] : const [];

  @override
  Offset? get base => _center ?? _first;

  @override
  bool keyword(String k) {
    if (k != 'C' || _first != null) return false;
    return _byCenter = true;
  }

  @override
  void point(Offset p) {
    final first = _first;
    if (first == null) {
      _first = p;
    } else if (_axisEnd == null) {
      if (p == first) return;
      _center = _byCenter ? first : (first + p) / 2;
      _axisEnd = p;
    } else {
      _make((p - _center!).distance);
    }
  }

  @override
  bool value(double v) {
    if (_axisEnd == null) return super.value(v);
    if (v <= 0) return false;
    _make(v);
    return true;
  }

  CadEllipse? _ellipse(double other) =>
      ellipseFrom(c.newProps, _v(_center!), _v(_axisEnd!), other);

  void _make(double other) {
    final e = _ellipse(other);
    if (e == null) return;
    c.addEntities([e], label: s.entityEllipse);
    finish();
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final from = base;
    if (from == null) return const [];
    return [
      if (_axisEnd != null) ?_ellipse((cursor - from).distance),
      CadLine(c.newProps, start: _v(from), end: _v(cursor)),
    ];
  }
}

/// POLYGON: a number of sides, then a centre and radius (inside or
/// around the circle) or one edge.
class PolygonCommand extends CadCommand {
  PolygonCommand(super.c);

  static const maxSides = 1024;

  int? _sides;
  bool _byEdge = false;
  bool? _circumscribed;
  Offset? _at;

  @override
  String get name => 'POLYGON';

  @override
  String get prompt => _sides == null
      ? s.promptPolygonSides('${c.polygonSides}')
      : _byEdge
      ? (_at == null ? s.promptPolygonEdgeStart : s.promptPolygonEdgeEnd)
      : _at == null
      ? s.promptPolygonCenter
      : _circumscribed == null
      ? s.promptPolygonFit
      : s.promptRadius;

  @override
  List<String> get keywords => _sides == null || _byEdge
      ? const []
      : _at == null
      ? const ['Edge']
      : _circumscribed == null
      ? const ['Inscribed', 'Circumscribed']
      : const [];

  bool get _wantsRadius => !_byEdge && _circumscribed != null;

  @override
  Offset? get base => _byEdge || _wantsRadius ? _at : null;

  @override
  bool keyword(String k) {
    if (_sides == null || _byEdge) return false;
    if (_at == null) {
      if (k != 'E') return false;
      return _byEdge = true;
    }
    if (_circumscribed != null || (k != 'I' && k != 'C')) return false;
    _circumscribed = k == 'C';
    return true;
  }

  @override
  bool value(double v) {
    if (_sides == null) {
      final n = v.round();
      if (n < 3 || n > maxSides) return false;
      _sides = c.polygonSides = n;
      return true;
    }
    if (!_wantsRadius) return super.value(v);
    if (v <= 0) return false;
    // A typed radius stands the polygon on a level side.
    final a = -math.pi / 2 + (_circumscribed! ? 0 : math.pi / _sides!);
    point(_at! + Offset(math.cos(a), math.sin(a)) * v);
    return true;
  }

  @override
  void enter() {
    if (_sides == null) {
      _sides = c.polygonSides;
    } else if (!_byEdge && _at != null && _circumscribed == null) {
      _circumscribed = false;
    } else {
      finish();
    }
  }

  CadPolyline? _polygon(Offset p) {
    final at = _at!;
    if (p == at) return null;
    return _byEdge
        ? polygonOnEdge(c.newProps, _sides!, at.dx, at.dy, p.dx, p.dy)
        : polygonAround(
            c.newProps,
            _sides!,
            at.dx,
            at.dy,
            p.dx,
            p.dy,
            circumscribed: _circumscribed!,
          );
  }

  @override
  void point(Offset p) {
    if (_sides == null) return;
    if (_at == null) {
      _at = p;
    } else if (_byEdge || _wantsRadius) {
      final made = _polygon(p);
      if (made == null) return;
      c.addEntities([made], label: s.commandPolygon);
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) =>
      base == null ? const [] : [?_polygon(cursor)];
}

class PointCommand extends CadCommand {
  PointCommand(super.c);

  @override
  String get name => 'POINT';

  @override
  String get prompt => s.promptPoint;

  @override
  void point(Offset p) => c.addEntities([
    CadPoint(c.newProps, position: _v(p)),
  ], label: s.commandPoint);
}

class TextCommand extends CadCommand {
  TextCommand(super.c);

  Offset? _at;
  double? _height;
  double? _rotation;

  @override
  String get name => 'TEXT';

  @override
  String get prompt => _at == null
      ? s.promptTextStart
      : _height == null
      ? s.promptTextHeight(c.formatLength(c.textHeight))
      : _rotation == null
      ? s.promptTextRotation
      : s.promptEnterText;

  @override
  Offset? get base => _at != null && _rotation == null ? _at : null;

  @override
  bool get acceptsText => _rotation != null;

  @override
  void point(Offset p) {
    final at = _at;
    if (at == null) {
      _at = p;
    } else if (_height == null) {
      final h = (p - at).distance;
      if (h > 0) _height = c.textHeight = h;
    } else {
      _rotation ??= math.atan2(p.dy - at.dy, p.dx - at.dx);
    }
  }

  @override
  bool value(double v) {
    if (_at == null) return false;
    if (_height == null) {
      if (v <= 0) return false;
      _height = c.textHeight = v;
      return true;
    }
    if (_rotation == null) {
      _rotation = v * math.pi / 180;
      return true;
    }
    return false;
  }

  @override
  void text(String t) {
    if (t.isEmpty) {
      finish();
      return;
    }
    c.addEntities([
      CadText(
        c.newProps,
        text: t,
        position: _v(_at!),
        height: _height!,
        rotation: _rotation!,
      ),
    ], label: s.commandText);
    // Like DTEXT: the next line goes below.
    final down = Offset(
      math.sin(_rotation!) * _height! * 1.67,
      -math.cos(_rotation!) * _height! * 1.67,
    );
    _at = _at! + down;
  }

  @override
  void enter() {
    if (_at != null && _height == null) {
      _height = c.textHeight;
    } else if (_height != null && _rotation == null) {
      _rotation = 0;
    } else {
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final at = _at;
    if (at == null) return const [];
    return [
      CadText(
        c.newProps,
        text: s.commandText,
        position: _v(at),
        height: _height ?? c.textHeight,
        rotation: _rotation ?? 0,
      ),
    ];
  }
}

/// MTEXT: a box for the text to wrap in, then its lines. Enter on an
/// empty line places it.
class MTextCommand extends CadCommand {
  MTextCommand(super.c);

  Offset? _corner;
  bool _askHeight = false;
  (Offset, double)? _box;
  final _lines = <String>[];

  @override
  String get name => 'MTEXT';

  @override
  String get prompt => _askHeight
      ? s.promptTextHeight(c.formatLength(c.textHeight))
      : _corner == null
      ? s.promptFirstCorner
      : _box == null
      ? s.promptMtextCorner
      : _lines.isEmpty
      ? s.promptEnterText
      : s.promptMtextNext;

  @override
  List<String> get keywords => _corner != null && _box == null && !_askHeight
      ? const ['Height']
      : const [];

  @override
  Offset? get base => _box == null ? _corner : null;

  @override
  bool get acceptsText => _box != null;

  @override
  bool keyword(String k) {
    if (k != 'H' || keywords.isEmpty) return false;
    return _askHeight = true;
  }

  /// The top left of the box and its width.
  (Offset, double) _boxTo(Offset p) {
    final a = _corner!;
    return (
      Offset(math.min(a.dx, p.dx), math.max(a.dy, p.dy)),
      (p.dx - a.dx).abs(),
    );
  }

  @override
  void point(Offset p) {
    final a = _corner;
    if (a == null) {
      _corner = p;
    } else if (_askHeight) {
      final h = (p - a).distance;
      if (h > 0) value(h);
    } else if (_box == null && p.dx != a.dx) {
      _box = _boxTo(p);
    }
  }

  @override
  bool value(double v) {
    final a = _corner;
    if (a == null) return false;
    if (_askHeight) {
      if (v <= 0) return false;
      c.textHeight = v;
      _askHeight = false;
      return true;
    }
    // A width to wrap at; 0 doesn't wrap.
    if (v < 0) return false;
    _box = (a, v);
    return true;
  }

  @override
  void enter() {
    if (_askHeight) {
      _askHeight = false;
    } else {
      finish();
    }
  }

  @override
  void text(String t) {
    if (t.isNotEmpty) {
      _lines.add(t);
      return;
    }
    if (_lines.isNotEmpty) {
      c.addEntities([_make(_box!, _lines)], label: s.entityMText);
    }
    finish();
  }

  CadMText _make((Offset, double) box, List<String> lines) => CadMText(
    c.newProps,
    text: escapeMText(lines.join('\n')),
    position: _v(box.$1),
    height: c.textHeight,
    width: box.$2,
  );

  @override
  List<CadEntity> preview(Offset cursor) {
    final a = _corner;
    if (a == null) return const [];
    final box = _box;
    if (box != null) {
      return [
        _make(box, _lines.isEmpty ? [s.entityMText] : _lines),
      ];
    }
    if (_askHeight) return const [];
    return [
      CadPolyline(
        c.newProps,
        vertices: [
          CadPolylineVertex(a.dx, a.dy),
          CadPolylineVertex(cursor.dx, a.dy),
          CadPolylineVertex(cursor.dx, cursor.dy),
          CadPolylineVertex(a.dx, cursor.dy),
        ],
        closed: true,
      ),
      _make(_boxTo(cursor), [s.entityMText]),
    ];
  }

  @override
  String? readout(Offset cursor) => _askHeight ? super.readout(cursor) : null;
}

// --- modifying ---

/// A command that works on a selection: uses the current one, or asks
/// for objects first (Enter accepts them).
abstract class _SelectionCommand extends CadCommand {
  _SelectionCommand(super.c) : _selecting = c.selection.isEmpty;

  bool _selecting;

  @override
  bool get selecting => _selecting;

  String get selectedPrompt;

  @override
  String get prompt =>
      _selecting ? c.selectionPrompt ?? s.promptSelectObjects : selectedPrompt;

  /// Called once the selection is settled.
  void begin() {}

  void _begin() {
    c.rememberSelection();
    begin();
  }

  @override
  void started() {
    if (!_selecting) _begin();
  }

  @override
  void enter() {
    if (_selecting) {
      if (c.selection.isEmpty) {
        finish();
      } else {
        _selecting = false;
        _begin();
      }
    } else {
      finish();
    }
  }
}

class EraseCommand extends _SelectionCommand {
  EraseCommand(super.c);

  @override
  String get name => 'ERASE';

  @override
  String get selectedPrompt => '';

  @override
  void begin() {
    c.eraseSelection();
    finish();
  }
}

class MoveCommand extends _SelectionCommand {
  MoveCommand(super.c, {this.copy = false});

  final bool copy;
  Offset? _from;

  @override
  String get name => copy ? 'COPY' : 'MOVE';

  @override
  String get selectedPrompt => _from == null
      ? s.promptBasePoint
      : (copy ? s.promptSecondPointOrEnter : s.promptSecondPoint);

  @override
  Offset? get base => selecting ? null : _from;

  @override
  void point(Offset p) {
    final from = _from;
    if (from == null) {
      _from = p;
      return;
    }
    final m = CadTransforms.move(p.dx - from.dx, p.dy - from.dy);
    c.transformSelection(m, copy: copy, label: commandLabel(name, s));
    if (!copy) finish();
  }

  @override
  CadMatrix? previewMatrix(Offset cursor) => _from == null
      ? null
      : CadTransforms.move(cursor.dx - _from!.dx, cursor.dy - _from!.dy);

  @override
  List<CadEntity> preview(Offset cursor) => _from == null
      ? const []
      : [CadLine(c.newProps, start: _v(_from!), end: _v(cursor))];
}

class RotateCommand extends _SelectionCommand {
  RotateCommand(super.c);

  Offset? _base;

  @override
  String get name => 'ROTATE';

  @override
  String get selectedPrompt =>
      _base == null ? s.promptBasePoint : s.promptRotationAngle;

  @override
  Offset? get base => selecting ? null : _base;

  double _angle(Offset p) => math.atan2(p.dy - _base!.dy, p.dx - _base!.dx);

  @override
  void point(Offset p) {
    if (_base == null) {
      _base = p;
      return;
    }
    _rotate(_angle(p));
  }

  void _rotate(double a) {
    c.transformSelection(
      CadTransforms.rotate(_base!.dx, _base!.dy, a),
      label: s.commandRotate,
    );
    finish();
  }

  @override
  bool value(double v) {
    if (_base == null) return false;
    _rotate(v * math.pi / 180);
    return true;
  }

  @override
  CadMatrix? previewMatrix(Offset cursor) => _base == null
      ? null
      : CadTransforms.rotate(_base!.dx, _base!.dy, _angle(cursor));

  @override
  List<CadEntity> preview(Offset cursor) => _base == null
      ? const []
      : [CadLine(c.newProps, start: _v(_base!), end: _v(cursor))];

  @override
  String? readout(Offset cursor) => _base == null
      ? null
      : '${(_angle(cursor) * 180 / math.pi).toStringAsFixed(1)}°';
}

class ScaleCommand extends _SelectionCommand {
  ScaleCommand(super.c);

  Offset? _base;

  @override
  String get name => 'SCALE';

  @override
  String get selectedPrompt =>
      _base == null ? s.promptBasePoint : s.promptScaleFactor;

  @override
  Offset? get base => selecting ? null : _base;

  /// Picking a point scales by its distance from the base point in
  /// drawing units, as AutoCAD does.
  double _factor(Offset p) => (p - _base!).distance;

  @override
  void point(Offset p) {
    if (_base == null) {
      _base = p;
      return;
    }
    _scale(_factor(p));
  }

  void _scale(double f) {
    if (f <= 0) return;
    c.transformSelection(
      CadTransforms.scale(_base!.dx, _base!.dy, f),
      label: s.commandScale,
    );
    finish();
  }

  @override
  bool value(double v) {
    if (_base == null) return false;
    _scale(v);
    return true;
  }

  @override
  CadMatrix? previewMatrix(Offset cursor) {
    if (_base == null) return null;
    final f = _factor(cursor);
    return f <= 0 ? null : CadTransforms.scale(_base!.dx, _base!.dy, f);
  }

  @override
  String? readout(Offset cursor) =>
      _base == null ? null : '× ${_factor(cursor).toStringAsPrecision(4)}';
}

class MirrorCommand extends _SelectionCommand {
  MirrorCommand(super.c);

  Offset? _a, _b;

  @override
  String get name => 'MIRROR';

  @override
  String get selectedPrompt => _a == null
      ? s.promptMirrorFirst
      : _b == null
      ? s.promptMirrorSecond
      : s.promptEraseSource;

  @override
  List<String> get keywords => _b == null ? const [] : const ['Yes', 'No'];

  @override
  Offset? get base => selecting ? null : (_b == null ? _a : null);

  @override
  void point(Offset p) {
    if (_a == null) {
      _a = p;
    } else if (_b == null && p != _a) {
      _b = p;
    }
  }

  void _apply(bool erase) {
    final m = CadTransforms.mirror(_a!.dx, _a!.dy, _b!.dx, _b!.dy);
    c.transformSelection(m, copy: !erase, label: s.commandMirror);
    finish();
  }

  @override
  bool keyword(String k) {
    if (_b == null) return false;
    if (k == 'Y' || k == 'N') {
      _apply(k == 'Y');
      return true;
    }
    return false;
  }

  @override
  void enter() {
    if (_b != null) {
      _apply(false);
    } else {
      super.enter();
    }
  }

  @override
  CadMatrix? previewMatrix(Offset cursor) {
    final a = _a;
    if (a == null) return null;
    final b = _b ?? cursor;
    if (b == a) return null;
    return CadTransforms.mirror(a.dx, a.dy, b.dx, b.dy);
  }

  @override
  List<CadEntity> preview(Offset cursor) => _a == null
      ? const []
      : [CadLine(c.newProps, start: _v(_a!), end: _v(_b ?? cursor))];
}

/// OFFSET: a distance, then pick an object and a side, repeatedly.
class OffsetCommand extends CadCommand {
  OffsetCommand(super.c);

  double? _distance;
  CadEntity? _source;

  @override
  String get name => 'OFFSET';

  @override
  String get prompt => _distance == null
      ? (c.offsetDistance == null
            ? s.promptOffsetDistance
            : s.promptOffsetDistanceDefault(c.formatLength(c.offsetDistance!)))
      : _source == null
      ? s.promptOffsetSelect
      : s.promptOffsetSide;

  @override
  bool get picksObjects => _distance != null && _source == null;

  @override
  bool value(double v) {
    if (_distance != null || v <= 0) return false;
    _distance = c.offsetDistance = v;
    return true;
  }

  @override
  void enter() {
    if (_distance == null && c.offsetDistance != null) {
      _distance = c.offsetDistance;
    } else {
      finish();
    }
  }

  @override
  void point(Offset p) {
    final d = _distance;
    if (d == null) return;
    final src = _source;
    if (src == null) {
      final e = c.entityAt(p);
      if (e != null && offsetEntity(e, d, p.dx, p.dy) != null) {
        _source = e;
        c.select([e]);
      }
      return;
    }
    final made = offsetEntity(src, d, p.dx, p.dy)!;
    if (made.isEmpty) {
      c.note(s.noteOffsetNothing);
    } else {
      c.addEntities(made, label: s.commandOffset, select: false);
    }
    _source = null;
    c.clearSelection();
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final src = _source, d = _distance;
    if (src == null || d == null) return const [];
    return offsetEntity(src, d, cursor.dx, cursor.dy)!;
  }

  @override
  String? readout(Offset cursor) => null;
}

/// Parses typed coordinates: `x,y`, `@dx,dy`, `d<angle` and `@d<angle`
/// (angles in degrees). Relative forms are relative to [last], and `@`
/// alone is [last] itself. Returns null for anything else.
Offset? parsePoint(String s, Offset? last) {
  final t = s.replaceAll(' ', '');
  if (t == '@') return last;
  final rel = t.startsWith('@');
  final body = rel ? t.substring(1) : t;
  Offset? p;
  final comma = body.split(',');
  if (comma.length == 2) {
    final x = double.tryParse(comma[0]), y = double.tryParse(comma[1]);
    if (x != null && y != null) p = Offset(x, y);
  }
  final polar = body.split('<');
  if (p == null && polar.length == 2) {
    final d = double.tryParse(polar[0]), a = double.tryParse(polar[1]);
    if (d != null && a != null) {
      final r = a * math.pi / 180;
      p = Offset(d * math.cos(r), d * math.sin(r));
    }
  }
  if (p == null) return null;
  if (rel) return (last ?? Offset.zero) + p;
  return p;
}

/// TRIM and EXTEND in AutoCAD's quick mode: every visible object is a
/// cutting edge or boundary; click the part to trim or the end to extend.
class TrimCommand extends CadCommand {
  TrimCommand(super.c, {this.extend = false});

  final bool extend;

  @override
  String get name => extend ? 'EXTEND' : 'TRIM';

  @override
  String get prompt => extend ? s.promptExtendSelect : s.promptTrimSelect;

  @override
  bool get picksObjects => true;

  @override
  void point(Offset p) {
    final e = c.entityAt(p);
    if (e == null) return;
    if (extend) {
      final n = extendEntity(e, c.edgesFor(e, everywhere: true), p.dx, p.dy);
      if (n == null) {
        c.note(s.noteNoBoundary);
      } else {
        c.replaceEntity(e, n, label: s.commandExtend);
      }
      return;
    }
    final pieces = trimEntity(e, c.edgesFor(e), p.dx, p.dy);
    if (pieces == null) {
      c.note(s.noteNoCuttingEdge);
    } else {
      c.replaceWithPieces(e, pieces, label: s.commandTrim);
    }
  }
}

/// FILLET between two lines, arcs, circles or polyline segments, with a
/// radius (0 makes a sharp corner).
class FilletCommand extends CadCommand {
  FilletCommand(super.c);

  CadEntity? _first;
  Offset? _firstAt;
  bool _askRadius = false;

  @override
  String get name => 'FILLET';

  @override
  String get prompt => _askRadius
      ? s.promptFilletRadius(c.formatLength(c.filletRadius))
      : _first == null
      ? s.promptFilletFirst(c.formatLength(c.filletRadius))
      : s.promptFilletSecond;

  @override
  List<String> get keywords =>
      _first == null && !_askRadius ? const ['Radius'] : const [];

  @override
  bool get picksObjects => !_askRadius;

  @override
  bool keyword(String k) {
    if (k == 'R' && _first == null) {
      _askRadius = true;
      return true;
    }
    return false;
  }

  @override
  bool value(double v) {
    if (!_askRadius || v < 0) return false;
    c.filletRadius = v;
    _askRadius = false;
    return true;
  }

  @override
  void enter() {
    if (_askRadius) {
      _askRadius = false;
    } else {
      finish();
    }
  }

  @override
  void point(Offset p) {
    if (_askRadius) return;
    final e = c.entityAt(p);
    if (e == null) return;
    if (!canFillet(e)) {
      c.note(s.noteFilletUnsupported);
      return;
    }
    final first = _first;
    if (first == null) {
      _first = e;
      _firstAt = p;
      c.select([e]);
      return;
    }
    // Two segments of one polyline have a corner between them.
    if (identical(first, e) && e is! CadPolyline) return;
    final r = filletEntities(
      first,
      (_firstAt!.dx, _firstAt!.dy),
      e,
      (p.dx, p.dy),
      c.filletRadius,
    );
    if (r == null) {
      c.note(s.noteFilletFailed);
      return;
    }
    c.clearSelection();
    c.session.change(
      c.entities,
      label: s.commandFillet,
      replace: r.replace,
      remove: r.remove,
      add: r.add,
    );
    finish();
  }
}

/// CHAMFER between two lines, with a distance along each (0 and 0 make a
/// sharp corner).
class ChamferCommand extends CadCommand {
  ChamferCommand(super.c);

  CadLine? _first;
  Offset? _firstAt;

  /// Which distance is being asked for (1 or 2), or 0.
  int _asking = 0;

  @override
  String get name => 'CHAMFER';

  @override
  String get prompt => switch (_asking) {
    1 => s.promptChamferDistance1(c.formatLength(c.chamferDistances.$1)),
    2 => s.promptChamferDistance2(c.formatLength(c.chamferDistances.$2)),
    _ =>
      _first == null
          ? s.promptChamferFirst(
              c.formatLength(c.chamferDistances.$1),
              c.formatLength(c.chamferDistances.$2),
            )
          : s.promptChamferSecond,
  };

  @override
  List<String> get keywords =>
      _first == null && _asking == 0 ? const ['Distance'] : const [];

  @override
  bool get picksObjects => _asking == 0;

  @override
  bool keyword(String k) {
    if (k != 'D' || keywords.isEmpty) return false;
    _asking = 1;
    return true;
  }

  @override
  bool value(double v) {
    if (_asking == 0 || v < 0) return false;
    if (_asking == 1) {
      // The second distance defaults to the first.
      c.chamferDistances = (v, v);
      _asking = 2;
    } else {
      c.chamferDistances = (c.chamferDistances.$1, v);
      _asking = 0;
    }
    return true;
  }

  @override
  void enter() {
    if (_asking == 0) {
      finish();
    } else {
      _asking = _asking == 1 ? 2 : 0;
    }
  }

  @override
  void point(Offset p) {
    if (_asking != 0) return;
    final e = c.entityAt(p);
    if (e is! CadLine) {
      if (e != null) c.note(s.noteChamferLinesOnly);
      return;
    }
    final first = _first;
    if (first == null) {
      _first = e;
      _firstAt = p;
      c.select([e]);
      return;
    }
    if (identical(first, e)) return;
    final (d1, d2) = c.chamferDistances;
    final r = chamferLines(
      first,
      (_firstAt!.dx, _firstAt!.dy),
      e,
      (p.dx, p.dy),
      d1,
      d2,
    );
    if (r == null) {
      c.note(s.noteChamferFailed);
      return;
    }
    final (a, b, edge) = r;
    c.clearSelection();
    c.session.change(
      c.entities,
      label: s.commandChamfer,
      replace: {first: a, e: b},
      add: [?edge],
    );
    finish();
  }
}

/// BREAK: takes out the part of an object between two points. The pick is
/// the first point unless First gives another; the same point twice
/// splits the object there.
class BreakCommand extends CadCommand {
  BreakCommand(super.c);

  CadEntity? _source;
  Offset? _from;

  @override
  String get name => 'BREAK';

  @override
  String get prompt => _source == null
      ? s.promptBreakSelect
      : _from == null
      ? s.promptBreakFirst
      : s.promptBreakSecond;

  @override
  List<String> get keywords =>
      _source != null && _from != null ? const ['First'] : const [];

  @override
  bool get picksObjects => _source == null;

  @override
  Offset? get base => _from;

  @override
  bool keyword(String k) {
    if (k != 'F' || keywords.isEmpty) return false;
    _from = null;
    return true;
  }

  List<CadEntity>? _pieces(Offset to) =>
      breakEntity(_source!, (_from!.dx, _from!.dy), (to.dx, to.dy));

  @override
  void point(Offset p) {
    final src = _source;
    if (src == null) {
      final e = c.entityAt(p);
      if (e == null) return;
      if (!canBreak(e)) {
        c.note(s.noteBreakUnsupported);
        return;
      }
      _source = e;
      _from = p;
      c.select([e]);
    } else if (_from == null) {
      _from = p;
    } else {
      final pieces = _pieces(p);
      if (pieces == null) {
        c.note(s.noteBreakFailed);
        return;
      }
      c.clearSelection();
      c.replaceWithPieces(src, pieces, label: s.commandBreak);
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) =>
      _source == null || _from == null ? const [] : _pieces(cursor) ?? const [];

  @override
  String? readout(Offset cursor) => null;
}

class ExplodeCommand extends _SelectionCommand {
  ExplodeCommand(super.c);

  @override
  String get name => 'EXPLODE';

  @override
  String get selectedPrompt => '';

  @override
  void begin() {
    final changes = <CadEntity, List<CadEntity>>{};
    for (final e in c.selection) {
      final parts = explodeEntity(e, c.drawing);
      if (parts != null && parts.isNotEmpty) changes[e] = parts;
    }
    if (changes.isEmpty) {
      c.note(s.noteNothingExplodes);
    } else {
      c.explode(changes);
      if (changes.length < c.selection.length) {
        c.note(s.noteNotExploded(c.selection.length - changes.length));
      }
    }
    finish();
  }
}

/// Rectangular ARRAY: rows, columns and their spacing.
class ArrayCommand extends _SelectionCommand {
  ArrayCommand(super.c);

  int? _rows, _cols;
  double? _rowGap;

  @override
  String get name => 'ARRAY';

  @override
  String get selectedPrompt => _rows == null
      ? s.promptArrayRows
      : _cols == null
      ? s.promptArrayColumns
      : _rowGap == null
      ? s.promptArrayRowGap
      : s.promptArrayColumnGap;

  double get _size {
    final b = c.pickIndex.boundsOfAll(c.selection);
    return b.isEmpty ? 1 : math.max(b.width, b.height) * 1.5;
  }

  @override
  bool value(double v) {
    if (selecting) return false;
    if (_rows == null) {
      if (v < 1) return false;
      _rows = v.round();
    } else if (_cols == null) {
      if (v < 1) return false;
      _cols = v.round();
    } else if (_rowGap == null) {
      _rowGap = v;
    } else {
      _make(v);
    }
    return true;
  }

  @override
  void enter() {
    if (selecting) return super.enter();
    if (_rows == null) {
      _rows = 1;
    } else if (_cols == null) {
      _cols = 4;
    } else if (_rowGap == null) {
      _rowGap = _size;
    } else {
      _make(_size);
    }
  }

  void _make(double colGap) {
    final copies = rectangularArray(
      c.selection,
      _rows!,
      _cols!,
      colGap,
      _rowGap!,
    );
    c.addEntities(copies, label: s.commandArray);
    finish();
  }
}

/// ARRAYPOLAR: copies round a centre point.
class PolarArrayCommand extends _SelectionCommand {
  PolarArrayCommand(super.c);

  Offset? _center;
  int? _count;

  @override
  String get name => 'ARRAYPOLAR';

  @override
  String get selectedPrompt => _center == null
      ? s.promptPolarCenter
      : _count == null
      ? s.promptPolarCount
      : s.promptPolarAngle;

  @override
  Offset? get base => selecting ? null : _center;

  @override
  void point(Offset p) {
    _center ??= p;
  }

  @override
  bool value(double v) {
    if (_center == null) return false;
    if (_count == null) {
      if (v < 2) return false;
      _count = v.round();
      return true;
    }
    _make(v * math.pi / 180);
    return true;
  }

  @override
  void enter() {
    if (selecting) return super.enter();
    if (_center == null) return;
    if (_count == null) {
      _count = 6;
    } else {
      _make(2 * math.pi);
    }
  }

  void _make(double fill) {
    final copies = polarArray(
      c.selection,
      _center!.dx,
      _center!.dy,
      _count!,
      fill,
    );
    c.addEntities(copies, label: s.commandArray);
    finish();
  }
}

/// DIMLINEAR and DIMALIGNED: two extension line origins, then where the
/// dimension line goes. A linear dimension is horizontal or vertical
/// depending on which side of the points the line is placed.
class DimensionCommand extends CadCommand {
  DimensionCommand(super.c, {this.aligned = false});

  final bool aligned;
  Offset? _p1, _p2;

  @override
  String get name => aligned ? 'DIMALIGNED' : 'DIMLINEAR';

  @override
  String get prompt => _p1 == null
      ? s.promptDimFirst
      : _p2 == null
      ? s.promptDimSecond
      : s.promptDimLocation;

  @override
  Offset? get base => _p2 ?? _p1;

  double _direction(Offset at) {
    final a = _p1!, b = _p2!;
    if (aligned) return math.atan2(b.dy - a.dy, b.dx - a.dx);
    final inX = at.dx >= math.min(a.dx, b.dx) && at.dx <= math.max(a.dx, b.dx);
    final inY = at.dy >= math.min(a.dy, b.dy) && at.dy <= math.max(a.dy, b.dy);
    if (inX && !inY) return 0;
    if (inY && !inX) return math.pi / 2;
    return (b.dx - a.dx).abs() >= (b.dy - a.dy).abs() ? 0 : math.pi / 2;
  }

  List<CadEntity> _geometry(Offset at) => linearDimensionGeometry(
    c.newProps,
    p1: _v(_p1!),
    p2: _v(_p2!),
    at: _v(at),
    direction: _direction(at),
    textHeight: c.textHeight,
  );

  @override
  void point(Offset p) {
    if (_p1 == null) {
      _p1 = p;
    } else if (_p2 == null) {
      if (p != _p1) _p2 = p;
    } else {
      c.addDimension(_geometry(p));
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    if (_p1 == null) return const [];
    if (_p2 == null) {
      return [CadLine(c.newProps, start: _v(_p1!), end: _v(cursor))];
    }
    return _geometry(cursor);
  }

  @override
  String? readout(Offset cursor) => null;
}

/// HATCH: fills the selected closed polylines and circles with the
/// current pattern (Solid, Lines or Cross; typed at any point).
class HatchCommand extends _SelectionCommand {
  // Always asks (keeping any current selection), so the pattern can be
  // chosen first; Enter hatches.
  HatchCommand(super.c) {
    _selecting = true;
  }

  @override
  String get name => 'HATCH';

  @override
  String get prompt => _selecting
      ? c.selectionPrompt ??
            s.promptHatchSelect(hatchPatternLabel(c.hatchPattern, s))
      : selectedPrompt;

  @override
  String get selectedPrompt => '';

  @override
  List<String> get keywords => const ['Solid', 'Lines', 'Cross'];

  @override
  bool keyword(String k) {
    c.hatchPattern = switch (k) {
      'S' => CadHatchPattern.solid,
      'L' => CadHatchPattern.lines,
      'C' => CadHatchPattern.cross,
      _ => c.hatchPattern,
    };
    return const {'S', 'L', 'C'}.contains(k);
  }

  @override
  void begin() {
    final made = <CadEntity>[];
    for (final e in c.selection) {
      final loop = hatchLoopOf(e);
      if (loop == null) continue;
      made.add(hatchFor(c.newProps, loop, c.hatchPattern, c.textHeight));
    }
    if (made.isEmpty) {
      c.note(s.noteHatchNeedsClosed);
    } else {
      c.clearSelection();
      c.addEntities(made, label: s.commandHatch);
    }
    finish();
  }
}

/// STRETCH: a crossing window (two corners), then a base point and a
/// second point. Points inside the window move; objects wholly inside
/// move.
class StretchCommand extends CadCommand {
  StretchCommand(super.c);

  Offset? _a, _b, _from;

  @override
  String get name => 'STRETCH';

  @override
  String get prompt => _a == null
      ? s.promptStretchFirst
      : _b == null
      ? s.promptStretchOpposite
      : _from == null
      ? s.promptBasePoint
      : s.promptSecondPoint;

  @override
  Offset? get base => _b == null ? null : _from;

  @override
  bool get picksObjects => _b == null;

  List<CadEntity> get _targets => c.entitiesInBox(_a!, _b!, crossing: true);

  @override
  void point(Offset p) {
    if (_a == null) {
      _a = p;
    } else if (_b == null) {
      _b = p;
      c.select(_targets);
      c.rememberSelection();
    } else if (_from == null) {
      _from = p;
    } else {
      final d = p - _from!;
      final changes = <CadEntity, CadEntity>{};
      for (final e in _targets) {
        final n = stretchEntity(e, _a!.dx, _a!.dy, _b!.dx, _b!.dy, d.dx, d.dy);
        if (n != null) changes[e] = n;
      }
      c.replaceEntities(changes, label: s.commandStretch);
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final a = _a;
    if (a == null) return const [];
    if (_b == null) {
      return [
        CadPolyline(
          c.newProps,
          vertices: [
            CadPolylineVertex(a.dx, a.dy),
            CadPolylineVertex(cursor.dx, a.dy),
            CadPolylineVertex(cursor.dx, cursor.dy),
            CadPolylineVertex(a.dx, cursor.dy),
          ],
          closed: true,
        ),
      ];
    }
    final from = _from;
    if (from == null) return const [];
    final d = cursor - from;
    return [
      for (final e in _targets)
        ?stretchEntity(e, a.dx, a.dy, _b!.dx, _b!.dy, d.dx, d.dy),
    ];
  }
}

/// Editing by a grip that was clicked: the next point is where it goes.
/// Base measures from another point, and Copy leaves the object and adds
/// changed copies until Enter.
class GripCommand extends CadCommand {
  GripCommand(super.c, this.entity, this.grip) : _base = Offset(grip.x, grip.y);

  final CadEntity entity;
  final CadGrip grip;

  Offset _base;
  bool _askBase = false;
  bool _copy = false;
  int _copies = 0;

  /// Whether nothing has been done with the grip yet.
  bool get untouched => !_askBase && !_copy && _base == _at;

  Offset get _at => Offset(grip.x, grip.y);

  @override
  String get name => 'GRIP_STRETCH';

  @override
  String get prompt => _askBase ? s.promptBasePoint : s.promptStretchPoint;

  @override
  List<String> get keywords => _askBase
      ? const []
      : ['Base', if (!_copy) 'Copy', if (_copies > 0) 'Undo', 'eXit'];

  @override
  Offset? get base => _askBase ? null : _base;

  CadEntity _moved(Offset p) {
    final to = _at + (p - _base);
    return moveGrip(entity, grip, to.dx, to.dy);
  }

  void _apply(CadEntity e) {
    if (_copy) {
      c.addEntities([e], label: s.commandCopy);
      _copies++;
    } else {
      c.replaceEntity(entity, e, label: s.undoGripEdit);
      finish();
    }
  }

  @override
  void point(Offset p) {
    if (_askBase) {
      _base = p;
      _askBase = false;
    } else if (p != _base) {
      _apply(_moved(p));
    } else if (!_copy) {
      finish();
    }
  }

  /// The centre of the circle or arc whose radius the grip changes.
  Offset? get _center {
    if (grip.kind != CadGripKind.radius) return null;
    final g = gripsOf(entity).first;
    return Offset(g.x, g.y);
  }

  /// A number is the new radius where the grip changes one, else how far to
  /// go towards the cursor.
  @override
  bool value(double v) {
    final center = _center;
    if (_askBase || center == null) return super.value(v);
    final d = _at - center;
    if (v <= 0 || d.distance == 0) return false;
    final to = center + d / d.distance * v;
    _apply(moveGrip(entity, grip, to.dx, to.dy));
    return true;
  }

  @override
  bool keyword(String k) {
    if (_askBase) return false;
    switch (k) {
      case 'B':
        _askBase = true;
      case 'C':
        _copy = true;
      case 'U' when _copies > 0:
        // Keeps the command, which controller.undo() would cancel.
        c.session.undo();
        _copies--;
      case 'X':
        finish();
      default:
        return false;
    }
    return true;
  }

  @override
  List<CadEntity> preview(Offset cursor) => _askBase
      ? const []
      : [
          _moved(cursor),
          CadLine(c.newProps, start: _v(_base), end: _v(cursor)),
        ];

  @override
  String? readout(Offset cursor) {
    final center = _center;
    if (_askBase || center == null) return super.readout(cursor);
    return 'R ${c.formatLength((_at + (cursor - _base) - center).distance)}';
  }
}

/// MATCHPROP: pick a source object, then objects to give its layer,
/// colour, linetype and lineweight.
class MatchPropCommand extends CadCommand {
  MatchPropCommand(super.c);

  CadEntityProps? _source;

  @override
  String get name => 'MATCHPROP';

  @override
  String get prompt =>
      _source == null ? s.promptMatchSource : s.promptMatchDestination;

  @override
  bool get picksObjects => true;

  @override
  void point(Offset p) {
    final e = c.entityAt(p);
    if (e == null) return;
    final src = _source;
    if (src == null) {
      _source = e.props;
      return;
    }
    c.replaceEntity(
      e,
      withProps(
        e,
        e.props.copyWith(
          layer: src.layer,
          color: src.color,
          linetype: src.linetype,
          linetypeScale: src.linetypeScale,
          lineweight: src.lineweight,
        ),
      ),
      label: s.commandMatchProperties,
    );
  }
}

/// JOIN: connected lines, arcs and open polylines become one polyline.
class JoinCommand extends _SelectionCommand {
  JoinCommand(super.c);

  @override
  String get name => 'JOIN';

  @override
  String get selectedPrompt => '';

  @override
  void begin() {
    final selected = c.selection.length;
    final r = joinEntities(c.selection);
    if (r == null) {
      c.note(s.noteNothingJoins);
    } else {
      final (pl, used) = r;
      c.clearSelection();
      c.session.change(
        c.entities,
        replace: {used.first: pl},
        remove: used.skip(1),
        label: s.commandJoin,
      );
      c.select([pl]);
      if (used.length < selected) {
        c.note(s.noteJoined(used.length));
      }
    }
    finish();
  }
}

/// AREA: corner points, or closed objects with the Object option. Each
/// result goes in the history and stays by the cursor, and the next area
/// can follow; Enter ends.
class AreaCommand extends CadCommand {
  AreaCommand(super.c);

  final _pts = <Offset>[];
  bool _object = false;

  /// Objects measured, each counted once in the total.
  final _measured = Map<CadEntity, double>.identity();

  /// What the last result says, and its outline.
  String? _result;
  List<CadEntity> _shape = const [];

  @override
  String get name => 'AREA';

  @override
  String get prompt => _object
      ? s.promptAreaObject
      : _pts.isEmpty
      ? s.promptFirstPoint
      : s.promptNextPoint;

  @override
  String? get result => _result;

  @override
  List<String> get keywords => [
    if (_pts.length >= 3) 'Close',
    if (_pts.isNotEmpty) 'Undo' else if (!_object) 'Object',
  ];

  @override
  Offset? get base => _pts.isEmpty ? null : _pts.last;

  @override
  bool get picksObjects => _object;

  @override
  void point(Offset p) {
    if (!_object) {
      _result = null;
      _shape = const [];
      _pts.add(p);
      return;
    }
    final e = c.visibleEntityAt(p);
    if (e == null) return;
    final a = areaOf(e);
    if (a == null) {
      _shape = const [];
      c.note(_result = s.noteAreaNotClosed);
      return;
    }
    _measured[e] = a.area;
    _shape = [e];
    _report(a);
    if (_measured.length > 1) {
      final total = s.noteAreaTotal(
        c.formatArea(_measured.values.reduce((a, b) => a + b)),
      );
      _result = '$_result\n$total';
      c.note(total);
    }
  }

  void _report(CadArea a) => c.note(
    _result = s.noteArea(
      c.formatArea(a.area),
      c.formatMeasurement(a.perimeter),
    ),
  );

  static CadArea _areaOf(List<Offset> pts) =>
      polygonArea([for (final p in pts) (p.dx, p.dy)]);

  CadPolyline _outline(List<Offset> pts) => CadPolyline(
    c.newProps,
    vertices: [for (final p in pts) CadPolylineVertex(p.dx, p.dy)],
    closed: true,
  );

  void _close() {
    _shape = [_outline(_pts)];
    _report(_areaOf(_pts));
    _pts.clear();
  }

  @override
  bool keyword(String k) {
    if (k == 'O' && _pts.isEmpty && !_object) {
      _object = true;
      _result = null;
      _shape = const [];
      return true;
    }
    if (k == 'C' && _pts.length >= 3) {
      _close();
      return true;
    }
    if (k == 'U' && _pts.isNotEmpty) {
      _pts.removeLast();
      return true;
    }
    return false;
  }

  @override
  void enter() => _pts.length >= 3 ? _close() : finish();

  @override
  List<CadEntity> preview(Offset cursor) => _pts.isEmpty
      ? _shape
      : [
          _outline([..._pts, cursor]),
        ];

  @override
  String? readout(Offset cursor) => _pts.length < 2
      ? super.readout(cursor)
      : c.formatArea(_areaOf([..._pts, cursor]).area);
}
