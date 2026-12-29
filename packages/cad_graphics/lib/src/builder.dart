import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'arc_span.dart';
import 'dimension_text.dart';
import 'display_list.dart';
import 'hatch.dart';
import 'shade.dart';
import 'shx.dart';
import 'tessellate.dart';
import 'viewport_outline.dart';
import 'text_codes.dart';
import 'text_format.dart';
import 'transform.dart';

/// Inherited state while expanding block references.
class _Ctx {
  const _Ctx(
    this.m, {
    this.layer,
    this.color = foregroundColor,
    this.lineweight = CadLineweight.byDefault,
    this.linetype,
    this.opacity = CadOpacity.opaque,
    this.depth = 0,
    this.place,
    this.skins,
    this.faceEdges,
    this.knownEdges = false,
  });

  final CadMatrix m;

  /// The block reference this is the content of, for a 3D view.
  final CadPlace? place;

  /// The faces drawn one by one in this block so far, by layer, colour and
  /// opacity: together they are the skin of a part, which can be smooth.
  final Map<(String, int, int), CadSkin>? skins;

  /// Visible edges of faces (and lines on parts with surfaces) in this block
  /// so far, by layer, colour, lineweight and opacity: batched into one
  /// [CadSegments] per style instead of thousands of 2-point [CadStroke]s.
  final Map<(String, int, int, int), _FaceEdges>? faceEdges;

  /// Whether the faces here hide just those edges that aren't sharp. Other
  /// programs hide more or less than that.
  final bool knownEdges;

  /// Layer that layer-"0" entities inside the block take on.
  final String? layer;

  /// Resolved colour ByBlock entities take on.
  final int color;
  final int lineweight;

  /// Resolved linetype name ByBlock entities take on; null is continuous.
  final String? linetype;

  /// Resolved opacity ByBlock entities take on.
  final int opacity;
  final int depth;
}

/// Where [vp] draws model space on its sheet.
CadMatrix viewportMatrix(CadViewport vp) {
  final s = vp.scale;
  final ocs = CadMatrix.ocs(vp.viewDirection);
  // Inverse of the OCS rotation is its transpose.
  final toView = CadMatrix(
    ocs.a,
    ocs.d,
    ocs.g,
    0,
    ocs.b,
    ocs.e,
    ocs.h,
    0,
    ocs.c,
    ocs.f,
    ocs.i,
    0,
  );
  return CadMatrix.translation(vp.center.x, vp.center.y) *
      CadMatrix.scale(s, s, s) *
      CadMatrix.translation(-vp.viewCenter.x, -vp.viewCenter.y) *
      CadMatrix.rotationZ(vp.twist) *
      toView *
      CadMatrix.translation(
        -vp.viewTarget.x,
        -vp.viewTarget.y,
        -vp.viewTarget.z,
      );
}

/// What each entity of a space drew, to use again for those that still draw
/// the same.
class CadKept {
  /// Takes over from [was] what the entities that [same] accepts drew.
  CadKept(this._was, this._same);

  CadKept? _was;
  final bool Function(CadEntity e) _same;
  final _drawn =
      Map<
        CadEntity,
        ({
          List<CadPrimitive> out,
          List<CadPrimitive> behind,
          Set<String> layers,
        })
      >.identity();
}

/// Builds a [CadDisplayList] for model space or one layout of a drawing.
class CadDisplayListBuilder {
  CadDisplayListBuilder(
    this.drawing, {
    this.maxDepth = 16,
    this.defaultLineweight = 0,
    this.hidden = const {},
    this.spatial = false,
    List<String> frozenLayers = const [],
    Map<String, CadLayerLook> layerLooks = const {},
  }) : _frozenHere = {for (final l in frozenLayers) l.toUpperCase()},
       _looksHere = _keyed(layerLooks);

  final CadDrawing drawing;

  /// Nesting limit for block references (guards against cycles).
  final int maxDepth;

  /// What the "Default" lineweight draws as, in hundredths of a millimetre.
  final int defaultLineweight;

  /// Entities of model space or a layout to leave out, also where viewports
  /// show them.
  final Set<CadEntity> hidden;

  /// Whether to say where everything is in space ([CadPrimitive.spatial]),
  /// and to give the faces of parts ([CadSkin]), for a 3D view.
  final bool spatial;

  /// Layers left out, with everything in the blocks placed on them: those a
  /// viewport freezes, when model space is built as seen through it.
  final Set<String> _frozenHere;

  /// How layers show instead of as they say, by upper-case names: likewise.
  final Map<String, CadLayerLook> _looksHere;

  static Map<String, CadLayerLook> _keyed(Map<String, CadLayerLook> looks) => {
    for (final MapEntry(:key, :value) in looks.entries)
      key.toUpperCase(): value,
  };

  final _out = <CadPrimitive>[];
  var _layers = <String>{};
  String? _lastLayer;
  final _expanding = <String>{};

  void _noteLayer(String layer) {
    if (identical(layer, _lastLayer)) return;
    _lastLayer = layer;
    _layers.add(layer);
  }

  /// Builds model space. With [kept], in a list for [spatial] views, the
  /// objects it has are the same ones as before, and it gets the rest.
  CadDisplayList buildModel({CadKept? kept}) => _build(
    drawing.modelSpace,
    unitsPerMm: drawing.modelUnitsPerMm,
    kept: spatial ? kept : null,
  );

  /// Builds the paper space of [layout], with model space drawn through
  /// its viewports but for [except]. [model] is model space as [buildModel]
  /// gives it, to save building it again.
  CadDisplayList buildLayout(
    CadLayout layout, {
    CadViewport? except,
    CadDisplayList? model,
  }) {
    if (model != null) {
      _planModel = model.primitives;
      _planModelLayers = model.layers.toSet();
    }
    return _build(
      drawing.block(layout.block)?.entities ?? const [],
      paper: true,
      except: except,
      unitsPerMm: layout.unitsPerMm,
    );
  }

  /// Builds what [block] holds, as if it were a space: at its own scale, with
  /// the tags of its attribute definitions.
  CadDisplayList buildBlock(CadBlock block) =>
      _build(block.entities, unitsPerMm: drawing.modelUnitsPerMm);

  /// Builds just [entities] (previews of new or edited entities), resolved
  /// against the drawing's layers and blocks. Endless lines are drawn past
  /// [around], the extents of what they are shown with.
  CadDisplayList buildEntities(
    List<CadEntity> entities, {
    double? unitsPerMm,
    CadBounds? around,
  }) => _build(entities, unitsPerMm: unitsPerMm, around: around);

  static const _root = _Ctx(CadMatrix.identity);

  /// Layers frozen in the viewport being drawn.
  late Set<String> _frozen = _frozenHere;

  /// How that viewport shows layers.
  late Map<String, CadLayerLook> _looks = _looksHere;

  /// Resolved layer defaults for the current [_looks], keyed by exact layer
  /// name so repeated lookups avoid `toUpperCase()`.
  final _layerStyles = <String, _LayerStyle>{};

  /// Unscaled linetype patterns keyed by exact linetype name; null means
  /// continuous/solid.
  final _rawPatterns = <String, List<double>?>{};

  late final double _drawingLinetypeScale = drawing.linetypeScale > 0
      ? drawing.linetypeScale
      : 1.0;

  _LayerStyle _layerStyle(String name) {
    final cached = _layerStyles[name];
    if (cached != null) return cached;
    final base = drawing.layer(name);
    final CadLayer? l;
    if (_looks.isEmpty) {
      l = base;
    } else {
      final look = _looks[name.toUpperCase()];
      l = look == null ? base : look.of(base ?? CadLayer(name));
    }
    final int color;
    if (l == null) {
      color = foregroundColor;
    } else {
      final c = l.color;
      if (c is CadIndexColor && c.index == 7) {
        color = foregroundColor;
      } else if (c is CadBackgroundColor) {
        color = backgroundColor;
      } else {
        color = c.rgb ?? foregroundColor;
      }
    }
    final opacity = l?.opacity ?? CadOpacity.opaque;
    final rawLw = l?.lineweight ?? CadLineweight.byDefault;
    final lw = rawLw == CadLineweight.byDefault ? defaultLineweight : rawLw;
    final lt = l?.linetype;
    final pat = lt == null ? null : _rawPattern(lt);
    return _layerStyles[name] = _LayerStyle(
      layer: l,
      color: color,
      opacity: opacity,
      rawLineweight: rawLw,
      lineweight: lw,
      linetype: lt,
      rawPattern: pat,
    );
  }

  List<double>? _rawPattern(String name) {
    if (_rawPatterns.containsKey(name)) return _rawPatterns[name];
    final lt = drawing.linetypes[name] ?? _linetypesUpper[name.toUpperCase()];
    final pat = (lt == null || lt.pattern.length < 2 || lt.patternLength <= 0)
        ? null
        : lt.pattern;
    return _rawPatterns[name] = pat;
  }

  CadDisplayList _build(
    List<CadEntity> entities, {
    bool paper = false,
    CadViewport? except,
    double? unitsPerMm,
    CadBounds? around,
    CadKept? kept,
  }) {
    _out.clear();
    _behind.clear();
    _masks.clear();
    _layers.clear();
    _lastLayer = null;
    var firstViewport = true;
    for (final e in entities) {
      if (e is CadViewport) {
        // The first viewport of a layout is the sheet itself.
        final out0 = _out.length;
        if (paper &&
            !firstViewport &&
            !identical(e, except) &&
            !hidden.contains(e)) {
          _viewport(e);
          // Its border shows and plots as anything else on its layer.
          if (e.width > 0 && e.height > 0) _entity(_viewportFrame(e), _root);
        }
        firstViewport = false;
        for (var i = out0; i < _out.length; i++) {
          _out[i].source = e;
        }
        continue;
      }
      if (hidden.contains(e)) continue;
      final out0 = _out.length, behind0 = _behind.length;
      if (kept?._was?._drawn[e] case final was? when kept!._same(e)) {
        _out.addAll(was.out);
        _behind.addAll(was.behind);
        _layers.addAll(was.layers);
        kept._drawn[e] = was;
        continue;
      }
      final layers = _layers;
      if (kept != null) {
        _layers = {};
        _lastLayer = null;
      }
      _entity(e, _root);
      for (var i = out0; i < _out.length; i++) {
        _out[i].source = e;
      }
      for (var i = behind0; i < _behind.length; i++) {
        _behind[i]
          ..source = e
          ..behind = true;
      }
      if (kept != null) {
        kept._drawn[e] = (
          out: _out.sublist(out0),
          behind: _behind.sublist(behind0),
          layers: _layers,
        );
        _layers = layers..addAll(_layers);
        _lastLayer = null;
      }
    }
    kept?._was = null;
    return CadDisplayList(
      _finished(around),
      layers: _layers.toList(),
      unitsPerMm: unitsPerMm,
    );
  }

