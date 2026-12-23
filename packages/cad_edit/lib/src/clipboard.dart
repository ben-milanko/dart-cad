import 'package:cad_model/cad_model.dart';

import 'hatch_link.dart';

/// Table entries an edit adds to a drawing along with its entities.
class CadDefinitions {
  const CadDefinitions({
    this.blocks = const [],
    this.layers = const [],
    this.linetypes = const [],
    this.textStyles = const [],
    this.dimStyles = const [],
  });

  final List<CadBlock> blocks;
  final List<CadLayer> layers;
  final List<CadLinetype> linetypes;
  final List<CadTextStyle> textStyles;
  final List<CadDimStyle> dimStyles;
}

/// What pasting has to know of the designs that blocks hold, which are closed
/// to this package.
abstract class CadDesigns {
  const CadDesigns();

  /// Whether [block] is a part: pasting one gives a part of its own, and
  /// changing that leaves the one it was copied from as it is.
  bool isPart(CadBlock block);

  /// The id of the design in [source], or null when it has none.
  String? idOf(String source);

  String newId();

  /// [source] with the ids that are keys of [ids], its own and those it
  /// names, exchanged for their values.
  String withIds(String source, Map<String, String> ids);
}

/// Entities copied from a drawing, with the blocks, layers, linetypes and
/// text styles they use, so they can be pasted into another one. Later
/// edits to the source don't change it.
class CadClipboard {
  CadClipboard(CadDrawing source, Iterable<CadEntity> entities, {this.base})
    : entities = List.unmodifiable(entities),
      _layers = _byName(source.layers.values, (l) => l.name),
      _linetypes = _byName(source.linetypes.values, (l) => l.name),
      _textStyles = _byName(source.textStyles.values, (s) => s.name) {
    late final void Function(Iterable<CadEntity>) take;
    void takeBlock(String name) {
      final key = name.toUpperCase();
      final block = source.block(name);
      if (block == null || _blocks.containsKey(key)) return;
      _blocks[key] = block;
      take(block.entities);
    }

    take = (es) {
      for (final e in es) {
        if (e is CadDimension) {
          take(e.picture);
          for (final name in _arrowBlocks(e.style).values) {
            takeBlock(name);
          }
        }
        if (e is CadInsert) takeBlock(e.block);
      }
    };

    take(this.entities);
  }

  final List<CadEntity> entities;

  /// The point they are held by when pasted, if one was chosen.
  final CadVec3? base;

  /// The arrowhead blocks [s] names, by code.
  static Map<int, String> _arrowBlocks(CadDimStyle s) => {
    for (var code = CadDimVar.leaderBlock; code <= CadDimVar.block2; code++)
      if (s.string(code) case final name when name.isNotEmpty) code: name,
  };

  // Keyed by upper-case name. Only the blocks [entities] need, as they can
  // hold most of a drawing.
  final _blocks = <String, CadBlock>{};
  final Map<String, CadLayer> _layers;
  final Map<String, CadLinetype> _linetypes;
  final Map<String, CadTextStyle> _textStyles;

  static Map<String, T> _byName<T>(
    Iterable<T> items,
    String Function(T) name,
  ) => {for (final i in items) name(i).toUpperCase(): i};

