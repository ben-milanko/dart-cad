import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'dxf_data.dart';
import 'dxf_tags.dart';

/// [d] with what its layouts show of model space through block references
/// turned into viewports, or [d] itself when there is nothing to turn.
///
/// A DGN sheet shows its design model as a clipped reference. In DXF a
/// block can't be model space itself, only a copy of it, so sheets would
/// stop following the model; a viewport is AutoCAD's own way to show it,
/// cropped to its window. References a viewport can't stand for (not
/// cropped to an upright rectangle, mirrored or stretched) stay blocks.
CadDrawing sheetViewsAsViewports(CadDrawing d) {
  final views = <String, CadBlock>{
    for (final b in d.blocks.values)
      if (identical(b.entities, d.modelSpace) ||
          identical(
            b.viewOf == null ? null : d.block(b.viewOf!)?.entities,
            d.modelSpace,
          ))
        b.name.toUpperCase(): b,
  };
  if (views.isEmpty) return d;

  final blocks = {...d.blocks};
  var turned = false;
  for (final l in d.layouts) {
    final sheet = d.block(l.block);
    if (sheet == null) continue;
    final entities = [
      for (final e in sheet.entities)
        (e is CadInsert ? _viewport(e, views[e.block.toUpperCase()]) : null) ??
            e,
    ];
    final windows = entities.whereType<CadViewport>();
    // The first viewport of a layout is the sheet itself. One that has some
    // already keeps that, ahead of the ones that were references.
    final own = sheet.entities.whereType<CadViewport>();
    if (windows.length == own.length) continue;
    final itself = own.firstOrNull ?? _sheetItself(windows);
    turned = true;
    blocks[sheet.name] = CadBlock(
      sheet.name,
      basePoint: sheet.basePoint,
      entities: [
        itself,
        for (final e in entities)
          if (!identical(e, itself)) e,
      ],
    );
  }
  if (!turned) return d;

  // The copies of the model nothing shows any more.
  final layouts = {for (final l in d.layouts) l.block.toUpperCase()};
  final used = {
    for (final b in blocks.values)
      // Copies hold the same references as model space.
      if (!views.containsKey(b.name.toUpperCase()))
        for (final e in b.entities)
          if (e is CadInsert) e.block.toUpperCase(),
    for (final e in d.modelSpace)
      if (e is CadInsert) e.block.toUpperCase(),
  };
  for (final MapEntry(:key, value: b) in views.entries) {
    if (!used.contains(key) && !layouts.contains(key)) blocks.remove(b.name);
  }

  final data = switch (d.formatData) {
    final DxfDrawingData x => x,
    // Dashes keep their size relative to the model, as in the reference.
    _ => DxfDrawingData()..header[r'$PSLTSCALE'] = const DxfTag(70, '0'),
  };
  return CadDrawing(
    format: d.format,
    version: d.version,
    layers: {
      ...d.layers,
      if (d.layer(_frameLayer) == null)
        _frameLayer: const CadLayer(_frameLayer, plottable: false),
    },
    linetypes: d.linetypes,
    textStyles: d.textStyles,
    dimStyles: d.dimStyles,
    blocks: blocks,
    modelSpace: d.modelSpace,
    layouts: d.layouts,
    diagnostics: d.diagnostics,
    units: d.units,
    initialLayout: d.initialLayout,
    modelUnitsPerMm: d.modelUnitsPerMm,
    linetypeScale: d.linetypeScale,
    omitted: d.omitted,
    simplified: d.simplified,
    formatData: data,
  );
}

/// AutoCAD draws a viewport's frame on the viewport's layer, and never
/// plots this one.
const _frameLayer = 'Defpoints';

CadViewport? _viewport(CadInsert e, CadBlock? view) {
  final s = e.scale.x;
  if (view == null ||
      s <= 0 ||
      (e.scale.y - s).abs() > 1e-9 * s ||
      e.rows != 1 ||
      e.columns != 1 ||
      e.attributes.isNotEmpty ||
      !e.normal.isUnitZ) {
    return null;
  }
  final box = _uprightBox(e.clip);
  if (box == null) return null;
  final (x0, y0, x1, y1) = box;
  final center = CadVec3((x0 + x1) / 2, (y0 + y1) / 2);
  // The reference puts a model point p at position + s * R(p - base), a
  // viewport at center + s * (R(p) - viewCenter).
  final c = math.cos(e.rotation), n = math.sin(e.rotation);
  final b = view.basePoint;
  return CadViewport(
    CadEntityProps(layer: _frameLayer, visible: e.props.visible),
    center: center,
    width: x1 - x0,
    height: y1 - y0,
    viewCenter: CadVec3(
      (center.x - e.position.x) / s + c * b.x - n * b.y,
      (center.y - e.position.y) / s + n * b.x + c * b.y,
    ),
    viewHeight: (y1 - y0) / s,
    twist: -e.rotation,
    frozenLayers: view.hiddenLayers.toList(),
  );
}

/// The box [clip] is, when it is an upright rectangle (closed or not).
(double, double, double, double)? _uprightBox(List<CadVec3> clip) {
  if (clip.length < 4) return null;
  var x0 = clip.first.x, x1 = x0, y0 = clip.first.y, y1 = y0;
  for (final p in clip) {
    x0 = math.min(x0, p.x);
    x1 = math.max(x1, p.x);
    y0 = math.min(y0, p.y);
    y1 = math.max(y1, p.y);
  }
  final tol = 1e-6 * math.max(x1 - x0, y1 - y0);
  if (x1 - x0 <= tol || y1 - y0 <= tol) return null;
  bool same(double a, double b) => (a - b).abs() <= tol;
  final n = same(clip.first.x, clip.last.x) && same(clip.first.y, clip.last.y)
      ? clip.length - 1
      : clip.length;
  if (n != 4) return null;
  for (var i = 0; i < 4; i++) {
    final p = clip[i], q = clip[(i + 1) % 4];
    final corner =
        (same(p.x, x0) || same(p.x, x1)) && (same(p.y, y0) || same(p.y, y1));
    // Each side runs along one axis, turning at every corner.
    if (!corner || same(p.x, q.x) == same(p.y, q.y)) return null;
    if (same(p.x, q.x) == same(q.x, clip[(i + 2) % 4].x)) return null;
  }
  return (x0, y0, x1, y1);
}

/// The viewport AutoCAD expects first in a layout, for the paper itself.
CadViewport _sheetItself(Iterable<CadViewport> windows) {
  var x0 = double.infinity, y0 = double.infinity;
  var x1 = double.negativeInfinity, y1 = double.negativeInfinity;
  for (final v in windows) {
    x0 = math.min(x0, v.center.x - v.width / 2);
    x1 = math.max(x1, v.center.x + v.width / 2);
    y0 = math.min(y0, v.center.y - v.height / 2);
    y1 = math.max(y1, v.center.y + v.height / 2);
  }
  final center = CadVec3((x0 + x1) / 2, (y0 + y1) / 2);
  return CadViewport(
    const CadEntityProps(layer: _frameLayer),
    center: center,
    width: x1 - x0,
    height: y1 - y0,
    viewCenter: center,
    viewHeight: y1 - y0,
  );
}
