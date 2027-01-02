part of 'dwg_writer.dart';

String _kind(CadEntity e) => switch (e) {
  CadLine() => 'LINE',
  CadPoint() => 'POINT',
  CadCircle() => 'CIRCLE',
  CadArc() => 'ARC',
  CadEllipse() => 'ELLIPSE',
  CadPolyline() => 'POLYLINE',
  CadSolid() => 'SOLID',
  CadFace() => '3DFACE',
  CadSpline() => 'SPLINE',
  CadAttributeDefinition() => 'ATTDEF',
  CadAttribute() => 'ATTRIB',
  CadText() => 'TEXT',
  CadMText() => 'MTEXT',
  CadInsert() => 'INSERT',
  CadViewport() => 'VIEWPORT',
  CadHatch() => 'HATCH',
  CadLeader() => 'LEADER',
  CadImage() => 'IMAGE',
  CadRay() => e.bothWays ? 'XLINE' : 'RAY',
  CadWipeout() => 'WIPEOUT',
  CadMLine() => 'MLINE',
  CadTolerance() => 'TOLERANCE',
  CadDimension() => 'DIMENSION',
};

// All other real encodings either represent 0 or 1, use a previous
// checked value, or end up in rd. Fail before registering this entity.
class _Geometry extends BitWriter {
  @override
  void rd(double d) {
    _require(_valid(d));
    super.rd(d);
  }
}

extension _Entities on _Writer {
  void chain(List<_Item> items, int owner, int mode) {
    for (final (i, item) in items.indexed) {
      entity(
        item.id,
        item.type,
        owner,
        mode,
        item.entity.props,
        item.data,
        refs: item.refs,
        previous: i == 0 ? 0 : items[i - 1].id,
        following: i + 1 == items.length ? 0 : items[i + 1].id,
      );
      if (item.children.isNotEmpty) {
        chain(item.children, item.id, 0);
        entity(
          item.seqEnd,
          DwgType.seqend,
          item.id,
          0,
          _defaultProps,
          BitWriter(),
        );
      }
    }
  }

  void entity(
    int id,
    int type,
    int owner,
    int mode,
    CadEntityProps p,
    BitWriter geometry, {
    BitWriter? refs,
    int previous = 0,
    int following = 0,
  }) {
    final o = R15Object(id, type);
    final lt = p.linetype;
    final flag = lt.isByLayer
        ? 0
        : lt.isByBlock
        ? 1
        : lt.name!.toUpperCase() == 'CONTINUOUS'
        ? 2
        : 3;
    if (p.opacity != CadOpacity.byLayer) reduce('TRANSPARENCY');
    o.data
      ..bit(false)
      ..bb(mode)
      ..bl(0)
      ..bit(false)
      ..bs(color(p.color))
      ..bd(p.linetypeScale)
      ..bb(flag)
      ..bb(0)
      ..bs(p.visible ? 0 : 1)
      ..rc(weight(p.lineweight))
      ..append(geometry);
    if (mode == 0) o.refs.soft(owner);
    o.refs
      ..own(0)
      ..soft(previous)
      ..soft(following)
      ..pointer(layer(p.layer));
    if (flag == 3) o.refs.pointer(ltype(lt.name!));
    if (refs != null) o.refs.append(refs);
    put(o);
  }

