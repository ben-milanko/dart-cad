import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'export_file.dart';
import 'part_widgets.dart';
import 'sheet_metal_model.dart';
import 'sketch_model.dart';
import 'sketch_page.dart';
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
  double _shownFold = 1;

  /// A file problem, as opposed to the model's own refusals.
  String? _problem;

  AppLocalizations get _l => appL10n(context);

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    _shownPart = _m.part;
    _shownFold = _m.fold;
    _m.addListener(_changed);
    _view.addListener(_picked);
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
    if (_m.part != _shownPart || _m.fold != _shownFold) {
      _shownPart = _m.part;
      _shownFold = _m.fold;
      _view.show(_m.mesh(), edges: _m.edges());
    }
    setState(() {});
  }

  SheetEdge? _lastPicked;

  /// Picking an edge of a flange selects the flange too.
  void _picked() {
    final e = _view.selected;
    if (e == _lastPicked) return;
    _lastPicked = e;
    if (e != null) {
      // The flange the edge is on, or else the one growing from it.
      final on = e.path.isNotEmpty
          ? e.path
          : [_m.part.flanges.indexWhere((f) => f.edge == e.edge)];
      if (on.first >= 0) _m.selected = on;
    }
    setState(() {});
  }

  Future<void> _export(
    Future<String?> Function() save, {
    bool part = false,
  }) async {
    final saving = _m.part;
    setState(() => _problem = null);
    try {
      final name = await save();
      if (name == null) return;
      if (part) _m.markSaved(saving);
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

  Future<void> _exportFlat() => _export(
    () => exportFile(
      context,
      encodeDxf(
        _m.flat.toDrawing(units: _m.units, unitsPerMm: unitsPerMm(_m.units)),
      ),
      name: '${widget.name}-flat.dxf',
      label: _l.dxfFileType,
      mimeType: 'image/vnd.dxf',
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

  /// Edits the sketch of the selected piece on a page of its own.
  Future<void> _editSketch() async {
    final path = _m.selected;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => SketchPage(
          model: SketchModel(_m.sketch, unitsPerMm: unitsPerMm(_m.units)),
          onFinish: (s) {
            _m.selected = path;
            return _m.applySketch(s) ? null : _m.error;
          },
        ),
      ),
    );
    // A refusal was shown there.
    if (mounted && _m.error != null) _m.selected = path;
  }

  Future<void> _editProfile() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (context) => SketchPage(
        model: SketchModel(
          _m.part.profile!.sketch,
          unitsPerMm: unitsPerMm(_m.units),
        ),
        onFinish: (s) => _m.applyProfile(s) ? null : _m.error,
      ),
    ),
  );

  void _place() {
    widget.onPlace(_m.flat);
    Navigator.pop(context);
  }

  Future<void> _draw() async {
    final options = await askWorkshopDrawing(context, name: widget.name);
    if (options == null || !mounted) return;
    widget.onDraw(
      WorkshopPart(
        _m.part.mesh(tolerance: 0.01 * unitsPerMm(_m.units)),
        _m.units,
        flat: _m.flat,
      ),
      options,
    );
    Navigator.pop(context);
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
      onSave: _savePart,
      menu: [
        PartMenuItem(Icons.folder_open, l.sheetOpenPart, _openPart),
        PartMenuItem(Icons.save_outlined, l.sheetSavePart, _savePart),
        const Divider(height: 1),
        PartMenuItem(Icons.architecture, l.workshopDrawingMenu, _draw),
        PartMenuItem(Icons.add_to_photos_outlined, l.sheetPlaceFlat, _place),
        PartMenuItem(Icons.crop_square, l.sheetExportFlat, _exportFlat),
        PartMenuItem(Icons.view_in_ar, l.sheetExportStl, _exportStl),
      ],
      footer: Row(
        children: [
          Text(l.sheetFlat),
          Expanded(
            child: Slider(value: _m.fold, onChanged: (v) => _m.fold = v),
          ),
          Text(l.sheetFolded),
        ],
      ),
      panel: _Panel(_m, _view, _editSketch, _editProfile),
    );
  }
}

