import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'assembly_model.dart';
import 'part_widgets.dart';

/// Beside the 3D view: everything for putting parts together.
class AssemblyPanel extends StatefulWidget {
  const AssemblyPanel({super.key, required this.model, this.onClose});

  final AssemblyModel model;

  /// With this it has a title and a button to close it.
  final VoidCallback? onClose;

  @override
  State<AssemblyPanel> createState() => _AssemblyPanelState();
}

class _AssemblyPanelState extends State<AssemblyPanel> {
  CadVec3 _by = CadVec3.zero, _step = CadVec3.zero;
  double _angle = 90;
  int _copies = 1;

  AssemblyModel get _m => widget.model;

  /// [row], which lights up the parts it is about.
  Widget _lit(List<ScenePart> parts, Widget row) => CadHighlightRegion(
    controller: _m.scene.drawing,
    highlight: () => CadHighlight(objects: [for (final p in parts) p.insert]),
    child: row,
  );

  String _name(ScenePart p) =>
      p.name ?? appL10n(context).assemblyPart(p.number);

  /// Three numbers side by side.
  Widget _vector(String label, CadVec3 v, ValueChanged<CadVec3> onChange) =>
      Padding(
        padding: panelInsets(context),
        child: Row(
          children: [
            for (final (i, axis) in ['X', 'Y', 'Z'].indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              Text(axis),
              const SizedBox(width: 6),
              Expanded(
                child: NumberField(
                  label: '$label $axis',
                  value: [v.x, v.y, v.z][i],
                  onSubmit: (n) => onChange(
                    CadVec3(
                      i == 0 ? n : v.x,
                      i == 1 ? n : v.y,
                      i == 2 ? n : v.z,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );

  Widget _buttons(List<Widget> children) => Padding(
    padding: panelInsets(context),
    child: Wrap(spacing: 8, runSpacing: 8, children: children),
  );

  Widget _text(String s, {Color? color}) => Padding(
    padding: panelInsets(context),
    child: Text(s, style: TextStyle(color: color)),
  );

  Future<void> _partsList() => showDialog<void>(
    context: context,
    builder: (context) => _PartsListDialog(model: _m, name: _name),
  );

  /// Takes what is being typed before acting on it.
  VoidCallback _then(VoidCallback act) => () {
    FocusScope.of(context).unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) act();
    });
  };

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: ListenableBuilder(
        listenable: _m,
        builder: (context, _) {
          final chosen = _m.selected;
          final fitting = _m.fitting;
          final some = chosen.isNotEmpty;
          return ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              if (widget.onClose != null)
                Row(
                  children: [
                    Expanded(child: PanelHeader(l.assembly)),
                    IconButton(
                      tooltip: l.close,
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: widget.onClose,
                    ),
                  ],
                ),
              if (_m.parts.isEmpty)
                _text(l.assemblyNoParts)
              else ...[
                _text(l.assemblyParts(_m.parts.length)),
                Padding(
                  padding: panelInsets(context),
                  child: SegmentedButton<AssemblyMode>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: AssemblyMode.select,
                        label: Text(l.assemblySelect),
                      ),
                      ButtonSegment(
                        value: AssemblyMode.drag,
                        label: Text(l.assemblyDrag),
                      ),
                      ButtonSegment(
                        value: AssemblyMode.fit,
                        label: Text(l.assemblyFit),
                      ),
                    ],
                    selected: {_m.mode},
                    onSelectionChanged: (s) => _m.mode = s.first,
                  ),
                ),
                switch (_m.mode) {
                  AssemblyMode.select => _text(l.assemblySelectHint),
                  AssemblyMode.drag => _text(l.assemblyDragHint),
                  AssemblyMode.fit => _text(
                    fitting == null
                        ? l.assemblyFitFirst
                        : l.assemblyFitSecond(_name(fitting)),
                  ),
                },
                if (_m.refused)
                  _text(l.assemblyRefused, color: theme.colorScheme.error),
                if (_m.fits.isNotEmpty) ...[
                  PanelHeader(l.assemblyFits),
                  for (final f in _m.fits) ...[
                    _lit(
                      [f.a, f.b],
                      ListTile(
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        selected: f.mate.id == _m.current?.mate.id,
                        contentPadding: const EdgeInsetsDirectional.only(
                          start: 16,
                          end: 4,
                        ),
                        title: Text('${_name(f.a)} + ${_name(f.b)}'),
                        onTap: () => _m.current = f,
                        trailing: IconButton(
                          tooltip: l.assemblyRemoveFit,
                          icon: const Icon(Icons.link_off, size: 16),
                          onPressed: () => _m.removeFit(f),
                        ),
                      ),
                    ),
                    if (f.mate.id == _m.current?.mate.id) ...[
                      PanelNumber(
                        l.assemblyDistance,
                        _m.distance,
                        (v) => _m.distance = v,
                      ),
                      _buttons([
                        OutlinedButton(
                          onPressed: _m.flip,
                          child: Text(l.assemblyFlip),
                        ),
                      ]),
                    ],
                  ],
                ],
                PanelHeader(l.assemblyCheck),
                _buttons([
                  FilledButton.tonal(
                    onPressed: _m.checking == null ? _m.checkClashes : null,
                    child: Text(l.assemblyClashes),
                  ),
                  OutlinedButton(
                    onPressed: _partsList,
                    child: Text(l.assemblyPartsList),
                  ),
                ]),
                if (_m.checking case final done?)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: LinearProgressIndicator(value: done),
                  ),
                if (_m.clashes case final found?) ...[
                  _text(
                    found.isEmpty
                        ? l.assemblyNoClash
                        : l.assemblyClashCount(found.length),
                  ),
                  if (_m.unsure > 0) _text(l.assemblyUnsure(_m.unsure)),
                  for (final (a, b, c) in found)
                    _lit(
                      [a, b],
                      ListTile(
                        dense: true,
                        title: Text('${_name(a)} + ${_name(b)}'),
                        subtitle: Text(
                          l.assemblyDepth(
                            _m.scene.drawing.formatLength(c.depth),
                          ),
                        ),
                        onTap: () => _m.show(c, a, b),
                      ),
                    ),
                ],
                PanelHeader(
                  some
                      ? l.assemblySelected(chosen.length)
                      : l.assemblyNoneSelected,
                ),
                CheckboxListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l.assemblyFixed),
                  value: _m.fixed,
                  onChanged: some ? (v) => _m.fixed = v! : null,
                ),
                _vector(l.assemblyMove, _by, (v) => setState(() => _by = v)),
                _buttons([
                  FilledButton.tonal(
                    onPressed: some ? _then(() => _m.move(_by)) : null,
                    child: Text(l.assemblyMove),
                  ),
                ]),
                PanelNumber(
                  l.assemblyAngle,
                  _angle,
                  (v) => setState(() => _angle = v),
                ),
                _buttons([
                  for (final (name, axis) in const [
                    ('X', CadVec3(1, 0, 0)),
                    ('Y', CadVec3(0, 1, 0)),
                    ('Z', CadVec3.unitZ),
                  ])
                    OutlinedButton(
                      onPressed: some
                          ? _then(() => _m.turn(axis, _angle * math.pi / 180))
                          : null,
                      child: Text(l.assemblyTurn(name)),
                    ),
                ]),
                PanelHeader(l.assemblyCopies),
                PanelNumber(
                  l.assemblyCount,
                  _copies.toDouble(),
                  (v) => setState(
                    () => _copies = v.round().clamp(1, AssemblyModel.maxCopies),
                  ),
                ),
                _text(l.assemblySpacing),
                _vector(
                  l.assemblySpacing,
                  _step,
                  (v) => setState(() => _step = v),
                ),
                _buttons([
                  FilledButton.tonal(
                    onPressed: some
                        ? _then(() => _m.copy(_copies, _step))
                        : null,
                    child: Text(l.assemblyCopy),
                  ),
                ]),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _PartsListDialog extends StatelessWidget {
  const _PartsListDialog({required this.model, required this.name});

  final AssemblyModel model;
  final String Function(ScenePart) name;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final heads = [l.assemblyItem, l.assemblyName, l.assemblyQuantity];
    final format = model.scene.drawing.formatLength;
    return CadAlertDialog(
      title: Text(l.assemblyPartsList),
      content: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            showCheckboxColumn: false,
            columns: [
              for (final h in [...heads, l.assemblySize])
                DataColumn(label: Text(h)),
            ],
            rows: [
              for (final (i, (part, n, size)) in model.partsCounted.indexed)
                DataRow(
                  onSelectChanged: (_) {
                    model.selectAll(part);
                    Navigator.pop(context);
                  },
                  cells: [
                    DataCell(Text('${i + 1}')),
                    DataCell(Text(name(part))),
                    DataCell(Text('$n')),
                    DataCell(Text(size.map(format).join(' × '))),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Clipboard.setData(
            ClipboardData(
              text: model.partsAsText([
                ...heads,
                l.propLength,
                l.propWidth,
                l.propHeight,
              ], name),
            ),
          ),
          child: Text(l.assemblyCopyList),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      ],
    );
  }
}

/// [view] with the panel for [model] beside it, or below it on a phone, while
/// there is one.
class AssemblyBeside extends StatelessWidget {
  const AssemblyBeside({
    super.key,
    required this.model,
    required this.onClose,
    required this.view,
  });

  final AssemblyModel? model;
  final VoidCallback onClose;
  final Widget view;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 640;
      return Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: view),
          if (model case final model?) ...[
            if (wide)
              const VerticalDivider(width: 1)
            else
              const Divider(height: 1),
            SizedBox(
              width: wide ? 320 : null,
              height: wide ? null : box.maxHeight / 2,
              child: AssemblyPanel(model: model, onClose: onClose),
            ),
          ],
        ],
      );
    },
  );
}
