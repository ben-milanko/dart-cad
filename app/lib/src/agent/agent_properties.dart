part of 'agent_tools.dart';

const _partProperties = {'material', 'density', 'finish'};
final _common = {'layer', ..._appearance.keys};

extension _ObjectEdits on AgentTools {
  Future<AgentAnswer> _setProperties(Map<String, dynamic> input) async {
    final c = _editable;
    final ids = input['ids'], properties = input['properties'];
    if (ids is! List ||
        ids.isEmpty ||
        ids.any((id) => id is! int) ||
        ids.toSet().length != ids.length) {
      throw const AgentRefusal(
        'Give one or more distinct integer ids from list_objects.',
      );
    }
    if (properties is! Map<String, dynamic> || properties.isEmpty) {
      throw const AgentRefusal(
        'Give properties to set, for example {"height":6}.',
      );
    }
    final was = _objects.index(c.entities);
    CadEntity lookup(int id) {
      if (id < 0) throw const AgentRefusal(AgentTools._readOnlyId);
      final e = was[id];
      if (e == null) {
        throw AgentRefusal('Unknown object $id. List this space again.');
      }
      if (!c.isSelectable(e)) {
        throw AgentRefusal('Object $id is hidden or locked. Check its layer.');
      }
      return e;
    }

    final objects = ids.cast<int>().map(lookup).toList();
    final f = _Fields(properties);
    final revision = c.session.revision;
    if (properties.keys.any(_partProperties.contains)) {
      f.check(_partProperties);
      final blocks = <CadBlock>{};
      for (final e in objects) {
        final b = e is CadInsert ? c.drawing.block(e.block) : null;
        if (b == null || b.fromXref || !takesMaterial(b)) {
          throw const AgentRefusal(
            'Choose only editable parts for material, finish or density.',
          );
        }
        blocks.add(b);
      }
      final material = f.get<String>('material');
      final finish = f.choice('finish', CadFinish.values);
      final density = f.number('density', positive: true);
      changeMaterial(c, blocks, (part) {
        if (material != null) part = madeOfNamed(part, material);
        if (finish != null) part = finishedAs(part, finish);
        return part.copyWith(density: density);
      });
    } else if (properties.containsKey('font')) {
      f.check(['font']);
      final name = f.get<String>('font')!.trim();
      if (name.isEmpty ||
          name.contains(RegExp(r'[/\\:]')) ||
          objects.any((e) => e is! CadText && e is! CadMText)) {
        throw const AgentRefusal(
          'Give a font family or SHX file name for text objects.',
        );
      }
      final shx = name.toLowerCase().endsWith('.shx');
      c.setTextFont(
        CadFontChoice(shx ? name : '', typeface: shx ? '' : name),
        texts: objects,
      );
    } else {
      final replacements = {for (final e in objects) e: f.changed(c, e)};
      c.replaceEntities(replacements, label: c.strings.undoProperties);
    }
    if (c.session.revision == revision) {
      throw const AgentRefusal(
        'Nothing changed. Check the values and any assembly constraints.',
      );
    }
    return AgentAnswer({'updated': ids, ..._changes(c, was), ..._running(c)});
  }
}

extension _PropertyValues on _Fields {
  T? choice<T extends Enum>(String key, List<T> all) {
    final name = get<String>(key);
    if (name == null) return null;
    return all.where((e) => e.name == name).firstOrNull ??
        (throw AgentRefusal(
          'Choose $key from ${all.map((e) => e.name).join(", ")}.',
        ));
  }

  double? number(String key, {bool positive = false}) {
    final v = get<num>(key)?.toDouble();
    if (v != null && (!v.isFinite || v.abs() > 1e12 || positive && v < 1e-9)) {
      throw AgentRefusal(
        'Give a finite ${positive ? "positive " : ""}$key within 1e12 drawing units.',
      );
    }
    return v;
  }

