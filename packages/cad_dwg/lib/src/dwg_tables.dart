part of 'dwg_writer.dart';

extension _Tables on _Writer {
  int color(CadColor c, {bool layer = false, bool count = true}) {
    if (c is CadTrueColor) {
      if (count) reduce('RGB');
      var best = 1, distance = 1 << 24;
      for (var i = 1; i <= 255; i++) {
        final rgb = aciToRgb(i);
        var sum = 0;
        for (final shift in [0, 8, 16]) {
          final delta = ((rgb >> shift) & 255) - ((c.rgb >> shift) & 255);
          sum += delta * delta;
        }
        if (sum < distance) {
          best = i;
          distance = sum;
        }
      }
      return best;
    }
    if (c is CadIndexColor && c.index > 0 && c.index <= 255) return c.index;
    if (!layer && c == CadColor.byBlock) return 0;
    if ((layer || c != CadColor.byLayer) && count) reduce('ACI');
    return layer ? 7 : 256;
  }

  static final _weights = {
    for (final i in [29, 30, 31, for (var j = 0; j < 24; j++) j])
      lineweightFromIndex(i): i,
  };

  int weight(int v) {
    final index = _weights[v];
    if (index != null) return index;
    reduce('LINEWEIGHT');
    return 31;
  }

  int layer(String name) {
    if (!layers.ids.containsKey(layers.key(name))) {
      layers.add(name, CadLayer(name));
      reduce('LAYER');
    }
    return layers[name];
  }

  int textStyle(String name) {
    if (!styles.ids.containsKey(styles.key(name))) {
      styles.add(name, CadTextStyle(name));
      reduce('STYLE');
    }
    return styles[name];
  }

  int ltype(String name) {
    if (!types.ids.containsKey(types.key(name))) {
      types.add(name, CadLinetype(name));
      reduce('LTYPE');
    }
    return types[name];
  }

  R15Object record(int id, int control, String name, {int dictionary = 0}) {
    final o = R15Object(id, _controls[control - 1] + 1)
      ..object(control, dictionary: dictionary);
    o.data
      ..tv(name)
      ..bit(true)
      ..bs(0)
      ..bit(false);
    o.refs.pointer(0); // xref
    return o;
  }

  void control(int id, Iterable<int> entries, [List<int> special = const []]) {
    final o = R15Object(id, _controls[id - 1])..object(0);
    o.data.bl(entries.length);
    if (id == 9) o.data.rc(0); // extra DIMSTYLE handles
    entries.forEach(o.refs.entry);
    special.forEach(o.refs.own);
    put(o);
  }

  void dict(
    int id,
    int owner,
    Map<String, int> items, {
    bool hard = false,
    int? defaultEntry,
  }) {
    final o = R15Object(
      id,
      defaultEntry == null ? DwgType.dictionary : r15DefaultDictionary,
    )..object(owner, reactor: owner == _root);
    o.data
      ..bl(items.length)
      ..bs(1)
      ..rc(hard ? 1 : 0);
    items.keys.forEach(o.data.tv);
    items.values.forEach(hard ? o.refs.own : o.refs.entry);
    if (defaultEntry != null) o.refs.pointer(defaultEntry);
    put(o);
  }

  String safeText(String text) {
    if (text.contains('\x00') || ansi(text).length > 32766) {
      omit('TEXT');
      return '';
    }
    return text;
  }

