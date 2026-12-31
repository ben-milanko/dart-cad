import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'blocks.dart';

import 'clipboard.dart';
import 'dimension.dart';
import 'dimension_link.dart';
import 'entity_ops.dart';
import 'follow_parts.dart';
import 'hatch_link.dart';
import 'leader.dart';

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

  /// What the step takes out of lists and puts into them, for steps that need
  /// a full redraw all the same.
  List<_Plan> plans = const [];

  /// See [CadEditSession.lastSwaps].
  List<CadEditChange> swaps({required bool forward}) => plans.isEmpty
      ? [?(forward ? this.forward : backward)]
      : [
          for (final p in plans)
            if ((
                  [for (final (_, e) in p.removed) e],
                  [for (final (_, e) in p.inserted) e],
                )
                case (final out, final into))
              forward
                  ? CadEditChange(p.list, out, into)
                  : CadEditChange(p.list, into, out),
        ];

  /// [CadEditSession.revision] on either side of the step.
  late final int before, after;

  /// For a step [CadEditSession.adjust] made: the entities it started from,
  /// by their place in the list, first the one it was for.
  Map<int, CadEntity>? adjusted;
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
  const CadEditChange(
    this.list,
    this.removed,
    this.added, {
    this.inPlace = false,
    this.addedAt,
  });

  /// The space's entity list.
  final List<CadEntity> list;
  final List<CadEntity> removed, added;

  /// True when each of [added] took the exact slot of the matching entity in
  /// [removed], leaving all other positions unchanged.
  final bool inPlace;

  /// Index in [list] of each of [added] after the edit, when known.
  final List<int>? addedAt;
}

/// What a step did to the layer table, or to the dimension styles.
class CadLayerChange {
  const CadLayerChange({
    this.redraw = true,
    this.renamed,
    this.current,
    this.renamedBlock,
    this.replaced = const {},
  });

  /// Whether objects look different (a colour, say, or a frozen layer,
  /// which hides what is inside its block references). False when layers
  /// were only turned on or off or locked: the display list still holds.
  final bool redraw;

  /// Optional choice of current layer for the view that made the edit.
  /// A token identifies the view without retaining its controller.
  final ({Object view, String name})? current;

  /// The old and new name of a renamed layer.
  final (String, String)? renamed;

  /// The old and new name of a renamed block.
  final (String, String)? renamedBlock;

  /// Entities swapped for ones that name the layer's new state, by
  /// identity.
  final Map<CadEntity, CadEntity> replaced;
}

/// What goes along with an edit: blocks, and entities to swap by the list they
/// are in.
typedef CadEditAlong = ({
  List<CadBlock> blocks,
  Map<List<CadEntity>, Map<CadEntity, CadEntity>> replace,
});

/// Says what goes along with an edit. [edit] is what that does to the model.
typedef CadEditCompanion = CadEditAlong Function(CadModelEdit Function() edit);

/// Undoable edits to a drawing. Entities are immutable, so an edit swaps
/// entity objects in a space's list; the session records enough to put
/// them back.
///
/// Every edit gets a new [revision], and undo and redo go back to the one
/// that state had; those of [addListener] are called after each edit,
/// undo and redo with the entities that are new (for keeping a selection).
class CadEditSession {
  CadEditSession(this.drawing, {this.maxUndo = 200});

  final CadDrawing drawing;
  final int maxUndo;

  /// How a point of a block is found again when that changes, for the
  /// dimensions on sheets that measure it. Whoever knows about 3D parts sets
  /// one that does (see [followParts]).
  CadPointFollower followPoint = followInBlock;

  /// What else an edit changes, for things that are made from others, such as
  /// 2D views of the parts in the model and what is written on them. It is
  /// asked before each edit, and what it answers is part of the same step.
  CadEditCompanion? companion;

  /// Called after each step, undo and redo, before anyone hears of it. It can
  /// put blocks in the drawing that only show something else in it as that is
  /// now, which no step has to remember. True when it did.
  bool Function()? settle;

  /// Like [settle], and called before it: puts what files hold that the
  /// drawing references in it (see [XrefKeeper]).
  bool Function()? fill;

  /// Puts [blocks] in the drawing in place of those with their names, as
  /// [settle] can. This is no step, and leaves the drawing as saved as it was.
  void refresh(Iterable<CadBlock> blocks) {
    for (final b in blocks) {
      drawing.blocks[b.name] = b;
    }
    drawing.invalidateIndexes();
    lastChange = null;
    lastSwaps = const [];
    lastLayerChange = null;
    lastFollowed = const {};
    lastLost = 0;
    _changed();
  }

  void _settled() {
    final filled = fill?.call() ?? false;
    if ((settle?.call() ?? false) || filled) lastChange = null;
    _changed();
  }

  /// Has [install] change what [fill] puts in the drawing, after which the
  /// [blocks] are there. That is no step, as undoing it can't change a file.
  /// Only what else changes with it is one, such as dimensions on a sheet
  /// that measure those blocks.
  void refill(
    List<CadBlock> blocks,
    void Function() install, {
    String label = 'Reload',
  }) {
    lastFollowed = const {};
    lastLost = 0;
    final along = blocks.isEmpty
        ? null
        : companion?.call(() => _modelEdit(null, blocks: blocks));
    final replace = along == null
        ? const <List<CadEntity>, Map<CadEntity, CadEntity>>{}
        : _withAlong(along, const {});
    final plans = [
      ..._swapPlans(replace),
      if (blocks.isNotEmpty)
        ..._sheetPlans(null, elsewhere: replace, blocks: blocks),
    ];
    install();
    if (plans.isEmpty && (along == null || along.blocks.isEmpty)) {
      _parts = null;
      lastChange = null;
      lastLayerChange = null;
      _settled();
      return;
    }
    _redefine(along?.blocks ?? const [], replace, plans, label);
  }

  /// How many dimensions the latest edit marked, because it can't be told
  /// what they measure now (see [markLost]).
  int lastLost = 0;

