part of 'dwg_writer.dart';

/// Bounds for the initial view. Curves use their envelopes and text uses
/// its anchors. Infinite lines contribute their construction points.
class _Box {
  CadVec3? _min, _max;
  CadVec3 get min => _min ?? _zero;
  CadVec3 get max => _max ?? _zero;
  void add(CadVec3 p) {
    final a = _min ?? p, b = _max ?? p;
    _min = CadVec3(math.min(a.x, p.x), math.min(a.y, p.y), math.min(a.z, p.z));
    _max = CadVec3(math.max(b.x, p.x), math.max(b.y, p.y), math.max(b.z, p.z));
  }

  // A bulge is the signed sagitta divided by half the chord length.
  // Pad the chord's box by that distance, including for major arcs.
  void path(List<CadPolylineVertex> vs, CadVec3 normal, double z, bool closed) {
    for (final (i, v) in vs.indexed) {
      final p = ocsToWcs(normal, CadVec3(v.x, v.y, z));
      add(p);
      if (v.bulge == 0 || !closed && i + 1 == vs.length) continue;
      final next = vs[(i + 1) % vs.length];
      final q = ocsToWcs(normal, CadVec3(next.x, next.y, z));
      final r = v.bulge.abs() * (p - q).length / 2;
      round(p, r, normal);
      round(q, r, normal);
    }
  }

  void round(CadVec3 c, double r, CadVec3 normal) {
    final n = normal.normalized();
    double span(double t) => r * math.sqrt(math.max(0, 1 - t * t));
    final size = CadVec3(span(n.x), span(n.y), span(n.z));
    add(c - size);
    add(c + size);
  }
}

extension _Checks on _Writer {
  void bounds(_Space space, Set<_Space> path) {
    if (space.measured) return;
    path.add(space);
    final box = space.box;
    nextItem:
    for (final item in space.entities.toList()) {
      final e = item.entity;
      switch (e) {
        case CadLine():
          box
            ..add(e.start)
            ..add(e.end);
        case CadPoint():
          box.add(e.position);
        case CadRay():
          box.add(e.start);
        case CadCircle(:final center, :final radius, :final normal) ||
            CadArc(:final center, :final radius, :final normal):
          box.round(ocsToWcs(normal, center), radius, normal);
        case CadEllipse():
          box.round(e.center, e.majorAxis.length, e.normal);
        case CadFace():
          e.corners.forEach(box.add);
        case CadSolid():
          for (final v in e.corners) {
            box.add(ocsToWcs(e.normal, v));
          }
        case CadSpline():
          [...e.controlPoints, ...e.fitPoints].forEach(box.add);
        case CadPolyline():
          if (e.is3d) {
            for (final v in e.vertices) {
              box.add(CadVec3(v.x, v.y, v.z));
            }
          } else {
            box.path(e.vertices, e.normal, e.elevation, e.closed);
          }
        case CadHatch():
          for (final loop in e.loops) {
            box.path(loop, e.normal, e.elevation, true);
          }
        case CadText():
          box.add(ocsToWcs(e.normal, e.position));
        case CadMText():
          box.add(e.position);
        case CadTolerance():
          box.add(e.position);
        case CadDimension():
          e.points.forEach(box.add);
          bounds(item.picture!, path);
          box
            ..add(item.picture!.box.min)
            ..add(item.picture!.box.max);
        case CadMLine():
          for (final v in e.vertices) {
            box.add(v.point);
          }
        case CadLeader():
          e.vertices.forEach(box.add);
        case CadViewport():
          final delta = CadVec3(e.width / 2, e.height / 2);
          box
            ..add(e.center - delta)
            ..add(e.center + delta);
        case CadInsert():
          final target = (blocks[e.block] ?? folded[e.block.toUpperCase()])!;
          void discard() {
            target.inserts.remove(item.id);
            space.entities.remove(item);
            omit('INSERT');
            omit('ATTRIB', item.children.length);
          }
          if (path.contains(target) || path.length > 128) {
            discard();
            continue;
          }
          bounds(target, path);
          final extent = _Box();
          final a = target.box.min - target.block.basePoint,
              b = target.box.max - target.block.basePoint;
          final cos = math.cos(e.rotation), sin = math.sin(e.rotation);
          for (final x in [a.x, b.x]) {
            for (final y in [a.y, b.y]) {
              for (final z in [a.z, b.z]) {
                for (final col in {0, e.columns - 1}) {
                  for (final row in {0, e.rows - 1}) {
                    final u = x * e.scale.x + col * e.columnSpacing,
                        v = y * e.scale.y + row * e.rowSpacing;
                    final p = ocsToWcs(
                      e.normal,
                      e.position +
                          CadVec3(
                            cos * u - sin * v,
                            sin * u + cos * v,
                            z * e.scale.z,
                          ),
                    );
                    if (!_point(p)) {
                      discard();
                      continue nextItem;
                    }
                    extent.add(p);
                  }
                }
              }
            }
          }
          box
            ..add(extent.min)
            ..add(extent.max);
        default:
          break;
      }
    }
    space.measured = true;
    path.remove(space);
  }

