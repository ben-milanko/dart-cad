import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show PartSource;
import 'package:flutter/widgets.dart' show ChangeNotifier, Color;

/// Objects that follow the pointer before they are in the drawing, with the
/// blocks and layers they bring. Tells its listeners when it looks different
/// although nothing else changed.
class CadGhost extends ChangeNotifier {
  CadGhost(this.drawing, this.entities);

  /// [clip] as it would be in [target].
  factory CadGhost.of(CadClipboard clip, CadDrawing target) {
    final (es, define) = clip.pasteInto(target, designs: partDesigns);
    return CadGhost(
      CadDrawing(
        format: target.format,
        units: target.units,
        modelUnitsPerMm: target.modelUnitsPerMm,
        linetypeScale: target.linetypeScale,
        images: target.images,
        fonts: target.fonts,
        codePage: target.codePage,
        layers: {...target.layers, for (final l in define.layers) l.name: l},
        linetypes: {
          ...target.linetypes,
          for (final l in define.linetypes) l.name: l,
        },
        textStyles: {
          ...target.textStyles,
          for (final s in define.textStyles) s.name: s,
        },
        dimStyles: {
          ...target.dimStyles,
          for (final s in define.dimStyles) s.name: s,
        },
        blocks: {...target.blocks, for (final b in define.blocks) b.name: b},
      ),
      es,
    );
  }

  /// Has the blocks and layers that [entities] use.
  final CadDrawing drawing;
  final List<CadEntity> entities;

  /// As drawn in the plan.
  late final CadDisplayList flat = CadDisplayListBuilder(drawing)
      .buildEntities(entities);

  /// As seen in space.
  late final CadScene scene = CadScene.from(
    CadDisplayListBuilder(drawing, spatial: true).buildEntities(entities),
  );

  /// The corner of the box around it with the least of X, Y and Z.
  late final CadVec3 corner = switch (scene.box((_) => true)) {
    (final low, _) => scene.origin + low,
    null => CadVec3.zero,
  };

  void changed() => notifyListeners();
}

/// Lets what is behind a ghost show a little.
const ghostTint = Color(0xD8000000);

/// What a paste has to know of 3D parts.
const CadDesigns partDesigns = _PartDesigns();

class _PartDesigns extends CadDesigns {
  const _PartDesigns();

  @override
  bool isPart(CadBlock block) => block.source == null
      // Another program's solid.
      ? block.hasSurfaces
      : const {
          PartSource.sheetMetalKind,
          PartSource.solidsKind,
        }.contains(PartSource.decode(block.source)?.kind);

  @override
  String? idOf(String source) => PartSource.decode(source)?.id;

  @override
  String newId() => PartSource.newId();

  // Ids are 32 random digits, so nothing else in there is one.
  @override
  String withIds(String source, Map<String, String> ids) => ids.entries.fold(
    source,
    (s, id) => s.replaceAll('"${id.key}"', '"${id.value}"'),
  );
}