/// The part's numbers.
class _Panel extends StatelessWidget {
  const _Panel(this.m, this.view, this.onSketch, this.onProfile);

  final SheetMetalModel m;
  final CadPartController view;
  final VoidCallback onSketch, onProfile;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final part = m.part;
    final edge = view.selected;
    final path = m.selected;
    final flanges = m.flanges;
    final flat = m.flat;
    final corners = part.corners;
    final number = NumberFormat.decimalPatternDigits(
      locale: l.localeName,
      decimalDigits: m.units == CadUnits.inches ? 4 : 2,
    );
    String deg(double a) =>
        '${NumberFormat('0.#', l.localeName).format(a * 180 / math.pi)}°';

    Widget header(String text) => PanelHeader(text);
    Widget row(String label, Widget child) => PanelRow(label, child);
    Widget field(
      String label,
      double value,
      ValueChanged<double> set, {
      Object? key,
    }) => PanelNumber(label, value, set, key: ValueKey((label, key)));

    final (lo, hi) = _extents(flat.outline);

    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          header(l.sheetPart),
          field(
            l.sheetThickness,
            part.thickness,
            (v) => m.change((p) => p.copyWith(thickness: v)),
          ),
          field(
            l.sheetBendRadius,
            part.radius,
            (v) => m.change((p) => p.copyWith(radius: v)),
          ),
          if (part.rule case KFactorRule(:final k))
            field(
              l.sheetKFactor,
              k,
              (v) => m.change((p) => p.copyWith(rule: KFactorRule(v))),
            ),
          if (part.profile case final p?) ...[
            header(l.sheetProfile),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonalIcon(
                  onPressed: onProfile,
                  icon: const Icon(Icons.draw_outlined, size: 18),
                  label: Text(l.sheetEditProfile),
                ),
              ),
            ),
            field(
              l.sheetWidth,
              p.width,
              (v) => m.change((part) => part.withProfile(width: v)),
              key: 'profile',
            ),
            SwitchListTile(
              dense: true,
              title: Text(l.sheetProfileFlip),
              value: p.flip,
              onChanged: (v) => m.change((part) => part.withProfile(flip: v)),
            ),
          ],
          header(l.sheetFlanges),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: edge == null
                ? Text(
                    l.sheetPickEdge,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () {
                          m.addFlange(edge.path, edge.edge);
                          view.selected = null;
                        },
                        icon: const Icon(Icons.add),
                        label: Text(l.sheetAddFlange),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          m.addHem(edge.path, edge.edge);
                          view.selected = null;
                        },
                        child: Text(l.sheetAddHem),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          m.addJog(edge.path, edge.edge);
                          view.selected = null;
                        },
                        child: Text(l.sheetAddJog),
                      ),
                    ],
                  ),
          ),
          if (corners.any((c) => c.joint.style == CornerStyle.open))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton(
                  onPressed: m.closeCorners,
                  child: Text(l.sheetCloseCorners),
                ),
              ),
            ),
          if (flanges.isNotEmpty)
            ListTile(
              dense: true,
              selected: path.isEmpty,
              title: Text(l.sheetBase),
              onTap: () => m.selected = const [],
            ),
          for (final (i, (p, f)) in flanges.indexed) ...[
            ListTile(
              key: ValueKey('flange $i'),
              dense: true,
              contentPadding: EdgeInsetsDirectional.only(
                start: 16.0 * p.length,
                end: 16,
              ),
              selected: _same(p, path),
              title: Text(
                f.jog == null ? l.sheetFlange(i + 1) : l.sheetJog(i + 1),
              ),
              subtitle: Text(
                '${deg(f.angle)} · ${number.format(f.jog ?? f.length)}',
              ),
              trailing: _same(p, path)
                  ? IconButton(
                      tooltip: l.sheetDeleteFlange,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: m.deleteSelected,
                    )
                  : null,
              onTap: () => m.selected = p,
            ),
            if (_same(p, path)) ..._flange(context, corners, field, row),
          ],
          header(l.sheetHoles),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: onSketch,
                  icon: const Icon(Icons.draw_outlined, size: 18),
                  label: Text(l.sketchEdit),
                ),
                OutlinedButton.icon(
                  onPressed: () => m.addHole(round: true),
                  icon: const Icon(Icons.circle_outlined, size: 18),
                  label: Text(l.sheetRoundHole),
                ),
                OutlinedButton.icon(
                  onPressed: () => m.addHole(round: false),
                  icon: const Icon(Icons.rectangle_outlined, size: 18),
                  label: Text(l.sheetRectangularHole),
                ),
              ],
            ),
          ),
          for (final (i, h) in m.holes.indexed)
            ..._hole(context, i, HoleSize.of(h), number, field),
          header(l.sheetForms),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => m.addStamp(round: true),
                  child: Text(l.sheetRoundStamp),
                ),
                OutlinedButton(
                  onPressed: () => m.addStamp(round: false),
                  child: Text(l.sheetRectangularStamp),
                ),
                OutlinedButton(
                  onPressed: m.addLouvre,
                  child: Text(l.sheetAddLouvre),
                ),
              ],
            ),
          ),
          for (final (i, g) in m.forms.indexed)
            ..._form(context, i, g, number, field, row),
          header(l.sheetFlatPattern),
          row(
            l.sheetFlatSize,
            Text(
              '${number.format(hi.x - lo.x)} × ${number.format(hi.y - lo.y)}',
            ),
          ),
          for (final p in flat.problems)
            ListTile(
              dense: true,
              leading: Icon(
                Icons.warning_amber,
                color: theme.colorScheme.error,
              ),
              title: Text(switch (p) {
                FlatPatternProblem.overlap => l.sheetProblemOverlap,
                FlatPatternProblem.holeOutside => l.sheetProblemHoleOutside,
                FlatPatternProblem.holeNearBend => l.sheetProblemHoleNearBend,
                FlatPatternProblem.formNoRoom => l.sheetProblemFormNoRoom,
              }),
            ),
          if (flat.bends.isNotEmpty) ...[
            header(l.sheetBendTable),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 36,
                dataRowMinHeight: 32,
                dataRowMaxHeight: 32,
                columnSpacing: 10,
                horizontalMargin: 16,
                columns: [
                  const DataColumn(label: Text('#')),
                  DataColumn(label: Text(l.propAngle)),
                  DataColumn(label: Text(l.propRadius)),
                  DataColumn(label: Text(l.propLength)),
                  DataColumn(label: Text(l.sheetAllowance)),
                  DataColumn(label: Text(l.sheetDeduction)),
                ],
                rows: [
                  for (final b in flat.bends)
                    DataRow(
                      cells: [
                        DataCell(
                          Text(
                            '${1 + flanges.indexWhere((f) => _same(f.$1, b.path))}',
                          ),
                        ),
                        DataCell(
                          Text(
                            '${deg(b.angle)} ${b.down ? l.sheetDown : l.sheetUp}',
                          ),
                        ),
                        DataCell(Text(number.format(b.radius))),
                        DataCell(Text(number.format(b.length))),
                        DataCell(Text(number.format(b.allowance))),
                        DataCell(
                          Text(
                            b.deduction == null
                                ? '-'
                                : number.format(b.deduction),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _hole(
    BuildContext context,
    int i,
    HoleSize h,
    NumberFormat number,
    Widget Function(String, double, ValueChanged<double>, {Object? key}) field,
  ) {
    final l = appL10n(context);
    final on = m.selectedHole == i;
    final key = ('hole', m.selected.join('.'), i);
    return [
      ListTile(
        key: ValueKey('hole $i'),
        dense: true,
        selected: on,
        title: Text(l.sheetHole(i + 1)),
        subtitle: Text(
          h.round
              ? '⌀${number.format(h.width)}'
              : '${number.format(h.width)} × ${number.format(h.height)}',
        ),
        trailing: on
            ? IconButton(
                tooltip: l.sheetDeleteHole,
                icon: const Icon(Icons.delete_outline),
                onPressed: m.deleteHole,
              )
            : null,
        onTap: () => m.selectedHole = i,
      ),
      if (on) ...[
        field('X', h.x, (v) => m.updateHole(x: v), key: key),
        field('Y', h.y, (v) => m.updateHole(y: v), key: key),
        if (h.round)
          field(
            l.propDiameter,
            h.width,
            (v) => m.updateHole(width: v),
            key: key,
          )
        else if (h.resizable) ...[
          field(l.sheetWidth, h.width, (v) => m.updateHole(width: v), key: key),
          field(
            l.propHeight,
            h.height,
            (v) => m.updateHole(height: v),
            key: key,
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              onPressed: m.stampHole,
              child: Text(l.sheetMakeStamp),
            ),
          ),
        ),
      ],
    ];
  }

  /// A stamp or louvre in the list, with its numbers when it is selected.
  List<Widget> _form(
    BuildContext context,
    int i,
    SheetForm form,
    NumberFormat format,
    Widget Function(String, double, ValueChanged<double>, {Object? key}) field,
    Widget Function(String, Widget) row,
  ) {
    final l = appL10n(context);
    final on = m.selectedForm == i;
    final key = ('form', m.selected.join('.'), i);
    Widget number(
      String label,
      double value,
      SheetForm Function(double) apply,
    ) => field(label, value, (v) => m.updateForm((_) => apply(v)), key: key);
    const degree = math.pi / 180;
    final size = switch (form) {
      SheetStamp(:final outline) => HoleSize.of(outline),
      SheetLouvre() => null,
    };
    final radius = form.radius ?? m.part.radius;
    return [
      ListTile(
        key: ValueKey('form $i'),
        dense: true,
        selected: on,
        title: Text(size == null ? l.sheetLouvre(i + 1) : l.sheetStamp(i + 1)),
        subtitle: Text(switch (form) {
          SheetLouvre(:final length, :final width) =>
            '${format.format(length)} × ${format.format(width)}',
          _ when size!.round => '⌀${format.format(size.width)}',
          _ => '${format.format(size.width)} × ${format.format(size.height)}',
        }),
        trailing: on
            ? IconButton(
                tooltip: l.sheetDeleteForm,
                icon: const Icon(Icons.delete_outline),
                onPressed: m.deleteForm,
              )
            : null,
        onTap: () => m.selectedForm = i,
      ),
      if (on) ...[
        ...switch (form) {
          SheetStamp() => [
            for (final (label, value, apply) in [
              ('X', size!.x, (double v) => size.apply(form.outline, x: v)),
              ('Y', size.y, (double v) => size.apply(form.outline, y: v)),
              if (size.round)
                (
                  l.propDiameter,
                  size.width,
                  (double v) => size.apply(form.outline, width: v),
                )
              else if (size.resizable) ...[
                (
                  l.sheetWidth,
                  size.width,
                  (double v) => size.apply(form.outline, width: v),
                ),
                (
                  l.propHeight,
                  size.height,
                  (double v) => size.apply(form.outline, height: v),
                ),
              ],
            ])
              number(label, value, (v) => form.copyWith(outline: apply(v))),
            number(l.sheetDepth, form.depth, (v) => form.copyWith(depth: v)),
            number(
              l.propAngle,
              form.angle / degree,
              (v) => form.copyWith(angle: v * degree),
            ),
            number(l.sheetBendRadius, radius, (v) => form.copyWith(radius: v)),
            if (!size.round)
              number(
                l.sheetCornerRadius,
                form.cornerRadius,
                (v) => form.copyWith(cornerRadius: v),
              ),
          ],
          SheetLouvre() => [
            number('X', form.x, (v) => form.copyWith(x: v)),
            number('Y', form.y, (v) => form.copyWith(y: v)),
            number(
              l.propRotation,
              form.rotation / degree,
              (v) => form.copyWith(rotation: v * degree),
            ),
            number(l.propLength, form.length, (v) => form.copyWith(length: v)),
            number(l.sheetWidth, form.width, (v) => form.copyWith(width: v)),
            number(l.sheetDepth, form.depth, (v) => form.copyWith(depth: v)),
            number(
              l.propAngle,
              form.angle / degree,
              (v) => form.copyWith(angle: v * degree),
            ),
            number(l.sheetBendRadius, radius, (v) => form.copyWith(radius: v)),
            number(
              l.sheetCornerRadius,
              form.cornerRadius,
              (v) => form.copyWith(cornerRadius: v),
            ),
          ],
        },
        row(
          l.sheetDirection,
          DropdownButton<bool>(
            isExpanded: true,
            isDense: true,
            underline: const SizedBox.shrink(),
            value: form.down,
            items: [
              DropdownMenuItem(value: false, child: Text(l.sheetUp)),
              DropdownMenuItem(value: true, child: Text(l.sheetDown)),
            ],
            onChanged: (v) => m.updateForm(
              (_) => switch (form) {
                SheetStamp() => form.copyWith(down: v),
                SheetLouvre() => form.copyWith(down: v),
              },
            ),
          ),
        ),
        if (form is SheetStamp)
          SwitchListTile(
            dense: true,
            title: Text(l.sheetOpenBottom),
            value: form.open,
            onChanged: (v) => m.updateForm((_) => form.copyWith(open: v)),
          ),
      ],
    ];
  }

  List<Widget> _flange(
    BuildContext context,
    List<SheetCorner> corners,
    Widget Function(String, double, ValueChanged<double>, {Object? key}) field,
    Widget Function(String, Widget) row,
  ) {
    final l = appL10n(context);
    final path = m.selected;
    final f = m.part.flangeAt(path);
    final key = path.join('.');
    Widget number(
      String label,
      double value,
      SheetFlange Function(double) apply,
    ) =>
        field(label, value, (v) => m.updateSelected((_) => apply(v)), key: key);
    Widget pick<T>(
      String label,
      T value,
      Map<T, String> options,
      ValueChanged<T> set,
    ) => row(
      label,
      DropdownButton<T>(
        isExpanded: true,
        isDense: true,
        underline: const SizedBox.shrink(),
        value: value,
        items: [
          for (final MapEntry(key: v, value: text) in options.entries)
            DropdownMenuItem(
              value: v,
              child: Text(text, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) {
          if (v != null) set(v);
        },
      ),
    );
    Widget choice<T>(
      String label,
      T value,
      Map<T, String> options,
      SheetFlange Function(T) apply,
    ) => pick(label, value, options, (v) => m.updateSelected((_) => apply(v)));

    // How this flange meets its neighbor, where it is the [first] or the
    // second of the two.
    List<Widget> corner(SheetCorner c, {required bool first}) => [
      pick(first ? l.sheetEndCorner : l.sheetStartCorner, c.joint.style, {
        CornerStyle.open: l.sheetCornerOpen,
        CornerStyle.meet: l.sheetCornerMeet,
        (first ? CornerStyle.firstOver : CornerStyle.secondOver):
            l.sheetCornerCovers,
        (first ? CornerStyle.secondOver : CornerStyle.firstOver):
            l.sheetCornerCovered,
      }, (v) => m.joinCorner(c, CornerJoint(style: v, gap: c.joint.gap))),
      if (c.joint.style != CornerStyle.open)
        field(
          l.sheetGap,
          c.joint.gap,
          (v) => m.joinCorner(c, CornerJoint(style: c.joint.style, gap: v)),
          key: '$key $first',
        ),
    ];
    // A closed corner sets the angle of the side in place of the miter.
    bool closed(bool first) => corners.any(
      (c) =>
          _same(first ? c.first : c.second, path) &&
          c.joint.style != CornerStyle.open,
    );

    final jog = f.jog;
    // A shape of its own has no miters, and one way to measure it.
    // Drawn in its sketch, it follows the sizes it has without one.
    final shaped = f.outline != null && !f.sketched;
    final line = f.line;
    final driven = line != null;
    return [
      if (driven)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Text(
            l.sheetProfileDrives,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      if (jog != null) number(l.propHeight, jog, (v) => f.copyWith(jog: v)),
      if (!driven) number(l.propLength, f.length, f.withLength),
      if (jog == null && !shaped && !driven)
        choice(l.sheetMeasure, f.measure, {
          FlangeLength.outside: l.sheetMeasureOutside,
          FlangeLength.tangent: l.sheetMeasureTangent,
        }, (v) => f.copyWith(measure: v)),
      if (!driven)
        number(
          l.propAngle,
          f.angle * 180 / math.pi,
          (v) => f.copyWith(angle: v * math.pi / 180),
        ),
      if (line == null || m.part.profile?.rounds(line) != true)
        number(
          l.propRadius,
          f.radius ?? m.part.radius,
          (v) => f.copyWith(radius: v),
        ),
      if (!driven)
        choice(l.sheetDirection, f.down, {
          false: l.sheetUp,
          true: l.sheetDown,
        }, (v) => f.copyWith(down: v)),
      if (jog != null)
        choice(
          l.propPosition,
          f.position == FlangePosition.bendOutside,
          {false: l.sheetJogKeeps, true: l.sheetJogAdds},
          (v) => f.copyWith(
            position: v
                ? FlangePosition.bendOutside
                : FlangePosition.materialInside,
          ),
        )
      else if (!driven)
        choice(l.propPosition, f.position, {
          FlangePosition.bendOutside: l.sheetBendOutside,
          FlangePosition.materialOutside: l.sheetMaterialOutside,
          FlangePosition.materialInside: l.sheetMaterialInside,
        }, (v) => f.copyWith(position: v)),
      number(l.sheetStartInset, f.startInset, (v) => f.copyWith(startInset: v)),
      number(l.sheetEndInset, f.endInset, (v) => f.copyWith(endInset: v)),
      for (final c in corners)
        if (_same(c.second, path)) ...corner(c, first: false),
      if (jog == null && !shaped && !closed(false))
        number(
          l.sheetStartMiter,
          f.startMiter * 180 / math.pi,
          (v) => f.copyWith(startMiter: _miter(v)),
        ),
      for (final c in corners)
        if (_same(c.first, path)) ...corner(c, first: true),
      if (jog == null && !shaped && !closed(true))
        number(
          l.sheetEndMiter,
          f.endMiter * 180 / math.pi,
          (v) => f.copyWith(endMiter: _miter(v)),
        ),
      choice(
        l.sheetRelief,
        f.relief.shape,
        {
          ReliefShape.none: l.sheetReliefNone,
          ReliefShape.rectangular: l.sheetReliefRectangular,
          ReliefShape.obround: l.sheetReliefRound,
        },
        (v) => f.copyWith(
          relief: BendRelief(
            shape: v,
            width: f.relief.width,
            depth: f.relief.depth,
          ),
        ),
      ),
      if (f.relief.shape != ReliefShape.none) ...[
        number(
          l.sheetReliefWidth,
          f.relief.width ?? m.part.thickness,
          (v) => f.copyWith(
            relief: BendRelief(
              shape: f.relief.shape,
              width: v,
              depth: f.relief.depth,
            ),
          ),
        ),
        number(
          l.sheetReliefDepth,
          f.relief.depth ?? m.part.thickness + (f.radius ?? m.part.radius),
          (v) => f.copyWith(
            relief: BendRelief(
              shape: f.relief.shape,
              width: f.relief.width,
              depth: v,
            ),
          ),
        ),
      ],
      SwitchListTile(
        dense: true,
        title: Text(l.sheetUnbend),
        value: f.unbent,
        onChanged: (v) => m.updateSelected((f) => f.copyWith(unbent: v)),
      ),
    ];
  }

  /// Degrees to radians, for an angle that narrows or widens a flange.
  static double _miter(double degrees) {
    if (!(degrees.abs() < 90)) {
      throw SheetMetalException('A miter is less than 90 degrees');
    }
    return degrees * math.pi / 180;
  }

  static bool _same(List<int> a, List<int> b) => listEquals(a, b);

  static (CadVec3, CadVec3) _extents(Loop loop) {
    final b = CadBounds();
    for (final v in flattenLoop(loop)) {
      b.add(v.x, v.y);
    }
    return (CadVec3(b.minX, b.minY), CadVec3(b.maxX, b.maxY));
  }
}
