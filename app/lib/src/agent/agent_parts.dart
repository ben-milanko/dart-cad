import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';

import '../sheet_metal_model.dart';
import '../solid_model.dart';

/// Why a part can't be as it was asked to be.
class PartRefusal implements Exception {
  const PartRefusal(this.message);
  final String message;
}

/// Runs [body], with what the parts have to say about it as a [PartRefusal].
T _refusing<T>(T Function() body) {
  try {
    return body();
  } on SheetMetalException catch (e) {
    throw PartRefusal(e.message);
  } on SolidException catch (e) {
    throw PartRefusal(e.message);
  } on SketchException catch (e) {
    throw PartRefusal(e.message);
  } on FormulaException catch (e) {
    throw PartRefusal(e.message);
  } on FormatException catch (e) {
    throw PartRefusal(e.message);
  } on TypeError catch (e) {
    throw PartRefusal('The design is not as it should be: $e');
  } on ArgumentError catch (e) {
    throw PartRefusal('The design is not as it should be: $e');
  }
}

/// A 3D part as data for agents: its steps with their sizes as the app shows
/// them, lengths in the part's units and angles in degrees. With [design]
/// also everything there is to it, as it is stored, where angles are in
/// radians.
Map<String, Object?> describePart(PartSource part, {bool design = false}) => {
  'part': part.id,
  'kind': part.kind,
  if (part.name.isNotEmpty) 'name': part.name,
  if (part.material.isNotEmpty) 'material': part.material,
  'density': ?part.density,
  'finish': ?part.look?.finish.name,
  'units': part.units.name,
  if (part.uses.isNotEmpty) 'made_from': part.uses,
  ...switch (part.kind) {
    PartSource.sheetMetalKind => _refusing(() => _sheet(part)),
    PartSource.solidsKind => _refusing(() => _solids(part)),
    _ => const {},
  },
  if (design) 'design': part.data,
};

List<Map<String, Object?>> _named(Parameters names) => [
  for (final n in names.names)
    {
      'name': n,
      'formula': names.formulaOf(n),
      'value': _round(names.valueOf(n)),
    },
];

num? _round(double? v) =>
    v == null || !v.isFinite ? null : num.parse(v.toStringAsFixed(6));

Map<String, Object?> _sheet(PartSource source) {
  final m = SheetMetalModel.from(source);
  final flat = m.part.flatPattern();
  final size = CadBounds();
  for (final v in flattenLoop(flat.outline)) {
    size.add(v.x, v.y);
  }
  return {
    if (!m.parameters.isEmpty) 'named_sizes': _named(m.parameters),
    'steps': [
      for (final s in m.history.steps)
        {
          'step': '${s.id}',
          'type': s.toJson()['type'],
          if (s.name.isNotEmpty) 'name': s.name,
          if (s.on case final on?) 'on': '$on',
          'sizes': {
            for (final MapEntry(:key, :value) in sizesOf(s.shape).entries)
              key: ?_round(value.value),
          },
          if (s.formulas.isNotEmpty) 'formulas': s.formulas,
          if (s.suppressed) 'suppressed': true,
          'problem': ?m.problems[s.id],
        },
    ],
    'steps_shown': ?m.end,
    'flat_size': [_round(size.width), _round(size.height)],
  };
}

Map<String, Object?> _solids(PartSource source) {
  final m = SolidModel.from(source);
  final steps = <Map<String, Object?>>[];
  void add(SolidFeature s, List<int> path) {
    steps.add({
      'step': path.join('/'),
      'type': s.kind.name,
      if (s.name.isNotEmpty) 'name': s.name,
      'sizes': {
        for (final MapEntry(:key, :value) in s.numbers.entries)
          key: _round(value),
      },
      if (s.formulas.isNotEmpty) 'formulas': s.formulas,
      if (s.suppressed) 'suppressed': true,
      'problem': ?s.problem,
    });
    for (final (i, p) in s.parts.indexed) {
      add(p, [...path, i]);
    }
  }

  for (final (i, s) in m.solids.indexed) {
    add(s, [i]);
  }
  return {
    if (!m.parameters.isEmpty) 'named_sizes': _named(m.parameters),
    'steps': steps,
  };
}

/// A size to change: of [step] as [describePart] calls it, to a number or a
/// formula.
typedef SizeChange = ({String step, String size, String value});

