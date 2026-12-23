import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart';

import 'view_dimensions.dart';

/// What a view was drawn from: what tells its parts, where they are and what
/// they look like, and the layers that didn't show then.
class _Drawn {
  _Drawn(this.parts, this.hidden);

  final List<Object> parts;
  final Set<String> hidden;
}

/// Keeps the 2D views of a drawing as the parts in its model are. After each
/// step the views that show something else are drawn again: at once when that
/// is quick, else in the background. What is drawn is no part of the step,
/// because it follows from the model, also after undo. What is on a view is.
///
/// Turning layers off to see something else leaves views as they are.
///
/// Views that another program drew are kept too, once it is clear that they
/// come out the same when they are drawn here.
class ViewKeeper {
  ViewKeeper._(this._session, this._follow) {
    for (final (block, _) in _views) {
      _drawn[block] = _stateOf(block, hiddenLayers(_drawing));
    }
    _session
      ..companion = _along
      ..settle = _settle;
    if (_drawing.blocks.values.any((b) => b.readView != null)) {
      _matching = _match();
    }
  }

  /// The one of [session], for all views of the drawing. [follow] finds
  /// points of a part again.
  factory ViewKeeper.of(CadEditSession session, CadPointFollower follow) =>
      _all[session] ??= ViewKeeper._(session, follow);

  static final _all = Expando<ViewKeeper>();

  final CadEditSession _session;
  final CadPointFollower _follow;

  CadDrawing get _drawing => _session.drawing;

  /// How many triangles are drawn at once, without anyone noticing.
  @visibleForTesting
  static int quick = 2000;

  static final _drawn = Expando<_Drawn>();

  List<(CadBlock, ModelView)> get _views => [
    for (final b in _drawing.blocks.values)
      if (b.source != null)
        if (ViewInPlace.modelOf(b) case final v?) (b, v),
  ];

  // What is in the model, for as long as one question lasts.

  final _partBlocks = <String, (bool, List<CadBlock>)>{};

  /// Whether the block called [name] shows a 3D part, and all blocks that go
  /// into it.
  (bool, List<CadBlock>) _look(String name) {
    final key = name.toUpperCase();
    if (_partBlocks[key] case final known?) return known;
    _partBlocks[key] = (false, const []); // Also ends one that holds itself.
    final b = _drawing.block(name);
    if (b == null || ViewInPlace.modelOf(b) != null) return (false, const []);
    final inner = [
      for (final e in b.entities)
        if (e is CadInsert) _look(e.block),
    ];
    return _partBlocks[key] = (
      b.hasSurfaces ||
          b.entities.any((e) => e is CadFace) ||
          inner.any((i) => i.$1),
      [
        b,
        for (final (isPart, blocks) in inner)
          if (isPart) ...blocks,
      ],
    );
  }

  _Drawn _stateOf(CadBlock block, Set<String> hidden) =>
      _stateOfView(ViewInPlace.modelOf(block)!, hidden);

  _Drawn _stateOfView(ModelView view, Set<String> hidden) {
    final of = view.of(shownModel(_drawing, layers: hidden));
    final parts = <Object>[];
    for (final e in of ?? const <CadEntity>[]) {
      if (e is CadFace) parts.add(e);
      if (e is! CadInsert) continue;
      final (isPart, blocks) = _look(e.block);
      if (!isPart) continue;
      parts
        ..add((
          e.position,
          e.normal,
          e.scale,
          e.rotation,
          (e.rows, e.columns, e.rowSpacing, e.columnSpacing),
        ))
        ..addAll(blocks);
    }
    return _Drawn(parts, hidden);
  }

  /// The views that show something else than there is now, less those whose
  /// parts are gone: they stay as they were.
  List<(CadBlock, ModelView, _Drawn)> _late() {
    _partBlocks.clear();
    final out = <(CadBlock, ModelView, _Drawn)>[];
    for (final (block, view) in _views) {
      final was = _drawn[block];
      final now = _stateOf(block, was?.hidden ?? hiddenLayers(_drawing));
      if (was == null) {
        _drawn[block] = now;
      } else if (now.parts.isNotEmpty && !listEquals(was.parts, now.parts)) {
        out.add((block, view, now));
      }
    }
    return out;
  }

  // What goes along with an edit.

  CadEditAlong _along(CadModelEdit Function() edit) {
    final views = _views;
    if (views.isEmpty &&
        _drawing.blocks.values.every((b) => b.readView == null)) {
      return (blocks: const [], replace: const {});
    }
    _partBlocks.clear();
    final change = edit();
    return (
      blocks: [
        for (final (block, view) in views)
          if (!change.blocks.containsKey(block.name.toUpperCase()))
            ?_showing(block, view, change),
      ],
      replace: followOnViews(
        _drawing,
        change,
        follow: _follow,
        isPart: (e) => _look(e.block).$1,
      ),
    );
  }

