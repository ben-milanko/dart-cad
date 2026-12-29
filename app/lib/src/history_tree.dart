import 'dart:async';
import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_edit/cad_edit.dart' show blockNameOf;
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'cad_icons.dart';
import 'cut_text.dart';
import 'filter_dropdown.dart';
import 'flange_options.dart';
import 'part_editing.dart';
import 'part_sizes.dart';
import 'part_widgets.dart';
import 'parts.dart';
import 'property_grid.dart';
import 'sheet_history_list.dart';
import 'sheet_metal_model.dart';
import 'sheet_toolbar.dart';
import 'solid_model.dart';
import 'solid_editing.dart';
import 'solids_panel.dart'
    show solidOwnName, chamferItems, solidFields, solidKindName, threadItems;
import 'text_prompt.dart';

/// The 3D parts of a drawing and how each was made: its steps, and under
/// them their sketches and sizes. What is chosen here shows in the drawing,
/// and the other way round. Every change is a step to undo of the drawing.
class HistoryTree extends StatefulWidget {
  const HistoryTree({
    super.key,
    required this.controller,
    this.editing,
    this.solids,
    this.onEdit,
    this.onOpenLink,
  });

  final CadViewController controller;

  /// The part being changed in the view. Choosing its steps here goes on with
  /// that.
  final PartEditing? editing;

  /// The same for solids.
  final SolidEditing? solids;

  /// Opens a part to edit it: the last of the references, inside of the
  /// others, at the step with the id given, with a tool to go on with if any.
  final void Function(List<CadInsert> path, int? step, [SheetTool? tool])?
  onEdit;

  /// Opens the file that a reference shows.
  final void Function(CadBlock link)? onOpenLink;

  /// Whether [c]'s drawing has anything to list.
  static bool hasParts(CadViewController c) => _TreeState.of(c).read(c);

  @override
  State<HistoryTree> createState() => _HistoryTreeState();
}

/// What the tree of a drawing shows, kept while the tree itself is away.
class _TreeState {
  static final _all = Expando<_TreeState>();
  static _TreeState of(CadViewController c) => _all[c] ??= _TreeState();

  /// Rows that are open, by [_Node.key].
  final open = <String>{};
  final filter = TextEditingController();

  /// The row chosen, notified independently so selection changes only rebuild
  /// the 1–2 affected rows instead of every visible row in the tree.
  final chosenNotifier = ValueNotifier<String?>(null);
  String? get chosen => chosenNotifier.value;
  set chosen(String? value) => chosenNotifier.value = value;

  int? _revision;
  List<_Part> parts = const [];

  /// Keeps the rows open and chosen as they are when the block [from] gets
  /// the name [to].
  void rename(String from, String to) {
    final name = RegExp('(?<=^|/)${RegExp.escape(from)}(?=[/#])');
    String now(String key) => key.replaceAll(name, to);
    final all = [...open];
    open
      ..clear()
      ..addAll(all.map(now));
    chosen = chosen == null ? null : now(chosen!);
  }

  /// Lists the parts again when the drawing has changed. Whether there are
  /// any.
  bool read(CadViewController c) {
    if (_revision == c.session.revision) return parts.isNotEmpty;
    _revision = c.session.revision;
    final d = c.drawing;
    final copies = <String, int>{};
    final holds = <String, bool>{};
    bool isPart(CadBlock b) => isForeignSolid(b) || _sourceOf(b) != null;
    bool hold(CadBlock b) =>
        holds[b.name] ??
        () {
          // For a block that is inside of itself.
          holds[b.name] = false;
          return holds[b.name] = b.entities.any(
            (e) => switch (e is CadInsert ? d.block(e.block) : null) {
              null => false,
              final inner => isPart(inner) || hold(inner),
            },
          );
        }();
    List<_Part> list(List<CadEntity> entities, List<CadInsert> outer) => [
      for (final e in entities)
        if (e is CadInsert)
          if (d.block(e.block) case final b? when isPart(b) || hold(b))
            () {
              final inside = '${outer.map((i) => i.block).join('/')}/${b.name}';
              final n = copies[inside] = (copies[inside] ?? 0) + 1;
              final path = [...outer, e];
              return _Part(
                path,
                b,
                '$inside#$n',
                n,
                isPart(b) ? const [] : list(b.entities, path),
              );
            }(),
    ];
    parts = list(d.modelSpace, const []);
    return parts.isNotEmpty;
  }
}

final _sources = Expando<(PartSource?,)>();

/// The design of [b], if it is a part of ours.
PartSource? _sourceOf(CadBlock b) => (_sources[b] ??= (
  switch (PartSource.decode(b.source)) {
    final s?
        when s.kind == PartSource.sheetMetalKind ||
            s.kind == PartSource.solidsKind =>
      s,
    _ => null,
  },
)).$1;

/// A place of a part in the drawing, or of a block with parts in it.
class _Part {
  _Part(this.path, this.block, this.key, this.number, this.parts);

  /// The references it is in, from the one in model space.
  final List<CadInsert> path;
  final CadBlock block;
  final String key;

  /// Which copy it is of this block, from 1.
  final int number;

  /// What is in it, for an assembly.
  final List<_Part> parts;

  static final _designs = Expando<_Design>();

  bool get isRead => _designs[block] != null;

  static final _meshes = Expando<TriMesh>();

  /// All of it, in the coordinates of its block.
  TriMesh mesh(CadDrawing d) {
    // Blocks inside of it can change while it stays the same.
    if (parts.isNotEmpty) return meshOfBlock(block, d.block);
    return _meshes[block] ??= meshOfBlock(block, d.block);
  }

  _Design design(CadDrawing d) => _designs[block] ??= _Design.of(d, path.last);

  /// From its block to the drawing.
  CadMatrix matrix(CadDrawing d) {
    var m = CadMatrix.identity;
    for (final i in path) {
      final base = d.block(i.block)!.basePoint;
      m =
          m *
          CadMatrix.ocs(i.normal) *
          CadMatrix.translation(i.position.x, i.position.y, i.position.z) *
          CadMatrix.rotationZ(i.rotation) *
          CadMatrix.scale(i.scale.x, i.scale.y, i.scale.z) *
          CadMatrix.translation(-base.x, -base.y, -base.z);
    }
    return m;
  }
}

/// How the part in a block was made. Only to look at: changes go to a new
/// model, as undo comes back to this one.
class _Design {
  _Design({
    this.source,
    this.sheet,
    this.solids,
    this.recognized,
    this.features = const [],
  });

  factory _Design.of(CadDrawing d, CadInsert insert) {
    final block = d.block(insert.block)!;
    final own = _sourceOf(block);
    try {
      if (own != null && own.kind == PartSource.solidsKind) {
        return _Design(source: own, solids: SolidModel.from(own));
      }
      final found = own == null ? recognizePart(d, [insert]) : null;
      final source = own ?? found!.part;
      return _Design(
        source: source,
        sheet: SheetMetalModel.from(source),
        recognized: found,
      );
    } catch (_) {
      // Damaged, or another program's solid of another shape.
      return _Design(features: block.history);
    }
  }