  // R15 MLINESTYLE refers to linetypes by their position in the
  // control object, excluding its final two special references.
  void multilineTable() {
    final names = CadTableNames();
    final entries = <String, int>{};
    for (final MapEntry(key: style, value: id) in mlineStyles.entries) {
      final key = id.toString();
      final name = names.add(
        key,
        fixed: CadTableNames().add(
          ansi(style.name).length > 240 ? 'Style_$key' : style.name,
        ),
      );
      if (name != style.name) reduce('NAME');
      entries[name] = id;
      final m = R15Object(id, DwgType.mlineStyle)
        ..object(_mlines, reactor: true);
      m.data
        ..tv(name)
        ..tv(safeText(style.description))
        ..bs(swapMLineFlags(style.flags))
        ..bs(color(style.fillColor))
        ..bd(style.startAngle)
        ..bd(style.endAngle)
        ..rc(style.elements.length);
      for (final element in style.elements) {
        final lt = element.linetype;
        var index = lt.isByBlock ? 0x7ffe : 0x7fff;
        if (lt.name case final name?) {
          final target = ltype(name);
          final order = types.ids.values
              .where((h) => h != types['ByLayer'] && h != types['ByBlock'])
              .toList();
          index = order.indexOf(target);
          if (index < 0 || index >= 0x7ffe) {
            reduce('LTYPE');
            index = 0x7fff;
          }
        }
        // Use the full BD form even for 0 and 1. Some readers reject a
        // short array of compressed offsets as truncated.
        m.data
          ..bb(0)
          ..rd(element.offset)
          ..bs(color(element.color))
          ..bs(index);
      }
      put(m);
    }
    dict(_mlines, _root, entries);
  }

  void tables() {
    multilineTable();
    for (final l in layers.values.values) {
      final o = record(layers[l.name], 2, layers.names[l.name]);
      if (l.opacity != CadOpacity.opaque) reduce('TRANSPARENCY');
      o.data
        ..bs(
          (l.frozen ? 1 : 0) |
              (l.on ? 0 : 2) |
              (l.locked ? 8 : 0) |
              (l.plottable ? 16 : 0) |
              (weight(l.lineweight) << 5),
        )
        ..bs(color(l.color, layer: true));
      o.refs
        ..pointer(_normalPlot)
        ..pointer(ltype(l.linetype));
      put(o);
    }
    for (final t in types.values.values) {
      final o = record(types[t.name], 4, types.names[t.name]);
      var pattern = t.pattern;
      if (pattern.length > 255 ||
          !_valid(t.patternLength) ||
          pattern.isNotEmpty && t.patternLength == 0) {
        reduce('LTYPE');
        pattern = const [];
      }
      o.data
        ..tv(safeText(t.description))
        ..bd(pattern.isEmpty ? 0 : t.patternLength)
        ..rc(65)
        ..rc(pattern.length);
      for (final length in pattern) {
        o.data
          ..bd(length)
          ..bs(0)
          ..rd(0)
          ..rd(0)
          ..bd(1)
          ..bd(0)
          ..bs(0);
        o.refs.pointer(0);
      }
      o.data.bytes(Uint8List(256));
      put(o);
    }
    for (final s in dims.values.values) {
      final o = record(dims[s.name], 9, dims.names[s.name]);
      dimensionVars(o.data, o.refs, s);
      o.data.bit(false);
      put(o);
    }
    for (final s in styles.values.values) {
      final o = record(styles[s.name], 3, styles.names[s.name]);
      if (s.typeface.isNotEmpty || s.bold || s.italic) reduce('FONT');
      final valid =
          [s.height, s.widthFactor, s.oblique].every(_valid) &&
          s.height >= 0 &&
          s.widthFactor > 0;
      if (!valid) reduce('STYLE');
      o.data
        ..bit(false)
        ..bit(false)
        ..bd(valid ? s.height : 0)
        ..bd(valid ? s.widthFactor : 1)
        ..bd(valid ? s.oblique : 0)
        ..rc(0)
        ..bd(2.5)
        ..tv(safeText(s.font))
        ..tv(safeText(s.bigFont));
      put(o);
    }
    control(1, spaces.skip(2).map((s) => s.id), [model.id, paper.id]);
    control(2, layers.ids.values);
    control(3, styles.ids.values);
    final special = [types['ByLayer'], types['ByBlock']];
    control(4, types.ids.values.where((id) => !special.contains(id)), special);
    control(5, []);
    control(6, []);
    control(7, [_active]);
    control(8, [_appId]);
    control(9, dims.ids.values);
    control(10, vx);
    final app = record(_appId, 8, 'ACAD');
    app.data.rc(0);
    put(app);
    dict(_root, 0, {
      'ACAD_GROUP': _groups,
      'ACAD_MLINESTYLE': _mlines,
      'ACAD_LAYOUT': _layouts,
      'ACAD_PLOTSETTINGS': _settings,
      'ACAD_PLOTSTYLENAME': _plots,
    });
    dict(_plots, _root, {'Normal': _normalPlot}, defaultEntry: _normalPlot);
    put(R15Object(_normalPlot, r15Placeholder)..object(_plots, reactor: true));
    for (final id in [_groups, _settings]) {
      dict(id, _root, {});
    }
    dict(_layouts, _root, {
      for (final s in spaces)
        if (s.layout != 0) s.sheet?.name ?? 'Model': s.layout,
    });
    activeView();
  }