  _Item prepare(CadEntity e, _Space space, {bool child = false}) {
    _require(_valid(e.props.linetypeScale) && e.props.linetypeScale > 0);
    final w = _Geometry();
    _Item make(int type) => _Item(next++, e, type, w);
    switch (e) {
      case CadLine() || CadCircle() || CadArc() || CadFace():
        switch (e) {
          case CadLine():
            _require(_point(e.start) && _point(e.end));
          case CadArc():
            _require(
              _point(e.center) &&
                  _direction(e.normal) &&
                  _valid(e.radius) &&
                  _valid(e.startAngle) &&
                  _valid(e.endAngle),
            );
          case CadCircle():
            _require(
              _point(e.center) && _direction(e.normal) && _valid(e.radius),
            );
          case CadFace():
            _require(e.corners.every(_point) && e.corners.toSet().length >= 3);
          default:
            break;
        }
        final encoded = encodeDwgGeometry(e);
        return _Item(next++, e, encoded.type, encoded.data);
      case CadPoint():
        w
          ..bd3(e.position)
          ..bt(0)
          ..be(CadVec3.unitZ)
          ..bd(0);
        return make(DwgType.point);
      case CadEllipse():
        _require(
          _direction(e.normal) &&
              _direction(e.majorAxis) &&
              e.ratio > 0 &&
              e.ratio <= 1 &&
              e.startParam != e.endParam &&
              e.normal.normalized().dot(e.majorAxis.normalized()).abs() < 1e-8,
        );
        w
          ..bd3(e.center)
          ..bd3(e.majorAxis)
          ..bd3(e.normal)
          ..bd(e.ratio)
          ..bd(e.startParam)
          ..bd(e.endParam);
        return make(DwgType.ellipse);
      case CadRay():
        _require(_direction(e.direction));
        w
          ..bd3(e.start)
          ..bd3(e.direction);
        return make(e.bothWays ? DwgType.xline : DwgType.ray);
      case CadSolid():
        _require(
          _direction(e.normal) &&
              e.corners.length == 4 &&
              e.corners.toSet().length >= 3 &&
              e.corners.every((p) => p.z == e.corners.first.z),
        );
        w
          ..bt(0)
          ..bd(e.corners.first.z);
        e.corners.forEach(w.rd2);
        w.be(e.normal);
        return make(DwgType.solid);
      case CadPolyline():
        final vs = e.vertices;
        _require(vs.isNotEmpty && e.constantWidth >= 0 && _direction(e.normal));
        final bulges = vs.any((v) => v.bulge != 0);
        final widths = vs.any((v) => v.startWidth != 0 || v.endWidth != 0);
        _require(vs.every((v) => v.startWidth >= 0 && v.endWidth >= 0));
        if (e.is3d) {
          _require(
            !bulges &&
                !widths &&
                e.elevation == 0 &&
                e.constantWidth == 0 &&
                e.normal == CadVec3.unitZ,
          );
          w
            ..rc(0)
            ..rc(e.closed ? 1 : 0);
          final item = make(DwgType.polyline3d);
          for (final v in vs) {
            final data = _Geometry()
              ..rc(32)
              ..bd3(CadVec3(v.x, v.y, v.z));
            item.children.add(
              _Item(
                next++,
                CadPoint(
                  CadEntityProps(layer: e.props.layer),
                  position: CadVec3(v.x, v.y, v.z),
                ),
                DwgType.vertex3d,
                data,
              ),
            );
          }
          _sequence(item);
          return item;
        }
        _require(vs.every((v) => v.z == 0));
        w
          ..bs(
            (e.closed ? 512 : 0) | (bulges ? 16 : 0) | (widths ? 32 : 0) | 13,
          )
          ..bd(e.constantWidth)
          ..bd(e.elevation)
          ..bd3(e.normal)
          ..bl(vs.length);
        if (bulges) w.bl(vs.length);
        if (widths) w.bl(vs.length);
        w
          ..rd(vs.first.x)
          ..rd(vs.first.y);
        for (var i = 1; i < vs.length; i++) {
          w
            ..dd(vs[i].x, vs[i - 1].x)
            ..dd(vs[i].y, vs[i - 1].y);
        }
        if (bulges) {
          for (final v in vs) {
            w.bd(v.bulge);
          }
        }
        if (widths) {
          for (final v in vs) {
            w
              ..bd(v.startWidth)
              ..bd(v.endWidth);
          }
        }
        return make(DwgType.lwpolyline);
      case CadSpline():
        _require(e.degree >= 1 && e.degree <= 25);
        final n = e.controlPoints.length;
        if (n == 0) {
          _require(
            e.fitPoints.length >= 2 &&
                !e.closed &&
                e.spacing == CadSplineSpacing.chord &&
                e.knots.isEmpty &&
                e.weights.isEmpty,
          );
          w
            ..bl(2)
            ..bl(e.degree)
            ..bd(1e-10)
            ..bd3(e.startTangent ?? _zero)
            ..bd3(e.endTangent ?? _zero)
            ..bl(e.fitPoints.length);
          e.fitPoints.forEach(w.bd3);
        } else {
          final weighted = e.weights.isNotEmpty;
          _require(
            n > e.degree &&
                e.knots.length == n + e.degree + 1 &&
                e.knots[n] > e.knots[e.degree] &&
                (!weighted ||
                    e.weights.length == n && e.weights.every((v) => v > 0)),
          );
          for (var i = 1; i < e.knots.length; i++) {
            _require(e.knots[i] >= e.knots[i - 1]);
          }
          w
            ..bl(1)
            ..bl(e.degree)
            ..bit(weighted)
            ..bit(e.closed)
            ..bit(false)
            ..bd(1e-7)
            ..bd(1e-7)
            ..bl(e.knots.length)
            ..bl(n)
            ..bit(weighted);
          e.knots.forEach(w.bd);
          for (final (i, p) in e.controlPoints.indexed) {
            w.bd3(p);
            if (weighted) w.bd(e.weights[i]);
          }
          if (e.fitPoints.isNotEmpty ||
              e.startTangent != null ||
              e.endTangent != null) {
            reduce('SPLINE');
          }
        }
        return make(DwgType.spline);
      case CadText():
        final a = e.alignPoint ?? e.position;
        _require(
          e.height > 0 &&
              e.widthFactor > 0 &&
              _direction(e.normal) &&
              a.z == e.position.z,
        );
        w
          ..rc(0)
          ..rd(e.position.z)
          ..rd2(e.position)
          ..dd(a.x, e.position.x)
          ..dd(a.y, e.position.y)
          ..be(e.normal)
          ..bt(0)
          ..rd(e.oblique)
          ..rd(e.rotation)
          ..rd(e.height)
          ..rd(e.widthFactor)
          ..tv(e.text)
          ..bs(0)
          ..bs(e.hAlign.index)
          ..bs(e.vAlign.index);
        var type = DwgType.text;
        if (e is CadAttribute) {
          _require(e.tag.isNotEmpty && child != (e is CadAttributeDefinition));
          w
            ..tv(e.tag)
            ..bs(0)
            ..rc(
              (e.hidden ? 1 : 0) |
                  (e.constant ? 2 : 0) |
                  (e.verify ? 4 : 0) |
                  (e.preset ? 8 : 0),
            );
          type = DwgType.attrib;
          if (e is CadAttributeDefinition) {
            w.tv(e.prompt);
            type = DwgType.attdef;
          }
        } else {
          _require(!child);
        }
        return make(type)..refs.pointer(textStyle(e.style));
      case CadMText():
        _require(
          _direction(e.normal) &&
              _direction(e.xAxis) &&
              e.height > 0 &&
              e.width >= 0 &&
              e.attachment >= 1 &&
              e.attachment <= 9,
        );
        w
          ..bd3(e.position)
          ..bd3(e.normal)
          ..bd3(e.xAxis)
          ..bd(e.width)
          ..bd(e.height)
          ..bs(e.attachment)
          ..bs(1)
          ..bd(0)
          ..bd(0)
          ..tv(e.text)
          ..bs(1)
          ..bd(1)
          ..bit(false);
        return make(DwgType.mtext)..refs.pointer(textStyle(e.style));
      case CadInsert():
        final target = blocks[e.block] ?? folded[e.block.toUpperCase()];
        final s = e.scale;
        _require(
          target != null &&
              target != space &&
              s.x != 0 &&
              s.y != 0 &&
              s.z != 0 &&
              _direction(e.normal) &&
              e.rows > 0 &&
              e.rows <= 32767 &&
              e.columns > 0 &&
              e.columns <= 32767,
        );
        final array =
            e.columns != 1 ||
            e.rows != 1 ||
            e.rowSpacing != 0 ||
            e.columnSpacing != 0;
        final item = make(array ? DwgType.minsert : DwgType.insert)
          ..refs.pointer(target!.id);

        for (final a in e.attributes) {
          try {
            item.children.add(prepare(a, space, child: true));
          } on ArgumentError {
            omit('ATTRIB');
          }
        }
        w
          ..bd3(e.position)
          ..bb(0)
          ..rd(s.x)
          ..dd(s.y, s.x)
          ..dd(s.z, s.x)
          ..bd(e.rotation)
          ..bd3(e.normal)
          ..bit(item.children.isNotEmpty);
        if (array) {
          w
            ..bs(e.columns)
            ..bs(e.rows)
            ..bd(e.columnSpacing)
            ..bd(e.rowSpacing);
        }
        if (item.children.isNotEmpty) _sequence(item);
        target.inserts.add(item.id);
        if (e.clip.isNotEmpty) omit('CLIP');
        return item;
      case CadViewport():
        _require(
          space.sheet != null &&
              e.width > 0 &&
              e.height > 0 &&
              e.viewHeight > 0 &&
              _direction(e.viewDirection) &&
              e.viewCenter.z == 0,
        );
        // A viewport cannot freeze an external layer we did not emit.
        // Do not let the missing-layer fallback create it in the host.
        final frozen = e.frozenLayers
            .where((name) => !_dependent(name))
            .toList();
        omit('LAYER OVERRIDE', e.frozenLayers.length - frozen.length);
        w
          ..bd3(e.center)
          ..bd(e.width)
          ..bd(e.height)
          ..bd3(e.viewTarget)
          ..bd3(e.viewDirection)
          ..bd(e.twist)
          ..bd(e.viewHeight)
          ..bd(50)
          ..bd(0)
          ..bd(0)
          ..bd(0)
          ..rd2(e.viewCenter)
          ..rd2(_zero)
          ..rd2(const CadVec3(10, 10))
          ..rd2(const CadVec3(10, 10))
          ..bs(100)
          ..bl(frozen.length)
          ..bl((e.locked ? 0x4000 : 0) | (e.on ? 0 : 0x20000))
          ..tv('')
          ..rc(e.style.renderMode)
          ..bit(false)
          ..bit(true)
          ..bd3(_zero)
          ..bd3(_x)
          ..bd3(_y)
          ..bd(0)
          ..bs(0);
        final item = make(DwgType.viewport);
        final header = record(next++, 10, '*Viewport${vx.length + 1}');
        header.data.bit(false);
        header.refs
          ..entry(item.id)
          ..pointer(vx.lastOrNull ?? 0);
        vx.add(header.id);
        put(header);
        for (final name in frozen) {
          item.refs.pointer(layer(name));
        }
        item.refs
          ..soft(0)
          ..pointer(header.id)
          ..pointer(0)
          ..pointer(0);
        if (e.boundary != null) omit('CLIP');
        if (e.name.isNotEmpty) omit('NAME');
        omit('LAYER OVERRIDE', e.layerLooks.length);
        if (e.style != CadViewStyle.wireframe) reduce('VIEW');
        return item;
      case CadHatch():
        _require(
          e.loops.isNotEmpty &&
              _direction(e.normal) &&
              (e.solid || e.patternLines.isNotEmpty) &&
              e.patternLines.length <= 32767,
        );
        w
          ..bd(e.elevation)
          ..bd3(e.normal)
          ..tv(e.solid ? 'SOLID' : e.pattern)
          ..bit(e.solid)
          ..bit(false)
          ..bl(e.loops.length);
        for (final (i, loop) in e.loops.indexed) {
          _require(
            loop.length >= 3 ||
                loop.length == 2 && loop.any((p) => p.bulge != 0),
          );
          w
            ..bl(i == 0 ? 3 : 2)
            ..bit(true)
            ..bit(true)
            ..bl(loop.length);
          for (final v in loop) {
            _require(v.z == 0 && v.startWidth == 0 && v.endWidth == 0);
            w
              ..rd(v.x)
              ..rd(v.y)
              ..bd(v.bulge);
          }
          w.bl(0);
        }
        w
          ..bs(0)
          ..bs(1);
        if (!e.solid) {
          w
            ..bd(0)
            ..bd(1)
            ..bit(false)
            ..bs(e.patternLines.length);
          for (final l in e.patternLines) {
            _require(
              l.base.z == 0 &&
                  l.offset.z == 0 &&
                  l.dashes.length <= 32767 &&
                  _direction(l.offset),
            );
            w
              ..bd(l.angle)
              ..bd(l.base.x)
              ..bd(l.base.y)
              ..bd(l.offset.x)
              ..bd(l.offset.y)
              ..bs(l.dashes.length);
            l.dashes.forEach(w.bd);
          }
        }
        w.bl(0);
        if (e.boundary.isNotEmpty || e.loopSources.isNotEmpty) {
          omit('ASSOCIATION');
        }
        if (e.seed != null) omit('SEED');
        if (e.solid &&
            (e.patternLines.isNotEmpty ||
                e.pattern.isNotEmpty && e.pattern.toUpperCase() != 'SOLID')) {
          reduce('HATCH');
        }
        return make(DwgType.hatch);
      case CadDimension():
        _require(
          !space.picture &&
              _direction(e.normal) &&
              e.points.every(_point) &&
              e.measurement != null,
        );
        final dim = e.picture.isEmpty ? e.redrawn() : e;
        _require(dim != null && dim.picture.isNotEmpty);
        final p = e.points;
        final mid = wcsToOcs(e.normal, dim!.textPosition ?? p.first);
        w
          ..bd3(e.normal)
          ..rd2(mid)
          ..bd(mid.z)
          ..rc(e.textMoved ? 0 : 1)
          ..tv(e.text)
          ..bd(e.textRotation)
          ..bd(-e.horizontal)
          ..bd3(const CadVec3(1, 1, 1))
          ..bd(0)
          ..bs(5)
          ..bs(1)
          ..bd(1)
          ..bd(e.measurement!)
          ..rd2(_zero);
        switch (e.kind) {
          case CadDimensionKind.linear || CadDimensionKind.aligned:
            p.forEach(w.bd3);
            w.bd(e.oblique);
            if (e.kind == CadDimensionKind.linear) w.bd(e.angle);
          case CadDimensionKind.ordinate:
            p.forEach(w.bd3);
            w.rc(e.alongX ? 1 : 0);
          case CadDimensionKind.angularPoints:
            w
              ..bd3(p[3])
              ..bd3(p[1])
              ..bd3(p[2])
              ..bd3(p[0]);
          case CadDimensionKind.angularLines:
            final arc = wcsToOcs(e.normal, p[4]);
            _require((arc.z - mid.z).abs() < 1e-8);
            w.rd2(arc);
            p.take(4).forEach(w.bd3);
          case CadDimensionKind.radius || CadDimensionKind.diameter:
            p.forEach(w.bd3);
            w.bd(e.leaderLength);
        }
        final name = _anon('*D');
        final pic = _Space(
          next++,
          name,
          CadBlock(name, entities: dim.picture),
          picture: true,
        );
        spaces.add(pic);
        if (e.links.any((l) => l != null)) omit('ASSOCIATION');
        final type = const [
          0x15,
          0x16,
          0x18,
          0x1a,
          0x19,
          0x17,
          0x14,
        ][e.kind.index];
        return _Item(next++, dim, type, w)
          ..picture = pic
          ..refs.pointer(_dim(e.style))
          ..refs.pointer(pic.id);
      case CadLeader():
        _require(
          e.vertices.length >= 2 &&
              _direction(e.normal) &&
              _direction(e.horizontal) &&
              _valid(e.arrowSize),
        );
        w
          ..bit(false)
          ..bs(3)
          ..bs(e.splined ? 1 : 0)
          ..bl(e.vertices.length);
        e.vertices.forEach(w.bd3);
        w
          ..bd3(e.vertices.first)
          ..bd3(e.normal)
          ..bd3(e.horizontal)
          ..bd3(_zero)
          ..bd3(_zero)
          ..bd(0)
          ..bd(0)
          ..bit(false)
          ..bit(e.arrow)
          ..bs(0)
          ..bit(false)
          ..bit(false);
        if (e.note != null) omit('ASSOCIATION');
        if (e.underlined) reduce('LEADER');
        final base = dims.values[dims.key(e.style)] ?? CadDimStyle(e.style);
        final style = base.withValues({
          41: e.arrowSize / base.scale,
          341: e.arrowBlock,
          // The model stores the effective colour. A dimension style can
          // override it on read, including for leaders from a multileader.
          if (CadMultiLeader.colored(
                e.props,
                base.color(CadDimVar.lineColor),
              ).color !=
              e.props.color)
            CadDimVar.lineColor: CadColor.byBlock,
        });
        return make(DwgType.leader)
          ..refs.pointer(0)
          ..refs.pointer(_dim(style));
      case CadTolerance():
        _require(
          _direction(e.normal) &&
              _direction(e.xAxis) &&
              e.textHeight > 0 &&
              _valid(e.textHeight) &&
              _valid(e.gap),
        );
        w
          ..bd3(e.position)
          ..bd3(e.xAxis)
          ..bd3(e.normal)
          ..tv(e.text);
        final base = dims.values[dims.key(e.style)] ?? CadDimStyle(e.style);
        final style = base.withValues({
          140: e.textHeight / base.scale,
          147: e.gap / base.scale,
          340: e.textStyle,
          176: e.lineColor,
          178: e.textColor,
        });
        return make(DwgType.tolerance)..refs.pointer(_dim(style));
      case CadMLine():
        final style = e.style, count = style.elements.length;
        _require(
          count > 0 &&
              count <= 255 &&
              e.vertices.length >= 2 &&
              e.vertices.length <= 32767 &&
              e.justification >= 0 &&
              e.justification <= 2 &&
              _direction(e.normal) &&
              e.scale != 0 &&
              _valid(style.startAngle) &&
              _valid(style.endAngle) &&
              style.elements.every((e) => _valid(e.offset)) &&
              style.flags >= 0 &&
              style.flags <= 0x7fff,
        );
        w
          ..bd(e.scale)
          ..rc(e.justification)
          ..bd3(e.vertices.first.point)
          ..bd3(e.normal)
          ..bs((e.closed ? 3 : 1) | (e.startCap ? 0 : 4) | (e.endCap ? 0 : 8))
          ..rc(count)
          ..bs(e.vertices.length);
        for (final vertex in e.vertices) {
          _require(
            vertex.params.length == count &&
                _direction(vertex.direction) &&
                _direction(vertex.miter),
          );
          w
            ..bd3(vertex.point)
            ..bd3(vertex.direction)
            ..bd3(vertex.miter);
          for (final params in vertex.params) {
            _require(params.isNotEmpty && params.length <= 32767);
            w.bs(params.length);
            params.forEach(w.bd);
            w.bs(0); // no area fill cuts
          }
        }
        final handle = mlineStyles.putIfAbsent(style, () => next++);
        return make(DwgType.mline)..refs.pointer(handle);
      case CadImage() || CadWipeout():
        throw ArgumentError('Unsupported entity');
    }
  }

  int _dim(CadDimStyle s) {
    var name = s.name;
    final base = dims.values[dims.key(name)];
    if (base != null) {
      final changed = s.values.keys.any(
        (k) => switch (s.values[k]) {
          num() => s.number(k) != base.number(k),
          CadColor() => s.color(k) != base.color(k),
          _ =>
            k == 340
                ? s.textStyle != base.textStyle
                : s.string(k) != base.string(k),
        },
      );
      if (!changed) return dims[name];
      var n = next;
      while (dims.ids.containsKey('${name}_$n')) {
        n++;
      }
      name = '${name}_$n';
      reduce('DIMSTYLE');
    }
    dims.add(name, s.name == name ? s : CadDimStyle(name, s.values));
    return dims[name];
  }

  void _sequence(_Item item) {
    item.seqEnd = next++;
    item.refs
      ..soft(item.children.first.id)
      ..soft(item.children.last.id)
      ..own(item.seqEnd);
  }
}