  CadEntity changed(CadViewController c, CadEntity original) {
    final d = c.drawing;
    final layer = get<String>('layer');
    final target = layer == null
        ? null
        : d.layer(layer)?.name ??
              c.listedLayers
                  .where((l) => l.toUpperCase() == layer.toUpperCase())
                  .firstOrNull;
    if (layer != null && target == null) {
      throw const AgentRefusal('Choose an existing layer from get_state.');
    }
    final props = original.props.copyWith(
      layer: target,
      color: color(object: true),
      linetype: line(d, object: true),
      lineweight: weight(object: true),
    );
    final e = withProps(original, props);
    if (values.keys.every(_common.contains)) return e;
    void allow(String keys) => check([..._common, ...keys.split(' ')]);
    CadVec3 point(CadVec3 p, [String prefix = '']) =>
        CadVec3(number('${prefix}x') ?? p.x, number('${prefix}y') ?? p.y, p.z);
    double? angle(String key) =>
        values.containsKey(key) ? number(key)! * math.pi / 180 : null;
    double? size(String key) => number(key, positive: true);
    CadEntity styled(CadEntity text) {
      final name = get<String>('style');
      if (name == null) return text;
      final style = textStyleNamed(d, name);
      if (style == null) {
        throw const AgentRefusal('Choose a defined text style from get_state.');
      }
      return withTextStyle(text, style);
    }

    switch (e) {
      case CadLine():
        allow('start_x start_y end_x end_y');
        final a = point(e.start, 'start_'), b = point(e.end, 'end_');
        if (a == b) {
          throw const AgentRefusal('Choose two different line endpoints.');
        }
        return CadLine(props, start: a, end: b);
      case CadPoint():
        allow('x y');
        return CadPoint(props, position: point(e.position));
      case CadCircle():
        allow('center_x center_y radius diameter');
        if (values.containsKey('radius') && values.containsKey('diameter')) {
          throw const AgentRefusal('Give either radius or diameter.');
        }
        return CadCircle(
          props,
          center: point(e.center, 'center_'),
          normal: e.normal,
          radius: size('radius') ?? (size('diameter') ?? e.radius * 2) / 2,
        );
      case CadArc():
        allow('center_x center_y radius start_angle end_angle');
        return CadArc(
          props,
          center: point(e.center, 'center_'),
          normal: e.normal,
          radius: size('radius') ?? e.radius,
          startAngle: angle('start_angle') ?? e.startAngle,
          endAngle: angle('end_angle') ?? e.endAngle,
        );
      case CadPolyline() when !e.is3d:
        allow('closed width');
        final width = number('width') ?? e.constantWidth;
        if (width < 0) {
          throw const AgentRefusal('Give a nonnegative polyline width.');
        }
        return CadPolyline(
          props,
          vertices: e.vertices,
          closed: get<bool>('closed') ?? e.closed,
          elevation: e.elevation,
          normal: e.normal,
          constantWidth: width,
        );
      case CadText():
        allow(
          e is CadAttributeDefinition
              ? 'text height rotation style tag prompt hidden constant'
              : 'text height rotation style',
        );
        final text = copyText(
          styled(e) as CadText,
          text: get<String>('text'),
          height: size('height'),
          rotation: angle('rotation'),
        );
        if (text is! CadAttributeDefinition) return text;
        final tag = get<String>('tag')
            ?.trim()
            .toUpperCase()
            .replaceAll(RegExp(r'\s+'), '_');
        if (tag == '') {
          throw const AgentRefusal('Give a nonempty attribute tag.');
        }
        return copyDefinition(
          text,
          tag: tag,
          prompt: get<String>('prompt'),
          hidden: get<bool>('hidden'),
          constant: get<bool>('constant'),
        );
      case CadMText():
        allow('text height style');
        return copyMText(
          styled(e) as CadMText,
          text: get<String>('text'),
          height: size('height'),
        );
      case CadInsert():
        allow(
          e.normal.isUnitZ && !e.block.startsWith('*')
              ? 'attributes x y scale_x scale_y rotation'
              : 'attributes',
        );
        final sx = number('scale_x'), sy = number('scale_y');
        if (sx == 0 || sy == 0) {
          throw const AgentRefusal('Give nonzero insert scales.');
        }
        var insert = placeInsert(
          e,
          x: number('x'),
          y: number('y'),
          scaleX: sx,
          scaleY: sy,
          rotation: angle('rotation'),
        );
        if (get<Map<String, dynamic>>('attributes') case final attributes?) {
          if (attributes.isEmpty) {
            throw const AgentRefusal('Supply attribute tags and text.');
          }
          final texts = List<String?>.filled(e.attributes.length, null);
          for (final MapEntry(:key, :value) in attributes.entries) {
            final match = e.attributes.indexed
                .where(
                  (p) =>
                      p.$2 is CadAttribute && (p.$2 as CadAttribute).tag == key,
                )
                .singleOrNull;
            if (match == null ||
                (match.$2 as CadAttribute).constant ||
                value is! String) {
              throw AgentRefusal(
                'Give text for a unique editable attribute. Check "$key".',
              );
            }
            texts[match.$1] = value;
          }
          insert = withAttributeValues(insert, texts);
        }
        return insert;
      case CadDimension():
        allow('text style');
        var dim = e;
        if (get<String>('style') case final name?) {
          final style = d.dimStyle(name);
          if (style == null) {
            throw const AgentRefusal(
              'Choose a defined dimension style from get_state.',
            );
          }
          dim = restyleDimension(e, style);
        }
        final text = get<String>('text');
        if (text == null) return dim;
        return dim.copyWith(text: text.trim() == '<>' ? '' : text).redrawn() ??
            (throw const AgentRefusal(
              'Cannot redraw this dimension. Leave its text unchanged.',
            ));
      case CadViewport():
        allow(
          'name center_x center_y width height scale direction style on locked',
        );
        if (e.locked &&
            (values.containsKey('direction') || values.containsKey('scale'))) {
          throw const AgentRefusal(
            'Unlock the viewport before setting direction or scale.',
          );
        }
        var v = e;
        if (values.containsKey('width') || values.containsKey('height')) {
          final b = viewportBounds(v);
          v = resizeViewport(
            v,
            CadBounds()
              ..add(b.minX, b.maxY)
              ..add(
                b.minX + (size('width') ?? v.width),
                b.maxY - (size('height') ?? v.height),
              ),
          );
        }
        if (values.containsKey('center_x') || values.containsKey('center_y')) {
          final by = point(v.center, 'center_') - v.center;
          v = transformEntity(v, CadTransforms.move(by.x, by.y)) as CadViewport;
        }
        if (choice('direction', CadStandardView.values) case final from?) {
          v = c.viewportFrom(v, from);
        }
        if (size('scale') case final s?) {
          v = scaleViewport(
            v,
            s * (c.layout == null ? 1 : fullSizeScale(d, c.layout!)),
          );
        }
        return copyViewport(
          v,
          name: get<String>('name')?.trim(),
          style: choice('style', CadViewStyle.values),
          on: get<bool>('on'),
          locked: get<bool>('locked'),
        );
      default:
        throw AgentRefusal('For ${kindOf(e)} set only ${_common.join(", ")}.');
    }
  }
}
