import 'dart:typed_data';

import 'code_page.dart';
import 'color.dart';
import 'dim_style.dart';
import 'entities.dart';
import 'feature.dart';
import 'format.dart';
import 'geometry.dart';
import 'model_view.dart';
import 'page_setup.dart';
import 'scan.dart';

class CadLayer {
  const CadLayer(
    this.name, {
    this.color = const CadIndexColor(7),
    this.linetype = 'Continuous',
    this.lineweight = CadLineweight.byDefault,
    this.opacity = CadOpacity.opaque,
    this.on = true,
    this.frozen = false,
    this.locked = false,
    this.plottable = true,
    this.fromXref = false,
  });

  final String name;

  /// Never ByLayer/ByBlock.
  final CadColor color;
  final String linetype;
  final int lineweight;

  /// From 0 to [CadOpacity.opaque]; never ByLayer/ByBlock.
  final int opacity;
  final bool on;
  final bool frozen;
  final bool locked;
  final bool plottable;

  /// Whether this came from a referenced drawing rather than the file
  /// itself, so saving leaves it out.
  final bool fromXref;

  bool get visible => on && !frozen;

  /// This layer with some of it changed. The copy is the drawing's own even
  /// when this is [fromXref]: a change to a referenced drawing's layer is
  /// kept in the host, so it has to be saved there.
  CadLayer copyWith({
    String? name,
    CadColor? color,
    bool? on,
    bool? frozen,
    bool? locked,
  }) => CadLayer(
    name ?? this.name,
    color: color ?? this.color,
    linetype: linetype,
    lineweight: lineweight,
    opacity: opacity,
    on: on ?? this.on,
    frozen: frozen ?? this.frozen,
    locked: locked ?? this.locked,
    plottable: plottable,
  );
}

/// What one viewport shows a layer with instead of what the layer says; null
/// where they are the same.
class CadLayerLook {
  const CadLayerLook({
    this.color,
    this.linetype,
    this.lineweight,
    this.opacity,
  });

  /// Never ByLayer/ByBlock.
  final CadColor? color;
  final String? linetype;
  final int? lineweight;

  /// From 0 to [CadOpacity.opaque].
  final int? opacity;

  /// Whether it leaves the layer as it is.
  bool get isPlain =>
      color == null &&
      linetype == null &&
      lineweight == null &&
      opacity == null;

  /// This with [color], or with the colour of the layer for null.
  CadLayerLook withColor(CadColor? color) => CadLayerLook(
    color: color,
    linetype: linetype,
    lineweight: lineweight,
    opacity: opacity,
  );

  /// This with some of it changed.
  CadLayerLook copyWith({
    CadColor? color,
    String? linetype,
    int? lineweight,
    int? opacity,
  }) => CadLayerLook(
    color: color ?? this.color,
    linetype: linetype ?? this.linetype,
    lineweight: lineweight ?? this.lineweight,
    opacity: opacity ?? this.opacity,
  );

  /// [l] as it shows with this.
  CadLayer of(CadLayer l) => CadLayer(
    l.name,
    color: color ?? l.color,
    linetype: linetype ?? l.linetype,
    lineweight: lineweight ?? l.lineweight,
    opacity: opacity ?? l.opacity,
    on: l.on,
    frozen: l.frozen,
    locked: l.locked,
    plottable: l.plottable,
    fromXref: l.fromXref,
  );
}

class CadLinetype {
  const CadLinetype(
    this.name, {
    this.description = '',
    this.pattern = const [],
    this.fromXref = false,
  });

  final String name;
  final String description;

  /// Dash lengths in drawing units: positive draws, negative is a gap, zero
  /// is a dot. Empty means continuous.
  final List<double> pattern;

  /// Whether this came from a referenced drawing rather than the file
  /// itself, so saving leaves it out.
  final bool fromXref;

  double get patternLength => pattern.fold(0.0, (sum, d) => sum + d.abs());
}