  final PartSource? source;
  final SheetMetalModel? sheet;
  final SolidModel? solids;
  final RecognizedPart? recognized;

  /// Another program's steps, to read.
  final List<CadFeature> features;
}

/// A row of the tree and what is under it.
class _Node {
  _Node(
    this.key,
    this.label, {
    required this.part,
    this.icon,
    this.detail,
    this.problem,
    this.run = const [],
    this.inside = false,
    this.solid,
    this.dim = false,
    this.struck = false,
    this.locked = false,
    this.last = false,
    this.value,
    this.set,
    this.formula,
    this.calculate,
    this.choice,
    this.pick,
    this.on,
    this.turn,
    this.children,
  });

  final String key, label;
  final _Part part;
  final IconData? icon;

  /// Its sizes in short, or the size itself where it can't be changed.
  final String? detail;
  final String? problem;

  /// The steps of a sheet metal part it is for; [inside] the row of their
  /// group.
  final List<SheetStep> run;
  final bool inside;

  /// The step of a solid it is for.
  final _SolidStep? solid;

  /// Not in the part, suppressed, not to be changed, and the last step that
  /// a part rolled back has.
  final bool dim, struck, locked, last;

  /// A size to change.
  final double? value;
  final ValueChanged<double>? set;

  /// What the size is calculated from, and what takes another formula.
  final String? formula;
  final ValueChanged<String>? calculate;

  /// An option with a few choices, and what picks one of them.
  final FlangeChoice? choice;
  final ValueChanged<int>? pick;

  /// An option that is on or off, and what changes that.
  final bool? on;
  final ValueChanged<bool>? turn;

  /// Whether there is something in its row to change.
  bool get hasField => set != null || pick != null || turn != null;

  /// Null when it can't have any.
  final List<_Node> Function()? children;

  bool get isPart => key == part.key;
}

/// Step [index] of solid number [solid] of a part.
class _SolidStep {
  const _SolidStep(this.solid, this.index, this.step);

  final int solid, index;
  final SolidStep step;

  /// By [SolidModel.selected]: where its name is kept, and its sizes.
  List<int> get owner => [solid, ...step.owner];
}

class _HistoryTreeState extends State<HistoryTree> {
  CadViewController get c => widget.controller;
  _TreeState get _state => _TreeState.of(c);

  final _scroll = ScrollController();
  final _menu = GlobalKey<CadContextMenuState>();
  String? _problem;

  int? _revision, _selection;
  Set<CadEntity>? _hidden;
  List<_Part>? _renderedParts;

  /// While this changes the selection itself.
  bool _choosing = false;

  @override
  void initState() {
    super.initState();
    c.changes.addListener(_changed);
    widget.editing?.addListener(_editingChanged);
    widget.solids?.addListener(_editingChanged);
    _state.filter.addListener(_filtered);
    _note();
  }

  @override
  void didUpdateWidget(HistoryTree old) {
    super.didUpdateWidget(old);
    if (old.editing != widget.editing) {
      old.editing?.removeListener(_editingChanged);
      widget.editing?.addListener(_editingChanged);
    }
    if (old.solids != widget.solids) {
      old.solids?.removeListener(_editingChanged);
      widget.solids?.addListener(_editingChanged);
    }
    if (identical(old.controller, c)) return;
    old.controller.changes.removeListener(_changed);
    _TreeState.of(old.controller).filter.removeListener(_filtered);
    old.controller.highlight.value = null;
    _over = null;
    _renderedParts = null;
    c.changes.addListener(_changed);
    _state.filter.addListener(_filtered);
    _problem = null;
    _note();
  }

  @override
  void dispose() {
    c.changes.removeListener(_changed);
    widget.editing?.removeListener(_editingChanged);
    widget.solids?.removeListener(_editingChanged);
    _state.filter.removeListener(_filtered);
    c.highlight.value = null;
    _scroll.dispose();
    _forget?.cancel();
    super.dispose();
  }

  void _filtered() => setState(() {});

  void _note() {
    _revision = c.session.revision;
    _selection = c.selectionVersion;
    _hidden = c.hiddenObjects;
  }

