import 'package:cad_model/cad_model.dart';

import 'hatch_link.dart';

/// Table entries an edit adds to a drawing along with its entities.
class CadDefinitions {
  const CadDefinitions({
    this.blocks = const [],
    this.layers = const [],
    this.linetypes = const [],
    this.textStyles = const [],
  });

  final List<CadBlock> blocks;
  final List<CadLayer> layers;
  final List<CadLinetype> linetypes;
  final List<CadTextStyle> textStyles;
}

/// Entities copied from a drawing, with the blocks, layers, linetypes and
/// text styles they use, so they can be pasted into another one. Later
/// edits to the source don't change it.
class CadClipboard {
  CadClipboard(CadDrawing source, Iterable<CadEntity> entities)
    : entities = List.unmodifiable(entities),
      _layers = _byName(source.layers.values, (l) => l.name),
      _linetypes = _byName(source.linetypes.values, (l) => l.name),
      _textStyles = _byName(source.textStyles.values, (s) => s.name) {
    void take(Iterable<CadEntity> es) {
      for (final e in es) {
        if (e is! CadInsert) continue;
        final key = e.block.toUpperCase();
        final block = source.block(e.block);
        if (block == null || _blocks.containsKey(key)) continue;
        _blocks[key] = block;
        take(block.entities);
      }
    }

    take(this.entities);
  }

  final List<CadEntity> entities;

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
  (List<CadEntity>, CadDefinitions) pasteInto(CadDrawing target) {
    final names = <String, String>{};
    final added = <String>{};
    final blocks = <CadBlock>[];
    final layers = <String, CadLayer>{};
    final linetypes = <String, CadLinetype>{};
    final textStyles = <String, CadTextStyle>{};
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

    late final CadEntity Function(CadEntity) bring;

    String place(String name) {
      final key = name.toUpperCase();
      if (names[key] case final done?) return done;
      final block = _blocks[key];
      if (block == null) return name;
      final own = target.block(name);
      if (own != null && (!block.isAnonymous || identical(own, block))) {
        return names[key] = own.name;
      }
      final as = taken(block.name) ? unused(block.name) : block.name;
      names[key] = as;
      added.add(as.toUpperCase());
      for (final a in block.attributeDefinitions) {
        props(a.attribute.props);
        style(a.attribute.style);
      }
      blocks.add(
        CadBlock(
          as,
          basePoint: block.basePoint,
          entities: [for (final e in block.entities) bring(e)],
          isXref: block.isXref,
          isOverlay: block.isOverlay,
          xrefPath: block.xrefPath,
          fromXref: block.fromXref,
          attributeDefinitions: block.attributeDefinitions,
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
        case CadMLine():
          for (final l in e.style.elements) {
            if (l.linetype.name case final n?) linetype(n);
          }
        case CadTolerance():
          style(e.textStyle);
        default:
      }
      return e;
    };

    final out = linkHatches(entities, [for (final e in entities) bring(e)]);
    return (
      out,
      CadDefinitions(
        blocks: blocks,
        layers: [...layers.values],
        linetypes: [...linetypes.values],
        textStyles: [...textStyles.values],
      ),
    );
  }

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
