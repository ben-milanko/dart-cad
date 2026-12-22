import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'entity_ops.dart';

class _Step {
  _Step(this.label, this.redo, this.undo, [this.forward, this.backward])
    : layersForward = null,
      layersBackward = null;
  _Step.layers(
    this.label,
    this.redo,
    this.undo,
    this.layersForward,
    this.layersBackward,
  ) : forward = null,
      backward = null;
  final String label;
  final void Function() redo, undo;

  /// What [redo] and [undo] do to layers, when that is what they change.
  final CadLayerChange? layersForward, layersBackward;

  /// What [redo] and [undo] change, for incremental redraws; null when
  /// the step changes tables (layers), which needs a full redraw.
  final CadEditChange? forward, backward;
}

/// Entities a step took out of and put into one space's list.
class CadEditChange {
  const CadEditChange(this.list, this.removed, this.added);

  /// The space's entity list.
  final List<CadEntity> list;
  final List<CadEntity> removed, added;
}

/// What a step did to the layer table.
class CadLayerChange {
  const CadLayerChange({
    this.redraw = true,
    this.renamed,
    this.replaced = const {},
  });

  /// Whether objects look different (a colour, say, or a frozen layer,
  /// which hides what is inside its block references). False when layers
  /// were only turned on or off or locked: the display list still holds.
  final bool redraw;

  /// The old and new name of a renamed layer.
  final (String, String)? renamed;

  /// Entities swapped for ones that name the layer's new state, by
  /// identity.
  final Map<CadEntity, CadEntity> replaced;
}

/// Undoable edits to a drawing. Entities are immutable, so an edit swaps
/// entity objects in a space's list; the session records enough to put
/// them back.
///
/// Every change bumps [revision]; [onChange] is called after each edit,
/// undo and redo with the entities that are new (for keeping a selection).
class CadEditSession {
  CadEditSession(this.drawing, {this.maxUndo = 200});

  final CadDrawing drawing;
  final int maxUndo;

  final _undo = <_Step>[];
  final _redo = <_Step>[];
  int _revision = 0, _savedRevision = 0;

  /// Called after any change.
  void Function()? onChange;

  /// What the latest edit, undo or redo did to layers, or null when it
  /// changed entities.
  CadLayerChange? lastLayerChange;

  /// The entities the latest edit, undo or redo swapped, or null when it
  /// changed something else (a layer) and everything should be redrawn.
  CadEditChange? lastChange;

  int get revision => _revision;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  String? get undoLabel => _undo.isEmpty ? null : _undo.last.label;
  String? get redoLabel => _redo.isEmpty ? null : _redo.last.label;

  /// True when there are changes since the last [markSaved].
  bool get dirty => _revision != _savedRevision;

  void markSaved() => _savedRevision = _revision;

  void _push(_Step s) {
    lastChange = s.forward;
    lastLayerChange = s.layersForward;
    s.redo();
    _undo.add(s);
    if (_undo.length > maxUndo) _undo.removeAt(0);
    _redo.clear();
    _revision++;
    onChange?.call();
  }

  bool undo() {
    if (_undo.isEmpty) return false;
    final s = _undo.removeLast();
    lastChange = s.backward;
    lastLayerChange = s.layersBackward;
    s.undo();
    _redo.add(s);
    _revision--;
    onChange?.call();
    return true;
  }

  bool redo() {
    if (_redo.isEmpty) return false;
    final s = _redo.removeLast();
    lastChange = s.forward;
    lastLayerChange = s.layersForward;
    s.redo();
    _undo.add(s);
    _revision++;
    onChange?.call();
    return true;
  }

  /// The entity list of a space: model space, or a layout's block.
  List<CadEntity> entitiesOf(CadLayout? layout) => layout == null
      ? drawing.modelSpace
      : drawing.block(layout.block)?.entities ?? (throw StateError('no block'));