  final _undo = <_Step>[];
  final _redo = <_Step>[];
  int _revision = 0, _savedRevision = 0, _lastRevision = 0;

  final _listeners = <void Function()>[];

  /// Calls [listener] after each change. There is one for each view of the
  /// drawing.
  void addListener(void Function() listener) => _listeners.add(listener);
  void removeListener(void Function() listener) => _listeners.remove(listener);

  /// The 3D parts as they are, for [followParts]. Kept while only views of
  /// them change.
  CadScene? _parts;
  CadScene _partsNow() => _parts ??= sceneOfParts(drawing);

  void _changed() {
    for (final listener in [..._listeners]) {
      listener();
    }
  }

  /// What the latest edit, undo or redo did to layers, or null when it
  /// changed entities.
  CadLayerChange? lastLayerChange;

  /// The entities the latest edit, undo or redo swapped, or null when it
  /// changed something else (a layer) and everything should be redrawn.
  CadEditChange? lastChange;

  /// The entities the latest edit, undo or redo swapped, in every list it
  /// changed. Unlike [lastChange] this says so too when everything should be
  /// redrawn, for whoever keeps track of entities.
  List<CadEditChange> lastSwaps = const [];

  /// Hatches and dimensions the latest edit changed because the objects they
  /// follow did, or that the edit had in another version: what they were, or
  /// the edit made of them, and what they are now.
  Map<CadEntity, CadEntity> lastFollowed = const {};

  /// Identifies the drawing's current state. Never reused for another
  /// state, even when an edit follows an undo.
  int get revision => _revision;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  String? get undoLabel => _undo.isEmpty ? null : _undo.last.label;
  String? get redoLabel => _redo.isEmpty ? null : _redo.last.label;

  /// True when the drawing differs from the last [markSaved]; undoing or
  /// redoing back to that state clears it.
  bool get dirty => _revision != _savedRevision || _adjusted;

  /// Changed by [adjust] without a step since the last save.
  bool _adjusted = false;

  /// Records that [revision] was saved: the one the written bytes came
  /// from, as edits can happen while they are being written. Defaults to
  /// the current one.
  void markSaved([int? revision]) {
    _savedRevision = revision ?? _revision;
    _adjusted = false;
  }

  /// Puts [next] in the place of [old], for changes that come many a second
  /// (the view of a viewport being zoomed). Dimensions attached through a
  /// viewport follow. A run of them is one step to
  /// undo, unless [merge] is false. With [step] false there is none, so that a command that is
  /// running can still take back its own last one.
  void adjust(
    List<CadEntity> list,
    CadEntity old,
    CadEntity next, {
    String label = 'View',
    bool step = true,
    bool merge = true,
  }) {
    final at = list.indexWhere((e) => identical(e, old));
    if (at < 0) return;
    lastLost = 0;
    final followed = old is CadViewport
        ? _followView(list, Map.identity()..[old] = next)
        : const <CadEntity, CadEntity>{};
    final was = {at: old}, now = {at: next};
    if (followed.isNotEmpty) {
      for (final (i, e) in list.indexed) {
        if (followed[e] case final d?) {
          was[i] = e;
          now[i] = d;
        }
      }
    }
    lastFollowed = followed;
    lastLayerChange = null;
    lastChange = CadEditChange(
      list,
      [...was.values],
      [...now.values],
      inPlace: true,
    );
    lastSwaps = [lastChange!];
    now.forEach((i, e) => list[i] = e);
    if (!step) {
      _adjusted = true;
      _changed();
      return;
    }
    var from = was, before = _revision;
    if (_undo.lastOrNull case final last?
        when merge &&
            _redo.isEmpty &&
            last.adjusted != null &&
            identical(last.forward!.list, list) &&
            identical(last.forward!.added.first, old)) {
      from = {...last.adjusted!};
      was.forEach((i, e) => from[i] ??= e);
      for (final i in from.keys) {
        now[i] ??= list[i];
      }
      before = last.before;
      _undo.removeLast();
    }
    _undo.add(
      _Step(
          label,
          () => now.forEach((i, e) => list[i] = e),
          () => from.forEach((i, e) => list[i] = e),
          CadEditChange(list, [...from.values], [...now.values], inPlace: true),
          CadEditChange(list, [...now.values], [...from.values], inPlace: true),
        )
        ..adjusted = from
        ..before = before
        ..after = _revision = ++_lastRevision,
    );
    if (_undo.length > maxUndo) _undo.removeAt(0);
    _redo.clear();
    _changed();
  }

  /// What changing viewports of the sheet [list] does to its dimensions.
  Map<CadEntity, CadEntity> _followView(
    List<CadEntity> list,
    Map<CadEntity, CadEntity> views,
  ) {
    final linked = followObjects(
      list,
      replace: views,
      remove: const {},
      add: const [],
    );
    return linked..addAll(
      _counted(
        followParts(
          drawing,
          list,
          parts: _partsNow,
          replace: {...views, ...linked},
          follow: followPoint,
        ),
      ),
    );
  }

  /// [followed], with those it marks in [lastLost].
  Map<CadEntity, CadDimension> _counted(Map<CadEntity, CadDimension> followed) {
    for (final MapEntry(:key, :value) in followed.entries) {
      if (isLost(value) && !(key is CadDimension && isLost(key))) lastLost++;
    }
    return followed;
  }

  void _push(_Step s) {
    _parts = null;
    lastChange = s.forward;
    lastSwaps = s.swaps(forward: true);
    lastLayerChange = s.layersForward;
    s.redo();
    _undo.add(s);
    if (_undo.length > maxUndo) _undo.removeAt(0);
    _redo.clear();
    s.before = _revision;
    s.after = _revision = ++_lastRevision;
    _settled();
  }

  bool undo() {
    if (_undo.isEmpty) return false;
    final s = _undo.removeLast();
    _parts = null;
    lastLost = 0;
    lastFollowed = const {};
    lastChange = s.backward;
    lastSwaps = s.swaps(forward: false);
    lastLayerChange = s.layersBackward;
    s.undo();
    _redo.add(s);
    _revision = s.before;
    _settled();
    return true;
  }

