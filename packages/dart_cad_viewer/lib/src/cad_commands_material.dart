part of 'cad_commands.dart';

/// What [m] is called in the language of [s], as drawings and lists of parts
/// have it too.
String materialName(PartMaterial m, DartCadViewerLocalizations s) =>
    switch (m.key) {
      'steel' => s.materialSteel,
      'stainless' => s.materialStainless,
      'galvanised' => s.materialGalvanized,
      'painted' => s.materialPainted,
      'aluminium' => s.materialAluminum,
      'brass' => s.materialBrass,
      'copper' => s.materialCopper,
      'plastic' => s.materialPlastic,
      'rubber' => s.materialRubber,
      _ => s.materialWood,
    };

/// What [f] is called in the language of [s].
String finishName(CadFinish f, DartCadViewerLocalizations s) => switch (f) {
  CadFinish.plain => s.finishPlain,
  CadFinish.matte => s.finishMatte,
  CadFinish.glossy => s.finishGlossy,
  CadFinish.brushed => s.finishBrushed,
  CadFinish.polished => s.finishPolished,
};

/// The material that [name] is in any language, or as programs call it.
PartMaterial? materialCalled(String name) {
  final wanted = name.trim().toLowerCase();
  return _materialsByName[wanted];
}

final _materialsByName = {
  for (final locale in DartCadViewerLocalizations.supportedLocales)
    for (final m in PartMaterial.all) ...{
      m.key: m,
      materialName(m, lookupDartCadViewerLocalizations(locale)).toLowerCase():
          m,
    },
};

/// [part] made of what is called [name], with the density and look of a
/// material that is known. One that isn't keeps those of [part].
PartSource madeOfNamed(PartSource part, String name) {
  final m = materialCalled(name), own = name.trim();
  if (own.isEmpty) return part.madeOf('');
  return part.madeOf(
    own,
    density: m?.density ?? part.density,
    look: m?.look ?? part.look,
  );
}

/// [part] with its surface as [finish] has it.
PartSource finishedAs(PartSource part, CadFinish finish) => part.madeOf(
  part.material,
  density: part.density,
  look: CadMaterial(color: part.look?.color, finish: finish),
);

/// The parts among [entities] that can be made of something, each once.
List<CadBlock> partsToMake(CadDrawing d, Iterable<CadEntity> entities) => [
  ...{
    for (final e in entities)
      if (e is CadInsert)
        if (d.block(e.block) case final b? when takesMaterial(b)) b,
  },
];

/// Changes what [blocks] are made of, as one step to undo. Their shapes stay.
void changeMaterial(
  CadViewController c,
  Iterable<CadBlock> blocks,
  PartSource Function(PartSource part) change,
) {
  final changed = [
    for (final b in blocks)
      if (PartSource.decode(b.source) case final part?)
        if (change(part).encode() case final to when to != part.encode())
          b.copyWith(source: to),
  ];
  if (changed.isEmpty) return;
  c.session.redefine(changed, label: c.strings.commandMaterial);
}

enum _MaterialAsk { material, name, density, finish }

/// Says what parts are made of: for how they look in the realistic style,
/// for their weight, and for drawings and lists of parts.
class MaterialCommand extends _SelectionCommand {
  MaterialCommand(super.c);

  static const _materials = {
    'Steel': 'steel',
    'sTainless': 'stainless',
    'Galvanized': 'galvanised',
    'Painted': 'painted',
    'Aluminum': 'aluminium',
    'Brass': 'brass',
    'Copper': 'copper',
    'pLastic': 'plastic',
    'Rubber': 'rubber',
    'Wood': 'wood',
  };

  static const _finishes = {
    'Plain': CadFinish.plain,
    'Matte': CadFinish.matte,
    'Glossy': CadFinish.glossy,
    'Brushed': CadFinish.brushed,
    'pOlished': CadFinish.polished,
  };

  var _ask = _MaterialAsk.material;
  String _name = '';

  @override
  String get name => 'MATERIAL';

  @override
  bool canPick(CadEntity e) => partsToMake(c.drawing, [e]).isNotEmpty;

  List<CadBlock> get _parts => partsToMake(c.drawing, c.selection);
  Iterable<PartSource> get _sources =>
      _parts.map((b) => PartSource.decode(b.source)!);

  double get _density => _sources.first.density ?? PartMaterial.steel.density;

  @override
  String get prompt =>
      _selecting ? c.selectionPrompt ?? s.promptMaterialParts : selectedPrompt;

  @override
  String get selectedPrompt => switch (_ask) {
    _MaterialAsk.material => switch ({for (final p in _sources) p.material}) {
      final all when all.length == 1 && all.single.isNotEmpty =>
        s.promptMaterialNow(all.single),
      _ => s.promptMaterial,
    },
    _MaterialAsk.name => s.promptMaterialName,
    _MaterialAsk.density => s.promptMaterialDensity('$_density'),
    _MaterialAsk.finish => s.promptMaterialFinish,
  };

  @override
  bool get acceptsText => _ask == _MaterialAsk.name;

  @override
  List<String> get keywords => _selecting
      ? const []
      : switch (_ask) {
          _MaterialAsk.material => [
            ..._materials.keys,
            ...const ['Other', 'Finish', 'None'],
          ],
          _MaterialAsk.finish => [..._finishes.keys],
          _ => const [],
        };

  @override
  void begin() {
    if (_parts.isNotEmpty) return;
    c.note(s.noteMaterialNone);
    finish();
  }

  @override
  bool keyword(String k) {
    final name = keywords.where((name) => keyFor(name) == k).firstOrNull;
    if (name == null) return false;
    if (_finishes[name] case final f? when _ask == _MaterialAsk.finish) {
      _change((p) => finishedAs(p, f));
      return true;
    }
    switch (name) {
      case 'Other':
        _ask = _MaterialAsk.name;
      case 'Finish':
        _ask = _MaterialAsk.finish;
      case 'None':
        _change((p) => p.madeOf(''));
      default:
        final m = PartMaterial.all.firstWhere((m) => m.key == _materials[name]);
        _change((p) => madeOfNamed(p, materialName(m, s)));
    }
    return true;
  }

  @override
  void text(String t) {
    if (t.trim().isEmpty) return;
    _name = t.trim();
    _ask = _MaterialAsk.density;
  }

  @override
  bool value(double v) {
    if (_ask != _MaterialAsk.density) return false;
    if (v <= 0) {
      c.note(s.noteMaterialDensity);
      return true;
    }
    _change((p) => madeOfNamed(p, _name).copyWith(density: v));
    return true;
  }

  @override
  void enter() =>
      _ask == _MaterialAsk.density ? value(_density) : super.enter();

  void _change(PartSource Function(PartSource) change) {
    changeMaterial(c, _parts, change);
    // All of them together, counting each time that one is there.
    var mass = 0.0, known = true;
    for (final e in c.selection.whereType<CadInsert>()) {
      final block = c.drawing.block(e.block);
      if (block == null || !takesMaterial(block)) continue;
      final one = massOfBlock(block, c.drawing.block);
      known = known && one != null;
      mass += one ?? 0;
    }
    if (known) c.note(s.noteMaterialMass(massText(mass)));
    finish();
  }
}

/// A mass of [kg], to four figures.
String massText(double kg) {
  final digits = kg <= 0 ? 0 : 3 - (math.log(kg) / math.ln10).floor();
  final t = kg.toStringAsFixed(digits.clamp(0, 6));
  return t.contains('.') ? t.replaceFirst(RegExp(r'\.?0+$'), '') : t;
}
