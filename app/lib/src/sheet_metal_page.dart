import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'export_file.dart';
import 'lasercut.dart';
import 'notices.dart';
import 'part_widgets.dart';
import 'sheet_context_menu.dart';
import 'sheet_metal_model.dart';
import 'sheet_metal_panel.dart';
import 'sheet_part_dialogs.dart';
import 'sheet_tool_actions.dart';
import 'sheet_toolbar.dart';
import 'workshop_drawing.dart';

/// Extension of a saved sheet metal part.
const partExtension = 'dcpart';

/// Folds a plate into a part: the 3D view beside its dimensions, flanges
/// and flat pattern.
class SheetMetalPage extends StatefulWidget {
  const SheetMetalPage({
    super.key,
    required this.model,
    required this.name,
    required this.onOpen,
    required this.onPlace,
    required this.onDraw,
    this.onSave,
    this.tool,
  });

  final SheetMetalModel model;

  /// Suggested file name, without an extension.
  final String name;

  /// Shows another part instead, read from a file.
  final ValueChanged<SheetMetalModel> onOpen;

  /// Puts a flat pattern into the drawing.
  final ValueChanged<FlatPattern> onPlace;

  /// Puts a workshop drawing of the part on a new layout.
  final void Function(WorkshopPart, WorkshopOptions) onDraw;

  /// The tool to start with.
  final SheetTool? tool;

  /// Saves the drawing with the part in it, and tells what went wrong. Null
  /// for a drawing that can't keep parts.
  final Future<String?> Function()? onSave;

  @override
  State<SheetMetalPage> createState() => _SheetMetalPageState();
}

class _SheetMetalPageState extends State<SheetMetalPage> {
  late SheetMetalModel _m = widget.model;
  late CadPartController _view = CadPartController(
    _m.mesh(),
    edges: _m.edges(),
  );
  SheetMetalPart? _shownPart;

  /// A file problem, as opposed to the model's own refusals.
  String? _problem;

  AppLocalizations get _l => appL10n(context);

