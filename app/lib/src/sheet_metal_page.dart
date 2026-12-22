import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'export_file.dart';
import 'sheet_metal_model.dart';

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
  });

  final SheetMetalModel model;

  /// Suggested file name, without an extension.
  final String name;

  /// Shows another part instead, read from a file.
  final ValueChanged<SheetMetalModel> onOpen;

  /// Puts a flat pattern into the drawing.
  final ValueChanged<FlatPattern> onPlace;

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
    if (_m.dirty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_l.discardTitle),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(_l.discard),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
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

  void _place() {
    widget.onPlace(_m.flat);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = _l;
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final dark = theme.brightness == Brightness.dark;
    final error = _m.error;
    final message = _problem ?? (error == null ? null : l.sheetCantMake(error));

    final view = Stack(
      children: [
        Positioned.fill(
          child: CadPartView(
            controller: _view,
            background: theme.colorScheme.surfaceContainerLowest,
            edgeColor: dark ? const Color(0xFF0B1118) : const Color(0xFF1B2733),
          ),
        ),
        PositionedDirectional(
          top: 8,
          start: 8,
          end: 8,
          child: Wrap(
            spacing: 4,
            children: [
              for (final (label, camera) in [
                (l.sheetView3d, const OrbitCamera()),
                (l.sheetViewTop, OrbitCamera.top),
                (l.sheetViewFront, OrbitCamera.front),
                (l.sheetViewRight, OrbitCamera.right),
              ])
                TextButton(
                  onPressed: () => _view.fit(camera),
                  child: Text(label),
                ),
            ],
          ),
        ),
        PositionedDirectional(
          bottom: 8,
          start: 16,
          end: 16,
          child: Row(
            children: [
              Text(l.sheetFlat),
              Expanded(
                child: Slider(value: _m.fold, onChanged: (v) => _m.fold = v),
              ),
              Text(l.sheetFolded),
            ],
          ),
        ),
      ],
    );

    return CallbackShortcuts(
      bindings: {
        for (final meta in [true, false]) ...{
          SingleActivator(LogicalKeyboardKey.keyZ, meta: meta, control: !meta):
              _m.undo,
          SingleActivator(
            LogicalKeyboardKey.keyZ,
            meta: meta,
            control: !meta,
            shift: true,
          ): _m.redo,
          SingleActivator(LogicalKeyboardKey.keyS, meta: meta, control: !meta):
              _savePart,
        },
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.sheetMetal),
          actions: [
            IconButton(
              tooltip: l.undo,
              icon: const Icon(Icons.undo),
              onPressed: _m.canUndo ? _m.undo : null,
            ),
            IconButton(
              tooltip: l.redo,
              icon: const Icon(Icons.redo),
              onPressed: _m.canRedo ? _m.redo : null,
            ),
            MenuAnchor(
              menuChildren: [
                MenuItemButton(
                  leadingIcon: const Icon(Icons.folder_open, size: 18),
                  onPressed: _openPart,
                  child: Text(l.sheetOpenPart),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.save_outlined, size: 18),
                  onPressed: _savePart,
                  child: Text(l.sheetSavePart),
                ),
                const Divider(height: 1),
                MenuItemButton(
                  leadingIcon: const Icon(
                    Icons.add_to_photos_outlined,
                    size: 18,
                  ),
                  onPressed: _place,
                  child: Text(l.sheetPlaceFlat),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.crop_square, size: 18),
                  onPressed: _exportFlat,
                  child: Text(l.sheetExportFlat),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.view_in_ar, size: 18),
                  onPressed: _exportStl,
                  child: Text(l.sheetExportStl),
                ),
              ],
              builder: (context, menu, _) => IconButton(
                tooltip: l.fileMenu,
                icon: const Icon(Icons.folder_open),
                onPressed: () => menu.isOpen ? menu.close() : menu.open(),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Column(
          children: [
            if (message != null)
              Material(
                color: theme.colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          message,
                          style: TextStyle(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: Flex(
                direction: wide ? Axis.horizontal : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: view),
                  if (wide)
                    const VerticalDivider(width: 1)
                  else
                    const Divider(height: 1),
                  if (wide)
                    SizedBox(width: 360, child: _Panel(_m, _view))
                  else
                    Expanded(child: _Panel(_m, _view)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The part's numbers.
class _Panel extends StatelessWidget {
  const _Panel(this.m, this.view);

  final SheetMetalModel m;
  final CadPartController view;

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

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    Widget row(String label, Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Row(
        children: [
          Expanded(flex: 5, child: Text(label)),
          const SizedBox(width: 8),
          Expanded(flex: 4, child: child),
        ],
      ),
    );
    Widget field(
      String label,
      double value,
      ValueChanged<double> set, {
      Object? key,
    }) => row(
      label,
      _NumberField(
        key: ValueKey((label, key)),
        label: label,
        value: value,
        onSubmit: set,
      ),
    );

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
              title: Text(l.sheetFlange(i + 1)),
              subtitle: Text('${deg(f.angle)} · ${number.format(f.length)}'),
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

    return [
      number(l.propLength, f.length, (v) => f.copyWith(length: v)),
      choice(l.sheetMeasure, f.measure, {
        FlangeLength.outside: l.sheetMeasureOutside,
        FlangeLength.tangent: l.sheetMeasureTangent,
      }, (v) => f.copyWith(measure: v)),
      number(
        l.propAngle,
        f.angle * 180 / math.pi,
        (v) => f.copyWith(angle: v * math.pi / 180),
      ),
      number(
        l.propRadius,
        f.radius ?? m.part.radius,
        (v) => f.copyWith(radius: v),
      ),
      choice(l.sheetDirection, f.down, {
        false: l.sheetUp,
        true: l.sheetDown,
      }, (v) => f.copyWith(down: v)),
      choice(l.propPosition, f.position, {
        FlangePosition.bendOutside: l.sheetBendOutside,
        FlangePosition.materialOutside: l.sheetMaterialOutside,
        FlangePosition.materialInside: l.sheetMaterialInside,
      }, (v) => f.copyWith(position: v)),
      number(l.sheetStartInset, f.startInset, (v) => f.copyWith(startInset: v)),
      number(l.sheetEndInset, f.endInset, (v) => f.copyWith(endInset: v)),
      for (final c in corners)
        if (_same(c.second, path)) ...corner(c, first: false),
      if (!closed(false))
        number(
          l.sheetStartMiter,
          f.startMiter * 180 / math.pi,
          (v) => f.copyWith(startMiter: _miter(v)),
        ),
      for (final c in corners)
        if (_same(c.first, path)) ...corner(c, first: true),
      if (!closed(true))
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

/// A number that commits on Enter or when focus leaves.
class _NumberField extends StatefulWidget {
  const _NumberField({
    super.key,
    required this.label,
    required this.value,
    required this.onSubmit,
  });

  final String label;
  final double value;
  final ValueChanged<double> onSubmit;

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final _text = TextEditingController(text: _shown);
  final _focus = FocusNode();

  /// Up to four decimals, without trailing zeros. A period in every
  /// language, like the other fields a value is typed in.
  String get _shown {
    final s = widget.value.toStringAsFixed(4);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didUpdateWidget(_NumberField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus) _text.text = _shown;
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit() {
    final text = _text.text.trim();
    if (text == _shown) return;
    final v = double.tryParse(text);
    if (v != null && v.isFinite) widget.onSubmit(v);
    // Refused, or not a number: back to what the part has.
    if (mounted) _text.text = _shown;
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    focusNode: _focus,
    textDirection: TextDirection.ltr,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]'))],
    decoration: const InputDecoration(isDense: true),
    onSubmitted: (_) => _commit(),
  );
}