class CadTextStyle {
  const CadTextStyle(
    this.name, {
    this.font = '',
    this.bigFont = '',
    this.height = 0,
    this.widthFactor = 1,
    this.oblique = 0,
    this.typeface = '',
    this.bold = false,
    this.italic = false,
    this.fromXref = false,
  });

  final String name;

  /// The font's file (`arial.ttf`, `romans.shx`) or, in some formats, its
  /// family.
  final String font;
  final String bigFont;

  /// The family of [font] and which of its faces is meant, where the file
  /// says so. Empty for SHX fonts.
  final String typeface;
  final bool bold, italic;

  /// Fixed height, 0 when variable.
  final double height;
  final double widthFactor;
  final double oblique;

  /// Whether this came from a referenced drawing rather than the file
  /// itself, so saving leaves it out.
  final bool fromXref;

  /// The font to draw in: [font], or [typeface] written as MTEXT does
  /// (`Arial|b1|i0`).
  String get shownFont =>
      typeface.isEmpty ? font : '$typeface|b${bold ? 1 : 0}|i${italic ? 1 : 0}';

  CadTextStyle copyWith({
    String? name,
    String? font,
    String? bigFont,
    double? height,
    double? widthFactor,
    double? oblique,
    String? typeface,
    bool? bold,
    bool? italic,
    bool? fromXref,
  }) => CadTextStyle(
    name ?? this.name,
    font: font ?? this.font,
    bigFont: bigFont ?? this.bigFont,
    height: height ?? this.height,
    widthFactor: widthFactor ?? this.widthFactor,
    oblique: oblique ?? this.oblique,
    typeface: typeface ?? this.typeface,
    bold: bold ?? this.bold,
    italic: italic ?? this.italic,
    fromXref: fromXref ?? this.fromXref,
  );
}

/// Part of the skin of a solid, as flat faces.
class CadSurface {
  const CadSurface(this.props, {required this.points, required this.faces});

  final CadEntityProps props;
  final List<CadVec3> points;

  /// Corners of each face, as indexes into [points]. Convex.
  final List<List<int>> faces;
}

class CadBlock {
  CadBlock(
    this.name, {
    this.basePoint = CadVec3.zero,
    List<CadEntity>? entities,
    this.isXref = false,
    this.isOverlay = false,
    this.xrefPath = '',
    this.fromXref = false,
    this.viewOf,
    this.hiddenLayers = const {},
    this.standIns = const {},
    this.readSurfaces,
    this.readHistory,
    this.readView,
    this.source,
    this.scan,
  }) : entities = entities ?? [];

  final String name;
  final CadVec3 basePoint;
  final List<CadEntity> entities;

  /// Reads [surfaces], when this is a solid. A copy of this block for
  /// elsewhere takes it along.
  final List<CadSurface> Function()? readSurfaces;

  /// Whether this has [surfaces], without reading them.
  bool get hasSurfaces => readSurfaces != null;

  /// The skin of the solid whose edges are the [entities], for views that
  /// don't see through it. Empty for anything else. Read when first asked
  /// for: it can be many times the size of the rest of the drawing, and few
  /// views need it.
  late final List<CadSurface> surfaces = readSurfaces?.call() ?? const [];

  /// Reads [history]. A copy of this block for elsewhere takes it along.
  final List<CadFeature> Function()? readHistory;

  /// The steps that another program made this solid in, first to last, when
  /// its file tells. Read when first asked for.
  late final List<CadFeature> history = readHistory?.call() ?? const [];

  /// Reads [view].
  final CadSolidView? Function()? readView;

  /// How this looks at solids of the drawing, when it is a 2D view of them
  /// that another program drew and its file tells. Read when first asked for.
  late final CadSolidView? view = readView?.call();

  /// Whether this stands for another drawing, the file at [xrefPath]. Its
  /// [entities] are that drawing's when a host loaded it, else empty; they
  /// are never saved.
  final bool isXref;

  /// For an xref: drawn here, but not in drawings that reference this one.
  final bool isOverlay;
  final String xrefPath;

  /// Whether this came from a referenced drawing rather than the file
  /// itself, so saving leaves it out.
  final bool fromXref;

