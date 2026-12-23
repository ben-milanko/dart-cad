import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'export_file.dart';
import 'cad_icons.dart';
import 'part_widgets.dart';
import 'sketch_model.dart';
import 'sketch_page.dart';
import 'solid_model.dart';
import 'text_prompt.dart';
import 'workshop_drawing.dart';

/// Extension of a saved set of solids.
const solidsExtension = 'dcsolid';

CadGlyph _kindGlyph(SolidKind kind) => switch (kind) {
  SolidKind.box => CadGlyph.box,
  SolidKind.wedge => CadGlyph.wedge,
  SolidKind.cylinder => CadGlyph.cylinder,
  SolidKind.cone => CadGlyph.cone,
  SolidKind.sphere => CadGlyph.sphere,
  SolidKind.torus => CadGlyph.torus,
  SolidKind.extrusion => CadGlyph.extrude,
  SolidKind.revolution => CadGlyph.revolve,
  SolidKind.sweep => CadGlyph.sweep,
  SolidKind.loft => CadGlyph.loft,
  SolidKind.union => CadGlyph.union,
  SolidKind.subtraction => CadGlyph.subtract,
  SolidKind.intersection => CadGlyph.intersect,
  SolidKind.fillet => CadGlyph.filletEdge,
  SolidKind.chamfer => CadGlyph.chamferEdge,
};

/// What to call a solid of this [kind].
String solidKindName(BuildContext context, SolidKind kind) {
  final l = appL10n(context);
  return switch (kind) {
    SolidKind.box => l.solidBox,
    SolidKind.wedge => l.solidWedge,
    SolidKind.cylinder => l.solidCylinder,
    SolidKind.cone => l.solidCone,
    SolidKind.sphere => l.solidSphere,
    SolidKind.torus => l.solidTorus,
    SolidKind.extrusion => l.solidExtrusion,
    SolidKind.revolution => l.solidRevolution,
    SolidKind.sweep => cadL10n(context).commandSweep,
    SolidKind.loft => cadL10n(context).commandLoft,
    SolidKind.union => l.solidUnion,
    SolidKind.subtraction => l.solidSubtraction,
    SolidKind.intersection => l.solidIntersection,
    SolidKind.fillet => cadL10n(context).commandFillet,
    SolidKind.chamfer => cadL10n(context).commandChamfer,
  };
}

/// The sizes and the place of [s] to change, each made by [field] from its
/// name, its value and the solid with another value.
List<Widget> solidFields(
  BuildContext context,
  SolidFeature s,
  Widget Function(String, double, SolidFeature Function(double)) field,
) {
  final l = appL10n(context);
  const degree = math.pi / 180;
  final p = s.position, r = s.rotation;
  return [
    for (final size in SolidSize.values)
      if (s.sizes[size] case final v?
          when !(s.through && size == SolidSize.height))
        field(
          switch (size) {
            SolidSize.length => l.propLength,
            SolidSize.width => l.sheetWidth,
            SolidSize.height => l.propHeight,
            SolidSize.radius => l.propRadius,
            SolidSize.topRadius => l.solidTopRadius,
            SolidSize.tube => l.solidTubeRadius,
            SolidSize.angle => l.propAngle,
            SolidSize.distance => cadL10n(context).keywordDistance,
            SolidSize.taper => cadL10n(context).keywordTaper,
          },
          size.isAngle ? v / degree : v,
          (v) => s.copyWith(
            sizes: {...s.sizes, size: size.isAngle ? v * degree : v},
          ),
        ),
    // The first outline of a loft is at the bottom.
    for (final (i, section) in s.sections.indexed.skip(1))
      field(
        '${l.propHeight} ${i + 1}',
        section.height,
        (v) => s.copyWith(
          sections: [...s.sections]
            ..[i] = (outline: section.outline, height: v),
        ),
      ),
    // The face it is sketched on says where it is.
    if (s.face?.lost ?? true) ...[
      field('X', p.x, (v) => s.copyWith(position: CadVec3(v, p.y, p.z))),
      field('Y', p.y, (v) => s.copyWith(position: CadVec3(p.x, v, p.z))),
      field('Z', p.z, (v) => s.copyWith(position: CadVec3(p.x, p.y, v))),
      field(
        '${l.propRotation} X',
        r.x / degree,
        (v) => s.copyWith(rotation: CadVec3(v * degree, r.y, r.z)),
      ),
      field(
        '${l.propRotation} Y',
        r.y / degree,
        (v) => s.copyWith(rotation: CadVec3(r.x, v * degree, r.z)),
      ),
      field(
        '${l.propRotation} Z',
        r.z / degree,
        (v) => s.copyWith(rotation: CadVec3(r.x, r.y, v * degree)),
      ),
    ],
  ];
}