  static CadEntity _viewportFrame(CadViewport vp) {
    if (vp.boundary case final shape?) return shape;
    final hw = vp.width / 2, hh = vp.height / 2;
    final cx = vp.center.x, cy = vp.center.y;
    return CadPolyline(
      // nanoCAD plots it as the thinnest line, whatever its layer says.
      vp.props.copyWith(lineweight: 0),
      vertices: [
        CadPolylineVertex(cx - hw, cy - hh),
        CadPolylineVertex(cx + hw, cy - hh),
        CadPolylineVertex(cx + hw, cy + hh),
        CadPolylineVertex(cx - hw, cy + hh),
      ],
      closed: true,
    );
  }

  /// Draws model space into [vp]: model -> view (target, direction,
  /// twist) -> paper (centre and scale), clipped to the window.
  void _viewport(CadViewport vp) {
    if (!vp.on || vp.width <= 0 || vp.height <= 0 || vp.viewHeight <= 0) {
      return;
    }
    final m = viewportMatrix(vp);
    if (planViewportCache &&
        vp.viewDirection.isUnitZ &&
        vp.frozenLayers.isEmpty &&
        vp.layerLooks.isEmpty &&
        !_hasSurfaces(vp)) {
      // A plan view: model space drawn once, then mapped by the 2D view
      // transform (sheets often show the same model through many
      // viewports, and every layout of a drawing views the same model).
      final model = _planModel ??= _buildPlanModel();
      final window = _windowInPlan(vp);
      final children = [
        for (final p in model)
          if (_meets(p, window)) _mapPrimitive(p, m),
      ];
      _layers.addAll(_planModelLayers);
      if (children.isEmpty) return;
      _out.add(CadClipGroup(vp.props.layer, viewportOutline(vp), children));
      return;
    }
    final saved = List.of(_out);
    final savedBehind = List.of(_behind);
    final savedMasks = List.of(_masks);
    _out.clear();
    _behind.clear();
    _masks.clear();
    _frozen = {for (final l in vp.frozenLayers) l.toUpperCase()};
    _looks = _keyed(vp.layerLooks);
    _layerStyles.clear();
    final shader = _hasSurfaces(vp) ? CadShader(vp.style) : null;
    _shader = shader;
    final ctx = _Ctx(m);
    _withFaces(() {
      for (final e in drawing.modelSpace) {
        if (hidden.contains(e)) continue;
        _entity(e, ctx);
      }
    });
    _shader = null;
    _frozen = _frozenHere;
    _looks = _looksHere;
    _layerStyles.clear();
    // Notes and flat drawing stay readable on top of the parts.
    final window = _around(vp.center, vp.width, vp.height);
    final children = [
      for (final p in [...?shader?.build(), ..._finished()])
        if (_meets(p, window)) p,
    ];
    _out
      ..clear()
      ..addAll(saved);
    _behind
      ..clear()
      ..addAll(savedBehind);
    _masks
      ..clear()
      ..addAll(savedMasks);
    if (children.isEmpty) return;
    _out.add(CadClipGroup(vp.props.layer, viewportOutline(vp), children));
  }

  /// The box of this size round [c] and half as much again on every side: how
  /// far text reaches is only an estimate.
  static CadBounds _around(CadVec3 c, double width, double height) =>
      CadBounds()
        ..add(c.x - width, c.y - height)
        ..add(c.x + width, c.y + height);

  /// What the plan view [vp] can show of model space.
  static CadBounds _windowInPlan(CadViewport vp) {
    final c = math.cos(vp.twist), s = math.sin(vp.twist);
    final v = vp.viewCenter, w = vp.width / vp.scale, h = vp.viewHeight;
    return _around(
      vp.viewTarget + CadVec3(v.x * c + v.y * s, v.y * c - v.x * s),
      w * c.abs() + h * s.abs(),
      w * s.abs() + h * c.abs(),
    );
  }

  /// Whether [p] can show in [window]. Sheets often look at one corner of a
  /// large model, and the rest would only cost time.
  static bool _meets(CadPrimitive p, CadBounds window) {
    final b = p.reach;
    return b.minX <= window.maxX &&
        b.maxX >= window.minX &&
        b.minY <= window.maxY &&
        b.maxY >= window.minY;
  }

  bool _hasSurfaces(CadViewport vp) =>
      vp.style != CadViewStyle.wireframe && _surfacesExist;

  late final bool _surfacesExist =
      drawing.modelSpace.any((e) => e is CadFace) ||
      drawing.blocks.values.any((b) => b.hasSurfaces || _hasFaces(b));

  static bool _hasFaces(CadBlock b) => b.entities.any((e) => e is CadFace);

  /// Takes the parts of the viewport being drawn, when it covers what is
  /// behind them.
  CadShader? _shader;

  /// Whether what is being drawn is the edges of a part for [_shader].
  bool _partEdges = false;

  /// The faces for [_shader] met so far in the block being drawn, by layer
  /// and colour. Together they are one surface, so that no seams show.
  Map<(String, int), (List<CadVec3>, List<List<int>>)> _faces = {};

  /// Has [draw] draw, and gives the faces in that to [_shader].
  void _withFaces(void Function() draw) {
    final shader = _shader;
    if (shader == null) return draw();
    final saved = _faces;
    _faces = {};
    draw();
    for (final MapEntry(key: (layer, color), value: (points, faces))
        in _faces.entries) {
      shader.addSurface(
        layer,
        color,
        points,
        faces,
        frozenBy: List.of(_frozenInserts),
      );
    }
    _faces = saved;
  }

  /// Frozen layers of the block references being drawn.
  final _frozenInserts = <String>[];

  /// Draw model space once for all plan-view viewports (off only to
  /// compare against the direct path in tests).
  static bool planViewportCache = true;

  /// Model space as seen through plan-view viewports, built once.
  List<CadPrimitive>? _planModel;
  Set<String> _planModelLayers = const {};

  List<CadPrimitive> _buildPlanModel() {
    final saved = List.of(_out);
    final savedBehind = List.of(_behind);
    final savedMasks = List.of(_masks);
    final savedLayers = Set.of(_layers);
    _out.clear();
    _behind.clear();
    _masks.clear();
    _layers.clear();
    _lastLayer = null;
    for (final e in drawing.modelSpace) {
      if (hidden.contains(e)) continue;
      _entity(e, _root);
    }
    final model = _finished();
    _planModelLayers = Set.of(_layers);
    _out
      ..clear()
      ..addAll(saved);
    _behind
      ..clear()
      ..addAll(savedBehind);
    _masks
      ..clear()
      ..addAll(savedMasks);
    _layers
      ..clear()
      ..addAll(savedLayers);
    return model;
  }

  /// [p] mapped by the 2D similarity [m] (a plan viewport).
  static CadPrimitive _mapPrimitive(CadPrimitive p, CadMatrix m) {
    Float64List map(Float64List xy) {
      final out = Float64List(xy.length);
      for (var i = 0; i + 1 < xy.length; i += 2) {
        final x = xy[i], y = xy[i + 1];
        out[i] = m.a * x + m.b * y + m.tx;
        out[i + 1] = m.d * x + m.e * y + m.ty;
      }
      return out;
    }

    List<CadArcSpan>? mapArcs(List<CadArcSpan>? arcs) =>
        arcs == null ? null : [for (final a in arcs) a.mapped(m)];

    (double, double)? from((double, double)? at) => at == null
        ? null
        : (m.a * at.$1 + m.b * at.$2 + m.tx, m.d * at.$1 + m.e * at.$2 + m.ty);

    final CadPrimitive q = switch (p) {
      CadStroke() => CadStroke(
        p.layer,
        p.color,
        map(p.points),
        closed: p.closed,
        lineweight: p.lineweight,
        arcs: mapArcs(p.arcs),
        endlessFrom: from(p.endlessFrom),
      ),
      CadSegments() => CadSegments(
        p.layer,
        p.color,
        map(p.points),
        lineweight: p.lineweight,
        endlessFrom: from(p.endlessFrom),
        ofPart: p.ofPart,
      ),
      CadFill() => CadFill(
        p.layer,
        p.color,
        [for (final r in p.rings) map(r)],
        arcs: p.arcs == null ? null : [for (final a in p.arcs!) mapArcs(a)],
        isBand: p.isBand,
      ),
      CadTextRun() => () {
        final s = m.planarScale;
        return CadTextRun(
          p.layer,
          p.color,
          text: p.text,
          x: m.a * p.x + m.b * p.y + m.tx,
          y: m.d * p.x + m.e * p.y + m.ty,
          height: p.height * s,
          rotation: p.rotation + math.atan2(m.d, m.a),
          widthFactor: p.widthFactor,
          oblique: p.oblique,
          anchorX: p.anchorX,
          anchorY: p.anchorY,
          wrapWidth: p.wrapWidth * s,
          font: p.font,
          bigFont: p.bigFont,
          strokeFonts: p.strokeFonts,
          lineweight: p.lineweight,
          fitWidth: p.fitWidth * s,
          maxWidth: p.maxWidth * s,
          paragraphs: p.paragraphs,
        );
      }(),
      CadRaster() => () {
        final at = map(Float64List.fromList([p.x, p.y]));
        (double, double) turn((double, double) v) =>
            (m.a * v.$1 + m.b * v.$2, m.d * v.$1 + m.e * v.$2);
        return CadRaster(
          p.layer,
          p.color,
          file: p.file,
          x: at[0],
          y: at[1],
          across: turn(p.across),
          up: turn(p.up),
          outline: map(p.outline),
          name: switch (p.name) {
            final n? => _mapPrimitive(n, m) as CadTextRun,
            null => null,
          },
          brightness: p.brightness,
          contrast: p.contrast,
          fade: p.fade,
        );
      }(),
      CadClipGroup() => CadClipGroup(p.layer, map(p.clip), [
        for (final c in p.children) _mapPrimitive(c, m),
      ]),
    };
    return q
      ..behind = p.behind
      ..opacity = p.opacity
      ..frozenBy = p.frozenBy;
  }

