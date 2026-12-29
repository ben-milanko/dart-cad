import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'notices.dart';
import 'part_widgets.dart';
import 'solid_files.dart';
import 'solid_model.dart';
import 'solid_sketches.dart';
import 'solids_panel.dart';
import 'workshop_drawing.dart';

/// Makes solids from basic shapes and from a drawing's outlines: the 3D
/// view beside their sizes and places.
class SolidsPage extends StatefulWidget {
  const SolidsPage({
    super.key,
    required this.model,
    required this.name,
    required this.onOpen,
    required this.onDraw,
    this.onSave,
    this.sketch,
  });

  final SolidModel model;

  /// Suggested file name, without an extension.
  final String name;

  /// Shows other solids instead, read from a file.
  final ValueChanged<SolidModel> onOpen;

  /// Puts a workshop drawing of the solids on a new layout.
  final void Function(WorkshopPart, WorkshopOptions) onDraw;

  /// What was selected in the drawing, if it can be extruded.
  final SolidSketch? sketch;

  /// Saves the drawing with the part in it, and tells what went wrong. Null
  /// for a drawing that can't keep parts.
  final Future<String?> Function()? onSave;

  @override
  State<SolidsPage> createState() => _SolidsPageState();
}

class _SolidsPageState extends State<SolidsPage> {
  late SolidModel _m = widget.model;
  late CadPartController _view = CadPartController(_m.mesh);
  List<SolidFeature>? _shown;

  /// Number of the solid shown as selected.
  int? _shownSelected;

  /// The flat face of the selected solid that was clicked last, which can be
  /// sketched on.
  int? _face;

  /// The solid whose edges can be picked.
  SolidFeature? _edgesOf;

  EdgePicks get _picks => (changes: _view, picked: () => _view.picked);

  /// A file problem, as opposed to the model's own refusals.
  String? _problem;

  AppLocalizations get _l => appL10n(context);

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    _shown = _m.shown;
    _colour();
    _edgesOf = null;
    _offerEdges();
    _m.addListener(_changed);
  }

  void _detach() {
    _m.removeListener(_changed);
    _view.dispose();
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  void _changed() {
    if (!identical(_m.shown, _shown) ||
        _m.selected?.length != 1 ||
        _m.selected!.single != _shownSelected) {
      _face = null;
    }
    if (!identical(_m.shown, _shown)) {
      final more = _m.shown.length > _shown!.length;
      _shown = _m.shown;
      _view.show(_m.mesh);
      _colour();
      // A new one may be out of view.
      if (more) _view.fit();
    } else if (_m.selected?.first != _shownSelected) {
      _colour();
    }
    _offerEdges();
    setState(() {});
  }

  /// Lets the edges of the selected solid be picked. The picked ones stay
  /// until it changes.
  void _offerEdges() {
    final edges = _m.edges;
    final on = edges.isEmpty ? null : _m.shown[_m.selected!.single];
    if (identical(on, _edgesOf)) return;
    _edgesOf = on;
    _view.lines = [for (final e in edges) _m.lineOf(e)];
  }

  /// Shows the selected solid in another colour.
  void _colour() {
    final on = _shownSelected = _m.selected?.first;
    final face = _face;
    if (on == null) {
      _view.faceColor = null;
      return;
    }
    final m = _m;
    final first = m.shown.take(on).fold(0, (n, s) => n + m.meshOf(s).faceCount);
    final end = first + m.meshOf(m.shown[on]).faceCount;
    _view.faceColor = (f) => f < first || f >= end
        ? null
        : f - first == face
        ? 0x64b5f6
        : 0xffb74d;
  }

  void _tapped(Offset at) {
    final face = _view.faceAt(at);
    final solid = face == null ? null : _m.solidAt(face);
    if (_m.pending == null) {
      _m.selected = solid == null ? null : [solid];
      if (solid == null) return;
      final first = _m.shown
          .take(solid)
          .fold(0, (n, s) => n + _m.meshOf(s).faceCount);
      final own = face! - first;
      setState(
        () => _face = _m.shown[solid].sketchOn(own) == null ? null : own,
      );
      _colour();
    } else if (solid == null) {
      _m.pending = null;
    } else {
      _m.combineWith(solid);
    }
  }

  Future<void> _export(SolidFile file) async {
    final saving = _m.solids;
    setState(() => _problem = null);
    try {
      final name = await exportSolids(context, _m, file, name: widget.name);
      if (name == null) return;
      if (file == SolidFile.own) _m.markSaved(saving);
      if (!mounted) return;
      notify(context, _l.saved(name), kind: NoticeKind.done);
    } catch (e) {
      if (mounted) {
        setState(() => _problem = _l.couldNotSave(widget.name, '$e'));
      }
    }
  }

  Future<void> _open() async {
    if (_m.dirty && !await askDiscard(context) || !mounted) return;
    setState(() => _problem = null);
    try {
      final next = await pickSolids(context);
      if (next == null || !mounted) return;
      _detach();
      setState(() {
        _m = next;
        _view = CadPartController(_m.mesh);
        _attach();
      });
      widget.onOpen(next);
    } on SolidFileException catch (e) {
      if (mounted) setState(() => _problem = e.message);
    }
  }

  Future<void> _draw() async {
    final options = await askWorkshopDrawing(
      context,
      name: widget.name,
      material: _m.source.material,
    );
    if (options == null || !mounted) return;
    widget.onDraw(
      WorkshopPart(
        _m.mesh,
        _m.units,
        rounds: _m.source.rounds,
        threads: _m.source.copyWith(frame: Frame3.world).threads,
      ),
      options,
    );
    Navigator.pop(context);
  }

  Future<void> _saveDrawing() async {
    final save = widget.onSave;
    if (save == null) return _export(SolidFile.own);
    setState(() => _problem = null);
    final problem = await save();
    if (mounted) setState(() => _problem = problem);
  }

  @override
  Widget build(BuildContext context) {
    final l = _l;
    final error = _m.error;
    return PartScaffold(
      title: l.solids,
      view: _view,
      message: _problem ?? (error == null ? null : l.sheetCantMake(error)),
      onUndo: _m.canUndo ? _m.undo : null,
      onRedo: _m.canRedo ? _m.redo : null,
      keeps: widget.onSave != null,
      onSave: _saveDrawing,
      onOpen: _open,
      onTap: _tapped,
      contextItems: (at) {
        final face = _view.faceAt(at);
        final solid = face == null ? null : _m.solidAt(face);
        // Edges picked on it stay picked.
        if (_m.selected?.firstOrNull != solid || _m.pending != null) {
          _m.selected = solid == null ? null : [solid];
        }
        return solidContextItems(context, _m, _picks);
      },
      menu: solidFileItems(
        context,
        _m,
        onOpen: _open,
        onExport: _export,
        onDraw: _draw,
        openKey: LogicalKeyboardKey.keyO,
        // With a drawing to keep it in, the keys save that.
        saveKey: widget.onSave == null ? LogicalKeyboardKey.keyS : null,
      ),
      panel: SolidsPanel(
        _m,
        edges: _picks,
        sketch: widget.sketch,
        onNewSketch: () => sketchSolid(context, _m),
        onEditSketch: () => editSolidSketch(context, _m),
        onSketchOnFace: _face == null
            ? null
            : (cut) => sketchOnSolid(context, _m, _face!, cut: cut),
      ),
    );
  }
}