  bool redo() {
    if (_redo.isEmpty) return false;
    final s = _redo.removeLast();
    _parts = null;
    lastLost = 0;
    lastFollowed = const {};
    lastChange = s.forward;
    lastSwaps = s.swaps(forward: true);
    lastLayerChange = s.layersForward;
    s.redo();
    _undo.add(s);
    _revision = s.after;
    _settled();
    return true;
  }

  /// The entity list of a space: model space, or a layout's block.
  List<CadEntity> entitiesOf(CadLayout? layout) => layout == null
      ? drawing.modelSpace
      : drawing.block(layout.block)?.entities ?? (throw StateError('no block'));

  /// Removes, replaces and appends entities in [list] as one step.
  /// [replace] maps old entities (by identity) to new ones, which take
  /// their place in draw order. [define] and [blocks] are names the new
  /// entities use and the drawing doesn't have yet; a block of a name it has
  /// takes the place of that one. New entities are drawn last, or behind the
  /// first of [behind] that is in the list. Hatches follow the
  /// objects they fill (see [followBoundaries]), dimensions those they
  /// are attached to (see [followObjects]), and leaders and their notes each
  /// other (see [followNotes]). [elsewhere] has entities to swap in other
  /// lists, as in [redefine].
  void change(
    List<CadEntity> list, {
    String label = 'Edit',
    Map<CadEntity, CadEntity> replace = const {},
    Iterable<CadEntity> remove = const [],
    Iterable<CadEntity> add = const [],
    List<CadBlock> blocks = const [],
    CadDefinitions define = const CadDefinitions(),
    Iterable<CadEntity> behind = const [],
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> elsewhere = const {},
  }) => _change(
    list,
    label: label,
    elsewhere: elsewhere,
    replace: replace,
    remove: remove,
    add: add,
    blocks: blocks,
    define: define,
    behind: behind,
  );

  void _change(
    List<CadEntity> list, {
    required String label,
    required Map<CadEntity, CadEntity> replace,
    Iterable<CadEntity> remove = const [],
    Iterable<CadEntity> add = const [],
    List<CadBlock> blocks = const [],
    CadDefinitions define = const CadDefinitions(),
    Iterable<CadEntity> behind = const [],
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> elsewhere = const {},
    CadMatrix? moved,
    CadDefinitions? drop,
    Map<List<CadEntity>, List<CadEntity>> removeElsewhere = const {},
    bool recordedReplacement = false,
  }) {
    lastLost = 0;
    if (companion case final ask?) {
      final along = ask(
        () => _modelEdit(
          list,
          replace: replace,
          remove: {...remove},
          add: [...add],
          elsewhere: elsewhere,
          blocks: [...blocks, ...define.blocks],
          plan: _plan(list, replace: replace, remove: remove, add: add),
        ),
      );
      elsewhere = _withAlong(along, elsewhere);
      blocks = [...along.blocks, ...blocks];
    }
    if (elsewhere[list] case final here?) replace = {...here, ...replace};
    final swap = Map<CadEntity, CadEntity>.identity()..addAll(replace);
    final gone = Set<CadEntity>.identity()..addAll(remove);
    final added = add.toList();
    final notes = followNotes(list, replace: swap, remove: gone, moved: moved);
    final followed = Map<CadEntity, CadEntity>.identity()
      ..addAll({
        for (final MapEntry(:key, :value) in notes.entries)
          swap[key] ?? key: value,
      });
    // First, as something can be attached to a note.
    swap.addAll(notes);
    followed
      ..addAll(
        followBoundaries(
          list,
          drawing,
          replace: swap,
          remove: gone,
          add: added,
          moved: moved,
        ),
      )
      ..addAll(
        followObjects(
          list,
          replace: swap,
          remove: gone,
          add: added,
          moved: moved,
        ),
      );
    if (swap.keys.any((e) => e is CadViewport)) {
      followed.addAll(
        _counted(
          followParts(
            drawing,
            list,
            parts: _partsNow,
            replace: {...swap, ...followed},
            skip: (e) => swap.containsKey(e) || gone.contains(e),
            follow: followPoint,
          ),
        ),
      );
    }
    if (followed.isNotEmpty) {
      swap
        ..updateAll((_, e) => followed[e] ?? e)
        ..addAll({
          for (final e in list)
            if (!swap.containsKey(e)) e: ?followed[e],
        });
      replace = swap;
    }
    lastFollowed = followed;
    final own = _planIdentity(
      list,
      swap: swap,
      gone: gone,
      add: added,
      behind: behind,
    );
    if (own == null && drop == null) return;
    if (!recordedReplacement || followed.isNotEmpty) {
      swap.forEach(recordReplacement);
    }
    // New definitions come and go with the entities using them.
    final newBlocks = [...blocks, ...define.blocks];
    final plans = [
      ?own,
      for (final MapEntry(key: other, value: gone) in removeElsewhere.entries)
        ?_plan(other, replace: const {}, remove: gone, add: const []),
      ..._viewPlans(list, replace, remove, add, behind),
      for (final MapEntry(key: other, value: swaps) in elsewhere.entries)
        if (!identical(other, list))
          ?_plan(
            other,
            replace: swaps,
            remove: const [],
            add: const [],
            behind: const [],
          ),
      ..._sheetPlans(
        list,
        replace: swap,
        remove: gone,
        add: added,
        moved: moved,
        elsewhere: elsewhere,
        blocks: newBlocks,
        plan: own,
      ),
    ];
    for (final swaps in elsewhere.values) {
      swaps.forEach(recordReplacement);
    }
    final out = [
      for (final (_, e) in own?.removed ?? const <(int, CadEntity)>[]) e,
    ];
    final into = [
      for (final (_, e) in own?.inserted ?? const <(int, CadEntity)>[]) e,
    ];
    final inPlace = own != null && _isInPlace(own.removed, own.inserted);
    final forwardAt = own == null || inPlace || own.inserted.isEmpty
        ? null
        : [for (final (i, _) in own.inserted) i];
    final backwardAt = own == null || inPlace || own.removed.isEmpty
        ? null
        : [for (final (i, _) in own.removed) i];
    final (addDefinitions, removeDefinitions) = _definitions(newBlocks, define);
    final dropped = drop == null ? null : _without(drop);

    // Other entities may already use a name that had no definition, except
    // for the anonymous blocks made for one entity, and those that only keep
    // a source.
    bool draws(CadBlock? b) =>
        b != null && (b.entities.isNotEmpty || b.hasSurfaces);
    final redrawAll =
        drop != null ||
        newBlocks.any(
          (b) => !b.isAnonymous && (draws(b) || draws(drawing.block(b.name))),
        ) ||
        define.layers.isNotEmpty ||
        define.linetypes.isNotEmpty ||
        define.textStyles.isNotEmpty;

    _push(
      _Step(
        label,
        () {
          addDefinitions();
          for (final p in plans) {
            _apply(p.list, p.removed, p.inserted);
          }
          dropped?.call(false);
        },
        () {
          dropped?.call(true);
          for (final p in plans) {
            _apply(p.list, p.inserted, p.removed);
          }
          removeDefinitions();
        },
        redrawAll
            ? null
            : CadEditChange(
                list,
                out,
                into,
                inPlace: inPlace,
                addedAt: forwardAt,
              ),
        redrawAll
            ? null
            : CadEditChange(
                list,
                into,
                out,
                inPlace: inPlace,
                addedAt: backwardAt,
              ),
      )..plans = plans,
    );
  }

