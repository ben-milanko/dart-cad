import 'package:cad_model/cad_model.dart';

import 'block_mesh.dart';
import 'part_source.dart';

/// A material that parts can be made of. Its [key] is for programs: people
/// see a name in their language.
class PartMaterial {
  const PartMaterial._(this.key, this.density, this.look);

  final String key;

  /// In grams per cubic centimetre.
  final double density;
  final CadMaterial look;

  static const steel = PartMaterial._(
    'steel',
    7.85,
    CadMaterial(color: 0x8E949A, finish: CadFinish.brushed),
  );

  /// Densities are the usual ones, to three figures at most: alloys differ by
  /// more than that.
  static const all = [
    steel,
    PartMaterial._(
      'stainless',
      7.9,
      CadMaterial(color: 0x9FA4A8, finish: CadFinish.brushed),
    ),
    PartMaterial._(
      'galvanised',
      7.85,
      CadMaterial(color: 0xAEB6BB, finish: CadFinish.plain),
    ),
    PartMaterial._(
      'painted',
      7.85,
      CadMaterial(color: 0x5B7FA6, finish: CadFinish.glossy),
    ),
    PartMaterial._(
      'aluminium',
      2.7,
      CadMaterial(color: 0xACB0B4, finish: CadFinish.brushed),
    ),
    PartMaterial._(
      'brass',
      8.5,
      CadMaterial(color: 0xC9A84A, finish: CadFinish.polished),
    ),
    PartMaterial._(
      'copper',
      8.96,
      CadMaterial(color: 0xC07850, finish: CadFinish.polished),
    ),
    PartMaterial._(
      'plastic',
      1.2,
      CadMaterial(color: 0xE2E0D8, finish: CadFinish.glossy),
    ),
    PartMaterial._(
      'rubber',
      1.2,
      CadMaterial(color: 0x34363A, finish: CadFinish.matte),
    ),
    PartMaterial._(
      'wood',
      0.65,
      CadMaterial(color: 0xB58A57, finish: CadFinish.matte),
    ),
  ];
}

/// What a part weighs in kilograms, by the [volume] of its mesh in [units]
/// and a density in grams per cubic centimetre.
double massOf(double volume, CadUnits units, double density) {
  final mm = 1 / unitsPerMm(units);
  return volume * mm * mm * mm * density * 1e-6;
}

final _decodedSources = Expando<List<PartSource?>>();

PartSource? _sourceOf(CadBlock block) => block.source == null
    ? null
    : (_decodedSources[block] ??= [PartSource.decode(block.source)]).single;

final _volumes = Expando<List<double?>>();

/// The mass in kilograms of the part that [block] is, by its density. Null
/// when that isn't known, or its faces don't close. [find] looks up blocks.
double? massOfBlock(CadBlock block, CadBlock? Function(String name) find) {
  final part = _sourceOf(block);
  final density = part?.density;
  if (part == null || density == null) return null;
  final volume = (_volumes[block] ??= [
    switch (meshOfBlock(block, find)) {
      final m when m.isClosed => m.volume.abs(),
      _ => null,
    },
  ]).single;
  return volume == null ? null : massOf(volume, part.units, density);
}

/// Whether [block] is a part that can have a material of its own.
bool takesMaterial(CadBlock block) =>
    !block.fromXref &&
    !block.isXref &&
    const {
      PartSource.sheetMetalKind,
      PartSource.solidsKind,
      PartSource.importedKind,
    }.contains(_sourceOf(block)?.kind);

/// How the part that [block] is looks where materials show, if it has one.
CadMaterial? lookOf(CadBlock block) => _sourceOf(block)?.look;