  /// The entities as they should be added to [target], and the definitions
  /// it lacks. Names [target] already has keep its own definition, as in
  /// AutoCAD, except for anonymous blocks (`*D1`): those names are only
  /// unique within a drawing, so another block of that name means the
  /// pasted one is renamed.
  ///
  /// With [designs], neither do parts: two drawings may well both have a
  /// PART1. Those among [entities] themselves become parts of their own when
  /// [target] still shows the original, as copies in nanoCAD are; after a
  /// cut it is the same part again.
  (List<CadEntity>, CadDefinitions) pasteInto(
    CadDrawing target, {
    CadDesigns? designs,
  }) {
    final names = <String, String>{};
    final added = <String>{};
    final blocks = <CadBlock>[];
    final layers = <String, CadLayer>{};
    final linetypes = <String, CadLinetype>{};
    final textStyles = <String, CadTextStyle>{};
    final dimStyles = <String, CadDimStyle>{};
    final targetLinetypes = {
      for (final l in target.linetypes.values) l.name.toUpperCase(),
    };
    final targetStyles = {
      for (final s in target.textStyles.values) s.name.toUpperCase(),
    };

    void linetype(String name) {
      final key = name.toUpperCase();
      final l = _linetypes[key];
      if (l != null && !targetLinetypes.contains(key)) linetypes[key] = l;
    }

    void style(String name) {
      final key = name.toUpperCase();
      final s = _textStyles[key];
      if (s != null && !targetStyles.contains(key)) textStyles[key] = s;
    }

    void props(CadEntityProps p) {
      if (p.linetype.name case final n?) linetype(n);
      final key = p.layer.toUpperCase();
      final l = _layers[key];
      if (l == null || target.layer(p.layer) != null) return;
      layers[key] = l;
      linetype(l.linetype);
    }

    bool taken(String name) =>
        added.contains(name.toUpperCase()) || target.block(name) != null;

    String unused(String name) {
      // Keeps the kind of block: *D is a dimension, *U the general one.
      final kind = _anonymous.firstMatch(name)?[1] ?? 'U';
      for (var i = target.blocks.length; ; i++) {
        if (!taken('*$kind$i')) return '*$kind$i';
      }
    }

    /// PART1 to PART2, TRAY to TRAY_2. Longer numbers can be sizes.
    String another(String name) {
      final m = _numbered.firstMatch(name);
      final stem = m?[1] ?? '${name}_';
      for (var i = m == null ? 2 : int.parse(m[2]!) + 1; ; i++) {
        final next = '$stem$i';
        // Nor one that is still to come along.
        if (!taken(next) && !_blocks.containsKey(next.toUpperCase())) {
          return next;
        }
      }
    }

    late final shown = {
      for (final es in [
        target.modelSpace,
        for (final b in target.blocks.values) b.entities,
      ])
        for (final e in es)
          if (e is CadInsert) e.block.toUpperCase(),
    };
    late final ids = {
      for (final b in target.blocks.values)
        if (b.source case final s?) ?designs?.idOf(s),
    };
    final renewed = <String, String>{};

    late final CadEntity Function(CadEntity) bring;

    String place(String name, {bool alone = false}) {
      final key = name.toUpperCase();
      if (names[key] case final done?) return done;
      final block = _blocks[key];
      if (block == null) return name;
      final own = target.block(name);
      final part = designs?.isPart(block) ?? false;
      final same =
          identical(own, block) ||
          block.source != null && block.source == own?.source;
      if (own != null &&
          (part
              ? same && !(alone && shown.contains(key))
              : !block.isAnonymous || identical(own, block))) {
        return names[key] = own.name;
      }
      final as = !taken(block.name)
          ? block.name
          : block.isAnonymous
          ? unused(block.name)
          : another(block.name);
      if (block.source case final s? when part) {
        final id = designs!.idOf(s);
        if (id != null && ids.contains(id)) renewed[id] ??= designs.newId();
      }
      names[key] = as;
      added.add(as.toUpperCase());
      blocks.add(
        _blockLike(
          block,
          name: as,
          entities: [for (final e in block.entities) bring(e)],
        ),
      );
      return as;
    }

    bring = (e) {
      props(e.props);
      switch (e) {
        case CadText(style: final s) || CadMText(style: final s):
          style(s);
        case CadInsert():
          for (final a in e.attributes) {
            props(a.props);
            style(a.style);
          }
          final name = place(e.block);
          if (name != e.block) return _reference(e, name);
        case CadDimension():
          final arrows = _arrowBlocks(e.style)
              .map((code, name) => MapEntry(code, place(name)));
          style(e.style.textStyle);
          final own = e.style.withValues(arrows);
          // The name can stand for another style in [target]; a dimension
          // has all of its own with it.
          if (target.dimStyle(own.name) == null) {
            dimStyles.putIfAbsent(own.name.toUpperCase(), () => own);
          }
          return e.copyWith(
            style: own,
            picture: [for (final part in e.picture) bring(part)],
          );
        case CadMLine():
          for (final l in e.style.elements) {
            if (l.linetype.name case final n?) linetype(n);
          }
        case CadTolerance():
          style(e.textStyle);
        case CadViewport(:final boundary?):
          props(boundary.props);
        default:
      }
      return e;
    };

    if (designs != null) {
      for (final e in entities) {
        if (e is! CadInsert) continue;
        final block = _blocks[e.block.toUpperCase()];
        if (block != null && designs.isPart(block)) place(e.block, alone: true);
      }
    }
    final out = linkCopies(entities, [for (final e in entities) bring(e)]);
    return (
      out,
      CadDefinitions(
        blocks: renewed.isEmpty
            ? blocks
            : [
                for (final b in blocks)
                  if (b.source case final s?)
                    _blockLike(b, source: designs!.withIds(s, renewed))
                  else
                    b,
              ],
        layers: [...layers.values],
        linetypes: [...linetypes.values],
        textStyles: [...textStyles.values],
        dimStyles: [...dimStyles.values],
      ),
    );
  }

  static CadBlock _blockLike(
    CadBlock b, {
    String? name,
    List<CadEntity>? entities,
    String? source,
  }) => CadBlock(
    name ?? b.name,
    basePoint: b.basePoint,
    entities: entities ?? b.entities,
    isXref: b.isXref,
    isOverlay: b.isOverlay,
    xrefPath: b.xrefPath,
    fromXref: b.fromXref,
    readSurfaces: b.readSurfaces,
    readHistory: b.readHistory,
    source: source ?? b.source,
    scan: b.scan,
  );

  static final _numbered = RegExp(r'^(PART(?=\d+$)|.*_(?=\d\d?$))(\d+)$');
  static final _anonymous = RegExp(r'^\*([A-Za-z])\d*$');
}

/// [e] as a reference to [block].
CadInsert _reference(CadInsert e, String block) => CadInsert(
  e.props,
  block: block,
  position: e.position,
  scale: e.scale,
  rotation: e.rotation,
  columns: e.columns,
  rows: e.rows,
  columnSpacing: e.columnSpacing,
  rowSpacing: e.rowSpacing,
  attributes: e.attributes,
  normal: e.normal,
  clip: e.clip,
);