  /// Puts [blocks] in the drawing in place of those with their names, and
  /// swaps the entities in [replace], given by the list they are in, as one
  /// step. For what is made from something else, such as the views of a part.
  void redefine(
    List<CadBlock> blocks, {
    String label = 'Edit',
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> replace = const {},
  }) {
    lastFollowed = const {};
    lastLost = 0;
    if (companion case final ask?
        when blocks.isNotEmpty || replace.isNotEmpty) {
      final along = ask(
        () => _modelEdit(null, elsewhere: replace, blocks: blocks),
      );
      replace = _withAlong(along, replace);
      blocks = [...along.blocks, ...blocks];
    }
    final plans = _swapPlans(replace);
    if (blocks.isEmpty && plans.isEmpty) return;
    plans.addAll(_sheetPlans(null, elsewhere: replace, blocks: blocks));
    _redefine(blocks, replace, plans, label);
  }

  static List<_Plan> _swapPlans(
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> replace,
  ) => [
    for (final MapEntry(key: list, value: swaps) in replace.entries)
      ?_plan(
        list,
        replace: swaps,
        remove: const [],
        add: const [],
        behind: const [],
      ),
  ];

  void _redefine(
    List<CadBlock> blocks,
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> replace,
    List<_Plan> plans,
    String label,
  ) {
    for (final swaps in replace.values) {
      swaps.forEach(recordReplacement);
    }
    final old = {for (final b in blocks) b.name: drawing.blocks[b.name]};
    _push(
      _Step(
        label,
        () {
          for (final b in blocks) {
            drawing.blocks[b.name] = b;
          }
          drawing.invalidateIndexes();
          for (final p in plans) {
            _apply(p.list, p.removed, p.inserted);
          }
        },
        () {
          for (final p in plans) {
            _apply(p.list, p.inserted, p.removed);
          }
          for (final MapEntry(key: name, value: block) in old.entries) {
            if (block == null) {
              drawing.blocks.remove(name);
            } else {
              drawing.blocks[name] = block;
            }
          }
          drawing.invalidateIndexes();
        },
      )..plans = plans,
    );
  }