  String _layerOf(CadEntity e, _Ctx ctx) =>
      e.props.layer == '0' && ctx.layer != null ? ctx.layer! : e.props.layer;

  int _colorOf(CadEntity e, String layer, _Ctx ctx) =>
      _resolveColor(e.props.color, layer, ctx);

  int _resolveColor(CadColor c, String layer, _Ctx ctx) => switch (c) {
    CadByBlock() => ctx.color,
    CadByLayer() => _layerColor(layer),
    CadIndexColor(:final index) => index == 7 ? foregroundColor : c.rgb,
    CadBackgroundColor() => backgroundColor,
    CadTrueColor(:final rgb) => rgb,
  };

  int _layerColor(String layer) => _layerStyle(layer).color;

  int _opacityOf(CadEntityProps p, String layer, _Ctx ctx) =>
      switch (p.opacity) {
        CadOpacity.byBlock => ctx.opacity,
        CadOpacity.byLayer => _layerStyle(layer).opacity,
        final own => own,
      };

  int _lineweightOf(CadEntity e, String layer, _Ctx ctx) {
    final lw = e.props.lineweight;
    if (lw == CadLineweight.byLayer) return _layerStyle(layer).lineweight;
    final own = lw == CadLineweight.byBlock ? ctx.lineweight : lw;
    return own == CadLineweight.byDefault ? defaultLineweight : own;
  }

  /// Dash pattern of the entity being drawn (linetype pattern times its
  /// linetype scale and the drawing's, in the entity's coordinates), or null
  /// for solid.
  List<double>? _pattern;

  late final Map<String, CadLinetype> _linetypesUpper = {
    for (final l in drawing.linetypes.values) l.name.toUpperCase(): l,
  };

  List<double>? _patternOf(CadEntity e, String? name) {
    if (name == null) return null;
    final pat = _rawPattern(name);
    if (pat == null) return null;
    final own = e.props.linetypeScale;
    final scale = (own > 0 ? own : 1.0) * _drawingLinetypeScale;
    return [for (final d in pat) d * scale];
  }

  /// Most dashes one stroke may be split into before it is drawn solid
  /// (a pattern far finer than the geometry would only cost memory).
  static const maxDashes = 20000;

  void _stroke(
    String layer,
    int color,
    int lw,
    Iterable<CadVec3> pts,
    CadMatrix m, {
    bool closed = false,
    List<CadArcSpan>? arcs,
  }) {
    if (_partEdges) {
      final at = [for (final p in pts) m.map(p)];
      if (closed && at.isNotEmpty) at.add(at.first);
      _layers.add(layer);
      _shader!.addEdge(
        layer,
        color,
        lw < 0 ? 0 : lw,
        at,
        frozenBy: List.of(_frozenInserts),
      );
      return;
    }
    final list = pts is List<CadVec3> ? pts : pts.toList();
    if (list.isEmpty) return;
    if (spatial) {
      _strokeInSpace(layer, color, lw, list, m, closed);
      return;
    }
    final xy = Float64List(list.length * 2);
    for (var i = 0; i < list.length; i++) {
      final p = list[i];
      xy[i * 2] = m.mapX(p.x, p.y, p.z);
      xy[i * 2 + 1] = m.mapY(p.x, p.y, p.z);
    }
    _layers.add(layer);
    final width = lw < 0 ? 0 : lw;
    final pattern = _pattern;
    if (pattern != null && list.length > 1) {
      final dashes = _dash(
        arcs == null ? xy : _refine(xy, arcs, pattern, m.planarScale),
        closed,
        pattern,
        m.planarScale,
      );
      if (dashes != null) {
        if (dashes.isNotEmpty) {
          _out.add(CadSegments(layer, color, dashes, lineweight: width));
        }
        return;
      }
    }
    _out.add(
      CadStroke(
        layer,
        color,
        xy,
        closed: closed,
        lineweight: width,
        arcs: arcs,
      ),
    );
  }

  void _strokeInSpace(
    String layer,
    int color,
    int lw,
    List<CadVec3> pts,
    CadMatrix m,
    bool closed,
  ) {
    var xyz = Float64List(pts.length * 3);
    for (var i = 0; i < pts.length; i++) {
      final p = m.map(pts[i]);
      xyz[i * 3] = p.x;
      xyz[i * 3 + 1] = p.y;
      xyz[i * 3 + 2] = p.z;
    }
    _layers.add(layer);
    final pattern = _pattern;
    final dashes = pattern == null || pts.length < 2
        ? null
        : _dash(xyz, closed, pattern, m.spatialScale, of: 3);
    if (dashes != null) xyz = dashes;
    final xy = Float64List(xyz.length ~/ 3 * 2);
    for (var i = 0, k = 0; i < xy.length; i += 2, k += 3) {
      xy[i] = xyz[k];
      xy[i + 1] = xyz[k + 1];
    }
    final width = lw < 0 ? 0 : lw;
    _out.add(
      (dashes != null
            ? CadSegments(layer, color, xy, lineweight: width)
            : CadStroke(layer, color, xy, closed: closed, lineweight: width))
        ..spatial = CadSpatial(lines: [xyz], ofPart: _ofPart),
    );
  }

  /// Whether what is being drawn is the edges of a part, in space.
  bool _ofPart = false;

  /// [xy] with more points on its [arcs] where they are too large for the
  /// dash [pattern]: dashes are straight, so they have to start and end on
  /// the curve to follow it.
  static Float64List _refine(
    Float64List xy,
    List<CadArcSpan> arcs,
    List<double> pattern,
    double scale,
  ) {
    final longest = pattern.fold(0.0, (m, d) => math.max(m, d.abs())) * scale;
    final counts = [
      for (final a in arcs)
        fineArcSegments(
          a.sweep,
          math.sqrt(
            math.max(a.ux * a.ux + a.uy * a.uy, a.vx * a.vx + a.vy * a.vy),
          ),
          longest / 2000,
          max: maxDashes,
        ),
    ];
    var extra = 0;
    for (var i = 0; i < arcs.length; i++) {
      extra += math.max(0, counts[i] - arcs[i].count);
    }
    if (extra == 0) return xy;
    final out = Float64List(xy.length + extra * 2);
    var from = 0, to = 0;
    for (var i = 0; i < arcs.length; i++) {
      final a = arcs[i], n = counts[i];
      if (n <= a.count) continue;
      // Up to and including the arc's first point.
      final head = (a.first + 1) * 2 - from;
      out.setRange(to, to + head, xy, from);
      to += head;
      for (var k = 1; k < n; k++) {
        final t = a.t0 + a.sweep * k / n;
        out[to++] = a.xAt(t);
        out[to++] = a.yAt(t);
      }
      from = (a.first + a.count) * 2;
    }
    out.setRange(to, out.length, xy, from);
    return out;
  }

  /// The curve through `arcPoints(c, r, a0, a1)`, as a one-element list.
  static List<CadArcSpan>? _circleArc(
    CadVec3 c,
    double r,
    double a0,
    double a1,
    int points,
    CadMatrix m,
  ) {
    final span = CadArcSpan.project(
      m,
      first: 0,
      count: points - 1,
      c: c,
      u: CadVec3(r, 0),
      v: CadVec3(0, r),
      t0: a0,
      sweep: _sweep(a0, a1),
    );
    return span == null ? null : [span];
  }

  /// Counter-clockwise from [a0] to [a1], at most a full turn.
  static double _sweep(double a0, double a1) {
    var sweep = a1 - a0;
    while (sweep <= 0) {
      sweep += 2 * math.pi;
    }
    return math.min(sweep, 2 * math.pi);
  }

  /// The curves of [v]'s bulges, as [_polylinePoints] numbers the points
  /// without a sagitta; null when it is all straight.
  static List<CadArcSpan>? _bulgeArcs(
    List<CadPolylineVertex> v,
    bool closed,
    double z,
    CadMatrix m,
  ) {
    List<CadArcSpan>? out;
    var at = 0;
    final n = closed ? v.length : v.length - 1;
    for (var i = 0; i < n; i++) {
      final a = v[i];
      final arc = a.bulge == 0
          ? null
          : () {
              final b = v[(i + 1) % v.length];
              return bulgeArc(
                CadVec3(a.x, a.y, z),
                CadVec3(b.x, b.y, z),
                a.bulge,
              );
            }();
      if (arc == null) {
        at++;
        continue;
      }
      final count = arcSegments(arc.sweep);
      final span = CadArcSpan.project(
        m,
        first: at,
        count: count,
        c: CadVec3(arc.cx, arc.cy, z),
        u: CadVec3(arc.r, 0),
        v: CadVec3(0, arc.r),
        t0: arc.a0,
        sweep: arc.sweep,
      );
      if (span != null) (out ??= []).add(span);
      at += count;
    }
    return out;
  }

