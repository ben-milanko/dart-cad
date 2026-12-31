import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';

/// Numbers for the objects of drawings, so that an agent can name them.
///
/// Objects are swapped for others when they are edited. A number stays with
/// the object through that, and through undo and redo.
class AgentObjects {
  final _numbers = Expando<int>('agent object');
  final _watched = Expando<bool>('watched session');
  int _last = 0;

  /// Follows the edits of [session] from now on.
  void watch(CadEditSession session) {
    if (_watched[session] ?? false) return;
    _watched[session] = true;
    session.addListener(() {
      session.lastSwaps.forEach(_follow);
      session.lastLayerChange?.replaced.forEach((old, next) {
        if (_numbers[old] case final id?) _numbers[next] = id;
      });
    });
  }

  void _follow(CadEditChange change) {
    final old = Map<CadEntity, int>.identity();
    for (final e in change.removed) {
      if (_numbers[e] case final n?) old[originalEntity(e)] = n;
    }
    for (final e in change.added) {
      if (_numbers[e] != null) continue;
      // Of the pieces of one object the first keeps its number.
      if (old.remove(originalEntity(e)) case final n?) _numbers[e] = n;
    }
  }

  int of(CadEntity e) => _numbers[e] ??= ++_last;

  /// The objects of [entities] by number.
  Map<int, CadEntity> index(Iterable<CadEntity> entities) => {
    for (final e in entities) of(e): e,
  };
}

/// Long lists are cut to this, with their full length given beside them.
const _mostPoints = 100;

num _n(double v) {
  if (!v.isFinite) return 0;
  final r = double.parse(v.toStringAsFixed(6));
  return r == r.roundToDouble() && r.abs() < 1e15 ? r.round() : r;
}

List<num> _p(CadVec3 v) => [_n(v.x), _n(v.y), if (v.z != 0) _n(v.z)];

num _deg(double radians) => _n(radians * 180 / math.pi);

Map<String, Object?> _points(Iterable<CadVec3> points) => {
  'points': [for (final p in points.take(_mostPoints)) _p(p)],
  if (points.length > _mostPoints) 'point_count': points.length,
};

/// The name of the kind of object [e] is, the same in every language.
String kindOf(CadEntity e) => switch (e) {
  CadLine() => 'line',
  CadPoint() => 'point',
  CadCircle() => 'circle',
  CadArc() => 'arc',
  CadEllipse() => 'ellipse',
  CadPolyline() => 'polyline',
  CadSolid() => 'solid_fill',
  CadFace() => 'face',
  CadSpline() => 'spline',
  CadAttributeDefinition() => 'attribute_definition',
  CadText() => 'text',
  CadMText() => 'mtext',
  CadInsert() => 'insert',
  CadViewport() => 'viewport',
  CadHatch() => 'hatch',
  CadLeader() => 'leader',
  CadImage() => 'image',
  CadRay(:final bothWays) => bothWays ? 'xline' : 'ray',
  CadWipeout() => 'wipeout',
  CadMLine() => 'mline',
  CadTolerance() => 'tolerance',
  CadDimension() => 'dimension',
};

/// Shared only within one answer. Identically transformed placements differ
/// in Z by their insertion heights. Clip polygons and attribute positions
/// belong to individual inserts and must be measured separately.
class AgentHeights {
  final _ranges = <(String, String, CadVec3, double), (double, double)>{};

  (double, double) of(CadEntity e, CadDisplayList Function() build) {
    (double, double) measure() {
      final scene = CadScene.from(build());
      var low = double.infinity, high = double.negativeInfinity;
      for (final item in scene.items) {
        if (item.isEmpty) continue;
        low = math.min(low, item.low.z + scene.origin.z);
        high = math.max(high, item.high.z + scene.origin.z);
      }
      return (low, high);
    }

    if (e is! CadInsert ||
        !e.normal.isUnitZ ||
        !e.props.visible ||
        e.clip.isNotEmpty ||
        e.attributes.isNotEmpty ||
        e.rows != 1 ||
        e.columns != 1) {
      return measure();
    }
    final z = e.position.z;
    final key = (e.block, e.props.layer, e.scale, e.rotation);
    final (lo, hi) = _ranges.putIfAbsent(key, () {
      final (a, b) = measure();
      return (a - z, b - z);
    });
    return (lo + z, hi + z);
  }
}

