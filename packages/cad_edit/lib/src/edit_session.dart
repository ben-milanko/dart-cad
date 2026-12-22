import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'clipboard.dart';
import 'entity_ops.dart';

class _Step {
  _Step(this.label, this.redo, this.undo, [this.forward, this.backward]);
  final String label;
  final void Function() redo, undo;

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

  /// Records that [revision] was saved: the one the written bytes came
  /// from, as edits can happen while they are being written. Defaults to
  /// the current one.
  void markSaved([int? revision]) => _savedRevision = revision ?? _revision;

  void _push(_Step s) {
    lastChange = s.forward;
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
  /// their place in draw order. [define] and [blocks] are names the new
  /// entities use and the drawing doesn't have yet.
  void change(
    List<CadEntity> list, {
    String label = 'Edit',
    Map<CadEntity, CadEntity> replace = const {},
    Iterable<CadEntity> remove = const [],
    Iterable<CadEntity> add = const [],
    List<CadBlock> blocks = const [],
    CadDefinitions define = const CadDefinitions(),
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
    // New definitions come and go with the entities using them.
    final newBlocks = [...blocks, ...define.blocks];
    void addDefinitions() {
      for (final b in newBlocks) {
        drawing.blocks[b.name] = b;
      }
      for (final l in define.layers) {
        drawing.layers[l.name] = l;
      }
      for (final l in define.linetypes) {
        drawing.linetypes[l.name] = l;
      }
      for (final s in define.textStyles) {
        drawing.textStyles[s.name] = s;
      }
      drawing.invalidateIndexes();
    }

    void removeDefinitions() {
      for (final b in newBlocks) {
        drawing.blocks.remove(b.name);
      }
      for (final l in define.layers) {
        drawing.layers.remove(l.name);
      }
      for (final l in define.linetypes) {
        drawing.linetypes.remove(l.name);
      }
      for (final s in define.textStyles) {
        drawing.textStyles.remove(s.name);
      }
      drawing.invalidateIndexes();
    }

    // Other entities may already use a name that had no definition, except
    // for the anonymous blocks made for one entity (dimensions).
    final redrawAll =
        newBlocks.any((b) => !b.isAnonymous) ||
        define.layers.isNotEmpty ||
        define.linetypes.isNotEmpty ||
        define.textStyles.isNotEmpty;

    _push(
      _Step(
        label,
        () {
          addDefinitions();
          _apply(list, removed, inserted);
        },
        () {
          _apply(list, inserted, removed);
          removeDefinitions();
        },
        redrawAll ? null : CadEditChange(list, out, into),
        redrawAll ? null : CadEditChange(list, into, out),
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
  void putLayer(CadLayer layer, {String label = 'Layer'}) {
    final before = drawing.layers[layer.name];
    _push(
      _Step(
        label,
        () {
          drawing.layers[layer.name] = layer;
          drawing.invalidateIndexes();
        },
        () {
          if (before == null) {
            drawing.layers.remove(layer.name);
          } else {
            drawing.layers[layer.name] = before;
          }
          drawing.invalidateIndexes();
        },
      ),
    );
  }
}