  /// Splits a polyline into dash segments (interleaved x0, y0, x1, y1, or
  /// with z when [of] is 3 numbers a point).
  /// Positive pattern entries are dashes, negative gaps and zero dots.
  /// Returns null when the pattern is too fine to be worth drawing.
  static Float64List? _dash(
    Float64List xy,
    bool closed,
    List<double> pattern,
    double scale, {
    int of = 2,
  }) {
    final pat = [for (final d in pattern) d * scale];
    final period = pat.fold(0.0, (s, d) => s + d.abs());
    if (period <= 0) return null;
    final n = xy.length ~/ of;
    final segs = closed ? n : n - 1;
    double length(int i) {
      final a = i * of, b = (i + 1) % n * of;
      final dx = xy[b] - xy[a], dy = xy[b + 1] - xy[a + 1];
      final dz = of == 3 ? xy[b + 2] - xy[a + 2] : 0.0;
      return math.sqrt(dx * dx + dy * dy + dz * dz);
    }

    var total = 0.0;
    for (var i = 0; i < segs; i++) {
      total += length(i);
    }
    if (total / period * pat.length > maxDashes) return null;
    // Dots get a small visible length.
    final dot = period * 0.02;
    final out = <double>[];
    var k = 0; // pattern index
    var left = pat[0].abs(); // length left in the current pattern entry
    if (pat[0] == 0) left = dot;
    for (var i = 0; i < segs; i++) {
      final a = i * of, b = (i + 1) % n * of;
      var x0 = xy[a], y0 = xy[a + 1], z0 = of == 3 ? xy[a + 2] : 0.0;
      var len = length(i);
      if (len == 0) continue;
      final ux = (xy[b] - x0) / len, uy = (xy[b + 1] - y0) / len;
      final uz = of == 3 ? (xy[b + 2] - z0) / len : 0.0;
      while (len > 0) {
        final step = math.min(left, len);
        final nx = x0 + ux * step, ny = y0 + uy * step, nz = z0 + uz * step;
        if (pat[k] >= 0) {
          out
            ..add(x0)
            ..add(y0);
          if (of == 3) out.add(z0);
          out
            ..add(nx)
            ..add(ny);
          if (of == 3) out.add(nz);
        }
        x0 = nx;
        y0 = ny;
        z0 = nz;
        len -= step;
        left -= step;
        if (left <= 1e-12) {
          k = (k + 1) % pat.length;
          left = pat[k] == 0 ? dot : pat[k].abs();
        }
      }
    }
    return Float64List.fromList(out);
  }

  /// Fills from hatches, drawn beneath everything else in their space:
  /// AutoCAD sends hatches to the back by default, and drawings rely on it
  /// (title-block panels behind text).
  final _behind = <CadPrimitive>[];
  bool _toBack = false;

  /// The masks drawn so far.
  final _masks = <CadPrimitive>[];

  /// Adds [p] beneath everything else, or in its turn when a mask drawn
  /// before it would then hide it.
  void _addBehind(CadPrimitive p) {
    final b = p.bounds;
    final masked = _masks.any((mask) {
      final o = mask.bounds;
      return o.maxX > b.minX &&
          o.minX < b.maxX &&
          o.maxY > b.minY &&
          o.minY < b.maxY;
    });
    (masked ? _out : _behind).add(p);
    // What comes over a mask covers what came before it too, so a fill
    // drawn later on top of it has to follow it.
    if (masked) _masks.add(p);
  }

  /// Endless lines waiting for a length, which until then are strokes from
  /// their start to a point further on, with their dash patterns.
  final _endless =
      Map<CadPrimitive, ({List<double>? pattern, bool bothWays})>.identity();

  /// How many times the size of the drawing an endless line goes past it.
  static const _endlessReach = 100.0;

  /// Everything drawn, with endless lines given a length now that the size
  /// of the drawing is known.
  List<CadPrimitive> _finished([CadBounds? around]) {
    final all = [..._behind, ..._out];
    if (_endless.isEmpty) return all;
    final size = CadBounds();
    if (around != null) size.addBounds(around);
    for (final p in all) {
      size.addBounds(p.bounds);
    }
    final diagonal = math.sqrt(
      size.width * size.width + size.height * size.height,
    );
    final reach = diagonal > 0 ? diagonal * _endlessReach : 1e6;
    for (var i = 0; i < all.length; i++) {
      final p = all[i];
      if (_endless.remove(p) case final line?) {
        all[i] =
            _endlessLine(
                p as CadStroke,
                line.pattern,
                line.bothWays,
                reach,
                diagonal,
              )
              ..source = p.source
              ..frozenBy = p.frozenBy;
      }
    }
    return all;
  }

  static CadPrimitive _endlessLine(
    CadStroke p,
    List<double>? pattern,
    bool bothWays,
    double reach,
    double diagonal,
  ) {
    final xy = p.points, x = xy[0], y = xy[1];
    var dx = xy[2] - x, dy = xy[3] - y;
    final l = math.sqrt(dx * dx + dy * dy);
    dx /= l;
    dy /= l;
    Float64List line(double length) => Float64List.fromList([
      if (bothWays) ...[x - dx * length, y - dy * length] else ...[x, y],
      x + dx * length,
      y + dy * length,
    ]);
    if (pattern != null) {
      // As many dashes as a line may have, if those get past the drawing.
      final period = pattern.fold(0.0, (s, d) => s + d.abs());
      final most = maxDashes / pattern.length * period * 0.49;
      final length = math.min(reach, most);
      if (length > diagonal) {
        final dashes = _dash(line(length), false, pattern, 1);
        if (dashes != null) {
          return CadSegments(
            p.layer,
            p.color,
            dashes,
            lineweight: p.lineweight,
            endlessFrom: (x, y),
          );
        }
      }
    }
    return CadStroke(
      p.layer,
      p.color,
      line(reach),
      lineweight: p.lineweight,
      endlessFrom: (x, y),
    );
  }

  void _ray(CadRay e, String layer, int color, int lw, CadMatrix m) {
    if (spatial) {
      // A 3D view gives it its length: see [CadStroke.endlessFrom].
      final from = m.map(e.start), to = m.map(e.start + e.direction);
      final ends = [from, to, if (e.bothWays) from * 2 - to];
      _layers.add(layer);
      _out.add(
        CadStroke(
            layer,
            color,
            Float64List.fromList([
              for (final p in ends) ...[p.x, p.y],
            ]),
            lineweight: lw < 0 ? 0 : lw,
            endlessFrom: (from.x, from.y),
          )
          ..spatial = CadSpatial(
            lines: [
              Float64List.fromList([
                for (final p in ends) ...[p.x, p.y, p.z],
              ]),
            ],
          ),
      );
      return;
    }
    final from = m.map(e.start), to = m.mapVector(e.direction);
    // Seen end on, it is a point.
    final flat = math.sqrt(to.x * to.x + to.y * to.y) <= 1e-9 * to.length;
    final p = CadStroke(
      layer,
      color,
      Float64List.fromList([
        from.x,
        from.y,
        if (!flat) ...[from.x + to.x, from.y + to.y],
      ]),
      lineweight: lw < 0 ? 0 : lw,
      endlessFrom: (from.x, from.y),
    );
    if (!flat) {
      final scale = m.planarScale;
      final pattern = _pattern;
      _endless[p] = (
        pattern: pattern == null ? null : [for (final d in pattern) d * scale],
        bothWays: e.bothWays,
      );
    }
    _layers.add(layer);
    _out.add(p);
  }

  void _wipeout(CadWipeout e, String layer, int color, int lw, CadMatrix m) {
    if (e.boundary.length < 3) return;
    // Seen from an angle there is no "before" and "after" for it to hide.
    if (!spatial) {
      final mask = _out.length;
      _fill(layer, backgroundColor, [e.boundary], m);
      _masks.addAll(_out.skip(mask));
    }
    if (e.frame) _stroke(layer, color, lw, e.boundary, m, closed: true);
  }

  static Float64List _inSpace(List<CadVec3> pts, CadMatrix m) {
    final out = Float64List(pts.length * 3);
    for (var i = 0; i < pts.length; i++) {
      final p = m.map(pts[i]);
      out[i * 3] = p.x;
      out[i * 3 + 1] = p.y;
      out[i * 3 + 2] = p.z;
    }
    return out;
  }

  void _fill(
    String layer,
    int color,
    List<List<CadVec3>> rings,
    CadMatrix m, {
    List<List<CadArcSpan>?>? arcs,
    bool isBand = false,
  }) {
    final out = <Float64List>[];
    final outArcs = <List<CadArcSpan>?>[];
    for (var r = 0; r < rings.length; r++) {
      final ring = rings[r];
      if (ring.length < 3) continue;
      outArcs.add(arcs?[r]);
      final xy = Float64List(ring.length * 2);
      for (var i = 0; i < ring.length; i++) {
        final p = ring[i];
        xy[i * 2] = m.mapX(p.x, p.y, p.z);
        xy[i * 2 + 1] = m.mapY(p.x, p.y, p.z);
      }
      out.add(xy);
    }
    if (out.isEmpty) return;
    _layers.add(layer);
    final fill = CadFill(
      layer,
      color,
      out,
      arcs: outArcs.any((a) => a != null) ? outArcs : null,
      isBand: isBand,
    );
    if (spatial) {
      fill.spatial = CadSpatial(
        lines: [
          for (final ring in rings)
            if (ring.length >= 3) _inSpace(ring, m),
        ],
      );
    }
    _toBack ? _addBehind(fill) : _out.add(fill);
  }

  void _entity(CadEntity e, _Ctx ctx) {
    if (!e.props.visible) return;
    final layer = _layerOf(e, ctx);
    if (_frozen.isNotEmpty && _frozen.contains(layer.toUpperCase())) return;
    final ls = _layerStyle(layer);
    final opacity = switch (e.props.opacity) {
      CadOpacity.byBlock => ctx.opacity,
      CadOpacity.byLayer => ls.opacity,
      final own => own,
    };
    if (opacity == CadOpacity.opaque || e is CadInsert || e is CadDimension) {
      return _shape(e, layer, ls, ctx);
    }
    final out0 = _out.length, behind0 = _behind.length;
    _shape(e, layer, ls, ctx);
    for (var i = out0; i < _out.length; i++) {
      // A mask hides what is under it all the same.
      if (_out[i].color != backgroundColor) _out[i].opacity = opacity;
    }
    for (var i = behind0; i < _behind.length; i++) {
      _behind[i].opacity = opacity;
    }
  }