/// [part] with other sizes. [named] are the named sizes to set, or to take
/// away where null. Throws a [PartRefusal], also when a step would no longer
/// fit.
PartSource changeSizes(
  PartSource part, {
  Map<String, String?> named = const {},
  List<SizeChange> sizes = const [],
}) => _refusing(() {
  Parameters renew(Parameters names) {
    for (final MapEntry(:key, :value) in named.entries) {
      names = value == null ? names.remove(key) : names.set(key, value);
    }
    return names;
  }

  void done(bool ok, String? error) {
    if (!ok) throw PartRefusal(error ?? 'That can\'t be.');
  }

  switch (part.kind) {
    case PartSource.sheetMetalKind:
      final m = SheetMetalModel.from(part);
      final before = {...m.problems};
      if (named.isNotEmpty) {
        done(m.applyParameters(renew(m.parameters)), m.error);
      }
      for (final (:step, :size, :value) in sizes) {
        final s = m.history.steps.where((s) => '${s.id}' == step).firstOrNull;
        if (s == null) throw PartRefusal('There is no step $step.');
        _checkSize(size, sizesOf(s.shape).keys, step);
        done(m.setFormula(size, value, of: s.id), m.error);
      }
      for (final MapEntry(key: id, value: why) in m.problems.entries) {
        if (!before.containsKey(id)) {
          throw PartRefusal('Step $id would no longer fit: $why');
        }
      }
      return m.source;
    case PartSource.solidsKind:
      final m = SolidModel.from(part);
      if (named.isNotEmpty) {
        done(m.applyParameters(renew(m.parameters)), m.error);
      }
      for (final (:step, :size, :value) in sizes) {
        final path = [for (final i in step.split('/')) int.tryParse(i) ?? -1];
        final s = _at(m.solids, path);
        if (s == null) throw PartRefusal('There is no step $step.');
        _checkSize(size, {
          ...s.numbers.keys,
          for (final extra in s.kind.extras) extra.name,
        }, step);
        m.selected = path;
        done(m.setFormula(size, value), m.error);
      }
      return m.source;
    default:
      throw PartRefusal(
        'A ${part.kind} follows the parts it is made from. Change those.',
      );
  }
});

void _checkSize(String size, Iterable<String> all, String step) {
  if (!all.contains(size)) {
    throw PartRefusal(
      'Step $step has no size "$size". It has: ${all.join(', ')}.',
    );
  }
}

SolidFeature? _at(List<SolidFeature> solids, List<int> path) {
  var list = solids;
  SolidFeature? s;
  for (final i in path) {
    if (i < 0 || i >= list.length) return null;
    s = list[i];
    list = s.parts;
  }
  return s;
}

/// The part with [design] for all there is to it: [old] changed, or a new one
/// of [kind] in [units]. Throws a [PartRefusal] when it can't be made, with
/// what is wrong with which step.
PartSource designPart(
  Map<String, Object?> design, {
  PartSource? old,
  String kind = PartSource.sheetMetalKind,
  CadUnits units = CadUnits.millimeters,
}) => _refusing(() {
  final source =
      old?.copyWith(data: design) ??
      PartSource(
        id: PartSource.newId(),
        kind: kind,
        units: units,
        data: design,
      );
  final PartSource made;
  final List<String> wrong;
  switch (source.kind) {
    case PartSource.sheetMetalKind:
      final m = SheetMetalModel.from(source);
      final history = m.history.recalculated();
      final build = history.build();
      wrong = [
        for (final MapEntry(:key, :value) in build.errors.entries)
          'step $key: $value',
      ];
      made = source.withHistory(history, end: source.sheetEnd);
    case PartSource.solidsKind:
      final names = source.parameters;
      final solids = [
        for (final s in source.solids!) s.recalculated(names).fitted(),
      ];
      wrong = [];
      void look(List<SolidFeature> list, String under) {
        for (final (i, s) in list.indexed) {
          if (s.problem case final why?) wrong.add('step $under$i: $why');
          look(s.parts, '$under$i/');
        }
      }
      look(solids, '');
      if (solids.isEmpty) throw const PartRefusal('It has no solids.');
      made = source.copyWith(
        data: PartSource.solids(
          solids,
          rolled: source.rolled,
          parameters: names,
        ).data,
      );
    default:
      throw PartRefusal(
        'Only ${PartSource.sheetMetalKind} and ${PartSource.solidsKind} can '
        'be designed.',
      );
  }
  if (wrong.isNotEmpty) throw PartRefusal(wrong.join('; '));
  // Its shape, for what only shows then.
  if (made.mesh()?.triangles.isEmpty ?? true) {
    throw const PartRefusal('Nothing would be left of it.');
  }
  return made;
});