  void verify(CadDrawing read) {
    void check(bool ok, String what) {
      if (!ok) throw StateError('DWG read-back failed for $what');
    }

    check(
      read.omitted.isEmpty &&
          read.simplified.isEmpty &&
          read.diagnostics.isEmpty,
      'objects ${read.omitted} ${read.diagnostics}',
    );
    check(read.units == d.units && read.linetypeScale == scale, 'header');
    final v = read.modelView;
    check(
      v != null &&
          v.center == view.center &&
          v.target == view.target &&
          v.height == view.height &&
          v.direction == view.direction &&
          v.twist == view.twist &&
          v.perspective == view.perspective,
      'view',
    );
    void names<T>(_Table<T> t, Map<String, Object> actual) {
      check(
        actual.length == t.ids.length &&
            t.ids.keys.every((key) => actual.containsKey(t.names[key])),
        'table $T',
      );
    }

    names(layers, read.layers);
    names(styles, read.textStyles);
    names(types, read.linetypes);
    names(dims, read.dimStyles);
    for (final l in layers.values.values) {
      final a = read.layers[layers.names[l.name]]!;
      check(
        a.on == l.on &&
            a.frozen == l.frozen &&
            a.locked == l.locked &&
            a.plottable == l.plottable &&
            a.lineweight ==
                lineweightFromIndex(_Tables._weights[l.lineweight] ?? 31) &&
            a.color ==
                CadIndexColor(color(l.color, layer: true, count: false)) &&
            a.linetype == types.names[types.key(l.linetype)],
        'layer',
      );
    }
    final sheets = spaces.where((s) => s.sheet != null);
    check(read.layouts.length == sheets.length, 'layouts');
    for (final (i, s) in sheets.indexed) {
      final a = read.layouts[i], b = s.sheet!;
      check(
        a.block == s.name &&
            a.name == b.name &&
            a.tabOrder == b.tabOrder &&
            a.page?.width == b.page?.width &&
            a.page?.height == b.page?.height &&
            (b.unitsPerMm == null || a.unitsPerMm == b.unitsPerMm),
        'layout',
      );
    }
    check(
      read.blocks.length ==
          spaces.where((s) => s != model && !s.picture).length,
      'block count',
    );
    void compare(List<_Item> planned, List<CadEntity> actual) {
      check(planned.length == actual.length, 'entity count');
      for (final (i, item) in planned.indexed) {
        final a = item.entity, b = actual[i];
        check(
          a.runtimeType == b.runtimeType &&
              layers.names[layers.key(a.props.layer)] == b.props.layer &&
              a.props.visible == b.props.visible &&
              b.props.color ==
                  colorFrom(color(a.props.color, count: false), null) &&
              b.props.lineweight ==
                  lineweightFromIndex(
                    _Tables._weights[a.props.lineweight] ?? 31,
                  ) &&
              a.props.linetypeScale == b.props.linetypeScale,
          '${_kind(a)} properties',
        );
        if (a is CadLine && b is CadLine) {
          check(a.start == b.start && a.end == b.end, 'LINE');
          continue;
        }
        final x = _fields(a), y = _fields(b);
        check(
          x.length == y.length &&
              x.indexed.every((pair) {
                final original = pair.$2, saved = y[pair.$1];
                // The two-line angular definition point goes through OCS.
                if (a is CadDimension &&
                    a.kind == CadDimensionKind.angularLines &&
                    pair.$1 == x.length - 1 &&
                    original is CadVec3 &&
                    saved is CadVec3) {
                  return (saved - original).length <=
                      1e-10 * math.max(1, original.length);
                }
                return original == saved;
              }),
          _kind(a),
        );
        if (a is CadInsert && b is CadInsert) {
          check(
            b.block == (blocks[a.block] ?? folded[a.block.toUpperCase()])!.name,
            'INSERT target',
          );
          compare(item.children, b.attributes);
        }
        if (a is CadDimension && b is CadDimension) {
          final label = a.textPosition ?? a.points.first;
          check(
            b.textPosition != null &&
                (label - b.textPosition!).length <=
                    1e-10 * math.max(1, label.length),
            'dimension text location',
          );
          compare(item.picture!.entities, b.picture);
        }
      }
    }

    compare(model.entities, read.modelSpace);
    for (final s in spaces.skip(1)) {
      if (s.picture) continue;
      final b = read.blocks[s.name];
      check(
        b != null &&
            b.basePoint == s.block.basePoint &&
            b.source == s.source &&
            b.isXref == s.block.isXref &&
            (!b.isXref ||
                (b.isOverlay == s.block.isOverlay &&
                    b.xrefPath == s.block.xrefPath)),
        'block ${s.name}',
      );
      compare(s.entities, b!.entities);
    }
  }
}