  void activeView() {
    final b = model.box;
    final v = modelView ?? d.modelView;
    if (v != null &&
        _direction(v.direction) &&
        _point(v.target) &&
        _point(v.center) &&
        v.center.z == 0 &&
        v.height > 0 &&
        v.aspect > 0 &&
        [v.twist, v.height, v.height * v.aspect].every(_valid)) {
      view = v;
      if (CadViewStyle.ofRenderMode(v.style.renderMode) != v.style) {
        reduce('VIEW');
      }
    } else {
      if (v != null) reduce('VIEW');
      final size = b.max - b.min;
      view = CadModelView(
        center: CadVec3(b.min.x + size.x / 2, b.min.y + size.y / 2),
        height: math.max(1, math.max(size.y, size.x / 1.5) * 1.1),
      );
    }
    final o = record(_active, 7, '*Active');
    const step = CadVec3(10, 10);
    o.data
      ..bd(view.height)
      ..bd(view.height * view.aspect)
      ..rd2(view.center)
      ..bd3(view.target)
      ..bd3(view.direction)
      ..bd(view.twist)
      ..bd(50)
      ..bd(0)
      ..bd(0)
      ..bit(view.perspective)
      ..bits(0, 3)
      ..rc(view.style.renderMode)
      ..rd2(_zero)
      ..rd2(const CadVec3(1, 1))
      ..bit(false)
      ..bs(100)
      ..bit(true)
      ..bb(2)
      ..bit(false)
      ..rd2(step)
      ..bit(false)
      ..bit(false)
      ..bs(0)
      ..bd(0)
      ..rd2(_zero)
      ..rd2(step)
      ..bit(false)
      ..bit(true)
      ..bd3(_zero)
      ..bd3(_x)
      ..bd3(_y)
      ..bd(0)
      ..bs(0);
    o.refs
      ..pointer(0)
      ..pointer(0);
    put(o);
  }

  // Header defaults and DIMSTYLE use the same order up to DIMATFIT.
  void dimensionVars(
    BitWriter w,
    BitWriter refs,
    CadDimStyle style, {
    bool header = false,
  }) {
    var s = style;
    if (style.values.values.any((v) => v is num && !_valid(v.toDouble()))) {
      if (!header) reduce('DIMSTYLE');
      s = const CadDimStyle('Standard');
    }
    void shorts(List<int> codes) {
      for (final code in codes) {
        final n = s.integer(code);
        if (!header && (n < -32768 || n > 32767)) reduce('DIMSTYLE');
        w.bs(n.clamp(-32768, 32767));
      }
    }

    void bits(List<int> codes) {
      for (final code in codes) {
        w.bit(s.flag(code));
      }
    }

    w
      ..tv(safeText(s.string(3)))
      ..tv(safeText(s.string(4)));
    for (var i = 40; i <= 48; i++) {
      w.bd(s.number(i));
    }
    bits([71, 72, 73, 74, 75, 76]);
    shorts([77, 78, 79]);
    for (var i = 140; i <= 148; i++) {
      w.bd(s.number(i));
    }
    bits([170]);
    shorts([171]);
    bits([172, 173, 174, 175]);
    for (var i = 176; i <= 178; i++) {
      w.bs(color(s.color(i), count: !header));
    }
    shorts([179, 271, 272, 273, 274, 275, 276, 277, 278, 279, 280]);
    bits([281, 282]);
    shorts([283, 284, 285, 286]);
    bits([288]);
    shorts([289]);
    refs.pointer(textStyle(s.textStyle));
    for (var i = 341; i <= 344; i++) {
      final name = s.string(i);
      final block = blocks[name] ?? folded[name.toUpperCase()];
      if (!header && name.isNotEmpty && block == null) reduce('ARROW');
      refs.pointer(block?.id ?? 0);
    }
    shorts([371, 372]);
  }

