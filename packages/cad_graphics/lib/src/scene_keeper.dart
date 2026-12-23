import 'package:cad_model/cad_model.dart';

import 'builder.dart';
import 'scene.dart';

/// Makes the [CadScene] of a drawing again after each change to it, keeping
/// what the change left alone. Gathering a large drawing takes seconds, and
/// most edits touch one object.
class CadSceneKeeper {
  CadScene? _scene;
  CadKept? _kept;
  _State? _state;

  /// Model space of [drawing] as it is now, as [CadScene.of] gives it.
  CadScene of(
    CadDrawing drawing, {
    Set<CadEntity> hidden = const {},
    CadViewport? through,
  }) {
    final state = _State(drawing, through, _state);
    final changed = _state == null ? null : state.changedSince(_state!);
    final kept = CadKept(
      _kept,
      changed == null
          ? (_) => false
          : changed.isEmpty
          ? (_) => true
          : (e) => !_blocksOf(e).any(changed.contains),
    );
    final list = CadDisplayListBuilder(
      drawing,
      spatial: true,
      hidden: hidden,
      frozenLayers: through?.frozenLayers ?? const [],
      layerLooks: through?.layerLooks ?? const {},
    ).buildModel(kept: kept);
    _state = state;
    _kept = kept;
    return _scene = CadScene.from(list, was: _scene);
  }
}

/// Names of the blocks [e] draws, in upper case.
Iterable<String> _blocksOf(CadEntity e) => switch (e) {
  CadInsert() => [e.block.toUpperCase()],
  CadLeader() => [e.arrowBlock.toUpperCase()],
  CadDimension() => e.picture.expand(_blocksOf),
  _ => const [],
};

/// What the look of an object depends on besides itself. Definitions are
/// immutable but for the entities of a block, so comparing is quick.
class _State {
  _State(CadDrawing d, CadViewport? through, _State? was)
    : _shared = [
        d,
        'frozen',
        ...?through?.frozenLayers,
        'looks',
        for (final MapEntry(:key, :value)
            in through?.layerLooks.entries ??
                const <MapEntry<String, CadLayerLook>>[]) ...[key, value],
        'drawing',
        d.fonts,
        d.fonts.length,
        ...d.layers.values,
        ...d.linetypes.values,
        ...d.textStyles.values,
        ...d.dimStyles.values,
        ...d.images.keys,
      ],
      _blocks = {
        for (final MapEntry(:key, :value) in d.blocks.entries)
          key.toUpperCase(): _Held(value, was?._blocks[key.toUpperCase()]),
      };

  final List<Object?> _shared;
  final Map<String, _Held> _blocks;

  /// Names of the blocks that draw something else than in [was], in upper
  /// case, with those that hold them; null when anything may look different.
  Set<String>? changedSince(_State was) {
    if (_shared.length != was._shared.length) return null;
    for (var i = 0; i < _shared.length; i++) {
      final a = _shared[i], b = was._shared[i];
      if (a is String ? a != b : !identical(a, b)) return null;
    }
    final changed = {
      for (final MapEntry(:key, :value) in _blocks.entries)
        if (!identical(value, was._blocks[key])) key,
      for (final key in was._blocks.keys)
        if (!_blocks.containsKey(key)) key,
    };
    if (changed.isEmpty) return changed;
    for (var more = true; more;) {
      more = false;
      for (final MapEntry(:key, :value) in _blocks.entries) {
        if (!changed.contains(key) && value.holds.any(changed.contains)) {
          more = changed.add(key);
        }
      }
    }
    return changed;
  }
}

/// A block as it was, the same object for as long as the block is the same.
class _Held {
  factory _Held(CadBlock b, _Held? was) =>
      was != null && was._is(b) ? was : _Held._(b);

  _Held._(this._block) : _entities = [..._block.entities], _scan = _block.scan;

  final CadBlock _block;
  final List<CadEntity> _entities;
  final CadScan? _scan;

  /// Names of the blocks in it, in upper case.
  late final Set<String> holds = {for (final e in _entities) ..._blocksOf(e)};

  bool _is(CadBlock b) {
    final now = b.entities;
    if (!identical(b, _block) ||
        !identical(b.scan, _scan) ||
        now.length != _entities.length) {
      return false;
    }
    for (var i = 0; i < now.length; i++) {
      if (!identical(now[i], _entities[i])) return false;
    }
    return true;
  }
}