  static bool _sameCollapsedParts(List<_Part> a, List<_Part> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].key != b[i].key ||
          !identical(a[i].block, b[i].block) ||
          a[i].parts.length != b[i].parts.length) {
        return false;
      }
    }
    return true;
  }

  void _changed() {
    if (_choosing) return;
    final edited = _revision != c.session.revision;
    final selected = _selection != c.selectionVersion;
    final hiddenChanged = _hidden?.length != c.hiddenObjects.length;
    if (!edited && !selected && !hiddenChanged) return;
    _note();
    if (!edited && !hiddenChanged) {
      if (selected && !_holdsChoice) _choosePicked();
      if (_over != null) _light();
      return;
    }
    final prev = _renderedParts;
    _state.read(c);
    if (selected && !_holdsChoice) {
      _choosePicked();
    } else if (edited) {
      _outline();
    }
    if (_over != null) _light();
    if (!hiddenChanged &&
        _state.open.isEmpty &&
        _state.filter.text.isEmpty &&
        widget.editing?.part == null &&
        widget.solids?.part == null &&
        prev != null &&
        _sameCollapsedParts(prev, _state.parts)) {
      return;
    }
    setState(() {});
  }

  /// Whether what is chosen here is in what is selected.
  bool get _holdsChoice {
    final part = _chosenPart;
    return part != null &&
        c.selection.length == 1 &&
        identical(c.selection.single, part.path.first) &&
        _pointedStep(part) == null;
  }

  Iterable<_Part> _all([List<_Part>? parts]) sync* {
    for (final p in parts ?? _state.parts) {
      yield p;
      yield* _all(p.parts);
    }
  }

  _Part? get _chosenPart => _partOf(_state.chosen);

  /// The part that the row [key] is of or under.
  _Part? _partOf(String? key) {
    if (key == null) return null;
    return _all()
        .where((p) => key == p.key || key.startsWith('${p.key}:'))
        .lastOrNull;
  }

  // --- from the drawing to here ---

  /// Chooses the row of what is selected in the drawing: of the step that
  /// was clicked where the part is open.
  void _choosePicked() {
    final only = c.selection.length == 1 ? c.selection.single : null;
    final part = only == null
        ? null
        : _state.parts.where((p) => identical(p.path.first, only)).firstOrNull;
    _state.chosen = part == null ? null : _pointedStep(part) ?? part.key;
    _outline();
    if (part != null) _reveal();
  }

  /// The row of the step of [part] under the pointer, when they are listed.
  String? _pointedStep(_Part part) {
    if (part.parts.isNotEmpty ||
        !_state.open.contains(part.key) ||
        !part.isRead) {
      return null;
    }
    final design = part.design(c.drawing);
    final m = design.sheet;
    final at = c.pointer.value;
    if (m == null || at == null) return null;
    final matrix = part.matrix(c.drawing);
    final CadVec3? hit;
    if (c.lens case final lens?) {
      final screen = at.screen;
      hit = screen == null
          ? null
          : lens.pick(screen, reach: 2, lines: false)?.point;
    } else {
      hit = _under(m.mesh(), design.source!.frame, matrix, at.world);
    }
    if (hit == null) return null;
    final p = design.source!.frame.inverse.movePoint(
      matrix.inverted().map(hit),
    );
    final step = m.stepNear(p);
    if (step == null) return null;
    final run = m.history.run(step.id);
    return run.length == 1 || _state.open.contains(_stepKey(part, run, false))
        ? _stepKey(part, [step], run.length > 1)
        : _stepKey(part, run, false);
  }

  /// The highest point of [mesh] at [at], seen from above.
  static CadVec3? _under(
    TriMesh mesh,
    Frame3 frame,
    CadMatrix matrix,
    Offset at,
  ) {
    final points = [
      for (final p in mesh.points) matrix.map(frame.movePoint(p)),
    ];
    CadVec3? best;
    for (var i = 0; i < mesh.triangles.length; i += 3) {
      final a = points[mesh.triangles[i]];
      final u = points[mesh.triangles[i + 1]] - a;
      final v = points[mesh.triangles[i + 2]] - a;
      final det = u.x * v.y - u.y * v.x;
      if (det == 0) continue;
      final x = at.dx - a.x, y = at.dy - a.y;
      final s = (x * v.y - y * v.x) / det, t = (u.x * y - u.y * x) / det;
      if (s < 0 || t < 0 || s + t > 1) continue;
      final p = a + u * s + v * t;
      if (best == null || p.z > best.z) best = p;
    }
    return best;
  }

  /// Scrolls to the row chosen.
  void _reveal() => SchedulerBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_scroll.hasClients) return;
    final sizes = CadDensity.of(context);
    var top = 0.0;
    for (final (node, _) in _rows()) {
      if (node.key == _state.chosen) {
        final view = _scroll.position;
        final bottom = top + _heightOf(node, sizes);
        if (top < view.pixels) {
          _scroll.jumpTo(top);
        } else if (bottom > view.pixels + view.viewportDimension) {
          _scroll.jumpTo(bottom - view.viewportDimension);
        }
        return;
      }
      top += _heightOf(node, sizes);
    }
  });

  // --- the part being changed in the view ---

  /// The model that [part] is changed in while it is, or null.
  SheetMetalModel? _edited(_Part? part) {
    final editing = widget.editing;
    return part != null && identical(editing?.part, part.path.last)
        ? editing!.model
        : null;
  }

  /// The same for solids.
  SolidModel? _editedSolids(_Part? part) {
    final editing = widget.solids;
    return part != null && identical(editing?.part, part.path.last)
        ? editing!.model
        : null;
  }

  bool _isEdited(_Part part) =>
      _edited(part) != null || _editedSolids(part) != null;

  /// The row of the part that was last opened for that.
  String? _opened;

  /// Follows the step chosen there.
  void _editingChanged() {
    if (_choosing || !mounted) return;
    _state.read(c);
    final part = _all().where(_isEdited).firstOrNull;
    if (part?.key != _opened) {
      _opened = part?.key;
      // Its steps are what is worked on now.
      if (part != null) _state.open.add(part.key);
    }
    if (_editedSolids(part) case final m?) {
      final on = m.selected;
      // More than one step can have what is selected.
      if (on == null || !listEquals(_chosenSolid(part!), on)) {
        _follow(
          !_state.open.contains(part!.key)
              ? part.key
              : _nodesOf(part)
                        .where(
                          (n) => on != null && listEquals(n.solid?.owner, on),
                        )
                        .lastOrNull
                        ?.key ??
                    part.key,
        );
      }
    } else if (_edited(part) case final m?) {
      final run = m.history.run(m.step.id);
      final one = run.length == 1;
      final all = _stepKey(part!, run, false);
      final key = !_state.open.contains(part.key)
          ? part.key
          : one || m.wholeGroup || !_state.open.contains(all)
          ? all
          : _stepKey(part, [m.step], true);
      _follow(key);
    }
    _outline();
    if (_over != null) _light();
    setState(() {});
  }

  /// Chooses the row [key], unless one of its sizes is.
  void _follow(String key) {
    if ('${_state.chosen}:'.startsWith('$key:')) return;
    _state.chosen = key;
    _reveal();
  }

  // --- what is pointed at ---

  /// The row under the mouse, by [_Node.key].
  String? _over;

  void _point(String? key) {
    if (key == _over) return;
    _over = key;
    _light();
  }

  void _light() {
    final part = _over == null ? null : _partOf(_over);
    final what = part == null || _isHidden(part) ? null : _lit(part, _over!);
    c.highlight.value = what == null || what.isEmpty ? null : what;
  }

  /// What the row [key] of [part] is about: its step, or all of the part.
  CadHighlight _lit(_Part part, String key) {
    final matrix = part.matrix(c.drawing);
    if (key != part.key) {
      if (_stepOf(part, key) case final node?) {
        final design = part.design(c.drawing);
        final CadHighlight own;
        final Frame3 frame;
        if (node.solid case final at?) {
          final m = _editedSolids(part) ?? design.solids!;
          own = m.highlightOf(at.solid, at.step);
          frame = m.source.frame;
        } else {
          final m = _edited(part) ?? design.sheet!;
          own = m.highlightOf(node.run);
          frame = m.source.frame;
        }
        CadVec3 at(CadVec3 p) => matrix.map(frame.movePoint(p));
        List<List<CadVec3>> all(List<List<CadVec3>> rows) => [
          for (final row in rows) [for (final p in row) at(p)],
        ];
        return CadHighlight(
          triangles: [for (final p in own.triangles) at(p)],
          areas: all(own.areas),
          lines: all(own.lines),
        );
      }
    }
    final TriMesh mesh;
    final m = _edited(part);
    if (m != null && m.fold != 1) {
      // Shown unfolded, which the drawing knows nothing of.
      mesh = m.mesh().moved(m.source.frame);
    } else {
      mesh = part.mesh(c.drawing);
    }
    final points = [for (final p in mesh.points) matrix.map(p)];
    return CadHighlight(
      triangles: [for (final i in mesh.triangles) points[i]],
      lines: [
        for (final (a, b) in mesh.creases()) [points[a], points[b]],
      ],
    );
  }

  // --- from here to the drawing ---

  /// The row clicked last, for as long as another click makes a double one.
  String? _clicked;
  Timer? _forget;

  _Part _livePart(_Node node) => _partOf(node.key) ?? node.part;

  void _choose(_Node node) {
    final part = _livePart(node);
    _state.chosen = node.key;
    _choosing = true;
    // Selecting it would end the work on it.
    if (_edited(part) case final m?) {
      if (_chosenStep(part) case final step?) _select(m, step);
    } else if (_editedSolids(part) case final m?) {
      m.selected = _chosenSolid(part);
    } else {
      c.select([part.path.first]);
    }
    _outline();
    _choosing = false;
    _note();
  }

  /// Draws lines round what the chosen step made.
  void _outline() {
    final part = _chosenPart;
    final key = _state.chosen;
    // The view marks the step of the part it is working on.
    if (part == null ||
        key == part.key ||
        _isEdited(part) ||
        c.selection.isEmpty) {
      c.outlines = const [];
      return;
    }
    final design = part.design(c.drawing);
    final node = _chosenStep(part);
    if (node == null) {
      c.outlines = const [];
      return;
    }
    final List<List<CadVec3>> lines;
    if (node.solid case final at?) {
      lines = design.solids!.highlightOf(at.solid, at.step).lines;
    } else {
      final m = design.sheet!;
      _select(m, node);
      lines = m.outlineOfStep();
    }
    final matrix = part.matrix(c.drawing), frame = design.source!.frame;
    c.outlines = [
      for (final line in lines)
        [for (final p in line) matrix.map(frame.movePoint(p))],
    ];
  }

  /// The step of [part] that is chosen, or that has the size or the sketch
  /// that is.
  _Node? _chosenStep(_Part part) => _stepOf(part, _state.chosen);

  /// The step of [part] that the row [key] is of or under, if it is.
  _Node? _stepOf(_Part part, String? key) => _nodesOf(part)
      .expand(_withAll)
      .where(
        (n) =>
            (n.run.isNotEmpty || n.solid != null) &&
            '$key:'.startsWith('${n.key}:'),
      )
      .lastOrNull;

  /// What the chosen step of [part] is of, by [SolidModel.selected].
  List<int>? _chosenSolid(_Part part) => _chosenStep(part)?.solid?.owner;

  static void _select(SheetMetalModel m, _Node node) {
    final step = m.history.step(node.run.first.id);
    node.run.length > 1 ? m.selectGroup(step) : m.step = step;
  }

  Iterable<_Node> _withAll(_Node n) sync* {
    yield n;
    for (final child in n.children?.call() ?? const <_Node>[]) {
      yield* _withAll(child);
    }
  }

  // --- changing ---

  /// Whether [p] can be changed here. One in a file that the drawing
  /// references is changed in that file.
  bool _canEdit(_Part p) =>
      c.editable &&
      keepsParts(c.drawing) &&
      !p.block.isXref &&
      !p.block.fromXref;

  /// A model of [part] whose changes go into the drawing, or aren't made and
  /// say why.
  SheetMetalModel _editable(_Part part) {
    if (_edited(part) case final m?) return m;
    final design = part.design(c.drawing);
    final m = SheetMetalModel.from(design.source!);
    return m..addListener(
      () => _try(() {
        if (m.error case final why?) return why;
        keepPart(
          c,
          m.source,
          label: appL10n(context).sheetMetal,
          recognized: design.recognized,
        );
        return null;
      }),
    );
  }

  void _edit(_Part part, void Function(SheetMetalModel) change) {
    final m = _editable(part);
    try {
      change(m);
      if (_edited(part) != null) setState(() => _problem = m.error);
    } on SketchException catch (e) {
      setState(() => _problem = e.message);
    } on SheetMetalException catch (e) {
      setState(() => _problem = e.message);
    }
  }

  void _editSolid(
    _Part part,
    List<int> path,
    void Function(SolidModel) change,
  ) => _try(() {
    if (_editedSolids(part) case final m?) {
      m.selected = path;
      change(m);
      return m.error;
    }
    final m = SolidModel.from(part.design(c.drawing).source!)..selected = path;
    change(m);
    if (m.error case final why?) return why;
    keepPart(c, m.source, label: appL10n(context).solids);
    return null;
  });

  void _try(String? Function() change) {
    String? problem;
    try {
      problem = change();
    } on SheetMetalException catch (e) {
      problem = e.message;
    } on SolidException catch (e) {
      problem = e.message;
    } on SketchException catch (e) {
      problem = e.message;
    }
    if (mounted) setState(() => _problem = problem);
  }

  Future<void> _rename(_Node node) async {
    final l = appL10n(context);
    final block = node.part.block;
    final old = node.isPart ? nameOfPart(block) ?? '' : node.label;
    final typed = await promptText(
      context,
      title: l.sheetRename,
      initial: old.isEmpty ? node.label : old,
    );
    if (typed == null || typed == old || !mounted) return;
    // Another change can have come in between.
    if (node.isPart && !identical(c.drawing.block(block.name), block)) return;
    if (node.solid case final at?) {
      return _editSolid(node.part, at.owner, (m) => m.rename(at.owner, typed));
    }
    if (!node.isPart) {
      return _edit(node.part, (m) => m.rename(node.run.first.id, typed));
    }
    if (typed.trim().isEmpty) return;
    final design = node.part.parts.isEmpty ? node.part.design(c.drawing) : null;
    final edited = _isEdited(node.part);
    _try(() {
      // Another program's solid stays that until its shape is changed.
      if (design?.source == null || design!.recognized != null && !edited) {
        if (!isForeignSolid(block)) {
          final to = blockNameOf(typed);
          if (to == null) return cadL10n(context).layoutNameInvalid;
          final same = c.drawing.block(to);
          if (same != null && !identical(same, block)) return l.blockNameTaken;
          // Before the drawing says that it has changed.
          _state.rename(block.name, to);
        }
        renamePart(c, block, typed, label: l.sheetRename);
        return null;
      }
      final source = design.source!;
      final named = source.copyWith(name: typed);
      // Without selecting it, which would end the work on it.
      edited
          ? putPart(
              c,
              named,
              label: l.sheetRename,
              recognized: design.recognized,
            )
          : keepPart(c, named, label: l.sheetRename);
      return null;
    });
  }

  bool _isHidden(_Part p) => c.hiddenObjects.contains(p.path.first);

  void _show(_Part p, bool shown) =>
      shown ? c.showObjects([p.path.first]) : c.hideObjects([p.path.first]);

  void _erase(_Part p) {
    c.select([p.path.first]);
    c.eraseSelection();
  }

  /// Puts the step of [from] where that of [to] is.
  void _move(_Node from, _Node to) {
    if ((from.solid, to.solid) case (final a?, final b?)) {
      _editSolid(from.part, a.owner, (m) {
        m.moveStep(a.solid, a.index, b.index);
      });
      return;
    }
    final m = from.part.design(c.drawing).sheet!;
    final down =
        m.history.indexOf(from.run.first.id) <
        m.history.indexOf(to.run.first.id);
    final rest = [
      for (final s in m.history.steps)
        if (!from.run.any((r) => r.id == s.id)) s.id,
    ];
    final at = rest.indexOf((down ? to.run.last : to.run.first).id);
    _edit(from.part, (m) => m.move(from.run.first.id, at + (down ? 1 : 0)));
  }

  bool _canMove(_Node from, _Node to) {
    if (!identical(from.part, to.part) || from.key == to.key) return false;
    if ((from.solid, to.solid) case (final a?, final b?)) {
      if (a.solid != b.solid) return false;
      final m = from.part.design(c.drawing).solids!;
      final (first, last) = m.solids[a.solid].stepRange(a.index);
      return b.index >= first && b.index <= last;
    }
    return to.run.isNotEmpty && !to.inside && to.run.first.on != null;
  }

  /// What a menu offers for the step of a solid that [node] is for.
  List<Widget> _solidItems(_Node node, SolidModel m) {
    final l = appL10n(context);
    final _SolidStep(:solid, :index, :step, :owner) = node.solid!;
    final history = m.solids[solid].history;
    final end = m.rolled?.$1 == solid ? m.rolled!.$2 : history.length;
    void edit(void Function(SolidModel) change) =>
        _editSolid(node.part, owner, change);
    return [
      if (step.feature.kind == SolidKind.chamfer)
        ...chamferItems(
          context,
          step.feature,
          (change) => edit((m) => m.update(change)),
        ),
      if (step.feature.kind == SolidKind.thread)
        ...threadItems(
          context,
          step.feature,
          unitsPerMm(m.units),
          (change) => edit((m) => m.update(change)),
        ),
      CadMenuItem(
        l.sheetRename,
        () => _rename(node),
        icon: Icons.edit_outlined,
      ),
      if (history.length > 1)
        CadMenuItem(
          l.sheetRollBack,
          index + 1 == end
              ? null
              : () => edit((m) => m.rollBack(solid, index + 1)),
          icon: Icons.history,
        ),
      if (end < history.length)
        CadMenuItem(
          l.sheetShowWhole,
          () => edit((m) => m.rollBack(solid, null)),
          icon: Icons.unfold_more,
        ),
      if (index > 0) ...[
        CadMenuItem(
          step.suppressed ? l.sheetPutBack : l.sheetLeaveOut,
          () => edit((m) => m.suppress(owner, !step.suppressed)),
          icon: step.suppressed
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined,
        ),
        CadMenuItem(
          l.sheetDeleteForm,
          () => edit((m) => m.removeStep(solid, index)),
          icon: Icons.delete_outline,
        ),
      ],
      const CadMenuDivider(),
    ];
  }

  List<Widget> _items(_Node node) {
    final l = appL10n(context);
    final part = node.part;
    final top = part.path.length == 1;
    final design = part.parts.isEmpty ? part.design(c.drawing) : null;
    final m = design?.sheet;
    final edit = widget.onEdit;
    final link = linkedIn(c.drawing, part.path);
    return [
      if (link != null && widget.onOpenLink != null)
        CadMenuItem(
          l.linkOpen,
          () => widget.onOpenLink!(link),
          icon: Icons.open_in_new,
        ),
      if (node.run.isNotEmpty && _canEdit(part)) ...[
        ...sheetStepItems(
          context,
          _editable(part),
          node.run.first,
          all: node.run.length > 1,
          inside: node.inside,
        ),
        const CadMenuDivider(),
      ],
      if (node.solid != null && _canEdit(part))
        ..._solidItems(node, design!.solids!),
      if (_canEdit(part) && m?.end != null)
        CadMenuItem(
          l.sheetShowWhole,
          () => _edit(part, (m) => m.rollBack(null)),
          icon: Icons.unfold_more,
        ),
      if (edit != null &&
          _canEdit(part) &&
          node.run.isNotEmpty &&
          node.run.every(
            (s) => switch (s.shape) {
              FlangeShape(:final flange) => flange.line == null,
              _ => false,
            },
          ))
        CadMenuItem(
          l.sheetAddEdge,
          () => edit(part.path, node.run.first.id, SheetTool.addEdge),
          leading: const CadIcon(CadGlyph.addEdge),
        ),
      if (edit != null && _canEdit(part) && design?.source != null)
        CadMenuItem(
          l.historyEditPart,
          () => edit(part.path, node.run.firstOrNull?.id),
          icon: Icons.view_in_ar,
        ),
      if (node.isPart) ...[
        if (_canEdit(part))
          CadMenuItem(
            l.sheetRename,
            () => _rename(node),
            icon: Icons.edit_outlined,
          ),
        if (top) ...[
          CadMenuItem(
            _isHidden(part) ? l.historyShow : l.historyHide,
            () => _show(part, _isHidden(part)),
            icon: _isHidden(part)
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          if (c.editable)
            CadMenuItem(
              l.sheetDeleteForm,
              () => _erase(part),
              icon: Icons.delete_outline,
            ),
        ],
      ],
    ];
  }

  // --- rows ---

  static String _stepKey(_Part p, List<SheetStep> run, bool inside) =>
      '${p.key}:${inside ? 'in' : ''}${run.first.id}';

  _Node _partNode(_Part p) {
    final l = appL10n(context);
    final source = _sourceOf(p.block);
    // Those of other programs can have names nobody gave them.
    final given = p.block.fromXref
        ? nameOfPart(p.block)?.split('|').last
        : nameOfPart(p.block);
    final name = given ?? '${l.sheetPart} ${_state.parts.indexOf(p) + 1}';
    return _Node(
      p.key,
      p.number > 1 && given != null ? '$name (${p.number})' : name,
      part: p,
      icon: p.block.isXref
          ? Icons.link
          : p.parts.isNotEmpty
          ? Icons.account_tree_outlined
          : source?.kind == PartSource.solidsKind
          ? Icons.view_in_ar
          : Icons.layers_outlined,
      dim: _isHidden(p),
      children: () => p.parts.isNotEmpty
          ? [for (final inner in p.parts) _partNode(inner)]
          : _nodesOf(p),
    );
  }

  List<_Node> _nodesOf(_Part p) {
    final design = p.design(c.drawing);
    if (design.sheet case final m?) return _sheetNodes(p, m);
    if (design.solids case final m?) {
      return [
        for (final (i, s) in m.solids.indexed) ..._solidNodes(p, m, i, s),
      ];
    }
    final number = _number;
    return [
      for (final (i, f) in design.features.indexed)
        _Node(
          '${p.key}:$i',
          SheetStepLook.plain(f.name),
          part: p,
          icon: Icons.extension_outlined,
          locked: true,
          children: f.sizes.isEmpty
              ? null
              : () => [
                  for (final (j, s) in f.sizes.indexed)
                    _Node(
                      '${p.key}:$i:$j',
                      s.name,
                      part: p,
                      detail: _given(number, s.value, s.expression),
                    ),
                ],
        ),
    ];
  }

  NumberFormat get _number => NumberFormat.decimalPatternDigits(
    locale: appL10n(context).localeName,
    decimalDigits: c.drawing.units == CadUnits.inches ? 4 : 2,
  );

  /// A size from another program, with its formula if that isn't just the
  /// number.
  static String _given(NumberFormat number, double value, String? formula) =>
      formula == null || formula.isEmpty || double.tryParse(formula) != null
      ? number.format(value)
      : '${number.format(value)} ($formula)';

  List<_Node> _sheetNodes(_Part p, SheetMetalModel m) {
    final steps = m.history.steps;
    return [
      for (var i = 0; i < steps.length;)
        () {
          final run = m.history.run(steps[i].id);
          i += run.length;
          return _stepNode(p, m, run);
        }(),
    ];
  }

  _Node _stepNode(
    _Part p,
    SheetMetalModel m,
    List<SheetStep> run, {
    bool inside = false,
  }) {
    final l = appL10n(context);
    final step = run.first;
    final all = run.length > 1;
    final key = _stepKey(p, run, inside);
    final name = sheetStepName(l, m, step, inside: inside);
    final end = m.end;
    final other = step.shape is OtherShape;
    return _Node(
      key,
      all ? '$name ×${run.length}' : name,
      part: p,
      icon: SheetStepLook.icon(step.shape),
      detail: all ? null : SheetStepLook.sizes(context, m, step.shape),
      problem: run.map((s) => m.problems[s.id]).nonNulls.firstOrNull,
      run: run,
      inside: inside,
      dim: !run.any(m.contains) && !other,
      struck: run.every((s) => s.suppressed),
      locked: other,
      last: end != null && m.history.steps[end - 1].id == run.last.id,
      children: () {
        final sketch = all ? null : sketchSizes(l, m, step);
        final options = run.every((s) => s.shape is FlangeShape)
            ? flangeOptions(l, m, run)
            : const <FlangeOption>[];
        final sizes = [
          ...sheetSizes(l, m, run),
          if (SheetMetalModel.solidOf(step.shape) case final solid? when !all)
            ..._solidSizes<SheetMetalModel>(
              solid,
              (m, name, v) {
                m.step = m.history.step(step.id);
                m.updateSolid(solid.withNumber(name, v));
              },
              formulas: step.formulas,
              calculate: (m, name, typed) {
                m.step = m.history.step(step.id);
                m.setFormula(name, typed);
              },
            ),
        ];
        void edit(void Function(SheetMetalModel) change) => _edit(p, change);
        return [
          if (sketch != null)
            _Node(
              '$key:sketch',
              l.sketch,
              part: p,
              icon: Icons.draw_outlined,
              children: sketch.isEmpty
                  ? null
                  : () => _sizeNodes(p, '$key:sketch', sketch, edit),
            ),
          ..._sizeNodes(p, key, sizes, edit),
          for (final o in options)
            if (o.main) _optionNode(p, '$key:', o, edit),
          if (options.isNotEmpty)
            _Node(
              '$key:options',
              l.sheetEdgeOptions,
              part: p,
              icon: Icons.tune,
              children: () => [
                for (final o in options)
                  if (!o.main) _optionNode(p, '$key:options:', o, edit),
              ],
            ),
          // What the program that made it called the rest.
          for (final (i, s) in step.sizes.indexed)
            if (sizes.isEmpty && options.isEmpty)
              _Node(
                '$key:given$i',
                s.name,
                part: p,
                detail: _given(_number, s.value, s.expression),
              ),
          if (all)
            for (final s in run) _stepNode(p, m, [s], inside: true),
        ];
      },
    );
  }

  _Node _optionNode(
    _Part p,
    String under,
    FlangeOption o,
    void Function(void Function(SheetMetalModel)) edit,
  ) => switch (o) {
    FlangeNumber(:final size, :final name) => _sizeNode(
      p,
      '$under$name',
      size,
      edit,
    ),
    FlangeChoice(:final choices, :final chosen, :final set) => _Node(
      '$under${o.label}',
      o.label,
      part: p,
      choice: o,
      detail: chosen == null ? appL10n(context).varies : choices[chosen],
      pick: _canEdit(p) ? (i) => edit((m) => set(m, i)) : null,
    ),
    FlangeToggle(:final value, :final set) => _Node(
      '$under${o.label}',
      o.label,
      part: p,
      on: value,
      turn: _canEdit(p) ? (v) => edit((m) => set(m, v)) : null,
    ),
  };

  List<_Node> _sizeNodes<M>(
    _Part p,
    String under,
    List<PartSize<M>> sizes,
    void Function(void Function(M)) edit,
  ) => [
    for (final (i, s) in sizes.indexed) _sizeNode(p, '$under:size$i', s, edit),
  ];

  _Node _sizeNode<M>(
    _Part p,
    String key,
    PartSize<M> s,
    void Function(void Function(M)) edit,
  ) => _Node(
    key,
    s.label,
    part: p,
    value: s.value,
    set: _canEdit(p) ? (v) => edit((m) => s.set(m, v)) : null,
    formula: s.formula,
    calculate: switch (s.setFormula) {
      final calculate? when _canEdit(p) => (typed) => edit(
        (m) => calculate(m, typed),
      ),
      _ => null,
    },
  );

  /// What can be changed about [s], as on the page of solids.
  List<PartSize<M>> _solidSizes<M>(
    SolidFeature s,
    void Function(M, String name, double v) set, {
    required Map<String, String> formulas,
    required void Function(M, String name, String typed) calculate,
    bool Function(String name)? only,
  }) {
    final out = <PartSize<M>>[];
    solidFields(context, s, (label, name, value) {
      if (only != null && !only(name)) return const SizedBox.shrink();
      out.add(
        PartSize(
          label,
          value,
          (m, v) => set(m, name, v),
          formula: formulas[name],
          setFormula: (m, typed) => calculate(m, name, typed),
        ),
      );
      return const SizedBox.shrink();
    });
    return out;
  }

  /// The steps of solid number [i], and then where the whole of it is.
  List<_Node> _solidNodes(_Part p, SolidModel m, int i, SolidFeature solid) {
    final l = appL10n(context);
    final history = solid.history;
    final end = m.rolled?.$1 == i ? m.rolled!.$2 : null;
    // One solid after another, so that each has a number of its own.
    final before = [for (final s in m.solids.take(i)) s.history.length]
        .fold(0, (a, b) => a + b);
    final several = history.length > 1;
    return [
      for (final (n, step) in history.indexed)
        _Node(
          '${p.key}:$i-$n',
          step.name.isNotEmpty
              ? step.name
              : '${_stepName(context, step)} ${before + n + 1}',
          part: p,
          icon: switch (step.combined) {
            SolidKind.union => Icons.add_circle_outline,
            SolidKind.subtraction => Icons.remove_circle_outline,
            SolidKind.intersection => Icons.join_inner,
            _ when _isBlend(step) =>
              step.feature.kind == SolidKind.shell
                  ? Icons.check_box_outline_blank
                  : Icons.rounded_corner,
            _ => Icons.view_in_ar,
          },
          detail: switch (step.combined) {
            final how? => solidKindName(context, how),
            null when step.feature.kind == SolidKind.thread =>
              step.feature.threadSize(unitsPerMm(m.units))?.name,
            null => null,
          },
          problem: step.problem,
          solid: _SolidStep(i, n, step),
          struck: step.suppressed,
          dim: end != null && n >= end || step.feature.isOut,
          last: end == n + 1,
          children: () => _featureNodes(
            p,
            '${p.key}:$i-$n',
            step.feature,
            [i, ...step.path],
            // One that blends has all before it in it, which are steps too,
            // and is where those are.
            alone: !_isBlend(step),
          ),
        ),
      if (several)
        _Node(
          '${p.key}:$i-place',
          l.propPosition,
          part: p,
          icon: Icons.open_with,
          children: () => _solidSizeNodes(p, '${p.key}:$i-place', solid, [
            i,
          ], only: _isPlace),
        ),
    ];
  }

  /// Whether [s] rounds or cuts edges of what came before, or hollows it out.
  static bool _isBlend(SolidStep s) =>
      s.combined == null && s.feature.kind.isBlend;

  /// What a step is under the blends it has of its own.
  static SolidKind _ownKind(SolidStep s) {
    var f = s.feature;
    if (_isBlend(s)) return f.kind;
    while (f.kind.isBlend) {
      f = f.parts.single;
    }
    return f.kind;
  }

  static String _stepName(BuildContext context, SolidStep s) => s.feature.pulled
      ? solidOwnName(context, s.feature)
      : solidKindName(context, _ownKind(s));

  static bool _isPlace(String name) =>
      const {'x', 'y', 'z'}.contains(name) || name.startsWith('rotation');

  List<_Node> _solidSizeNodes(
    _Part p,
    String key,
    SolidFeature s,
    List<int> path, {
    bool Function(String name)? only,
  }) => _sizeNodes(
    p,
    key,
    _solidSizes<SolidModel>(
      s,
      (m, name, v) => m.update((s) => s.withNumber(name, v)),
      formulas: s.formulas,
      calculate: (m, name, typed) => m.setFormula(name, typed),
      only: only,
    ),
    (change) => _editSolid(p, path, change),
  );

  /// The sketch and the sizes of [s], and when it is [alone] also its place
  /// and what it is made of.
  List<_Node> _featureNodes(
    _Part p,
    String key,
    SolidFeature s,
    List<int> path, {
    bool alone = true,
  }) {
    final l = appL10n(context);
    final sketch = solidSketchSizes<SolidModel>(
      l,
      s,
      names: (m) => m.parameters,
      apply: (m, drawn, names) => m.applySketch(path, drawn, parameters: names),
    );
    return [
      if (sketch != null)
        _Node(
          '$key:sketch',
          l.sketch,
          part: p,
          icon: Icons.draw_outlined,
          children: sketch.isEmpty
              ? null
              : () => _sizeNodes(
                  p,
                  '$key:sketch',
                  sketch,
                  (change) => _editSolid(p, path, change),
                ),
        ),
      ..._solidSizeNodes(
        p,
        key,
        s,
        path,
        only: alone ? null : (name) => !_isPlace(name),
      ),
      if (alone)
        for (final (i, part) in s.parts.indexed)
          _Node(
            '$key:part$i',
            part.name.isNotEmpty
                ? part.name
                : '${solidOwnName(context, part)} ${i + 1}',
            part: p,
            icon: Icons.view_in_ar,
            children: () => _featureNodes(p, '$key:part$i', part, [...path, i]),
          ),
    ];
  }

  /// The rows to show, each with how deep it is.
  List<(_Node, int)> _rows() {
    final words = _state.filter.text.trim().toLowerCase();
    final out = <(_Node, int)>[];
    final clock = Stopwatch()..start();
    var unread = false;

    void visit(_Node n, int depth) {
      out.add((n, depth));
      if (_state.open.contains(n.key)) {
        for (final child in n.children?.call() ?? const <_Node>[]) {
          visit(child, depth + 1);
        }
      }
    }

    /// Whether [n] or anything under it is found, which adds it.
    bool find(_Node n, int depth) {
      final at = out.length;
      final self = n.label.toLowerCase().contains(words);
      out.add((n, depth));
      var found = false;
      // Reading how another program's parts were made can take a while, so
      // that goes on in the next frames.
      if (n.isPart && n.part.parts.isEmpty && !n.part.isRead) {
        if (clock.elapsedMilliseconds > 12) {
          unread = true;
          if (!self) out.removeLast();
          return self;
        }
      }
      for (final child in n.children?.call() ?? const <_Node>[]) {
        found = find(child, depth + 1) || found;
      }
      if (found) return true;
      out.length = at;
      if (self) visit(n, depth);
      return self;
    }

    for (final p in _state.parts) {
      words.isEmpty ? visit(_partNode(p), 0) : find(_partNode(p), 0);
    }
    if (unread) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    return out;
  }

  static double _heightOf(_Node n, CadDensity sizes) =>
      !n.hasField ? sizes.row : math.max(sizes.row, sizes.field);

  @override
  Widget build(BuildContext context) {
    _state.read(c);
    _renderedParts = _state.parts;
    final l = appL10n(context);
    final cad = cadL10n(context);
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    final filter = _state.filter;
    final rows = _rows();
    // A row that goes says nothing about the mouse.
    if (_over != null && !rows.any((r) => r.$1.key == _over)) _point(null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.all(sizes.gap),
          child: TextField(
            controller: filter,
            decoration: InputDecoration(
              isDense: true,
              hintText: l.historyFilterHint,
              prefixIcon: Icon(Icons.search, size: sizes.icon),
              suffixIcon: filter.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: cad.clear,
                      icon: Icon(Icons.close, size: sizes.icon),
                      onPressed: filter.clear,
                    ),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        if (_problem case final why?)
          Material(
            color: theme.colorScheme.errorContainer,
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(sizes.gap),
                    child: Text(
                      l.sheetCantMake(why),
                      style: TextStyle(
                        fontSize: sizes.smallText,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l.dismiss,
                  icon: Icon(Icons.close, size: sizes.icon),
                  onPressed: () => setState(() => _problem = null),
                ),
              ],
            ),
          ),
        Expanded(
          child: CadContextMenu(
            key: _menu,
            child: rows.isEmpty
                ? Padding(
                    padding: EdgeInsets.all(sizes.padding),
                    child: Text(
                      _state.parts.isEmpty ? l.historyNone : l.historyNoMatch,
                      style: theme.textTheme.bodySmall,
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    itemCount: rows.length,
                    itemExtentBuilder: (i, _) =>
                        i < rows.length ? _heightOf(rows[i].$1, sizes) : null,
                    itemBuilder: (context, i) =>
                        _row(context, rows[i].$1, rows[i].$2),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, _Node node, int depth) {
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    final colors = theme.colorScheme;
    final open = _state.open.contains(node.key);
    final set = node.set;
    final material = MaterialLocalizations.of(context);
    final small = TextStyle(
      fontSize: sizes.smallText,
      color: colors.onSurfaceVariant,
    );
    void toggle() => setState(
      () => open ? _state.open.remove(node.key) : _state.open.add(node.key),
    );

    final canRename = node.isPart && _canEdit(node.part);
    final row = Padding(
      padding: EdgeInsetsDirectional.only(
        start: depth * sizes.icon * 0.75,
        end: sizes.gap,
      ),
      child: Row(
        children: [
          SizedBox(
            width: sizes.icon + 2,
            child: node.children == null
                ? null
                : Semantics(
                    button: true,
                    label: open
                        ? material.expandedIconTapHint
                        : material.collapsedIconTapHint,
                    child: GestureDetector(
                      key: ValueKey('open ${node.key}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: toggle,
                      child: SizedBox.expand(
                        child: Icon(
                          open
                              ? Icons.expand_more
                              : Directionality.of(context) == TextDirection.rtl
                              ? Icons.chevron_left
                              : Icons.chevron_right,
                          size: sizes.icon,
                        ),
                      ),
                    ),
                  ),
          ),
          if (node.problem case final why?)
            Tooltip(
              message: why,
              child: Icon(
                Icons.error_outline,
                size: sizes.icon,
                color: colors.error,
              ),
            )
          else if (node.icon case final icon?)
            Icon(
              icon,
              size: sizes.icon,
              color: node.dim ? theme.disabledColor : colors.onSurfaceVariant,
            ),
          SizedBox(width: sizes.gap),
          Expanded(
            child: CutText(
              node.label,
              style: TextStyle(
                fontSize: sizes.text,
                color: node.dim ? theme.disabledColor : null,
                decoration: node.struck ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          if (set != null)
            SizedBox(
              width: sizes.dense ? 72 : 96,
              child: NumberField(
                key: ValueKey(node.key),
                label: node.label,
                value: node.value,
                onSubmit: set,
                formula: node.formula,
                onFormula: node.calculate,
              ),
            )
          else if (node.pick case final pick?)
            SizedBox(
              width: sizes.dense ? 124 : 160,
              child: FilterDropdown<int>(
                key: ValueKey(node.key),
                value: node.choice!.chosen,
                hint: appL10n(context).varies,
                choices: [
                  for (final (i, text) in node.choice!.choices.indexed)
                    DropdownChoice(i, text),
                ],
                onChanged: pick,
              ),
            )
          else if (node.turn case final turn?)
            SizedBox(
              width: sizes.dense ? 124 : 160,
              child: OnOff(value: node.on!, onChanged: turn),
            )
          else if (node.detail ??
                  (node.value == null ? null : _number.format(node.value))
              case final text?)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: sizes.text * 10),
              child: CutText(text, style: small),
            ),
          if (node.locked)
            Tooltip(
              message: appL10n(context).sheetOtherStep,
              child: Icon(Icons.lock_outline, size: sizes.icon * 0.75),
            ),
          if (canRename)
            CadWhenChanged<bool>(
              listenable: _state.chosenNotifier,
              value: () => _state.chosen == node.key,
              builder: (context, chosen) => chosen
                  ? IconButton(
                      tooltip: appL10n(context).sheetRename,
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints.tightFor(
                        width: sizes.row,
                        height: sizes.row,
                      ),
                      icon: Icon(Icons.edit_outlined, size: sizes.icon),
                      onPressed: () => _rename(node),
                    )
                  : const SizedBox.shrink(),
            ),
          if (node.isPart && node.part.path.length == 1)
            IconButton(
              tooltip: _isHidden(node.part)
                  ? appL10n(context).historyShow
                  : appL10n(context).historyHide,
              padding: EdgeInsets.zero,
              constraints: BoxConstraints.tightFor(
                width: sizes.row,
                height: sizes.row,
              ),
              icon: Icon(
                _isHidden(node.part)
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: sizes.icon,
              ),
              onPressed: () {
                final part = _livePart(node);
                _show(part, _isHidden(part));
              },
            ),
        ],
      ),
    );

    void menu(Offset at) {
      _choose(node);
      final live = node.isPart ? _partNode(_livePart(node)) : node;
      final items = _items(live);
      if (items.lastOrNull is CadMenuDivider) items.removeLast();
      _menu.currentState?.open(at, items);
    }

    final clickable = InkWell(
      canRequestFocus: false,
      // Not onDoubleTap, which would hold back every click on the row to see
      // if another comes.
      onTap: set != null
          ? null
          : () {
              final again = _clicked == node.key;
              _clicked = again ? null : node.key;
              _forget?.cancel();
              _forget = Timer(kDoubleTapTimeout, () => _clicked = null);
              if (again && node.isPart && node.children != null) {
                toggle();
              } else {
                _choose(node);
              }
            },
      onSecondaryTapUp: (d) => menu(d.globalPosition),
      onLongPress: sizes.dense
          ? null
          : () => menu(
              (context.findRenderObject()! as RenderBox).localToGlobal(
                Offset.zero,
              ),
            ),
      child: row,
    );

    Widget line(bool over) => CadWhenChanged<bool>(
      listenable: _state.chosenNotifier,
      value: () => _state.chosen == node.key,
      builder: (context, chosen) => DecoratedBox(
        decoration: BoxDecoration(
          color: chosen ? colors.secondaryContainer : null,
          border: over || node.last
              ? Border(bottom: BorderSide(color: colors.primary, width: 2))
              : null,
        ),
        position: DecorationPosition.background,
        child: clickable,
      ),
    );

    final movable =
        _canEdit(node.part) &&
        sizes.dense &&
        switch (node.solid) {
          final at? => at.index > 0,
          null =>
            node.run.isNotEmpty && !node.inside && node.run.first.on != null,
        };
    final target = DragTarget<_Node>(
      onWillAcceptWithDetails: (d) => _canMove(d.data, node),
      onAcceptWithDetails: (d) => _move(d.data, node),
      builder: (context, over, _) => line(over.isNotEmpty),
    );
    final shown = !movable
        ? target
        : Draggable<_Node>(
            data: node,
            axis: Axis.vertical,
            feedback: Material(
              elevation: 2,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: sizes.padding),
                child: Text(node.label, style: TextStyle(fontSize: sizes.text)),
              ),
            ),
            child: target,
          );
    return MouseRegion(
      // Another row in its place is one the mouse has yet to enter.
      key: ValueKey('row ${node.key}'),
      onEnter: (_) => _point(node.key),
      onExit: (_) {
        if (_over == node.key) _point(null);
      },
      child: shown,
    );
  }
}
