import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'entity_ops.dart';

class _Step {
  _Step(this.label, this.redo, this.undo);
  final String label;
  final void Function() redo, undo;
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

  int get revision => _revision;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  String? get undoLabel => _undo.isEmpty ? null : _undo.last.label;
  String? get redoLabel => _redo.isEmpty ? null : _redo.last.label;

  /// True when there are changes since the last [markSaved].
  bool get dirty => _revision != _savedRevision;

  void markSaved() => _savedRevision = _revision;

  void _push(_Step s) {
    s.redo();
    _undo.add(s);
    if (_undo.length > maxUndo) _undo.removeAt(0);
    _redo.clear();
    _revision++;
    onChange?.call();
  }

  bool undo() {
    if (_undo.isEmpty) return false;
    final s = _undo.removeLast()..undo();
    _redo.add(s);
    _revision--;
    onChange?.call();
    return true;
  }

  bool redo() {
    if (_redo.isEmpty) return false;
    final s = _redo.removeLast()..redo();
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
    _push(
      _Step(
        label,
        () => _apply(list, removed, inserted),
        () => _apply(list, inserted, removed),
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