/// The name of solid number [solid], or its kind and place in the whole list.
String _solidName(BuildContext context, SolidModel m, int solid) =>
    _rowName(context, m, [solid]);

String _rowName(BuildContext context, SolidModel m, List<int> path) {
  final i = m.rows.indexWhere((r) => listEquals(r.$1, path));
  final s = m.rows[i].$2;
  return s.name.isEmpty ? '${solidKindName(context, s.kind)} ${i + 1}' : s.name;
}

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

  Future<void> _openSketch(
    Sketch sketch, {
    required bool Function(Sketch) finish,
    List<List<(double, double)>> ground = const [],
    bool starts = false,
  }) async {
    final on = _m.selected;
    final model = SketchModel(sketch, unitsPerMm: unitsPerMm(_m.units));
    if (starts) model.tool = SketchTool.rectangle;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => SketchPage(
          model: model,
          ground: ground,
          startHint: starts ? _l.solidSketchHint : null,
          onFinish: (s) => finish(s) ? null : _m.error,
        ),
      ),
    );
    // A refusal was shown there.
    if (mounted && _m.error != null) _m.selected = on;
  }

  void _newSketch() =>
      _openSketch(Sketch.empty, finish: _m.addSketch, starts: true);

  void _editSketch() {
    final path = _m.selected!;
    _openSketch(
      _m.at(path).drawing,
      finish: (s) => _m.applySketch(path, s),
      ground: _m.groundUnder(path),
    );
  }

  void _sketchOnFace(bool cut) {
    final solid = _m.selected!.single, face = _face!;
    final (:frame, :sketch) = _m.shown[solid].sketchOn(face)!;
    _openSketch(
      sketch,
      finish: (s) => _m.addOnFace(solid, face, frame, s, cut: cut),
      ground: _m.groundOf(_m.shown[solid], face, frame),
      starts: true,
    );
  }

  Future<void> _export(
    Future<String?> Function() save, {
    bool all = false,
  }) async {
    final saving = _m.solids;
    setState(() => _problem = null);
    try {
      final name = await save();
      if (name == null) return;
      if (all) _m.markSaved(saving);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_l.saved(name)),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _problem = _l.couldNotSave(widget.name, '$e'));
      }
    }
  }

  Future<void> _save() => _export(
    () => exportFile(
      context,
      _m.encode(),
      name: '${widget.name}.$solidsExtension',
      label: _l.solids,
      mimeType: 'application/json',
    ),
    all: true,
  );

  Future<void> _exportStep() => _export(
    () => exportFile(
      context,
      _m.encodeStepFile((i) => _solidName(context, _m, i)),
      name: '${widget.name}.step',
      label: 'STEP',
      mimeType: 'model/step',
    ),
  );

  Future<void> _exportStl() => _export(
    () => exportFile(
      context,
      _m.encodeStlFile(),
      name: '${widget.name}.stl',
      label: 'STL',
      mimeType: 'model/stl',
    ),
  );

  Future<void> _open() async {
    if (_m.dirty && !await askDiscard(context) || !mounted) return;
    setState(() => _problem = null);
    XFile? file;
    try {
      file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: _l.solids,
            extensions: const [solidsExtension],
            uniformTypeIdentifiers: const ['public.data'],
          ),
        ],
      );
      if (file == null) return;
      final next = SolidModel.decode(await file.readAsBytes());
      if (!mounted) return;
      _detach();
      setState(() {
        _m = next;
        _view = CadPartController(_m.mesh);
        _attach();
      });
      widget.onOpen(next);
    } catch (e) {
      if (mounted) {
        setState(
          () => _problem = _l.couldNotRead(
            file?.name ?? _l.solids,
            e is FormatException ? e.message : '$e',
          ),
        );
      }
    }
  }

  Future<void> _draw() async {
    final options = await askWorkshopDrawing(context, name: widget.name);
    if (options == null || !mounted) return;
    widget.onDraw(
      WorkshopPart(_m.mesh, _m.units, rounds: _m.source.rounds),
      options,
    );
    Navigator.pop(context);
  }

  Future<void> _saveDrawing() async {
    final save = widget.onSave;
    if (save == null) return _save();
    setState(() => _problem = null);
    final problem = await save();
    if (mounted) setState(() => _problem = problem);
  }

  @override
  Widget build(BuildContext context) {
    final l = _l;
    final error = _m.error;
    final any = _m.solids.isNotEmpty;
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
        return _solidItems(context, _m, _view);
      },
      menu: [
        PartMenuItem(
          Icons.folder_open,
          l.solidOpen,
          _open,
          shortcut: LogicalKeyboardKey.keyO,
        ),
        PartMenuItem(
          Icons.save_outlined,
          l.partSaveFile,
          any ? _save : null,
          // With a drawing to keep it in, the keys save that.
          shortcut: widget.onSave == null ? LogicalKeyboardKey.keyS : null,
        ),
        const Divider(height: 1),
        PartMenuItem(
          Icons.architecture,
          l.workshopDrawingMenu,
          any ? _draw : null,
        ),
        PartMenuItem(
          Icons.view_in_ar,
          l.solidExportStep,
          any ? _exportStep : null,
        ),
        PartMenuItem(
          Icons.change_history,
          l.solidExportStl,
          any ? _exportStl : null,
        ),
      ],
      panel: _Panel(
        _m,
        _view,
        widget.sketch,
        onNewSketch: _newSketch,
        onEditSketch: _editSketch,
        onSketchOnFace: _face == null ? null : _sketchOnFace,
      ),
    );
  }
}