  /// Puts [blocks] and the rest of [define] in the drawing, and takes them
  /// out again.
  (void Function(), void Function()) _definitions(
    List<CadBlock> blocks,
    CadDefinitions define,
  ) {
    final oldBlocks = {for (final b in blocks) b.name: ?drawing.blocks[b.name]};
    void addDefinitions() {
      for (final b in blocks) {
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
      for (final s in define.dimStyles) {
        drawing.dimStyles[s.name] = s;
      }
      drawing.invalidateIndexes();
    }

    void removeDefinitions() {
      for (final b in blocks) {
        if (oldBlocks[b.name] case final old?) {
          drawing.blocks[b.name] = old;
        } else {
          drawing.blocks.remove(b.name);
        }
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
      for (final s in define.dimStyles) {
        drawing.dimStyles.remove(s.name);
      }
      drawing.invalidateIndexes();
    }

    return (addDefinitions, removeDefinitions);
  }

  /// Where in [list] an edit takes entities out and puts them in, or null
  /// when it changes nothing there.
  static _Plan? _plan(
    List<CadEntity> list, {
    required Map<CadEntity, CadEntity> replace,
    required Iterable<CadEntity> remove,
    required Iterable<CadEntity> add,
    Iterable<CadEntity> behind = const [],
  }) => _planIdentity(
    list,
    swap: Map<CadEntity, CadEntity>.identity()..addAll(replace),
    gone: Set<CadEntity>.identity()..addAll(remove),
    add: add,
    behind: behind,
  );

  static _Plan? _planIdentity(
    List<CadEntity> list, {
    required Map<CadEntity, CadEntity> swap,
    required Set<CadEntity> gone,
    required Iterable<CadEntity> add,
    Iterable<CadEntity> behind = const [],
  }) {
    final front = behind.isEmpty
        ? const <CadEntity>{}
        : (Set<CadEntity>.identity()..addAll(behind));
    // Positions in the list before the step.
    final removed = <(int, CadEntity)>[];
    final inserted = <(int, CadEntity)>[];
    var shift = 0;
    final hasFront = front.isNotEmpty;
    final hasGone = gone.isNotEmpty;
    final hasSwap = swap.isNotEmpty;
    if (hasFront || hasGone || hasSwap) {
      for (var i = 0; i < list.length; i++) {
        final e = list[i];
        if (hasFront && front.contains(e)) {
          front.clear();
          for (final n in add) {
            inserted.add((i + shift++, n));
          }
          add = const [];
        }
        if (hasGone && gone.contains(e)) {
          removed.add((i, e));
          shift--;
        } else if (hasSwap) {
          if (swap[e] case final n?) {
            removed.add((i, e));
            inserted.add((i + shift, n));
          }
        }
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

  static bool _isInPlace(
    List<(int, CadEntity)> removed,
    List<(int, CadEntity)> inserted,
  ) {
    if (removed.length != inserted.length) return false;
    for (var i = 0; i < removed.length; i++) {
      if (removed[i].$1 != inserted[i].$1) return false;
    }
    return true;
  }

  /// [elsewhere] with what [along] swaps, where the edit doesn't itself.
  Map<List<CadEntity>, Map<CadEntity, CadEntity>> _withAlong(
    CadEditAlong along,
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> elsewhere,
  ) {
    if (along.replace.isEmpty) return elsewhere;
    final out = Map<List<CadEntity>, Map<CadEntity, CadEntity>>.identity()
      ..addAll(elsewhere);
    along.replace.forEach((list, swaps) {
      swaps.forEach((was, now) {
        if (was is CadDimension && now is CadDimension) {
          _counted(Map.identity()..[was] = now);
        }
      });
      out[list] = Map.identity()
        ..addAll(swaps)
        ..addAll(out[list] ?? const {});
    });
    return out;
  }

  /// What an edit of [list] does to the model; see [_sheetPlans].
  CadModelEdit _modelEdit(
    List<CadEntity>? list, {
    Map<CadEntity, CadEntity> replace = const {},
    Set<CadEntity> remove = const {},
    List<CadEntity> add = const [],
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> elsewhere = const {},
    List<CadBlock> blocks = const [],
    _Plan? plan,
  }) {
    final inModel = identical(list, drawing.modelSpace);
    return CadModelEdit(
      replace: inModel
          ? (Map.identity()
              ..addAll(elsewhere[list] ?? const {})
              ..addAll(replace))
          : elsewhere[drawing.modelSpace] ?? const {},
      remove: inModel ? (Set.identity()..addAll(remove)) : const {},
      add: inModel ? add : const [],
      blocks: {
        ..._blocksAfter(list, plan, elsewhere),
        for (final b in blocks) b.name.toUpperCase(): b,
      },
    );
  }

  /// What an edit does to the dimensions on sheets that measure the model
  /// through a viewport. [list] is what it edits, null when that is only
  /// [elsewhere] and [blocks]; its [plan] says what becomes of it.
  Iterable<_Plan> _sheetPlans(
    List<CadEntity>? list, {
    Map<CadEntity, CadEntity> replace = const {},
    Set<CadEntity> remove = const {},
    List<CadEntity> add = const [],
    CadMatrix? moved,
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> elsewhere = const {},
    List<CadBlock> blocks = const [],
    _Plan? plan,
  }) sync* {
    if (drawing.layouts.isEmpty) return;
    final edit = _modelEdit(
      list,
      replace: replace,
      remove: remove,
      add: add,
      elsewhere: elsewhere,
      blocks: blocks,
      plan: plan,
    );
    if (edit.isEmpty) return;
    for (final l in drawing.layouts) {
      final sheet = drawing.block(l.block)?.entities;
      if (sheet == null || !sheet.any((e) => e is CadViewport)) continue;
      // The edit has its own for these.
      final own = {
        ...?elsewhere[sheet],
        if (identical(list, sheet)) ...replace,
      };
      final followed = Map<CadEntity, CadEntity>.identity()
        ..addAll(
          sheet.any(_seesModel)
              ? followObjects(
                  sheet,
                  replace: edit.replace,
                  remove: edit.remove,
                  add: edit.add,
                  moved: moved,
                )
              : const {},
        );
      followed
        ..addAll(
          _counted(
            followParts(
              drawing,
              sheet,
              parts: _partsNow,
              edit: edit,
              replace: followed,
              skip: own.containsKey,
              follow: followPoint,
            ),
          ),
        )
        ..removeWhere((e, _) => own.containsKey(e));
      followed.forEach(recordReplacement);
      final plan = _plan(
        sheet,
        replace: followed,
        remove: const [],
        add: const [],
      );
      if (plan != null) yield plan;
    }
  }

  /// The blocks whose entities an edit changes, as they will be.
  Map<String, CadBlock> _blocksAfter(
    List<CadEntity>? list,
    _Plan? plan,
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> elsewhere,
  ) {
    final sheets = {for (final l in drawing.layouts) l.block.toUpperCase()};
    final out = <String, CadBlock>{};
    for (final b in drawing.blocks.values) {
      final key = b.name.toUpperCase();
      if (sheets.contains(key)) continue;
      final own = plan != null && identical(b.entities, list);
      final swaps = own ? null : elsewhere[b.entities];
      if (!own && (swaps == null || swaps.isEmpty)) continue;
      final after = [...b.entities];
      if (own) {
        _apply(after, plan.removed, plan.inserted);
      } else {
        for (final (i, e) in after.indexed) {
          after[i] = swaps![e] ?? e;
        }
      }
      out[key] = CadBlock(
        b.name,
        basePoint: b.basePoint,
        entities: after,
        readSurfaces: b.readSurfaces,
        source: b.source,
      );
    }
    return out;
  }

  static bool _seesModel(CadEntity e) =>
      e is CadDimension && e.links.any((l) => l?.viewport != null);

  /// The same edit in every block that is a view of [list] (see
  /// [CadBlock.viewOf]), less what is on the layers the view hides and with
  /// its [CadBlock.standIns] changed alike.
  Iterable<_Plan> _viewPlans(
    List<CadEntity> list,
    Map<CadEntity, CadEntity> replace,
    Iterable<CadEntity> remove,
    Iterable<CadEntity> add,
    Iterable<CadEntity> behind,
  ) sync* {
    for (final view in drawing.blocks.values) {
      final of = view.viewOf;
      if (of == null || !identical(drawing.block(of)?.entities, list)) continue;
      final hidden = {for (final l in view.hiddenLayers) l.toUpperCase()};
      bool shown(CadEntity e) => !hidden.contains(e.props.layer.toUpperCase());
      final standIns = view.standIns;
      CadEntity seen(CadEntity e) => standIns[e] ?? e;
      if (standIns.isNotEmpty) {
        for (final MapEntry(:key, :value) in replace.entries) {
          if (_standIn(key, standIns[key], value) case final s?) {
            standIns[value] = s;
          }
        }
      }
      final plan = _plan(
        view.entities,
        replace: Map.identity()
          ..addEntries([
            for (final MapEntry(:key, :value) in replace.entries)
              if (shown(value)) MapEntry(seen(key), seen(value)),
          ]),
        remove: [
          for (final e in remove) seen(e),
          for (final MapEntry(:key, :value) in replace.entries)
            if (!shown(value)) seen(key),
        ],
        add: [
          // Moved off a hidden layer.
          for (final MapEntry(:key, :value) in replace.entries)
            if (!shown(key) && shown(value)) seen(value),
          ...add.where(shown),
        ],
        behind: behind,
      );
      if (plan != null) yield plan;
    }
  }

  /// What stands in for [now], which replaces [was], where [standIn] stood
  /// in for that: as much larger, and as far away.
  static CadEntity? _standIn(CadEntity was, CadEntity? standIn, CadEntity now) {
    if (was is! CadText || standIn is! CadText || now is! CadText) return null;
    final shift = standIn.position - was.position;
    return copyText(
      now,
      position: now.position + shift,
      alignPoint: switch (now.alignPoint) {
        final p? => p + shift,
        null => null,
      },
      height: now.height * (standIn.height / was.height),
    );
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
    if (_isInPlace(out, into)) {
      for (var k = 0; k < into.length; k++) {
        list[into[k].$1] = into[k].$2;
      }
      return;
    }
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
  /// the new entities in the same order. Those in [instead] become what it
  /// says, for which [blocks] and changes [elsewhere] can be needed.
  List<CadEntity> transform(
    List<CadEntity> list,
    Iterable<CadEntity> entities,
    CadMatrix m, {
    bool copy = false,
    String? label,
    Map<CadEntity, CadEntity> instead = const {},
    List<CadBlock> blocks = const [],
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> elsewhere = const {},
  }) {
    final src = entities.toList();
    final out = transformEntities(src, m);
    if (instead.isNotEmpty) {
      for (var i = 0; i < src.length; i++) {
        out[i] = instead[src[i]] ?? out[i];
      }
    }
    final Map<CadEntity, CadEntity> replace;
    if (copy) {
      replace = const {};
    } else {
      replace = Map<CadEntity, CadEntity>.identity();
      for (var i = 0; i < src.length; i++) {
        replace[src[i]] = out[i];
      }
    }
    _change(
      list,
      label: label ?? (copy ? 'Copy' : 'Move'),
      replace: replace,
      add: copy ? out : const [],
      blocks: blocks,
      elsewhere: elsewhere,
      moved: copy ? null : m,
      recordedReplacement: instead.isEmpty,
    );
    return [for (final e in out) lastFollowed[e] ?? e];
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

  /// Makes [next] the drawing's layouts, as one step. [add] are the blocks
  /// of new ones; the block of a layout that is gone goes with it. [define]
  /// are names that what is on the new ones uses and the drawing lacks.
  void changeLayouts(
    List<CadLayout> next, {
    Iterable<CadBlock> add = const [],
    CadDefinitions define = const CadDefinitions(),
    String label = 'Layout',
  }) {
    lastFollowed = const {};
    final before = [...drawing.layouts], after = [...next];
    final opens = drawing.initialLayout;
    final first = before.where((l) => l.name == opens).firstOrNull;
    final opensAfter = first == null
        ? opens
        : after.where((l) => l.block == first.block).firstOrNull?.name;
    final kept = {for (final l in after) l.block};
    final gone = [
      for (final l in before)
        if (!kept.contains(l.block)) ?drawing.block(l.block),
    ];
    final added = [...add];
    final (addDefinitions, removeDefinitions) = _definitions(
      define.blocks,
      define,
    );
    void set(
      List<CadLayout> layouts,
      String? initial,
      List<CadBlock> out,
      List<CadBlock> into,
    ) {
      drawing.layouts
        ..clear()
        ..addAll(layouts);
      drawing.initialLayout = initial;
      for (final b in out) {
        drawing.blocks.remove(b.name);
      }
      for (final b in into) {
        drawing.blocks[b.name] = b;
      }
      drawing.invalidateIndexes();
    }

    _push(
      _Step(
        label,
        () {
          addDefinitions();
          set(after, opensAfter, gone, added);
        },
        () {
          set(before, opens, added, gone);
          removeDefinitions();
        },
      ),
    );
  }

  /// Adds or replaces a layer definition.
  void putLayer(CadLayer layer, {String label = 'Layer'}) =>
      putLayers([layer], label: label);

  /// Adds or replaces layer definitions as one step.
  void putLayers(Iterable<CadLayer> layers, {String label = 'Layer'}) {
    lastFollowed = const {};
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

  /// Swaps the keys of [swap] for their values wherever they are in the
  /// drawing, as one step.
  void replaceEverywhere(
    Map<CadEntity, CadEntity> swap, {
    String label = 'Edit',
  }) {
    final places = [
      for (final list in _lists)
        for (final (i, e) in list.indexed)
          if (swap[e] case final n?) (list, i, e, n),
    ];
    if (places.isEmpty) return;
    lastFollowed = const {};
    _push(
      _Step(
        label,
        () {
          for (final (list, i, _, n) in places) {
            list[i] = n;
          }
        },
        () {
          for (final (list, i, e, _) in places) {
            list[i] = e;
          }
        },
      ),
    );
  }

  /// Every entity in the drawing, in the spaces and in the blocks.
  Iterable<CadEntity> get allEntities => _lists.expand((l) => l);

  /// Every entity list in the drawing, once each: model space can also be
  /// a block's.
  Set<List<CadEntity>> get _lists => Set.identity()
    ..add(drawing.modelSpace)
    ..addAll([for (final b in drawing.blocks.values) b.entities]);

  /// Upper-case names of the layers that have objects on them, in any
  /// space or block.
  Set<String> layersInUse() {
    final names = <String>{};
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

  /// Defines [styles], or puts them in place of those of the same names,
  /// and draws the dimensions in every space and block that use them again.
  /// What a dimension sets for itself stays.
  void setDimStyles(
    Iterable<CadDimStyle> styles, {
    String label = 'Dimension style',
  }) {
    final next = {for (final s in styles) s.name.toUpperCase(): s};
    if (next.isEmpty) return;
    lastFollowed = const {};
    final before = Map.of(drawing.dimStyles);
    final after = {
      for (final MapEntry(:key, :value) in before.entries)
        key: next[value.name.toUpperCase()] ?? value,
      for (final s in next.values)
        if (drawing.dimStyle(s.name) == null) s.name: s,
    };
    final forward = Map<CadEntity, CadEntity>.identity();
    final backward = Map<CadEntity, CadEntity>.identity();
    final swaps = <(List<CadEntity>, int, CadEntity, CadEntity)>[];
    for (final list in _lists) {
      for (final (i, e) in list.indexed) {
        if (e is! CadDimension) continue;
        final style = next[e.style.name.toUpperCase()];
        if (style == null) continue;
        final old = drawing.dimStyle(style.name);
        final own = old == null ? e.style.values : e.style.differencesFrom(old);
        final n = forward[e] ??= restyleDimension(e, style.withValues(own));
        recordReplacement(e, n);
        backward[n] = e;
        swaps.add((list, i, e, n));
      }
    }
    void table(Map<String, CadDimStyle> styles) {
      drawing.dimStyles
        ..clear()
        ..addAll(styles);
      drawing.invalidateIndexes();
    }

    _push(
      _Step.layers(
        label,
        () {
          for (final (list, i, _, n) in swaps) {
            list[i] = n;
          }
          table(after);
        },
        () {
          for (final (list, i, e, _) in swaps) {
            list[i] = e;
          }
          table(before);
        },
        CadLayerChange(replaced: forward),
        CadLayerChange(replaced: backward),
      ),
    );
  }

  /// Defines [styles], or puts them in place of those of the same names. Text
  /// in them follows, but what a text sets for itself (its width and slant)
  /// stays.
  void setTextStyles(
    Iterable<CadTextStyle> styles, {
    String label = 'Text style',
  }) {
    if (styles.isEmpty) return;
    lastFollowed = const {};
    final before = Map.of(drawing.textStyles), after = Map.of(before);
    for (final s in styles) {
      final key = after.keys
          .where((k) => k.toUpperCase() == s.name.toUpperCase())
          .firstOrNull;
      after[key ?? s.name] = key == null ? s : s.copyWith(name: key);
    }
    void table(Map<String, CadTextStyle> styles) => drawing.textStyles
      ..clear()
      ..addAll(styles);
    const change = CadLayerChange();
    _push(
      _Step.layers(
        label,
        () => table(after),
        () => table(before),
        change,
        change,
      ),
    );
  }

  /// Takes definitions nothing uses out of the drawing (see
  /// [unusedDefinitions]).
  void removeDefinitions(CadDefinitions unused, {String label = 'Purge'}) {
    lastFollowed = const {};
    final put = _without(unused);
    const change = CadLayerChange();
    _push(
      _Step.layers(label, () => put(false), () => put(true), change, change),
    );
  }

  /// Takes the block [name] out of the drawing with every reference of it,
  /// and the [also] definitions.
  void removeBlock(
    String name, {
    CadDefinitions also = const CadDefinitions(),
    String label = 'Delete block',
  }) {
    final block = drawing.block(name);
    if (block == null) return;
    final key = name.toUpperCase(), model = drawing.modelSpace;
    List<CadEntity> of(List<CadEntity> list) => [
      for (final e in list)
        if (e is CadInsert && e.block.toUpperCase() == key) e,
    ];
    // Views of the model go along with it.
    final done = Set<List<CadEntity>>.identity()
      ..add(model)
      ..addAll([
        for (final b in drawing.blocks.values)
          if (b.viewOf case final v?
              when identical(drawing.block(v)?.entities, model))
            b.entities,
      ]);
    _change(
      model,
      label: label,
      replace: const {},
      remove: of(model),
      removeElsewhere: Map.identity()
        ..addEntries([
          for (final list in _lists)
            if (!done.contains(list))
              if (of(list) case final es when es.isNotEmpty) MapEntry(list, es),
        ]),
      drop: CadDefinitions(
        blocks: [block, ...also.blocks],
        layers: also.layers,
        linetypes: also.linetypes,
        textStyles: also.textStyles,
      ),
    );
  }

  /// Puts [define] in the drawing and takes [remove] out, as one step.
  void define(
    CadDefinitions define, {
    CadDefinitions remove = const CadDefinitions(),
    String label = 'Edit',
  }) {
    lastFollowed = const {};
    final put = _without(remove);
    final (add, takeOut) = _definitions(define.blocks, define);
    _push(
      _Step(
        label,
        () {
          put(false);
          add();
        },
        () {
          takeOut();
          put(true);
        },
      ),
    );
  }

  /// Takes [unused] out of the drawing's tables, or puts all back when called
  /// with true.
  void Function(bool all) _without(CadDefinitions unused) {
    // Keeps the whole table, so that undo puts everything back in order.
    void Function(bool all) table<T>(Map<String, T> table, List<T> unused) {
      final before = {...table}, gone = unused.toSet();
      return (all) {
        table
          ..clear()
          ..addEntries(
            before.entries.where((e) => all || !gone.contains(e.value)),
          );
      };
    }

    final tables = [
      table(drawing.blocks, unused.blocks),
      table(drawing.layers, unused.layers),
      table(drawing.linetypes, unused.linetypes),
      table(drawing.textStyles, unused.textStyles),
      table(drawing.dimStyles, unused.dimStyles),
    ];
    return (all) {
      for (final set in tables) {
        set(all);
      }
      drawing.invalidateIndexes();
    };
  }

  /// Sets a definition, optionally renaming it and making it current in
  /// one view. The caller checks the name and supplies that view's old
  /// choice for undo.
  void defineLayer(
    CadLayer layer, {
    String? from,
    required String label,
    ({Object view, String name})? previous,
  }) {
    final name = from ?? layer.name;
    _changeLayer(
      drawing.layer(name) ?? CadLayer(name),
      layer,
      label,
      previous: previous,
    );
  }

  void _changeLayer(
    CadLayer old,
    CadLayer? next,
    String label, {
    ({Object view, String name})? previous,
  }) {
    lastFollowed = const {};
    final forward = Map<CadEntity, CadEntity>.identity();
    final backward = Map<CadEntity, CadEntity>.identity();
    final swaps = <(List<CadEntity>, int, CadEntity, CadEntity)>[];
    final rename = next?.name != old.name;
    if (rename) {
      for (final list in _lists) {
        for (final e in list) {
          final n = forward[e] ?? withLayerRenamed(e, old.name, next?.name);
          if (identical(n, e)) continue;
          forward[e] = n;
        }
      }
      _replaceEverywhere(forward, backward, swaps);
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
          table(old, next);
        },
        () {
          for (final (list, i, e, _) in swaps) {
            list[i] = e;
          }
          table(next, at < 0 ? null : old);
        },
        CadLayerChange(
          renamed: next == null || !rename ? null : (old.name, next.name),
          current: previous == null
              ? null
              : (view: previous.view, name: next!.name),
          replaced: forward,
        ),
        CadLayerChange(
          renamed: next == null || !rename ? null : (next.name, old.name),
          current: previous,
          replaced: backward,
        ),
      ),
    );
  }

  /// Fills [swaps] with the places of what [forward] replaces, and
  /// [backward] with the way back.
  void _replaceEverywhere(
    Map<CadEntity, CadEntity> forward,
    Map<CadEntity, CadEntity> backward,
    List<(List<CadEntity>, int, CadEntity, CadEntity)> swaps,
  ) {
    // Hatches, dimensions and leaders still follow the same objects.
    for (final list in _lists) {
      for (final e in list) {
        if (e is CadDimension &&
            e.links.any(
              (l) =>
                  forward.containsKey(l?.object) ||
                  forward.containsKey(l?.viewport),
            )) {
          forward[e] = relinkDimension(
            (forward[e] ?? e) as CadDimension,
            (o) => forward[o] ?? o,
          );
        }
        if (e case CadLeader(:final note?) when forward.containsKey(note)) {
          forward[e] = ((forward[e] ?? e) as CadLeader).withNote(forward[note]);
        }
        if (e is! CadHatch || !e.boundary.any(forward.containsKey)) continue;
        final h = hatchWithBoundary((forward[e] ?? e) as CadHatch, [
          for (final b in e.boundary) forward[b] ?? b,
        ]);
        forward[e] = h;
      }
    }
    for (final list in _lists) {
      for (var i = 0; i < list.length; i++) {
        final n = forward[list[i]];
        if (n == null) continue;
        backward[n] = list[i];
        recordReplacement(list[i], n);
        swaps.add((list, i, list[i], n));
      }
    }
  }

  /// Calls the block [from] by the name [to], which must be free, in
  /// everything that refers to it. [also] are blocks that keep the name in
  /// their own way: they take the place of those with their names.
  void renameBlock(
    String from,
    String to, {
    List<CadBlock> also = const [],
    String label = 'Rename block',
  }) {
    final block = drawing.block(from);
    if (block == null || block.name == to) return;
    final same = drawing.block(to);
    if (same != null && !identical(same, block)) {
      throw ArgumentError.value(to, 'to', 'There is a block with that name');
    }
    lastFollowed = const {};
    final old = block.name.toUpperCase();
    final forward = Map<CadEntity, CadEntity>.identity();
    final backward = Map<CadEntity, CadEntity>.identity();
    final swaps = <(List<CadEntity>, int, CadEntity, CadEntity)>[];
    for (final e in allEntities) {
      final n = forward[e] ?? withBlockRenamed(e, old, to);
      if (!identical(n, e)) forward[e] = n;
    }
    _replaceEverywhere(forward, backward, swaps);
    final before = Map.of(drawing.blocks);
    final others = {for (final b in also) b.name: b};
    final after = {
      for (final MapEntry(:key, value: b) in before.entries)
        if (identical(b, block))
          to: b.copyWith(name: to)
        else
          key: switch (others.remove(b.name) ?? b) {
            final v when v.viewOf?.toUpperCase() == old => v.copyWith(
              viewOf: to,
            ),
            final v => v,
          },
    }..addAll(others);
    final stylesBefore = Map.of(drawing.dimStyles);
    final stylesAfter = {
      for (final MapEntry(:key, :value) in stylesBefore.entries)
        key: withArrowRenamed(value, old, to),
    };
    void table(Map<String, CadBlock> blocks, Map<String, CadDimStyle> styles) {
      drawing.blocks
        ..clear()
        ..addAll(blocks);
      drawing.dimStyles
        ..clear()
        ..addAll(styles);
      drawing.invalidateIndexes();
    }

    _push(
      _Step.layers(
        label,
        () {
          for (final (list, i, _, n) in swaps) {
            list[i] = n;
          }
          table(after, stylesAfter);
        },
        () {
          for (final (list, i, e, _) in swaps) {
            list[i] = e;
          }
          table(before, stylesBefore);
        },
        CadLayerChange(renamedBlock: (block.name, to), replaced: forward),
        CadLayerChange(renamedBlock: (to, block.name), replaced: backward),
      ),
    );
  }
}