  BitWriter header() {
    final w = BitWriter()
      ..bd(412148564080)
      ..bd(1)
      ..bd(1)
      ..bd(1);
    for (var i = 0; i < 4; i++) {
      w.tv('');
    }
    w
      ..bl(24)
      ..bl(0)
      ..pointer(0)
      ..bb(2)
      ..bits(0x1a, 7)
      ..bits(8, 4)
      ..bb(1)
      ..bits(5, 3)
      ..bb(0);
    // PROXYGRAPHICS through TEXTQLTY, then LTSCALE through CELTSCALE.
    for (final n in [
      1,
      3020,
      2,
      4,
      0,
      0,
      1,
      0,
      0,
      0,
      0,
      0,
      0,
      8,
      6,
      6,
      6,
      6,
      6,
      6,
      3,
      70,
      0,
      64,
      4,
      0,
      50,
    ]) {
      w.bs(n);
    }
    for (final n in <double>[
      scale,
      2.5,
      1,
      1,
      ...List.filled(14, 0.0),
      0.5,
      1,
      1,
    ]) {
      w.bd(n);
    }
    w.tv('');
    for (var i = 0; i < 8; i++) {
      w.bl(0);
    }
    w
      ..bs(256)
      ..handle(0, next)
      ..pointer(layers['0'])
      ..pointer(styles['Standard'])
      ..pointer(types['ByLayer'])
      ..pointer(dims['Standard'])
      ..pointer(_standardMline)
      ..bd(0);
    for (final space in [paper, model]) {
      w
        ..bd3(_zero)
        ..bd3(space.box.min)
        ..bd3(space.box.max)
        ..rd2(_zero)
        ..rd2(const CadVec3(420, 297))
        ..bd(0)
        ..bd3(_zero)
        ..bd3(_x)
        ..bd3(_y)
        ..pointer(0)
        ..pointer(0)
        ..bs(0)
        ..pointer(0);
      for (var i = 0; i < 6; i++) {
        w.bd3(_zero);
      }
    }
    dimensionVars(w, w, dims.values[dims.key('Standard')]!, header: true);
    for (var i = 1; i <= 10; i++) {
      w.own(i);
    }
    w
      ..pointer(_groups)
      ..pointer(_mlines)
      ..own(_root)
      ..bs(1)
      ..bs(70)
      ..tv('')
      ..tv('')
      ..pointer(_layouts)
      ..pointer(_settings)
      ..pointer(_plots)
      ..bl(0x2a1d)
      ..bs(d.units.index)
      ..bs(0)
      ..tv('')
      ..tv('')
      ..pointer(paper.id)
      ..pointer(model.id)
      ..pointer(types['ByLayer'])
      ..pointer(types['ByBlock'])
      ..pointer(types['Continuous']);
    // ODA ch. 9 calls these optional. All checked R2000 files have four
    // BS values here, and GDAL reads them before looking for the CRC.
    // Values differ between files. One uses -1 for all four.
    for (var i = 0; i < 4; i++) {
      w.bs(0xffff);
    }
    return w;
  }