/// What can be done to the selected solid, or what can be added when there
/// is none.
List<Widget> _solidItems(
  BuildContext context,
  SolidModel m,
  CadPartController view,
) {
  final l = appL10n(context);
  final path = m.selected;
  if (path == null) {
    return [
      for (final kind in SolidKind.values)
        if (!kind.hasOutline && !kind.hasParts)
          CadMenuItem(
            solidKindName(context, kind),
            () => m.add(kind),
            leading: CadIcon(_kindGlyph(kind)),
          ),
    ];
  }
  final whole = path.length == 1;
  final on = m.at(path);
  final blend = m.canSeparate && on.kind.isBlend;
  final history = m.solids[path.first].history;
  final step = history.indexWhere((s) => listEquals(s.path, path.sublist(1)));
  final rolled = m.rolled?.$1 == path.first;
  return [
    if (whole)
      for (final kind in const [SolidKind.fillet, SolidKind.chamfer])
        CadMenuItem(
          solidKindName(context, kind),
          view.picked.isEmpty ? null : () => m.blend(kind, view.picked),
          leading: CadIcon(_kindGlyph(kind)),
        ),
    if (whole && m.solids.length > 1)
      for (final kind in SolidKind.values)
        if (kind.operation != null)
          CadMenuItem(
            solidKindName(context, kind),
            () => m.pending = kind,
            leading: CadIcon(_kindGlyph(kind)),
          ),
    if (m.canSeparate)
      CadMenuItem(blend ? l.solidRestoreEdges : l.solidSeparate, m.separate),
    CadMenuItem(l.sheetRename, () async {
      final name = _rowName(context, m, path);
      final typed = await promptText(
        context,
        title: l.sheetRename,
        initial: name,
      );
      if (typed != null && typed != name) m.rename(path, typed);
    }),
    if (whole || on.kind.isBlend || path.last > 0)
      CadMenuItem(
        on.suppressed ? l.sheetPutBack : l.sheetLeaveOut,
        () => m.suppress(path, !on.suppressed),
      ),
    if (step >= 0 && history.length > 1)
      CadMenuItem(
        l.sheetRollBack,
        step + 1 == (rolled ? m.rolled!.$2 : history.length)
            ? null
            : () => m.rollBack(path.first, step + 1),
      ),
    if (rolled)
      CadMenuItem(l.sheetShowWhole, () => m.rollBack(path.first, null)),
    CadMenuItem(l.solidDelete, m.deleteSelected, icon: Icons.delete_outline),
  ];
}