  /// Removes, replaces and appends entities in [list] as one step.
  /// [replace] maps old entities (by identity) to new ones, which take
  /// their place in draw order.
  void change(
    List<CadEntity> list, {
    String label = 'Edit',
    Map<CadEntity, CadEntity> replace = const {},
    Iterable<CadEntity> remove = const [],
    Iterable<CadEntity> add = const [],
    List<CadBlock> blocks = const [],
  }) {
    final gone = Set<CadEntity>.identity()..addAll(remove);
    final swap = Map<CadEntity, CadEntity>.identity()..addAll(replace);
    // Positions in the list before the step.
    final removed = <(int, CadEntity)>[];
    final inserted = <(int, CadEntity)>[];
    var shift = 0;
    for (var i = 0; i < list.length; i++) {
      final e = list[i];
      if (gone.contains(e)) {
        removed.add((i, e));
        shift--;
      } else if (swap[e] case final n?) {
        removed.add((i, e));
        inserted.add((i + shift, n));
      }
    }
    final keep = list.length - removed.length + inserted.length;
    var at = keep;
    for (final e in add) {
      inserted.add((at++, e));
    }
    if (removed.isEmpty && inserted.isEmpty) return;
    final out = [for (final (_, e) in removed) e];
    final into = [for (final (_, e) in inserted) e];
    // New blocks (dimensions) come and go with the entities using them.
    void addBlocks() {
      for (final b in blocks) {
        drawing.blocks[b.name] = b;
      }
      if (blocks.isNotEmpty) drawing.invalidateIndexes();
    }

    void removeBlocks() {
      for (final b in blocks) {
        drawing.blocks.remove(b.name);
      }
      if (blocks.isNotEmpty) drawing.invalidateIndexes();
    }

    _push(
      _Step(
        label,
        () {
          addBlocks();
          _apply(list, removed, inserted);
        },
        () {
          _apply(list, inserted, removed);
          removeBlocks();
        },
        CadEditChange(list, out, into),
        CadEditChange(list, into, out),
      ),
    );
  }

  static void _apply(
    List<CadEntity> list,
    List<(int, CadEntity)> out,
    List<(int, CadEntity)> into,
  ) {
    for (var k = out.length - 1; k >= 0; k--) {
      list.removeAt(out[k].$1);
    }
    for (final (i, e) in into) {
      list.insert(i, e);
    }
  }

  /// Applies [m] to [entities], or to copies of them when [copy]. Returns
  /// the new entities in the same order.
  List<CadEntity> transform(
    List<CadEntity> list,
    Iterable<CadEntity> entities,
    CadMatrix m, {
    bool copy = false,
    String? label,
  }) {
    final src = entities.toList();
    final out = [for (final e in src) transformEntity(e, m)];
    change(
      list,
      label: label ?? (copy ? 'Copy' : 'Move'),
      replace: copy ? const {} : Map.fromIterables(src, out),
      add: copy ? out : const [],
    );
    return out;
  }

  /// Changes the common properties of [entities]. Returns the new ones.
  List<CadEntity> setProps(
    List<CadEntity> list,
    Iterable<CadEntity> entities,
    CadEntityProps Function(CadEntityProps) update, {
    String label = 'Properties',
  }) {
    final src = entities.toList();
    final out = [for (final e in src) withProps(e, update(e.props))];
    change(list, label: label, replace: Map.fromIterables(src, out));
    return out;
  }

  /// Adds or replaces a layer definition.
  void putLayer(CadLayer layer, {String label = 'Layer'}) =>
      putLayers([layer], label: label);

  /// Adds or replaces layer definitions as one step.
  void putLayers(Iterable<CadLayer> layers, {String label = 'Layer'}) {
    final after = {
      for (final l in layers) drawing.layer(l.name)?.name ?? l.name: l,
    };
    if (after.isEmpty) return;
    final before = {for (final k in after.keys) k: drawing.layers[k]};
    final change = CadLayerChange(
      redraw: after.entries.any(
        // An undefined layer draws like a new one.
        (e) => !_drawsAlike(before[e.key] ?? CadLayer(e.key), e.value),
      ),
    );
    _push(
      _Step.layers(
        label,
        () {
          drawing.layers.addAll(after);
          drawing.invalidateIndexes();
        },
        () {
          for (final MapEntry(:key, :value) in before.entries) {
            if (value == null) {
              drawing.layers.remove(key);
            } else {
              drawing.layers[key] = value;
            }
          }
          drawing.invalidateIndexes();
        },
        change,
        change,
      ),
    );
  }