  void _shape(CadEntity e, String layer, _LayerStyle ls, _Ctx ctx) {
    final props = e.props;
    final color = switch (props.color) {
      CadByLayer() => ls.color,
      CadByBlock() => ctx.color,
      CadIndexColor(:final index, :final rgb) =>
        index == 7 ? foregroundColor : rgb,
      CadBackgroundColor() => backgroundColor,
      CadTrueColor(:final rgb) => rgb,
    };
    final rawLw = props.lineweight;
    final lw = rawLw == CadLineweight.byLayer
        ? ls.lineweight
        : (rawLw == CadLineweight.byBlock ? ctx.lineweight : rawLw) ==
              CadLineweight.byDefault
        ? defaultLineweight
        : (rawLw == CadLineweight.byBlock ? ctx.lineweight : rawLw);
    final m = ctx.m;
    final ltRef = props.linetype;
    final lt = ltRef.isByLayer
        ? ls.linetype
        : ltRef.isByBlock
        ? ctx.linetype
        : ltRef.name;
    if (e is CadInsert || e is CadDimension) {
      _pattern = null;
    } else if (ltRef.isByLayer) {
      final pat = ls.rawPattern;
      if (pat == null) {
        _pattern = null;
      } else {
        final own = props.linetypeScale;
        final scale = (own > 0 ? own : 1.0) * _drawingLinetypeScale;
        _pattern = [for (final d in pat) d * scale];
      }
    } else {
      _pattern = _patternOf(e, lt);
    }
    switch (e) {
      case CadLine(:final start, :final end):
        if (!spatial && !_partEdges && _pattern == null) {
          _noteLayer(layer);
          final xy = Float64List(4);
          if (m.isIdentity) {
            xy[0] = start.x;
            xy[1] = start.y;
            xy[2] = end.x;
            xy[3] = end.y;
          } else {
            xy[0] = m.mapX(start.x, start.y, start.z);
            xy[1] = m.mapY(start.x, start.y, start.z);
            xy[2] = m.mapX(end.x, end.y, end.z);
            xy[3] = m.mapY(end.x, end.y, end.z);
          }
          _out.add(CadStroke(layer, color, xy, lineweight: lw < 0 ? 0 : lw));
        } else {
          _stroke(layer, color, lw, [start, end], m);
        }
      case CadPoint(:final position):
        _stroke(layer, color, lw, [position], m);
      case CadCircle(:final center, :final radius, :final normal):
        final pts = arcPoints(center, radius, 0, 2 * math.pi);
        final mm = m * CadMatrix.ocs(normal);
        _stroke(
          layer,
          color,
          lw,
          pts,
          mm,
          closed: true,
          arcs: _circleArc(center, radius, 0, 2 * math.pi, pts.length, mm),
        );
      case CadArc(
        :final center,
        :final radius,
        :final startAngle,
        :final endAngle,
        :final normal,
      ):
        final pts = arcPoints(center, radius, startAngle, endAngle);
        final mm = m * CadMatrix.ocs(normal);
        _stroke(
          layer,
          color,
          lw,
          pts,
          mm,
          arcs: _circleArc(
            center,
            radius,
            startAngle,
            endAngle,
            pts.length,
            mm,
          ),
        );
      case CadEllipse(
        :final center,
        :final majorAxis,
        :final ratio,
        :final startParam,
        :final endParam,
        :final normal,
      ):
        final full =
            (endParam - startParam - 2 * math.pi).abs() < 1e-9 ||
            (endParam - startParam).abs() < 1e-12;
        final end = full ? startParam + 2 * math.pi : endParam;
        final pts = ellipsePoints(
          center,
          majorAxis,
          ratio,
          startParam,
          end,
          normal,
        );
        final span = CadArcSpan.project(
          m,
          first: 0,
          count: pts.length - 1,
          c: center,
          u: majorAxis,
          v: normal.normalized().cross(majorAxis) * ratio,
          t0: startParam,
          sweep: _sweep(startParam, end),
        );
        _stroke(
          layer,
          color,
          lw,
          pts,
          m,
          closed: full,
          arcs: span == null ? null : [span],
        );
      case CadPolyline():
        _polyline(e, layer, color, lw, m);
      case CadSolid(:final corners, :final normal):
        final c = corners;
        final ring = c[2] == c[3]
            ? [c[0], c[1], c[2]]
            : [c[0], c[1], c[3], c[2]];
        _fill(layer, color, [ring], m * CadMatrix.ocs(normal));
      case CadFace(:final corners, :final hiddenEdges):
        final wasOfPart = _ofPart;
        var opacity = CadOpacity.opaque;
        if (spatial) {
          _layers.add(layer);
          _ofPart = true;
          opacity = _opacityOf(e.props, layer, ctx);
          final key = (layer, color, opacity);
          var skin = ctx.skins?[key];
          if (skin == null) {
            _out.add(
              skin = CadSkin(
                layer,
                color,
                [],
                [],
                hiddenEdges: ctx.knownEdges ? [] : null,
              )..opacity = opacity,
            );
            ctx.skins?[key] = skin;
          }
          final n = skin.points.length;
          for (var i = 0; i < 4; i++) {
            skin.points.add(m.map(corners[i]));
          }
          // Its corners needn't be in one plane.
          skin.faces
            ..add([n, n + 1, n + 2])
            ..add([n, n + 2, n + 3]);
          if (skin.hiddenEdges case final hidden?) {
            int side(int i) => hiddenEdges >> i & 1;
            // The line across is a side where the other half has no size.
            final [a, b, c, d] = corners;
            final first = c == d
                ? side(3)
                : d == a
                ? side(2)
                : 1;
            final second = a == b
                ? side(1)
                : b == c
                ? side(0)
                : 1;
            hidden
              ..add(side(0) | side(1) << 1 | first << 2)
              ..add(second | side(2) << 1 | side(3) << 2);
          }
        }
        final ofPart = _partEdges;
        if (_shader != null) {
          _layers.add(layer);
          final (points, faces) = _faces[(layer, color)] ??= ([], []);
          final n = points.length;
          for (var i = 0; i < 4; i++) {
            points.add(m.map(corners[i]));
          }
          faces
            ..add([n, n + 1, n + 2])
            ..add([n, n + 2, n + 3]);
          _partEdges = true;
        }
        final edges = _pattern == null && !_partEdges ? ctx.faceEdges : null;
        if (edges != null) {
          _FaceEdges? buf;
          final width = lw < 0 ? 0 : lw;
          for (var i = 0; i < 4; i++) {
            if (hiddenEdges & (1 << i) != 0) continue;
            final a = corners[i], b = corners[(i + 1) & 3];
            if (a == b) continue;
            buf ??= edges[(layer, color, width, opacity)] ??= _FaceEdges(
              spatial: spatial,
            );
            if (spatial) {
              buf.add(
                m.mapX(a.x, a.y, a.z),
                m.mapY(a.x, a.y, a.z),
                m.mapZ(a.x, a.y, a.z),
                m.mapX(b.x, b.y, b.z),
                m.mapY(b.x, b.y, b.z),
                m.mapZ(b.x, b.y, b.z),
              );
            } else {
              buf.add2d(
                m.mapX(a.x, a.y, a.z),
                m.mapY(a.x, a.y, a.z),
                m.mapX(b.x, b.y, b.z),
                m.mapY(b.x, b.y, b.z),
              );
            }
          }
        } else {
          for (var i = 0; i < 4; i++) {
            if (hiddenEdges & (1 << i) != 0) continue;
            final a = corners[i], b = corners[(i + 1) % 4];
            if (a == b) continue;
            _stroke(layer, color, lw, [a, b], m);
          }
        }
        _partEdges = ofPart;
        if (spatial) _ofPart = wasOfPart;
      case CadSpline():
        _stroke(layer, color, lw, splinePoints(e), m, closed: e.closed);
      case CadAttributeDefinition():
        if (ctx.depth == 0) {
          _text(e, layer, color, lw, m, content: e.tag.isEmpty ? null : e.tag);
        } else if (e.constant && !e.hidden) {
          _text(e, layer, color, lw, m);
        }
      case CadText():
        _text(e, layer, color, lw, m);
      case CadMText():
        _mtext(e, layer, color, lw, ctx);
      case CadInsert():
        final out0 = _out.length, behind0 = _behind.length;
        final frozen = drawing.layer(layer)?.frozen ?? false;
        if (frozen) _frozenInserts.add(layer);
        _insert(e, layer, color, lw, lt, ctx);
        if (frozen) {
          _frozenInserts.removeLast();
          _freeze(_out, out0, layer);
          _freeze(_behind, behind0, layer);
        }
      case CadDimension():
        final out0 = _out.length, behind0 = _behind.length;
        _dimension(e, layer, color, lw, lt, ctx);
        if (drawing.layer(layer)?.frozen ?? false) {
          _freeze(_out, out0, layer);
          _freeze(_behind, behind0, layer);
        }
      case CadHatch(
        :final loops,
        :final solid,
        :final patternLines,
        :final elevation,
        :final normal,
      ):
        final rings = [
          for (final loop in loops) _polylinePoints(loop, true, elevation),
        ];
        final mm = m * CadMatrix.ocs(normal);
        void fill(int color) => _fill(
          layer,
          color,
          rings,
          mm,
          arcs: [
            for (final loop in loops) _bulgeArcs(loop, true, elevation, mm),
          ],
        );
        if (solid || patternLines.isEmpty) {
          // In the background's colour it is a mask, which stays in turn.
          final from = _out.length;
          _toBack = !solid || color != backgroundColor;
          fill(solid ? color : _translucent(color));
          if (!_toBack) _masks.addAll(_out.skip(from));
          _toBack = false;
          return;
        }
        // Pattern lines should stop at a large curve, not at its chord.
        final spacing = patternLines.fold(
          double.infinity,
          (s, l) => math.min(s, l.offset.length),
        );
        final segs = hatchSegments([
          for (final loop in loops)
            _polylinePoints(loop, true, elevation, sagitta: spacing / 20),
        ], patternLines);
        if (segs == null) {
          fill(_translucent(color));
          return;
        }
        final xy = Float64List(segs.length);
        for (var i = 0; i + 1 < segs.length; i += 2) {
          xy[i] = mm.mapX(segs[i], segs[i + 1], elevation);
          xy[i + 1] = mm.mapY(segs[i], segs[i + 1], elevation);
        }
        _layers.add(layer);
        final lines = CadSegments(
          layer,
          color,
          xy,
          lineweight: lw < 0 ? 0 : lw,
        );
        if (spatial) {
          lines.spatial = CadSpatial(
            lines: [
              _inSpace([
                for (var i = 0; i + 1 < segs.length; i += 2)
                  CadVec3(segs[i], segs[i + 1], elevation),
              ], mm),
            ],
          );
        }
        _out.add(lines);
      case CadViewport():
        // Viewports only draw in paper space (see _viewport).
        break;
      case CadLeader():
        _leader(e, layer, color, lw, lt, ctx);
      case CadImage():
        _image(e, layer, color, lw, ctx);
      case CadRay():
        _ray(e, layer, color, lw, m);
      case CadWipeout():
        _wipeout(e, layer, color, lw, m);
      case CadMLine():
        for (final part in e.toEntities()) {
          _entity(part, ctx);
        }
      case CadTolerance():
        for (final part in e.toEntities()) {
          _entity(part, ctx);
        }
    }
  }

