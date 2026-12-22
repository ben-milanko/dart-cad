import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'entity_ops.dart';

class _Step {
  _Step(this.label, this.redo, this.undo, [this.forward, this.backward]);
  final String label;
  final void Function() redo, undo;

  /// What [redo] and [undo] change, for incremental redraws; null when
  /// the step changes tables (layers), which needs a full redraw.
  final CadEditChange? forward, backward;

  /// [CadEditSession.revision] on either side of the step.
  late final int before, after;
}

/// What a step takes out of [list] and puts into it, with positions as
/// [CadEditSession._apply] takes them.
typedef _Plan = ({
  List<CadEntity> list,
  List<(int, CadEntity)> removed,
  List<(int, CadEntity)> inserted,
});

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
/// Every edit gets a new [revision], and undo and redo go back to the one
/// that state had; [onChange] is called after each edit,
/// undo and redo with the entities that are new (for keeping a selection).
class CadEditSession {
  CadEditSession(this.drawing, {this.maxUndo = 200});

  final CadDrawing drawing;
  final int maxUndo;

  final _undo = <_Step>[];
  final _redo = <_Step>[];
  int _revision = 0, _savedRevision = 0, _lastRevision = 0;

  /// Called after any change.
  void Function()? onChange;

  /// The entities the latest edit, undo or redo swapped, or null when it
  /// changed something else (a layer) and everything should be redrawn.
  CadEditChange? lastChange;

  /// Identifies the drawing's current state. Never reused for another
  /// state, even when an edit follows an undo.
  int get revision => _revision;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  String? get undoLabel => _undo.isEmpty ? null : _undo.last.label;
  String? get redoLabel => _redo.isEmpty ? null : _redo.last.label;

  /// True when the drawing differs from the last [markSaved]; undoing or
  /// redoing back to that state clears it.
  bool get dirty => _revision != _savedRevision;

  void markSaved() => _savedRevision = _revision;

  void _push(_Step s) {
    lastChange = s.forward;
    s.redo();
    _undo.add(s);
    if (_undo.length > maxUndo) _undo.removeAt(0);
    _redo.clear();
    s.before = _revision;
    s.after = _revision = ++_lastRevision;
    onChange?.call();
  }

  bool undo() {
    if (_undo.isEmpty) return false;
    final s = _undo.removeLast();
    lastChange = s.backward;
    s.undo();
    _redo.add(s);
    _revision = s.before;
    onChange?.call();
    return true;
  }

  bool redo() {
    if (_redo.isEmpty) return false;
    final s = _redo.removeLast();
    lastChange = s.forward;
    s.redo();
    _undo.add(s);
    _revision = s.after;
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
    final own = _plan(list, replace: replace, remove: remove, add: add);
    if (own == null) return;
    final plans = [own, ..._viewPlans(list, replace, remove, add)];
    final out = [for (final (_, e) in own.removed) e];
    final into = [for (final (_, e) in own.inserted) e];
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
          for (final p in plans) {
            _apply(p.list, p.removed, p.inserted);
          }
        },
        () {
          for (final p in plans) {
            _apply(p.list, p.inserted, p.removed);
          }
          removeBlocks();
        },
        CadEditChange(list, out, into),
        CadEditChange(list, into, out),
      ),
    );
  }

  /// Where in [list] an edit takes entities out and puts them in, or null
  /// when it changes nothing there.
  static _Plan? _plan(
    List<CadEntity> list, {
    required Map<CadEntity, CadEntity> replace,
    required Iterable<CadEntity> remove,
    required Iterable<CadEntity> add,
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
    var at = list.length - removed.length + inserted.length;
    for (final e in add) {
      inserted.add((at++, e));
    }
    return removed.isEmpty && inserted.isEmpty
        ? null
        : (list: list, removed: removed, inserted: inserted);
  }

  /// The same edit in every block that is a view of [list] (see
  /// [CadBlock.viewOf]), less what is on the layers the view hides.
  Iterable<_Plan> _viewPlans(
    List<CadEntity> list,
    Map<CadEntity, CadEntity> replace,
    Iterable<CadEntity> remove,
    Iterable<CadEntity> add,
  ) sync* {
    for (final view in drawing.blocks.values) {
      final of = view.viewOf;
      if (of == null || !identical(drawing.block(of)?.entities, list)) continue;
      final hidden = {for (final l in view.hiddenLayers) l.toUpperCase()};
      bool shown(CadEntity e) => !hidden.contains(e.props.layer.toUpperCase());
      final plan = _plan(
        view.entities,
        replace: Map.identity()
          ..addEntries(replace.entries.where((e) => shown(e.value))),
        remove: [
          ...remove,
          for (final MapEntry(:key, :value) in replace.entries)
            if (!shown(value)) key,
        ],
        add: [
          // Moved off a hidden layer.
          for (final MapEntry(:key, :value) in replace.entries)
            if (!shown(key) && shown(value)) value,
          ...add.where(shown),
        ],
      );
      if (plan != null) yield plan;
    }
  }

  /// Takes [out] out of [list], then puts [into] in. Positions ascend:
  /// those of [out] are in the list as it is, those of [into] in the
  /// finished list. One pass each, since a step can hold every entity of
  /// a large drawing.
  static void _apply(
    List<CadEntity> list,
    List<(int, CadEntity)> out,
    List<(int, CadEntity)> into,
  ) {
    if (out.isNotEmpty) {
      var to = out.first.$1;
      for (var k = 0; k < out.length; k++) {
        final end = k + 1 < out.length ? out[k + 1].$1 : list.length;
        for (var i = out[k].$1 + 1; i < end; i++) {
          list[to++] = list[i];
        }
      }
      list.length = to;
    }
    if (into.isNotEmpty) {
      // Shift the tail up from the end, dropping each new entity into the
      // gap that opens at its position.
      var from = list.length - 1;
      list.addAll([for (final (_, e) in into) e]);
      var to = list.length - 1;
      for (var k = into.length - 1; k >= 0; k--) {
        final (at, e) = into[k];
        while (to > at) {
          list[to--] = list[from--];
        }
        list[to--] = e;
      }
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