/// The solids' numbers.
class _Panel extends StatelessWidget {
  const _Panel(
    this.m,
    this.view,
    this.sketch, {
    required this.onNewSketch,
    required this.onEditSketch,
    required this.onSketchOnFace,
  });

  final SolidModel m;
  final CadPartController view;
  final SolidSketch? sketch;
  final VoidCallback onNewSketch, onEditSketch;

  /// Adds to the picked face, or cuts from it when told so. Null when none
  /// is picked.
  final ValueChanged<bool>? onSketchOnFace;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final sketch = this.sketch;
    final number = NumberFormat.decimalPatternDigits(
      locale: l.localeName,
      decimalDigits: m.units == CadUnits.inches ? 4 : 2,
    );
    final rolledOff = {
      if (m.rolled case (final solid, final count)?)
        for (final s in m.solids[solid].history.skip(count))
          [solid, ...s.path].join('.'),
    };
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          PanelHeader(l.solidAdd),
          Padding(
            padding: panelInsets(context),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final kind in SolidKind.values)
                  if (!kind.hasOutline && !kind.hasParts)
                    OutlinedButton.icon(
                      onPressed: () => m.add(kind),
                      icon: CadIcon(_kindGlyph(kind)),
                      label: Text(solidKindName(context, kind)),
                    ),
                OutlinedButton.icon(
                  onPressed: onNewSketch,
                  icon: const CadIcon(CadGlyph.sketch),
                  label: Text(l.sketch),
                ),
                if (sketch != null) ...[
                  FilledButton(
                    onPressed: () => m.extrude(sketch),
                    child: Text(l.solidExtrude),
                  ),
                  FilledButton(
                    onPressed: () => m.revolve(sketch),
                    child: Text(l.solidRevolve),
                  ),
                ],
              ],
            ),
          ),
          if (sketch == null)
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: CadDensity.of(context).padding,
              ),
              child: Text(
                l.solidOutlineHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (m.solids.isNotEmpty) PanelHeader(l.solids),
          for (final (i, (path, s)) in m.rows.indexed) ...[
            CadContextMenu(
              key: ValueKey('solid $i'),
              items: () {
                if (!listEquals(path, m.selected)) m.selected = path;
                return _solidItems(context, m, view);
              },
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsetsDirectional.only(
                  start: 16.0 * path.length,
                  end: 16,
                ),
                selected: listEquals(path, m.selected),
                title: Text(
                  _rowName(context, m, path),
                  style: TextStyle(
                    color: s.isOut || rolledOff.contains(path.join('.'))
                        ? theme.disabledColor
                        : null,
                    decoration: s.suppressed
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                subtitle: switch (s.problem) {
                  final why? => Text(
                    why,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  null => null,
                },
                trailing: listEquals(path, m.selected)
                    ? IconButton(
                        tooltip: l.solidDelete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: m.deleteSelected,
                      )
                    : null,
                onTap: () => m.pending != null && path.length == 1
                    ? m.combineWith(path.single)
                    : m.selected = path,
              ),
            ),
            if (listEquals(path, m.selected)) ...[
              if (path.length == 1 && m.solids.length > 1 || m.canSeparate)
                _combine(context, theme, path, s),
              if (path.length == 1 && m.pending == null) ...[
                _edges(context, theme),
                _faces(context, theme),
              ],
              if (s.canSketch)
                Padding(
                  padding: panelInsets(context),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton(
                      onPressed: onEditSketch,
                      child: Text(l.sketchEdit),
                    ),
                  ),
                ),
              if (s.face?.lost ?? false)
                Padding(
                  padding: panelInsets(context),
                  child: Text(
                    l.solidFaceGone,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ..._solid(context, path, s, number),
            ],
          ],
          if (m.rolled case (final solid, _)?)
            Padding(
              padding: panelInsets(context),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonal(
                  onPressed: () => m.rollBack(solid, null),
                  child: Text(l.sheetShowWhole),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Buttons to round the picked edges or cut them off.
  Widget _edges(BuildContext context, ThemeData theme) => Padding(
    padding: panelInsets(context),
    child: ListenableBuilder(
      listenable: view,
      builder: (context, _) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final kind in const [SolidKind.fillet, SolidKind.chamfer])
            OutlinedButton.icon(
              onPressed: view.picked.isEmpty
                  ? null
                  : () => m.blend(kind, view.picked),
              icon: CadIcon(_kindGlyph(kind)),
              label: Text(solidKindName(context, kind)),
            ),
          if (view.picked.isEmpty)
            Text(
              appL10n(context).solidPickEdges,
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    ),
  );

  /// Buttons to sketch on the picked face.
  Widget _faces(BuildContext context, ThemeData theme) {
    final l = appL10n(context);
    final sketch = onSketchOnFace;
    return Padding(
      padding: panelInsets(context),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (cut, label) in [
            (false, l.solidFaceAdd),
            (true, l.solidFaceCut),
          ])
            OutlinedButton(
              onPressed: sketch == null ? null : () => sketch(cut),
              child: Text(label),
            ),
          if (sketch == null)
            Text(l.solidPickFace, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }

  /// Buttons to combine [s] with another solid, or to take it apart.
  Widget _combine(
    BuildContext context,
    ThemeData theme,
    List<int> path,
    SolidFeature s,
  ) => Padding(
    padding: panelInsets(context),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (path.length == 1 && m.solids.length > 1)
          for (final kind in SolidKind.values)
            if (kind.operation != null)
              ChoiceChip(
                avatar: CadIcon(_kindGlyph(kind)),
                showCheckmark: false,
                label: Text(solidKindName(context, kind)),
                selected: m.pending == kind,
                onSelected: (on) => m.pending = on ? kind : null,
              ),
        if (m.canSeparate)
          OutlinedButton(
            onPressed: m.separate,
            child: Text(
              s.kind.isBlend
                  ? appL10n(context).solidRestoreEdges
                  : appL10n(context).solidSeparate,
            ),
          ),
        if (m.pending case final kind?)
          Text(
            kind == SolidKind.subtraction
                ? appL10n(context).solidPickTool
                : appL10n(context).solidPickOther,
            style: theme.textTheme.bodySmall,
          ),
      ],
    ),
  );

  List<Widget> _solid(
    BuildContext context,
    List<int> path,
    SolidFeature s,
    NumberFormat number,
  ) {
    Widget field(
      String label,
      double value,
      SolidFeature Function(double) apply,
    ) => PanelNumber(
      label,
      value,
      (v) => m.update((_) => apply(v)),
      key: ValueKey((label, path.join('.'), s.kind)),
    );
    final l = appL10n(context);
    return [
      if (s.face != null &&
          m.at(path.sublist(0, path.length - 1)).kind == SolidKind.subtraction)
        PanelToggle(
          l.solidThroughAll,
          s.through,
          (v) => m.update((_) => s.copyWith(through: v)),
        ),
      ...solidFields(context, s, field),
      if (!s.isOut)
        PanelRow(
          l.solidVolume,
          Text(
            s.isVolumeExact
                ? number.format(s.volume)
                // As many digits as are right.
                : '≈ ${NumberFormat('#,##0.####', l.localeName).format(double.parse(s.volume.toStringAsPrecision(4)))}',
          ),
        ),
    ];
  }
}