  void writeSpace(_Space s) {
    final b = s.block, items = s.entities;
    var dictionary = 0;
    if (b.source case final source?) {
      try {
        final bytes = encodePartRecord(source, DwgVersion.r2000);
        s.source = source;
        dictionary = next++;
        final x = R15Object(next++, DwgType.xrecord)
          ..object(dictionary, reactor: true);
        dict(dictionary, s.id, {'DARTCAD': x.id}, hard: true);
        x.data
          ..bl(bytes.length)
          ..bytes(bytes)
          ..bs(1);
        put(x);
      } on ArgumentError {
        omit('DARTCAD');
      }
    }
    final anonymous = s.layout == 0 && s.name.startsWith('*');
    final name = anonymous ? s.name.substring(0, 2) : s.name;
    final o = record(s.id, 1, name, dictionary: dictionary);
    o.data
      ..bit(anonymous)
      ..bit(items.any((e) => e.type == DwgType.attdef))
      ..bit(b.isXref)
      ..bit(b.isXref && b.isOverlay)
      ..bit(false) // 0 asks the host to load an xref
      ..bd3(b.basePoint)
      ..tv(b.isXref ? b.xrefPath : '');
    for (final _ in s.inserts) {
      o.data.rc(1);
    }
    o.data
      ..rc(0)
      ..tv('')
      ..bl(0);
    // ODA 20.4.52. Xrefs omit both entity links, even null handles.
    o.refs.own(s.begin);
    if (!b.isXref) {
      o.refs
        ..soft(items.firstOrNull?.id ?? 0)
        ..soft(items.lastOrNull?.id ?? 0);
    }
    o.refs.own(s.end);
    s.inserts.forEach(o.refs.soft);
    o.refs.pointer(s.layout);
    put(o);
    final mode = s == model
        ? 2
        : s == paper
        ? 1
        : 0;
    entity(
      s.begin,
      DwgType.block,
      s.id,
      mode,
      _defaultProps,
      BitWriter()..tv(name),
    );
    entity(s.end, DwgType.endblk, s.id, mode, _defaultProps, BitWriter());
    chain(items, s.id, mode);
    if (s.layout != 0) layout(s);
  }

  void layout(_Space s) {
    final o = R15Object(s.layout, r15Layout)..object(_layouts, reactor: true);
    final l = s.sheet, p = l?.page, win = p?.window;
    final ratio = l?.unitsPerMm ?? 1.0;
    final size = CadVec3((p?.width ?? 420) * ratio, (p?.height ?? 297) * ratio);
    o.data
      ..tv('')
      ..tv('')
      ..bs(
        (p?.centered == true ? 4 : 0) |
            (p?.scaleToFit == true ? 16 : 0) |
            (l == null ? 1024 : 0),
      )
      ..bd(p?.left ?? 0)
      ..bd(p?.bottom ?? 0)
      ..bd(p?.right ?? 0)
      ..bd(p?.top ?? 0)
      ..bd(p?.width ?? 0)
      ..bd(p?.height ?? 0)
      ..tv('')
      ..bd(p?.offsetX ?? 0)
      ..bd(p?.offsetY ?? 0)
      ..bs(1)
      ..bs(0)
      ..bs(switch (p?.area) {
        CadPlotArea.window => 4,
        CadPlotArea.extents => 1,
        _ => l == null ? 0 : 5,
      })
      ..bd(win?.minX ?? 0)
      ..bd(win?.minY ?? 0)
      ..bd(win?.maxX ?? 0)
      ..bd(win?.maxY ?? 0)
      ..tv('')
      ..bd(1)
      ..bd(ratio)
      ..tv('')
      ..bs(p?.scaleToFit == true ? 0 : 16)
      ..bd(1 / ratio)
      ..bd(0)
      ..bd(0)
      ..tv(l?.name ?? 'Model')
      ..bl(l?.tabOrder ?? 0)
      ..bs(1)
      ..bd3(_zero)
      ..rd2(_zero)
      ..rd2(size)
      ..bd3(_zero)
      ..bd3(_x)
      ..bd3(_y)
      ..bd(0)
      ..bs(0)
      ..bd3(s.box.min)
      ..bd3(s.box.max);
    o.refs
      ..soft(s.id)
      ..soft(s.viewport)
      ..pointer(0)
      ..pointer(0);
    put(o);
  }
}