  void _leader(
    CadLeader e,
    String layer,
    int color,
    int lw,
    String? linetype,
    _Ctx ctx,
  ) {
    var pts = e.vertices;
    if (pts.length < 2) return;
    final block = e.drawsArrow ? drawing.block(e.arrowBlock) : null;
    if (e.splined && pts.length > 2) {
      pts = splinePoints(CadSpline(e.props, degree: 3, fitPoints: pts));
    }
    if (block != null && !_arrowsOnLine.contains(block.name.toUpperCase())) {
      pts = _shortened(pts, e.arrowSize);
    }
    _stroke(layer, color, lw, pts, ctx.m);
    if (!e.drawsArrow || e.arrowBlock.toUpperCase() == '_NONE') return;

    // From the tip back along the line, and across it in the leader's plane.
    final tip = e.vertices.first;
    final back = (_along(e, e.arrowSize) - tip).normalized();
    if (block == null) {
      final across = e.normal.cross(back).normalized() * (e.arrowSize / 6);
      final base = tip + back * e.arrowSize;
      _fill(layer, color, [
        [tip, base + across, base - across],
      ], ctx.m);
      return;
    }
    final dir = wcsToOcs(e.normal, back);
    final s = e.arrowSize;
    _insert(
      CadInsert(
        e.props,
        block: block.name,
        position: wcsToOcs(e.normal, tip),
        scale: CadVec3(s, s, s),
        rotation: math.atan2(-dir.y, -dir.x),
        normal: e.normal,
      ),
      layer,
      color,
      lw,
      linetype,
      ctx,
    );
  }

  /// Arrowhead blocks that sit on the end of the line, which then isn't cut
  /// back to make room for them.
  static const _arrowsOnLine = {
    '_ARCHTICK',
    '_OBLIQUE',
    '_DOTSMALL',
    '_SMALL',
    '_INTEGRAL',
    '_NONE',
  };

  /// The point where the arrowhead of [e] ends, which on a curve isn't on
  /// the way to the next vertex.
  CadVec3 _along(CadLeader e, double length) => e.splined
      ? _shortened(
          splinePoints(CadSpline(e.props, degree: 3, fitPoints: e.vertices)),
          length,
        ).first
      : e.vertices[1];

  /// [pts] without its first [length].
  static List<CadVec3> _shortened(List<CadVec3> pts, double length) {
    var left = length;
    for (var i = 1; i < pts.length; i++) {
      final d = pts[i] - pts[i - 1];
      final l = d.length;
      if (l > left) return [pts[i - 1] + d * (left / l), ...pts.skip(i)];
      left -= l;
    }
    return pts;
  }

  /// The outline of an image with its file name inside, as AutoCAD shows
  /// one whose file it can't find. The pixels are not in the drawing.
  void _image(CadImage e, String layer, int color, int lw, _Ctx ctx) {
    CadVec3 at(double x, double y) => e.position + e.u * x + e.v * y;
    final w = e.pixelWidth, h = e.pixelHeight;
    final corners = CadImage.clipCorners(
      e.clipped && e.displayFlags & 4 != 0 ? e.clip : const [],
      w,
      h,
    );
    final outline = [for (final c in corners) at(c.x, c.y)];
    _pattern = null;
    if (e.frame) _stroke(layer, color, lw, outline, ctx.m, closed: true);
    // Hidden images keep their frame.
    if (e.displayFlags & 1 == 0 || spatial) return;
    final origin = ctx.m.map(e.position);
    final across = ctx.m.mapVector(e.u * w), up = ctx.m.mapVector(e.v * h);
    // Beneath the linework, which is usually traced over it.
    _addBehind(
      CadRaster(
        layer,
        color,
        file: e.fileName.toLowerCase(),
        x: origin.x,
        y: origin.y,
        across: (across.x, across.y),
        up: (up.x, up.y),
        outline: Float64List.fromList([
          for (final p in outline) ...[
            ctx.m.mapX(p.x, p.y, p.z),
            ctx.m.mapY(p.x, p.y, p.z),
          ],
        ]),
        name: _imageName(e, layer, color, corners, ctx),
        brightness: e.brightness,
        contrast: e.contrast,
        fade: e.fade,
      ),
    );
  }

  /// The file name across the middle of [corners] (in pixels).
  CadTextRun? _imageName(
    CadImage e,
    String layer,
    int color,
    List<CadVec3> corners,
    _Ctx ctx,
  ) {
    final name = e.fileName;
    if (name.isEmpty) return null;
    final box = CadBounds();
    for (final c in corners) {
      box.add(c.x, c.y);
    }
    // Small enough for the name to fit across.
    final height = math.min(box.height / 8, box.width / name.length);
    if (!(height > 0)) return null;
    final p = ctx.m.map(
      e.position +
          e.u * ((box.minX + box.maxX) / 2) +
          e.v * ((box.minY + box.maxY) / 2),
    );
    final dir = ctx.m.mapVector(e.u), up = ctx.m.mapVector(e.v);
    return CadTextRun(
      layer,
      color,
      text: name,
      x: p.x,
      y: p.y,
      height: height * math.sqrt(up.x * up.x + up.y * up.y),
      rotation: math.atan2(dir.y, dir.x),
      anchorX: CadTextAnchorX.center,
      anchorY: CadTextAnchorY.middle,
    );
  }

  /// Marks what an insert on the frozen [layer] drew: [prims] from [start].
  void _freeze(List<CadPrimitive> prims, int start, String layer) {
    for (var i = start; i < prims.length; i++) {
      final p = prims[i];
      // Listed even when nothing is drawn on it, so it can be shown again.
      _layers.add(layer);
      if (!p.frozenBy.contains(layer)) p.frozenBy = [...p.frozenBy, layer];
      if (p is CadClipGroup) _freeze(p.children, 0, layer);
    }
  }

  /// Stand-in for patterns too dense to draw: the colour at 25% alpha,
  /// encoded above the RGB bits.
  static int _translucent(int color) =>
      color == foregroundColor ? foregroundTranslucent : color | translucentBit;

  List<CadVec3> _polylinePoints(
    List<CadPolylineVertex> v,
    bool closed,
    double z, {
    double sagitta = 0,
  }) {
    final pts = <CadVec3>[];
    if (v.isEmpty) return pts;
    pts.add(CadVec3(v[0].x, v[0].y, z));
    final n = closed ? v.length : v.length - 1;
    for (var i = 0; i < n; i++) {
      final a = v[i], b = v[(i + 1) % v.length];
      pts.addAll(
        bulgeSegment(
          CadVec3(a.x, a.y, z),
          CadVec3(b.x, b.y, z),
          a.bulge,
          sagitta: sagitta,
        ),
      );
    }
    return pts;
  }

  void _polyline(CadPolyline p, String layer, int color, int lw, CadMatrix m) {
    if (p.vertices.isEmpty) return;
    if (p.is3d) {
      _stroke(
        layer,
        color,
        lw,
        [for (final v in p.vertices) CadVec3(v.x, v.y, v.z)],
        m,
        closed: p.closed,
      );
      return;
    }
    final mm = m * CadMatrix.ocs(p.normal);
    final wide =
        p.constantWidth > 0 ||
        p.vertices.any((v) => v.startWidth > 0 || v.endWidth > 0);
    if (wide) {
      _widePolyline(p, layer, color, mm);
      return;
    }
    _stroke(
      layer,
      color,
      lw,
      _polylinePoints(p.vertices, p.closed, p.elevation),
      mm,
      closed: p.closed,
      arcs: _bulgeArcs(p.vertices, p.closed, p.elevation, mm),
    );
  }

  /// Wide polylines become one filled band per segment.
  void _widePolyline(CadPolyline p, String layer, int color, CadMatrix m) {
    final v = p.vertices;
    final z = p.elevation;
    final n = p.closed ? v.length : v.length - 1;
    if (_donut(p) case final whole?) {
      _fill(layer, color, whole, m, isBand: true);
      return;
    }
    final rings = <List<CadVec3>>[];
    for (var i = 0; i < n; i++) {
      final a = v[i], b = v[(i + 1) % v.length];
      final w0 = a.startWidth > 0 ? a.startWidth : p.constantWidth;
      final w1 = a.endWidth > 0 ? a.endWidth : p.constantWidth;
      final pts = [
        CadVec3(a.x, a.y, z),
        ...bulgeSegment(
          CadVec3(a.x, a.y, z),
          CadVec3(b.x, b.y, z),
          a.bulge,
          // A thin band around a large curve shows its corners.
          sagitta: math.max(w0, w1) / 50,
        ),
      ];
      _band(pts, w0 / 2, w1 / 2, a.bulge, rings);
    }
    _joints(p, rings);
    // Each band is its own fill so overlapping joints don't cancel out
    // under the even-odd rule.
    for (final r in rings) {
      _fill(layer, color, [r], m, isBand: true);
    }
  }