  /// The attributes new references of this block should have, among its
  /// [entities].
  Iterable<CadAttributeDefinition> get attributeDefinitions =>
      entities.whereType();

  /// Name of the block this one is a view of: it holds the same entities
  /// except those on [hiddenLayers] and those with [standIns], and edits to that block's entities
  /// must be made here too. Null for an ordinary block.
  final String? viewOf;

  /// Layers left out of a view (see [viewOf]).
  final Set<String> hiddenLayers;

  /// Texts shown in another size in a view (see [viewOf]): the viewed
  /// block's own, by identity, and what the view holds instead.
  final Map<CadEntity, CadEntity> standIns;

  /// The design the [entities] were made from, in the words of whoever made
  /// them; nothing here reads it. Change that and make the entities again
  /// rather than change them. DXF files keep it.
  final String? source;

  /// The 3D scan this shows in place of the [entities], in views in space.
  /// Files only name it, so the readers leave this empty and whoever opens
  /// the drawing fills it. A copy of this block for elsewhere takes it
  /// along.
  CadScan? scan;

  bool get isAnonymous => name.startsWith('*');

  /// This with another name or [source], or viewing a block that has one.
  CadBlock copyWith({String? name, String? source, String? viewOf}) => CadBlock(
    name ?? this.name,
    basePoint: basePoint,
    entities: entities,
    isXref: isXref,
    isOverlay: isOverlay,
    xrefPath: xrefPath,
    fromXref: fromXref,
    viewOf: viewOf ?? this.viewOf,
    hiddenLayers: hiddenLayers,
    standIns: standIns,
    readSurfaces: readSurfaces,
    readHistory: readHistory,
    readView: readView,
    source: source ?? this.source,
    scan: scan,
  );
}

/// A paper-space layout (sheet). Model space is [CadDrawing.modelSpace].
class CadLayout {
  const CadLayout(
    this.name, {
    required this.block,
    this.tabOrder = 0,
    this.unitsPerMm,
    this.page,
  });

  final String name;

  /// Drawing units per plotted millimetre (1 for a sheet in mm), or null
  /// when unknown. Lineweights are drawn to scale only when this is known.
  final double? unitsPerMm;

  /// The paper it is plotted on; null when the file doesn't say.
  final CadPageSetup? page;

  /// Name of the block holding this layout's entities.
  final String block;
  final int tabOrder;
}

/// Measurement units of drawing coordinates.
enum CadUnits {
  unitless,
  inches,
  feet,
  miles,
  millimeters,
  centimeters,
  meters,
  kilometers,
}

/// Severity of a problem found while reading.
enum CadDiagnosticLevel { info, warning, error }

class CadDiagnostic {
  const CadDiagnostic(this.level, this.message);
  final CadDiagnosticLevel level;
  final String message;
  @override
  String toString() => '${level.name}: $message';
}

/// A parsed drawing.
class CadDrawing {
  CadDrawing({
    this.format = CadFormat.unknown,
    this.version = '',
    Map<String, CadLayer>? layers,
    Map<String, CadLinetype>? linetypes,
    Map<String, CadTextStyle>? textStyles,
    Map<String, CadDimStyle>? dimStyles,
    Map<String, CadBlock>? blocks,
    List<CadEntity>? modelSpace,
    List<CadLayout>? layouts,
    List<CadDiagnostic>? diagnostics,
    this.units = CadUnits.unitless,
    this.initialLayout,
    this.modelView,
    this.modelUnitsPerMm,
    this.linetypeScale = 1,
    Map<String, Uint8List>? images,
    this.fonts = const {},
    this.codePage,
    Map<String, int>? omitted,
    Map<String, int>? simplified,
    this.formatData,
  }) : images = images ?? {},
       omitted = omitted ?? {},
       simplified = simplified ?? {},
       layers = layers ?? {},
       linetypes = linetypes ?? {},
       textStyles = textStyles ?? {},
       dimStyles = dimStyles ?? {},
       blocks = blocks ?? {},
       modelSpace = modelSpace ?? [],
       layouts = layouts ?? [],
       diagnostics = diagnostics ?? [];