  @override
  void initState() {
    super.initState();
    _attach();
    if (widget.tool case final tool?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _use(tool);
      });
    }
  }

  void _attach() {
    _shownPart = _m.part;
    _m.addListener(_changed);
    _m.folding.addListener(_folded);
    _view.addListener(_picked);
    _highlight();
  }

  void _detach() {
    _m.removeListener(_changed);
    _m.folding.removeListener(_folded);
    _view.dispose();
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  void _changed() {
    if (_m.part != _shownPart) {
      _shownPart = _m.part;
      _view.show(_m.mesh(), edges: _m.edges());
    }
    _highlight();
    setState(() {});
  }

  void _folded() {
    _view.show(
      _m.fold == 1 ? _m.mesh() : _m.foldingMesh.mesh(_m.fold),
      edges: _m.edges(),
    );
    _highlight();
  }

  void _highlight() => _view.highlight = _m.outlineOfStep();

  /// The tool that waits for a click on an edge.
  SheetTool? _tool;

  void _use(SheetTool tool) {
    if (tool.onEdge) {
      if (tool == SheetTool.addEdge) {
        if (!_m.canBendAlso()) return;
        // That is one of the flange that gets another.
        _view.selected = null;
      }
      if (_view.selected case final e?) {
        _useOn(tool, e);
      } else {
        setState(() => _tool = _tool == tool ? null : tool);
      }
      return;
    }
    setState(() => _tool = null);
    switch (tool) {
      case SheetTool.sketch:
        if (_m.canSketch()) _editSketch();
      case SheetTool.flat:
        _place();
      case SheetTool.drawing:
        _draw();
      case SheetTool.lasercut:
        _lasercut();
      case SheetTool.export:
        _askExport();
      default:
        _m.use(tool);
    }
  }

  void _useOn(SheetTool tool, SheetEdge e) {
    // Any number of edges can follow each other.
    if (tool != SheetTool.addEdge) _tool = null;
    _m.useOn(tool, e);
    _view.selected = null;
  }

  Future<void> _askExport() =>
      _export(() => askPartExport(context, _m, name: widget.name));

  SheetEdge? _lastPicked;

  /// Picking an edge of a flange selects the flange too.
  void _picked() {
    final e = _view.selected;
    if (e == _lastPicked) return;
    _lastPicked = e;
    if (_tool case final tool? when e != null) {
      _useOn(tool, e);
    } else if (e != null) {
      _m.selectAt(e);
    }
    setState(() {});
  }

  Future<void> _export(
    Future<String?> Function() save, {
    bool part = false,
  }) async {
    final saving = _m.history;
    setState(() => _problem = null);
    try {
      final name = await save();
      if (name == null) return;
      if (part) _m.markSaved(saving);
      if (!mounted) return;
      notify(context, _l.saved(name), kind: NoticeKind.done);
    } catch (e) {
      if (mounted) {
        setState(() => _problem = _l.couldNotSave(widget.name, '$e'));
      }
    }
  }

  Future<void> _savePart() => _export(
    () => exportFile(
      context,
      _m.encode(),
      name: '${widget.name}.$partExtension',
      label: _l.sheetPartFileType,
      mimeType: 'application/json',
    ),
    part: true,
  );

  Future<void> _lasercut() => _export(
    () => makeLasercut(context, parts: [_m.lasercutPart], drawing: widget.name),
  );

  Future<void> _exportStl() =>
      _export(() => exportPartStl(context, _m, name: widget.name));

  Future<void> _exportStep() =>
      _export(() => exportPartStep(context, _m, name: widget.name));

  Future<void> _openPart() async {
    if (_m.dirty && !await askDiscard(context) || !mounted) return;
    setState(() => _problem = null);
    XFile? file;
    try {
      file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: _l.sheetPartFileType,
            extensions: const [partExtension],
            uniformTypeIdentifiers: const ['public.data'],
          ),
        ],
      );
      if (file == null) return;
      final next = SheetMetalModel.decode(await file.readAsBytes());
      if (!mounted) return;
      _detach();
      setState(() {
        _m = next;
        _view = CadPartController(_m.mesh(), edges: _m.edges());
        _attach();
      });
      widget.onOpen(next);
    } catch (e) {
      if (mounted) {
        setState(
          () => _problem = _l.couldNotRead(
            file?.name ?? _l.sheetPartFileType,
            e is FormatException ? e.message : '$e',
          ),
        );
      }
    }
  }

  void _editSketch() => editSheetSketch(context, _m);

  void _place() {
    widget.onPlace(_m.flat);
    Navigator.pop(context);
  }

  Future<void> _draw() async {
    final options = await askWorkshopDrawing(
      context,
      name: widget.name,
      material: _m.source.material,
    );
    if (options == null || !mounted) return;
    widget.onDraw(_m.workshopPart, options);
    Navigator.pop(context);
  }

  Future<void> _saveDrawing() async {
    final save = widget.onSave;
    if (save == null) return _savePart();
    setState(() => _problem = null);
    final problem = await save();
    if (mounted) setState(() => _problem = problem);
  }

  List<Widget> _contextItems(Offset at) {
    // A tool that waited for an edge would take this one.
    if (_tool != null) setState(() => _tool = null);
    final edge = _view.edgeAt(at);
    _view.selected = edge;
    return sheetContextItems(context, _m, edge: edge, onTool: _use);
  }

  @override
  Widget build(BuildContext context) {
    final l = _l;
    final error = _m.error;
    return PartScaffold(
      title: l.sheetMetal,
      view: _view,
      message: _problem ?? (error == null ? null : l.sheetCantMake(error)),
      onUndo: _m.canUndo ? _m.undo : null,
      onRedo: _m.canRedo ? _m.redo : null,
      keeps: widget.onSave != null,
      onSave: _saveDrawing,
      onOpen: _openPart,
      contextItems: _contextItems,
      menu: [
        PartMenuItem(
          Icons.folder_open,
          l.sheetOpenPart,
          _openPart,
          shortcut: LogicalKeyboardKey.keyO,
        ),
        PartMenuItem(
          Icons.save_outlined,
          l.partSaveFile,
          _savePart,
          // With a drawing to keep it in, the keys save that.
          shortcut: widget.onSave == null ? LogicalKeyboardKey.keyS : null,
        ),
        const Divider(height: 1),
        PartMenuItem(Icons.architecture, l.workshopDrawingMenu, _draw),
        PartMenuItem(Icons.add_to_photos_outlined, l.sheetPlaceFlat, _place),
        PartMenuItem(Icons.content_cut, l.lasercutMenu, _lasercut),
        PartMenuItem(Icons.category_outlined, l.solidExportStep, _exportStep),
        PartMenuItem(Icons.view_in_ar, l.sheetExportStl, _exportStl),
      ],
      toolbar: SheetToolbar(
        tools: [
          for (final t in SheetTool.values)
            if (t != SheetTool.newPart) t,
        ],
        active: _tool,
        disabled: {
          if (_m.part.corners.every((c) => c.joint.style != CornerStyle.open))
            SheetTool.corners,
          if (_m.bendToStiffen == null) SheetTool.stiffener,
          if (_m.step.shape is! FlangeShape) SheetTool.addEdge,
        },
        onTool: _use,
      ),
      hint: _tool == null ? null : l.sheetClickEdge,
      footer: Row(
        children: [
          Text(l.sheetFlat),
          Expanded(child: FoldSlider(_m)),
          Text(l.sheetFolded),
        ],
      ),
      panel: SheetMetalPanel(
        _m,
        addingEdge: _tool == SheetTool.addEdge,
        onAddEdge: () => _use(SheetTool.addEdge),
        onSketch: _editSketch,
        onProfile: () => editSheetProfile(context, _m),
      ),
    );
  }
}