  /// Adds what is missing on the outside of the corners of the wide [p],
  /// whose bands end square: up to where their edges meet, or straight
  /// across a corner where that is far off. Smooth joints get a
  /// patch over the seam.
  static void _joints(CadPolyline p, List<List<CadVec3>> rings) {
    final v = p.vertices, n = p.closed ? v.length : v.length - 1;
    // How each segment leaves its start and reaches its end, and half its
    // width there.
    final segments =
        <
          ({
            CadVec3 from,
            CadVec3 to,
            double length,
            CadVec3 out,
            CadVec3 into,
            double h0,
            double h1,
          })
        >[];
    for (var i = 0; i < n; i++) {
      final a = v[i], b = v[(i + 1) % v.length];
      final from = CadVec3(a.x, a.y, p.elevation);
      final to = CadVec3(b.x, b.y, p.elevation);
      final chord = to - from, length = chord.length;
      if (length < 1e-12) continue;
      // An arc sets off half its angle to the right of its chord when it
      // turns left, and arrives as much to the left.
      final d = chord * (1 / length), half = 2 * math.atan(a.bulge);
      segments.add((
        from: from,
        to: to,
        length: length,
        out: _turned(d, -half),
        into: _turned(d, half),
        h0: (a.startWidth > 0 ? a.startWidth : p.constantWidth) / 2,
        h1: (a.endWidth > 0 ? a.endWidth : p.constantWidth) / 2,
      ));
    }
    for (var i = p.closed ? 0 : 1; i < segments.length; i++) {
      final a = segments[(i - 1 + segments.length) % segments.length];
      final b = segments[i];
      final h0 = a.h1, h1 = b.h0;
      final d0 = a.into, d1 = b.out;
      final turn = math.atan2(
        d0.x * d1.y - d0.y * d1.x,
        d0.x * d1.x + d0.y * d1.y,
      );
      if (h0 <= 0 || h1 <= 0) continue;
      final at = b.from;
      // The outside is on the right of a left turn.
      final side = turn > 0 ? -1.0 : 1.0;
      final n0 = CadVec3(-d0.y * side, d0.x * side);
      final n1 = CadVec3(-d1.y * side, d1.x * side);
      // It starts and ends inside the bands, so that no seam shows.
      final start = at - d0 * (math.min(h0, a.length) / 2);
      final end = at + d1 * (math.min(h1, b.length) / 2);
      if (turn.abs() < 1e-3) {
        // Nothing is missing, but the bands would show where they meet.
        final n = n0 * math.min(h0, h1);
        rings.add([start, at + n, end, at - n]);
        continue;
      }
      // How far past the corner the edges meet, along the first segment and
      // back along the second. With two widths that can be before it.
      final sin = math.sin(turn).abs(), cos = math.cos(turn);
      final past = (h1 - h0 * cos) / sin, back = (h0 - h1 * cos) / sin;
      final limit = _mitreLimit * math.max(h0, h1);
      final mitre =
          past >= 0 && back >= 0 && past * past + h0 * h0 <= limit * limit;
      rings.add([
        start,
        at + n0 * h0,
        if (mitre) at + n0 * h0 + d0 * past,
        at + n1 * h1,
        end,
      ]);
    }
  }

  /// How many times half the width a corner may stick out.
  static const _mitreLimit = 4;

  static CadVec3 _turned(CadVec3 d, double angle) {
    final cos = math.cos(angle), sin = math.sin(angle);
    return CadVec3(d.x * cos - d.y * sin, d.x * sin + d.y * cos);
  }

  /// The outer and inner edge of two half circles of the same width, which
  /// as separate bands would show the seams between them. Null for any
  /// other polyline.
  static List<List<CadVec3>>? _donut(CadPolyline p) {
    final v = p.vertices;
    if (!p.closed || v.length != 2) return null;
    final [a, b] = v;
    if ((a.bulge.abs() - 1).abs() > 1e-9 || (a.bulge - b.bulge).abs() > 1e-9) {
      return null;
    }
    double or(double width) => width > 0 ? width : p.constantWidth;
    final width = or(a.startWidth);
    if ([
      a.endWidth,
      b.startWidth,
      b.endWidth,
    ].any((w) => (or(w) - width).abs() > 1e-9 * width)) {
      return null;
    }
    final center = CadVec3((a.x + b.x) / 2, (a.y + b.y) / 2, p.elevation);
    final out = CadVec3(b.x, b.y, p.elevation) - center;
    final radius = out.length;
    if (radius == 0) return null;
    List<CadVec3> circle(double r) {
      final from = center - out * (r / radius),
          to = center + out * (r / radius);
      return [
        from,
        ...bulgeSegment(from, to, 1, sagitta: width / 50),
        ...bulgeSegment(to, from, 1, sagitta: width / 50),
      ];
    }

    final inner = radius - width / 2;
    return [
      circle(radius + width / 2),
      if (inner > 1e-9 * radius) circle(inner),
    ];
  }

  /// Adds the outline of the straight or arc segment [pts] to [rings], [h0]
  /// to each side at its start and [h1] at its end.
  void _band(
    List<CadVec3> pts,
    double h0,
    double h1,
    double bulge,
    List<List<CadVec3>> rings,
  ) {
    final last = pts.length - 1;
    // The left normal of each piece.
    final normals = <CadVec3>[];
    for (var k = 0; k < last; k++) {
      final d = pts[k + 1] - pts[k];
      final len = math.sqrt(d.x * d.x + d.y * d.y);
      if (len < 1e-12) return;
      normals.add(CadVec3(-d.y / len, d.x / len));
    }
    final left = <CadVec3>[], right = <CadVec3>[];
    for (var k = 0; k <= last; k++) {
      // Along an arc the edges meet on its radius, or the pieces would
      // leave wedges open on the outside. The pieces turn evenly, so half
      // a turn past the first and last is the radius there.
      final n = last == 1
          ? normals.first
          : k == 0
          ? _between(normals[0], normals[1], -0.5)
          : k == last
          ? _between(normals[last - 2], normals[last - 1], 1.5)
          : _between(normals[k - 1], normals[k], 0.5);
      final h = h0 + (h1 - h0) * k / last;
      final p = pts[k];
      left.add(CadVec3(p.x + n.x * h, p.y + n.y * h, p.z));
      right.add(CadVec3(p.x - n.x * h, p.y - n.y * h, p.z));
    }
    // One outline shows no seams, but one wider than the arc's radius
    // would cross itself.
    final chord = pts.last - pts.first;
    final radius = last == 1
        ? double.infinity
        : math.sqrt(chord.x * chord.x + chord.y * chord.y) *
              (1 + bulge * bulge) /
              (4 * bulge.abs());
    if (math.max(h0, h1) < radius) {
      rings.add([...left, ...right.reversed]);
      return;
    }
    for (var k = 0; k < last; k++) {
      rings.add([left[k], left[k + 1], right[k + 1], right[k]]);
    }
  }

  /// The unit vector [t] of the way from [a] to [b], by angle.
  static CadVec3 _between(CadVec3 a, CadVec3 b, double t) {
    final turn = math.atan2(a.x * b.y - a.y * b.x, a.x * b.x + a.y * b.y) * t;
    final cos = math.cos(turn), sin = math.sin(turn);
    return CadVec3(a.x * cos - a.y * sin, a.x * sin + a.y * cos);
  }

  double _angleOf(CadMatrix m, double rotation) {
    final dir = m.mapVector(CadVec3(math.cos(rotation), math.sin(rotation)));
    return math.atan2(dir.y, dir.x);
  }

  /// For text at [at] on the XY plane of [m]: what takes it to the
  /// coordinates of the plane it is written on, and those to space.
  static (CadMatrix, CadMatrix) _written(CadMatrix m, CadVec3 at) {
    final n = m
        .mapVector(const CadVec3(1, 0))
        .cross(m.mapVector(const CadVec3(0, 1)))
        .normalized();
    final turn = CadMatrix.ocs(n.length == 0 ? CadVec3.unitZ : n);
    final up = n * m.map(at).dot(n);
    final plane = CadMatrix.translation(up.x, up.y, up.z) * turn;
    return (plane.inverted() * m, plane);
  }

  /// Draws [t], or [content] in its place.
  void _text(
    CadText t,
    String layer,
    int color,
    int lw,
    CadMatrix m, {
    String? content,
  }) {
    final spans = parseText(content ?? t.text);
    final text = spans.map((s) => s.text).join();
    if (text.trim().isEmpty) return;
    var mm = m * CadMatrix.ocs(t.normal);
    CadMatrix? plane;
    if (spatial) (mm, plane) = _written(mm, t.alignPoint ?? t.position);
    final scale = mm.planarScale;
    var anchor = t.position;
    var rotation = t.rotation;
    var ax = CadTextAnchorX.left;
    var ay = CadTextAnchorY.baseline;
    var fit = 0.0;
    final align = t.alignPoint ?? t.position;
    switch (t.hAlign) {
      case CadTextHAlign.left:
        break;
      case CadTextHAlign.center:
        anchor = align;
        ax = CadTextAnchorX.center;
      case CadTextHAlign.right:
        anchor = align;
        ax = CadTextAnchorX.right;
      case CadTextHAlign.middle:
        anchor = align;
        ax = CadTextAnchorX.center;
        ay = CadTextAnchorY.middle;
      case CadTextHAlign.aligned:
      case CadTextHAlign.fit:
        final dx = align.x - t.position.x, dy = align.y - t.position.y;
        fit = math.sqrt(dx * dx + dy * dy) * scale;
        if (fit > 0) rotation = math.atan2(dy, dx);
    }
    if (t.hAlign != CadTextHAlign.middle) {
      if (t.vAlign != CadTextVAlign.baseline) {
        anchor = align;
        ay = switch (t.vAlign) {
          CadTextVAlign.bottom => CadTextAnchorY.bottom,
          CadTextVAlign.middle => CadTextAnchorY.middle,
          _ => CadTextAnchorY.top,
        };
      }
    }
    final p = mm.map(anchor);
    final style = drawing.textStyles[t.style];
    _layers.add(layer);
    _out.add(
      CadTextRun(
        layer,
        color,
        text: text,
        x: p.x,
        y: p.y,
        height: t.height * scale,
        rotation: _angleOf(mm, rotation),
        widthFactor: t.widthFactor,
        oblique: t.oblique,
        anchorX: ax,
        anchorY: ay,
        fitWidth: fit,
        font: style?.shownFont ?? '',
        bigFont: style?.bigFont ?? '',
        strokeFonts: CadStrokeFonts.of(drawing),
        lineweight: math.max(0, lw),
        paragraphs: spans.every((s) => s.format == CadTextFormat.plain)
            ? null
            : [CadTextParagraph(spans)],
      )..spatial = plane == null ? null : CadSpatial(plane: plane),
    );
  }