List<Object?> _fields(CadEntity e) => switch (e) {
  CadPoint() => [e.position],
  CadCircle() => [e.center, e.radius, e.normal],
  CadArc() => [e.center, e.radius, e.normal, e.startAngle, e.endAngle],
  CadEllipse() => [
    e.center,
    e.normal,
    e.majorAxis,
    e.ratio,
    e.startParam,
    e.endParam,
  ],
  CadRay() => [e.start, e.direction, e.bothWays],
  CadSolid() => [e.normal, ...e.corners],
  CadFace() => [e.hiddenEdges, ...e.corners],
  CadPolyline() => [
    e.is3d,
    e.closed,
    e.normal,
    e.elevation,
    e.constantWidth,
    for (final v in e.vertices)
      (
        v.x,
        v.y,
        v.z,
        v.bulge,
        e.constantWidth == 0 ? v.startWidth : 0,
        e.constantWidth == 0 ? v.endWidth : 0,
      ),
  ],
  CadSpline() => [
    e.degree,
    e.closed,
    ...e.controlPoints,
    ...e.knots,
    ...e.weights,
    if (e.controlPoints.isEmpty) ...[
      e.startTangent,
      e.endTangent,
      ...e.fitPoints,
    ],
  ],
  CadText() => [
    e.text,
    e.position,
    e.alignPoint ?? e.position,
    e.normal,
    e.rotation,
    e.oblique,
    e.height,
    e.widthFactor,
    e.hAlign,
    e.vAlign,
    if (e is CadAttribute) ...[e.tag, e.hidden, e.constant, e.verify, e.preset],
    if (e is CadAttributeDefinition) e.prompt,
  ],
  CadMText() => [
    e.text,
    e.position,
    e.height,
    e.width,
    e.xAxis,
    e.normal,
    e.attachment,
  ],
  CadInsert() => [
    e.position,
    e.normal,
    e.scale,
    e.rotation,
    e.rows,
    e.columns,
    e.rowSpacing,
    e.columnSpacing,
  ],
  CadHatch() => [
    e.normal,
    e.elevation,
    e.solid,
    for (final loop in e.loops) ...[
      loop.length,
      for (final v in loop) (v.x, v.y, v.bulge),
    ],
    if (!e.solid) ...[
      e.pattern,
      for (final l in e.patternLines) ...[
        l.angle,
        l.base,
        l.offset,
        ...l.dashes,
      ],
    ],
  ],
  CadDimension() => [
    e.kind,
    e.normal,
    e.text,
    e.textRotation,
    if (e.kind == CadDimensionKind.linear) e.angle,
    if (e.kind == CadDimensionKind.linear || e.kind == CadDimensionKind.aligned)
      e.oblique,
    if (e.kind == CadDimensionKind.ordinate) e.alongX,
    if (e.kind == CadDimensionKind.radius ||
        e.kind == CadDimensionKind.diameter)
      e.leaderLength,
    e.textMoved,
    e.horizontal,
    ...e.points,
  ],
  CadViewport() => [
    e.center,
    e.width,
    e.height,
    e.viewTarget,
    e.viewDirection,
    e.viewCenter,
    e.viewHeight,
    e.twist,
    e.on,
    e.locked,
  ],
  CadMLine() => [
    e.scale,
    e.normal,
    e.closed,
    e.startCap,
    e.endCap,
    e.justification,
    e.style.flags,
    e.style.startAngle,
    e.style.endAngle,
    for (final l in e.style.elements) l.offset,
    for (final v in e.vertices) ...[
      v.point,
      v.direction,
      v.miter,
      for (final params in v.params) ...[params.length, ...params],
    ],
  ],
  CadLeader() => [e.normal, e.horizontal, e.arrow, e.splined, ...e.vertices],
  CadTolerance() => [e.position, e.normal, e.xAxis, e.text],
  _ => throw StateError('Unexpected DWG entity'),
};