  static bool _drawsAlike(CadLayer a, CadLayer b) =>
      a.color == b.color &&
      a.linetype == b.linetype &&
      a.lineweight == b.lineweight &&
      a.frozen == b.frozen;

  /// Every entity list in the drawing, once each: model space can also be
  /// a block's.
  Set<List<CadEntity>> get _lists => Set.identity()
    ..add(drawing.modelSpace)
    ..addAll([for (final b in drawing.blocks.values) b.entities]);

  /// Upper-case names of the layers that have objects on them, in any
  /// space or block.
  Set<String> layersInUse() {
    final names = <String>{
      for (final b in drawing.blocks.values)
        for (final a in b.attributeDefinitions) a.attribute.props.layer,
    };
    for (final list in _lists) {
      for (final e in list) {
        names.addAll(layersOf(e));
      }
    }
    return {for (final n in names) n.toUpperCase()};
  }

  /// Renames the layer [from], moving everything on it along. The caller
  /// checks that [to] is free.
  void renameLayer(String from, String to, {String label = 'Rename layer'}) {
    final old = drawing.layer(from) ?? CadLayer(from);
    _changeLayer(old, old.copyWith(name: to), label);
  }

  /// Removes the definition of a layer with nothing on it (see
  /// [layersInUse]).
  void removeLayer(String name, {String label = 'Delete layer'}) {
    final old = drawing.layer(name);
    if (old != null) _changeLayer(old, null, label);
  }

  void _changeLayer(CadLayer old, CadLayer? next, String label) {
    final forward = Map<CadEntity, CadEntity>.identity();
    final backward = Map<CadEntity, CadEntity>.identity();
    final swaps = <(List<CadEntity>, int, CadEntity, CadEntity)>[];
    for (final list in _lists) {
      for (var i = 0; i < list.length; i++) {
        final e = list[i];
        final n = forward[e] ?? withLayerRenamed(e, old.name, next?.name);
        if (identical(n, e)) continue;
        forward[e] = n;
        backward[n] = e;
        swaps.add((list, i, e, n));
      }
    }
    final blocks = <String, (CadBlock, CadBlock)>{};
    if (next != null) {
      for (final MapEntry(:key, value: b) in drawing.blocks.entries) {
        var changed = false;
        final definitions = [
          for (final d in b.attributeDefinitions)
            if (withLayerRenamed(d.attribute, old.name, next.name)
                case final CadAttribute a when !identical(a, d.attribute))
              () {
                changed = true;
                return CadAttributeDefinition(a, prompt: d.prompt);
              }()
            else
              d,
        ];
        if (changed) blocks[key] = (b, b.withAttributeDefinitions(definitions));
      }
    }
    // Where the definition is, to keep the table's order.
    final at = drawing.layers.keys.toList().indexOf(old.name);
    void table(CadLayer? out, CadLayer? into) {
      final rest = [
        for (final l in drawing.layers.entries)
          if (l.key != out?.name) l,
      ];
      if (into != null) {
        rest.insert(
          at < 0 || at > rest.length ? rest.length : at,
          MapEntry(into.name, into),
        );
      }
      drawing.layers
        ..clear()
        ..addEntries(rest);
      drawing.invalidateIndexes();
    }

    _push(
      _Step.layers(
        label,
        () {
          for (final (list, i, _, n) in swaps) {
            list[i] = n;
          }
          for (final MapEntry(:key, :value) in blocks.entries) {
            drawing.blocks[key] = value.$2;
          }
          table(old, next);
        },
        () {
          for (final (list, i, e, _) in swaps) {
            list[i] = e;
          }
          for (final MapEntry(:key, :value) in blocks.entries) {
            drawing.blocks[key] = value.$1;
          }
          table(next, at < 0 ? null : old);
        },
        CadLayerChange(
          renamed: next == null ? null : (old.name, next.name),
          replaced: forward,
        ),
        CadLayerChange(
          renamed: next == null ? null : (next.name, old.name),
          replaced: backward,
        ),
      ),
    );
  }
}