  void _mtext(CadMText t, String layer, int color, int lw, _Ctx ctx) {
    final style = drawing.textStyles[t.style];
    var widthFactor = style?.widthFactor ?? 1;
    if (widthFactor <= 0) widthFactor = 1;
    final paragraphs = parseMText(
      t.text,
      height: t.height,
      widthFactor: widthFactor,
      // Slanted piece by piece: shearing the whole block would shift its
      // lines against each other.
      oblique: style?.oblique ?? 0,
      resolveColor: (c) => _resolveColor(c, layer, ctx),
    );
    final text = paragraphs.map((p) => p.plain).join('\n');
    if (text.trim().isEmpty) return;
    var m = ctx.m;
    CadMatrix? plane;
    if (spatial) {
      // Into the plane it is written on and back, to measure along that.
      final own = CadMatrix.ocs(t.normal);
      (m, plane) = _written(m * own, own.inverted().map(t.position));
      m = m * own.inverted();
    }
    final scale = spatial
        ? (m * CadMatrix.ocs(t.normal)).planarScale
        : m.planarScale;
    final p = m.map(t.position);
    final dir = m.mapVector(t.xAxis);
    final a = t.attachment - 1;
    _layers.add(layer);
    _out.add(
      CadTextRun(
        layer,
        color,
        text: text,
        x: p.x,
        y: p.y,
        height: t.height * scale,
        rotation: math.atan2(dir.y, dir.x),
        anchorX: CadTextAnchorX.values[a % 3],
        anchorY: const [
          CadTextAnchorY.top,
          CadTextAnchorY.middle,
          CadTextAnchorY.bottom,
        ][a ~/ 3],
        wrapWidth: t.width * scale,
        widthFactor: widthFactor,
        font: style?.shownFont ?? '',
        bigFont: style?.bigFont ?? '',
        strokeFonts: CadStrokeFonts.of(drawing),
        lineweight: math.max(0, lw),
        paragraphs: paragraphs.every((p) => p.isPlain) ? null : paragraphs,
      )..spatial = plane == null ? null : CadSpatial(plane: plane),
    );
  }

  void _insert(
    CadInsert ins,
    String layer,
    int color,
    int lw,
    String? linetype,
    _Ctx ctx,
  ) {
    final place = _content(ins, layer, color, lw, linetype, ctx);
    final out0 = _out.length;
    // On top, as the block may hold a mask for them to be read against.
    for (final a in ins.shownAttributes) {
      final l = _layerOf(a, ctx);
      if (_frozen.contains(l.toUpperCase())) continue;
      _text(a, l, _colorOf(a, l, ctx), _lineweightOf(a, l, ctx), ctx.m);
    }
    for (var i = out0; i < _out.length; i++) {
      _out[i].place = place;
    }
  }

  void _dimension(
    CadDimension e,
    String layer,
    int color,
    int lw,
    String? linetype,
    _Ctx ctx,
  ) {
    if (ctx.depth >= maxDepth) return;
    final child = _Ctx(
      ctx.m,
      layer: layer,
      color: color,
      lineweight: lw,
      linetype: linetype,
      opacity: _opacityOf(e.props, layer, ctx),
      depth: ctx.depth + 1,
      place: ctx.place,
    );
    final out0 = _out.length;
    for (final part in e.picture) {
      _entity(part, child);
    }
    fitDimensionText(_out, out0);
  }

  void _surface(CadSurface s, _Ctx ctx) {
    final layer = s.props.layer == '0' && ctx.layer != null
        ? ctx.layer!
        : s.props.layer;
    if (_frozen.contains(layer.toUpperCase())) return;
    _layers.add(layer);
    _shader!.addSurface(
      layer,
      _resolveColor(s.props.color, layer, ctx),
      [for (final p in s.points) ctx.m.map(p)],
      s.faces,
      frozenBy: List.of(_frozenInserts),
    );
  }

  /// What the block of [ins] draws. Gives the place of the first copy, for a
  /// 3D view.
  CadPlace? _content(
    CadInsert ins,
    String layer,
    int color,
    int lw,
    String? linetype,
    _Ctx ctx,
  ) {
    if (ctx.depth >= maxDepth) return null;
    final block = drawing.block(ins.block);
    if (block == null) return null;
    final key = block.name.toUpperCase();
    if (_expanding.contains(key)) return null;
    CadPlace? first;
    _expanding.add(key);
    final base = CadMatrix.translation(
      -block.basePoint.x,
      -block.basePoint.y,
      -block.basePoint.z,
    );
    final scale = CadMatrix.scale(ins.scale.x, ins.scale.y, ins.scale.z);
    final ocs = ctx.m * CadMatrix.ocs(ins.normal);
    final place =
        ocs *
        CadMatrix.translation(ins.position.x, ins.position.y, ins.position.z) *
        CadMatrix.rotationZ(ins.rotation);
    final clipped = ins.clip.length >= 3;
    List<CadPrimitive>? saved, savedBehind;
    final shader = _shader;
    if (clipped) {
      // A clipped part stays a wireframe: the parts are drawn together, and
      // this one has a group of its own.
      _shader = null;
      saved = List.of(_out);
      savedBehind = List.of(_behind);
      _out.clear();
      _behind.clear();
    }
    for (var r = 0; r < ins.rows; r++) {
      for (var c = 0; c < ins.columns; c++) {
        final m =
            place *
            CadMatrix.translation(c * ins.columnSpacing, r * ins.rowSpacing) *
            scale *
            base;
        final child = _Ctx(
          m,
          layer: layer,
          color: color,
          lineweight: lw,
          linetype: linetype,
          opacity: _opacityOf(ins.props, layer, ctx),
          depth: ctx.depth + 1,
          place: spatial
              ? CadPlace(ins, m, parent: ctx.place, row: r, column: c)
              : null,
          skins: spatial ? {} : null,
          faceEdges: _shader == null ? {} : null,
          knownEdges: block.source != null,
        );
        first ??= child.place;
        final out0 = _out.length, behind0 = _behind.length;
        final ofPart = _ofPart, partEdges = _partEdges;
        if (spatial && block.hasSurfaces) {
          for (final s in block.surfaces) {
            final l = s.props.layer == '0' ? layer : s.props.layer;
            _layers.add(l);
            _out.add(
              CadSkin(
                l,
                _resolveColor(s.props.color, l, child),
                [for (final p in s.points) m.map(p)],
                s.faces,
                whole: true,
              )..opacity = _opacityOf(s.props, l, child),
            );
          }
          _ofPart = true;
        } else if (block.hasSurfaces && _shader != null) {
          for (final s in block.surfaces) {
            _surface(s, child);
          }
          _partEdges = true;
        } else if (_shader != null && _hasFaces(block)) {
          _partEdges = true;
        }
        final scan = spatial ? block.scan : null;
        if (scan != null) {
          final o = scan.origin;
          _layers.add(layer);
          _out.add(
            CadScanSkin(
              layer,
              color,
              scan,
              m * CadMatrix.translation(o.x, o.y, o.z),
            )..opacity = child.opacity,
          );
        } else {
          _withFaces(() {
            for (final e in block.entities) {
              _entity(e, child);
            }
          });
        }
        _partEdges = partEdges;
        _ofPart = ofPart;
        if (child.faceEdges case final edges? when edges.isNotEmpty) {
          for (final MapEntry(key: (l, col, w, op), value: buf)
              in edges.entries) {
            if (buf.length == 0) continue;
            final segs = CadSegments(
              l,
              col,
              buf.xy,
              lineweight: w,
              ofPart: true,
            )..opacity = op;
            if (spatial) {
              segs.spatial = CadSpatial(lines: [buf.xyz], ofPart: true);
            }
            _out.add(segs);
          }
        }
        if (isDimensionBlock(block.name)) fitDimensionText(_out, out0);
        // What nested references draw has its own by now.
        if (spatial) {
          for (var i = out0; i < _out.length; i++) {
            _out[i].place ??= child.place;
          }
          for (var i = behind0; i < _behind.length; i++) {
            _behind[i].place ??= child.place;
          }
        }
      }
    }
    _expanding.remove(key);
    if (clipped) {
      _shader = shader;
      final children = _finished();
      _out
        ..clear()
        ..addAll(saved!);
      _behind
        ..clear()
        ..addAll(savedBehind!);
      if (children.isEmpty) return first;
      _out.add(
        CadClipGroup(
          layer,
          Float64List.fromList([
            for (final p in ins.clip) ...[
              ocs.mapX(p.x, p.y, p.z),
              ocs.mapY(p.x, p.y, p.z),
            ],
          ]),
          children,
        ),
      );
    }
    return first;
  }
}

/// Cached resolved defaults for one layer name under the current viewport look.
class _LayerStyle {
  const _LayerStyle({
    required this.layer,
    required this.color,
    required this.opacity,
    required this.rawLineweight,
    required this.lineweight,
    required this.linetype,
    required this.rawPattern,
  });

  final CadLayer? layer;
  final int color;
  final int opacity;
  final int rawLineweight;
  final int lineweight;
  final String? linetype;
  final List<double>? rawPattern;
}

/// Unboxed growable buffer for batched part edges inside a block.
class _FaceEdges {
  _FaceEdges({required bool spatial}) : _xyz = spatial ? Float64List(96) : null;

  var _xy = Float64List(64);
  Float64List? _xyz;
  int length = 0;

  void add2d(double ax, double ay, double bx, double by) {
    final n = length;
    if ((n + 1) * 4 > _xy.length) {
      _xy = Float64List(_xy.length * 2)..setRange(0, n * 4, _xy);
    }
    final i2 = n * 4;
    _xy[i2] = ax;
    _xy[i2 + 1] = ay;
    _xy[i2 + 2] = bx;
    _xy[i2 + 3] = by;
    length = n + 1;
  }

  void add(double ax, double ay, double az, double bx, double by, double bz) {
    final n = length;
    var xyz = _xyz!;
    if ((n + 1) * 4 > _xy.length) {
      _xy = Float64List(_xy.length * 2)..setRange(0, n * 4, _xy);
      xyz = _xyz = Float64List(xyz.length * 2)..setRange(0, n * 6, xyz);
    }
    final i2 = n * 4;
    _xy[i2] = ax;
    _xy[i2 + 1] = ay;
    _xy[i2 + 2] = bx;
    _xy[i2 + 3] = by;
    final i3 = n * 6;
    xyz[i3] = ax;
    xyz[i3 + 1] = ay;
    xyz[i3 + 2] = az;
    xyz[i3 + 3] = bx;
    xyz[i3 + 4] = by;
    xyz[i3 + 5] = bz;
    length = n + 1;
  }

  Float64List get xy => _xy.sublist(0, length * 4);
  Float64List get xyz => _xyz!.sublist(0, length * 6);
}