  /// [block] knowing where its parts are after [edit]: one is told from
  /// others of its kind by that. Null when they are where they were.
  CadBlock? _showing(CadBlock block, ModelView view, CadModelEdit edit) {
    var changed = false;
    final shows = <ViewedPart>[];
    for (final p in view.shows) {
      bool here(CadEntity e) => e is CadInsert && p.isAt(e);
      if (edit.replace.entries.where((e) => here(e.key)).firstOrNull?.value
          case final CadInsert now?) {
        final next = ViewedPart.of(now);
        shows.add(next);
        changed |= !p.isAt(now);
      } else if (edit.remove.any(here)) {
        changed = true;
      } else {
        shows.add(p);
      }
    }
    // Of nothing it would be of everything.
    if (!changed || shows.isEmpty) return null;
    final next = CadBlock(
      block.name,
      basePoint: block.basePoint,
      entities: block.entities,
      source: PartSource.decode(block.source)!
          .copyWith(data: view.copyWith(shows: shows).toJson())
          .encode(),
    );
    _drawn[next] = _drawn[block];
    return next;
  }

  // Views of other programs.

  Future<void>? _matching;

  /// Makes the views of other programs that come out the same here views of
  /// this app, which changes nothing that shows.
  Future<void> _match() async {
    try {
      // The drawing shows first.
      await Future<void>.delayed(Duration.zero);
      _partBlocks.clear();
      final hidden = hiddenLayers(_drawing);
      final all = <(CadBlock, ForeignView, _Drawn)>[];
      for (final block in _drawing.blocks.values) {
        if (block.readView == null) continue;
        if (ForeignView.of(block, _drawing) case final v?) {
          // They may have changed by the time it is known.
          all.add((
            block,
            v,
            _stateOfView(ModelView(look: v.look, shows: v.shows), hidden),
          ));
        }
      }
      if (all.isEmpty) return;
      final triangles = all.fold(0, (n, v) => n + v.$2.triangleCount);
      final views = [for (final (_, v, _) in all) v];
      final found = triangles <= quick
          ? _matches(views)
          : await compute(_matches, views);
      for (final (i, (block, _, was)) in all.indexed) {
        final view = found[i];
        if (view == null || !identical(_drawing.blocks[block.name], block)) {
          continue;
        }
        final next = CadBlock(
          block.name,
          entities: [
            for (final e in block.entities)
              transformEntity(
                e,
                CadMatrix.translation(-block.basePoint.x, -block.basePoint.y),
              ),
          ],
          source: view.source(_drawing.units).encode(),
        );
        _drawn[next] = was;
        _drawing.blocks[block.name] = next;
        // Its dashes had a linetype of the other program's.
        if (view.hidden) {
          final dashes = DrawingView.dashes(unitsPerMm(_drawing.units));
          final known = _drawing.linetypes.keys.map((n) => n.toUpperCase());
          if (!known.contains(dashes.name)) {
            _drawing.linetypes[dashes.name] = dashes;
          }
        }
      }
      _drawing.invalidateIndexes();
      if (_late().isNotEmpty) _working ??= _work();
    } on Object {
      // They stay the pictures they were.
    } finally {
      _matching = null;
    }
  }

  static List<ModelView?> _matches(List<ForeignView> views) => [
    for (final v in views) v.match(),
  ];

  // Drawing them again.

  bool _settle() {
    var any = false, more = false;
    for (final (block, view, now) in _late()) {
      final pieces = _piecesOf(view, now);
      if (pieces.fold(0, (n, p) => n + p.mesh.triangleCount) > quick) {
        more = true;
        continue;
      }
      _put(block, view.draw(pieces), now);
      any = true;
    }
    if (any) _drawing.invalidateIndexes();
    if (more) _working ??= _work();
    return any;
  }

  List<ModelPiece> _piecesOf(ModelView view, _Drawn now) => modelPieces(
    view.of(shownModel(_drawing, layers: now.hidden)) ?? const [],
    _drawing.block,
  );

  CadBlock _put(CadBlock block, List<CadEntity> entities, _Drawn now) {
    final next = CadBlock(
      block.name,
      basePoint: block.basePoint,
      entities: entities,
      source: block.source,
    );
    _drawn[next] = now;
    return _drawing.blocks[block.name] = next;
  }

  Future<void>? _working;

  /// Done when all views are as the model is. Wait for it before writing or
  /// plotting the drawing.
  Future<void> get done async {
    await _matching;
    await _working;
  }

  Future<void> _work() async {
    try {
      // Edits that follow at once, as when a command makes several, are drawn
      // together.
      await Future<void>.delayed(Duration.zero);
      while (true) {
        final behind = _late();
        if (behind.isEmpty) return;
        final (block, view, now) = behind.first;
        List<CadEntity> entities;
        try {
          entities = await compute(_draw, (view, _piecesOf(view, now)));
        } on Object {
          // What it shows will have to do, until the parts change again.
          entities = block.entities;
        }
        // One that an edit has put in its place meanwhile is drawn itself.
        if (identical(_drawing.blocks[block.name], block)) {
          _session.refresh([_put(block, entities, now)]);
        }
      }
    } finally {
      _working = null;
    }
  }

  static List<CadEntity> _draw((ModelView, List<ModelPiece>) of) =>
      of.$1.draw(of.$2);
}