  final CadFormat format;

  /// Format-specific version label, e.g. `AC1015` or `V7`.
  final String version;

  /// Keyed by name, case-sensitive as stored. Use [layer] for lookups.
  final Map<String, CadLayer> layers;
  final Map<String, CadLinetype> linetypes;
  final Map<String, CadTextStyle> textStyles;

  /// The dimension styles, by name.
  final Map<String, CadDimStyle> dimStyles;
  final Map<String, CadBlock> blocks;
  final List<CadEntity> modelSpace;
  final List<CadLayout> layouts;
  final List<CadDiagnostic> diagnostics;
  CadUnits units;

  /// Name of the layout a viewer should open first, or null for model
  /// space (a DGN whose sheets reference its design model opens on the
  /// first sheet, as that is what gets plotted).
  String? initialLayout;

  /// How model space was last looked at, when the file says.
  CadModelView? modelView;

  /// Model-space units per plotted millimetre, or null when unknown (see
  /// [CadLayout.unitsPerMm]).
  final double? modelUnitsPerMm;

  /// Scale of every linetype pattern in the drawing, on top of each
  /// entity's own [CadEntityProps.linetypeScale].
  final double linetypeScale;

  /// Contents of the files the drawing's images show, by lower-case
  /// [CadImage.fileName]. Drawings only name those files, so the readers
  /// leave this empty and whoever opens the drawing fills it.
  final Map<String, Uint8List> images;

  /// SHX font files its text styles name, by lower-case file name
  /// (`romans.shx`). Like [images], whoever opens the drawing fills it. To
  /// change the fonts replace the map, as what is read from one is kept.
  Map<String, Uint8List> fonts;

  /// The code page the file declares, by which SHX fonts number characters
  /// outside ASCII. Null when it declares none we know.
  final CadCodePage? codePage;

  /// What the file holds and this model doesn't, as counts by the format's
  /// own type names. Saving over the file would remove it. Only the DXF
  /// reader fills this and [simplified], as DXF is the format we write.
  final Map<String, int> omitted;

  /// What this model holds in a plainer form than the file does (a table
  /// as a block, say), counted like [omitted].
  final Map<String, int> simplified;

  /// Data only the reader's own format understands, kept so that its
  /// writer can put it back. Opaque to everything else.
  final Object? formatData;

  /// Case-insensitive dimension style lookup.
  CadDimStyle? dimStyle(String name) {
    if (dimStyles[name] case final s?) return s;
    final upper = name.toUpperCase();
    for (final s in dimStyles.values) {
      if (s.name.toUpperCase() == upper) return s;
    }
    return null;
  }

  // Upper-case indexes, rebuilt when the maps change size (editing can
  // add layers and blocks).
  Map<String, CadLayer>? _layersUpper;
  Map<String, CadBlock>? _blocksUpper;
  int _layersIndexed = -1, _blocksIndexed = -1;

  /// Call after replacing a layer or block in place (same count), so
  /// case-insensitive lookups see it.
  void invalidateIndexes() {
    _layersUpper = null;
    _blocksUpper = null;
  }

  Map<String, CadLayer> get _layerIndex {
    if (_layersUpper == null || _layersIndexed != layers.length) {
      _layersUpper = {for (final l in layers.values) l.name.toUpperCase(): l};
      _layersIndexed = layers.length;
    }
    return _layersUpper!;
  }

  Map<String, CadBlock> get _blockIndex {
    if (_blocksUpper == null || _blocksIndexed != blocks.length) {
      _blocksUpper = {for (final b in blocks.values) b.name.toUpperCase(): b};
      _blocksIndexed = blocks.length;
    }
    return _blocksUpper!;
  }

  /// Case-insensitive layer lookup (CAD names are case-insensitive).
  CadLayer? layer(String name) =>
      layers[name] ?? _layerIndex[name.toUpperCase()];

  /// Case-insensitive block lookup.
  CadBlock? block(String name) =>
      blocks[name] ?? _blockIndex[name.toUpperCase()];
}
