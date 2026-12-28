import 'package:cad_model/cad_model.dart';

import 'clipboard.dart';
import 'entity_ops.dart';

/// The kinds of definition [unusedDefinitions] looks for.
enum CadDefinitionKind { blocks, layers, linetypes, textStyles, dimStyles }

/// What of [kinds] is defined in [drawing] but used by nothing (AutoCAD's
/// PURGE), directly or only by something else in the result. What every
/// drawing has stays (layer 0, the Standard styles), and so do
/// [currentLayer] and [currentDimStyle], references to other drawings and
/// what comes from them, and layers a viewport freezes.
CadDefinitions unusedDefinitions(
  CadDrawing drawing, {
  String? currentLayer,
  String? currentDimStyle,
  Set<CadDefinitionKind> kinds = const {...CadDefinitionKind.values},
}) {
  final layers = <String>{'0', 'DEFPOINTS', ?currentLayer?.toUpperCase()};
  final linetypes = <String>{'CONTINUOUS', 'BYLAYER', 'BYBLOCK'};
  final textStyles = <String>{'STANDARD'};
  final dimStyles = <String>{'STANDARD', ?currentDimStyle?.toUpperCase()};
  final blocks = <String>{};

  late final void Function(CadEntity) use;

  void useBlock(String name) {
    final b = drawing.block(name);
    if (b == null || !blocks.add(b.name.toUpperCase())) return;
    b.entities.forEach(use);
    layers.addAll(b.hiddenLayers.map((l) => l.toUpperCase()));
    if (b.viewOf case final of?) useBlock(of);
  }

  void useDimStyle(CadDimStyle s) {
    dimStyles.add(s.name.toUpperCase());
    final text = s.string(CadDimVar.textStyle);
    if (text.isNotEmpty) textStyles.add(text.toUpperCase());
    for (var code = CadDimVar.leaderBlock; code <= CadDimVar.block2; code++) {
      if (s.string(code) case final name when name.isNotEmpty) useBlock(name);
    }
  }

  void useDimStyleNamed(String name) {
    final s = drawing.dimStyle(name);
    if (s == null) {
      dimStyles.add(name.toUpperCase());
    } else {
      useDimStyle(s);
    }
  }

  void useLinetype(CadEntityProps p) {
    if (p.linetype.name case final name?) linetypes.add(name.toUpperCase());
  }

  use = (e) {
    layers.addAll(layersOf(e).map((l) => l.toUpperCase()));
    useLinetype(e.props);
    switch (e) {
      case CadText(:final style) || CadMText(:final style):
        textStyles.add(style.toUpperCase());
      case CadInsert():
        useBlock(e.block);
        e.attributes.forEach(use);
      case CadDimension():
        // Its own values can be those of a style changed since.
        useDimStyle(e.style);
        useDimStyleNamed(e.style.name);
        e.picture.forEach(use);
      case CadLeader():
        useDimStyleNamed(e.style);
        useBlock(e.arrowBlock);
      case CadTolerance():
        useDimStyleNamed(e.style);
        textStyles.add(e.textStyle.toUpperCase());
      case CadMLine():
        for (final l in e.style.elements) {
          if (l.linetype.name case final name?) {
            linetypes.add(name.toUpperCase());
          }
        }
      case CadViewport():
        layers.addAll(e.frozenLayers.map((l) => l.toUpperCase()));
        for (final MapEntry(:key, :value) in e.layerLooks.entries) {
          layers.add(key.toUpperCase());
          if (value.linetype case final name?) {
            linetypes.add(name.toUpperCase());
          }
        }
        if (e.boundary case final shape?) use(shape);
      default:
    }
  };

  drawing.modelSpace.forEach(use);
  for (final l in drawing.layouts) {
    useBlock(l.block);
  }
  for (final b in drawing.blocks.values) {
    final upper = b.name.toUpperCase();
    if (!kinds.contains(CadDefinitionKind.blocks) ||
        b.isXref ||
        b.fromXref ||
        // Kept for its source, not to be shown.
        b.source != null && b.entities.isEmpty ||
        upper.startsWith('*MODEL_SPACE') ||
        upper.startsWith('*PAPER_SPACE')) {
      useBlock(b.name);
    }
  }
  // A style that stays keeps what it uses, and so does a layer.
  for (final s in drawing.dimStyles.values) {
    if (!kinds.contains(CadDefinitionKind.dimStyles) ||
        dimStyles.contains(s.name.toUpperCase())) {
      useDimStyle(s);
    }
  }

  bool unused(CadDefinitionKind kind, Set<String> used, String name) =>
      kinds.contains(kind) && !used.contains(name.toUpperCase());

  final goneLayers = [
    for (final l in drawing.layers.values)
      if (!l.fromXref && unused(CadDefinitionKind.layers, layers, l.name)) l,
  ];
  for (final l in drawing.layers.values) {
    if (!goneLayers.contains(l)) linetypes.add(l.linetype.toUpperCase());
  }
  return CadDefinitions(
    blocks: [
      for (final b in drawing.blocks.values)
        if (unused(CadDefinitionKind.blocks, blocks, b.name)) b,
    ],
    layers: goneLayers,
    linetypes: [
      for (final l in drawing.linetypes.values)
        if (!l.fromXref &&
            unused(CadDefinitionKind.linetypes, linetypes, l.name))
          l,
    ],
    textStyles: [
      for (final s in drawing.textStyles.values)
        // One without a name holds the shapes of linetypes.
        if (!s.fromXref &&
            s.name.isNotEmpty &&
            unused(CadDefinitionKind.textStyles, textStyles, s.name))
          s,
    ],
    dimStyles: [
      for (final s in drawing.dimStyles.values)
        if (unused(CadDefinitionKind.dimStyles, dimStyles, s.name)) s,
    ],
  );
}