/// [e] for an agent: what it is, where, and how large. Lengths are in
/// drawing units and angles in degrees.
Map<String, Object?> describeObject(
  CadEntity e, {
  required int id,
  required CadDrawing drawing,
  required AgentHeights heights,
  CadBounds? bounds,
}) {
  late final spatial = CadDisplayListBuilder(
    drawing,
    spatial: true,
  ).buildEntities([e]);
  final (low, high) = heights.of(e, () => spatial);
  final text = CadBounds();
  if (e is CadText || e is CadMText) {
    for (final run in spatial.primitives.whereType<CadTextRun>()) {
      for (final p in CadPictureRecorder.textCorners(
        run,
        capBox: e is CadText,
      )) {
        text.add(p.dx, p.dy);
      }
    }
  }
  final area = areaOf(e), length = pathOf(e)?.length;
  final normal = switch (e) {
    CadCircle(:final normal) ||
    CadArc(:final normal) ||
    CadEllipse(:final normal) ||
    CadPolyline(:final normal) ||
    CadText(:final normal) ||
    CadMText(:final normal) ||
    CadInsert(:final normal) ||
    CadHatch(:final normal) ||
    CadDimension(:final normal) => normal,
    _ => CadVec3.unitZ,
  };
  return {
    'id': id,
    if (id < 0) 'read_only': true,
    if (low.isFinite && high.isFinite) 'z_range': [_n(low), _n(high)],
    if (!text.isEmpty)
      'text_bounds': [
        _n(text.minX),
        _n(text.minY),
        _n(text.maxX),
        _n(text.maxY),
      ],
    'kind': kindOf(e),
    'layer': e.props.layer,
    if (e.props.lineweight != CadLineweight.byLayer)
      'lineweight': e.props.lineweight,
    if (e.props.color != CadColor.byLayer) 'color': '${e.props.color}',
    if (!e.props.linetype.isByLayer) 'linetype': '${e.props.linetype}',
    ...switch (e) {
      CadLine(:final start, :final end) => {'start': _p(start), 'end': _p(end)},
      CadPoint(:final position) => {'position': _p(position)},
      CadCircle(:final center, :final radius) => {
        'center': _p(center),
        'radius': _n(radius),
      },
      CadArc() => {
        'center': _p(e.center),
        'radius': _n(e.radius),
        'start_angle': _deg(e.startAngle),
        'end_angle': _deg(e.endAngle),
      },
      CadEllipse() => {
        'center': _p(e.center),
        'major_axis': _p(e.majorAxis),
        'ratio': _n(e.ratio),
        'start_angle': _deg(e.startParam),
        'end_angle': _deg(e.endParam),
      },
      CadPolyline() => {
        'closed': e.closed,
        ..._points([
          for (final v in e.vertices)
            CadVec3(v.x, v.y, e.is3d ? v.z : e.elevation),
        ]),
        if (e.vertices.any((v) => v.bulge != 0))
          'bulges': [for (final v in e.vertices.take(_mostPoints)) _n(v.bulge)],
      },
      CadSolid(:final corners) || CadFace(:final corners) => _points(corners),
      CadSpline() => {
        'closed': e.closed,
        'degree': e.degree,
        ..._points(e.fitPoints.isEmpty ? e.controlPoints : e.fitPoints),
        'points_are': e.fitPoints.isEmpty ? 'control' : 'on_curve',
      },
      CadText() => {
        if (e is CadAttribute) 'tag': e.tag,
        'text': e.text,
        'position': _p(e.position),
        'height': _n(e.height),
        if (e.rotation != 0) 'rotation': _deg(e.rotation),
        'style': e.style,
      },
      CadMText() => {
        'text': e.text,
        'position': _p(e.position),
        'height': _n(e.height),
        if (e.width != 0) 'width': _n(e.width),
        'style': e.style,
      },
      CadInsert() => _insert(e, drawing),
      CadViewport() => {
        'center': _p(e.center),
        'width': _n(e.width),
        'height': _n(e.height),
        'scale': _n(e.scale),
        'view_center': _p(e.viewCenter),
        'view_direction': _p(e.viewDirection),
        'style': e.style.name,
        'locked': e.locked,
      },
      CadHatch() => {
        'pattern': e.solid ? 'SOLID' : e.pattern,
        'loops': e.loops.length,
      },
      CadLeader(:final vertices) => {
        ..._points(vertices),
        if (e.note case CadMText(:final text)) 'text': text,
      },
      CadImage() => {
        'file': e.fileName,
        'position': _p(e.position),
        'width': _n(e.u.length * e.pixelWidth),
        'height': _n(e.v.length * e.pixelHeight),
      },
      CadRay(:final start, :final direction) => {
        'start': _p(start),
        'direction': _p(direction),
      },
      CadWipeout(:final boundary) => _points(boundary),
      CadMLine() => {
        'closed': e.closed,
        'style': e.style.name,
        ..._points([for (final v in e.vertices) v.point]),
      },
      CadTolerance() => {'text': e.text, 'position': _p(e.position)},
      CadDimension() => {
        'dimension': e.kind.name,
        ..._points(e.points),
        if (e.text.isNotEmpty) 'text': e.text,
        'style': e.style.name,
        // True while it follows the objects it measures.
        'attached': e.links.any((l) => l != null),
      },
    },
    if (!normal.isUnitZ) 'normal': _p(normal),
    if (area != null) ...{
      'area': _n(area.area),
      'perimeter': _n(area.perimeter),
    } else if (length != null)
      'length': _n(length),
    if (bounds != null && !bounds.isEmpty)
      'bounds': [
        _n(bounds.minX),
        _n(bounds.minY),
        _n(bounds.maxX),
        _n(bounds.maxY),
      ],
  };
}

Map<String, Object?> _insert(CadInsert e, CadDrawing drawing) {
  final part = PartSource.decode(drawing.block(e.block)?.source);
  return {
    'block': e.block,
    'position': _p(e.position),
    if (e.rotation != 0) 'rotation': _deg(e.rotation),
    if (e.scale != const CadVec3(1, 1, 1))
      'scale': [_n(e.scale.x), _n(e.scale.y), _n(e.scale.z)],
    if (e.rows > 1 || e.columns > 1) ...{'rows': e.rows, 'columns': e.columns},
    if (e.attributes.isNotEmpty)
      'attributes': {
        for (final a in e.attributes)
          if (a is CadAttribute) a.tag: a.text,
      },
    if (part != null)
      'part': {
        'kind': part.kind,
        'id': part.id,
        if (part.name.isNotEmpty) 'name': part.name,
        if (part.material.isNotEmpty) 'material': part.material,
      },
  };
}
