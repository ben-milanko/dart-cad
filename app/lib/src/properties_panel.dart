import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// AutoCAD's Properties palette: common properties of the selection
/// (layer, colour, linetype, lineweight) and the geometry of a single
/// object, all editable. With nothing selected it sets the current layer.
class PropertiesPanel extends StatelessWidget {
  const PropertiesPanel({super.key, required this.controller});

  final CadViewController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final sel = c.selection;
        final theme = Theme.of(context);
        final children = <Widget>[];
        if (sel.isEmpty) {
          children.addAll([
            _Header('No selection', theme),
            _Row(
              'Current layer',
              _LayerDropdown(
                c: c,
                value: c.currentLayer,
                onChanged: (l) => c.currentLayer = l,
              ),
            ),
            if (c.editable)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(
                  'Select objects to see and change their properties. '
                  'Click to pick, drag left-to-right for a window or '
                  'right-to-left for a crossing selection.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ]);
        } else {
          final types = <String, int>{};
          for (final e in sel) {
            types.update(entityTypeName(e), (n) => n + 1, ifAbsent: () => 1);
          }
          children.addAll([
            _Header(
              sel.length == 1
                  ? entityTypeName(sel.single)
                  : types.length == 1
                  ? '${types.keys.single} (${sel.length})'
                  : 'All (${sel.length})',
              theme,
            ),
            if (types.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  [
                    for (final MapEntry(:key, :value) in types.entries)
                      '$key $value',
                  ].join(' · '),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            _Section('General', theme),
            ..._general(c, sel),
            if (sel.length == 1) ..._geometry(c, sel.single, theme),
          ]);
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: children,
        );
      },
    );
  }

  static T? _same<T>(List<CadEntity> sel, T Function(CadEntityProps) f) {
    final v = f(sel.first.props);
    return sel.every((e) => f(e.props) == v) ? v : null;
  }

  List<Widget> _general(CadViewController c, List<CadEntity> sel) {
    final layer = _same(sel, (p) => p.layer);
    final color = _same(sel, (p) => p.color);
    final lw = _same(sel, (p) => p.lineweight);
    final lt = _same(sel, (p) => p.linetype.toString());
    return [
      _Row(
        'Layer',
        _LayerDropdown(
          c: c,
          value: layer,
          onChanged: (l) =>
              c.setSelectionProps((p) => p.copyWith(layer: l), label: 'Layer'),
        ),
      ),
      _Row(
        'Color',
        _ColorDropdown(
          value: color,
          onChanged: (v) =>
              c.setSelectionProps((p) => p.copyWith(color: v), label: 'Color'),
        ),
      ),
      _Row(
        'Linetype',
        DropdownButton<String>(
          isExpanded: true,
          isDense: true,
          underline: const SizedBox.shrink(),
          value: lt,
          hint: const Text('*VARIES*'),
          items: [
            for (final name in {
              'ByLayer',
              'ByBlock',
              'Continuous',
              ...c.drawing.linetypes.keys.where(
                (n) => !const {
                  'BYLAYER',
                  'BYBLOCK',
                  'CONTINUOUS',
                }.contains(n.toUpperCase()),
              ),
              ?lt,
            })
              DropdownMenuItem(
                value: name,
                child: Text(name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) {
            if (v == null) return;
            final ref = switch (v) {
              'ByLayer' => CadLinetypeRef.byLayer,
              'ByBlock' => CadLinetypeRef.byBlock,
              _ => CadLinetypeRef.named(v),
            };
            c.setSelectionProps(
              (p) => p.copyWith(linetype: ref),
              label: 'Linetype',
            );
          },
        ),
      ),
      _Row(
        'Lineweight',
        DropdownButton<int>(
          isExpanded: true,
          isDense: true,
          underline: const SizedBox.shrink(),
          value: lw,
          hint: const Text('*VARIES*'),
          items: [
            for (final w in {..._lineweights, ?lw})
              DropdownMenuItem(value: w, child: Text(_lwLabel(w))),
          ],
          onChanged: (v) {
            if (v == null) return;
            c.setSelectionProps(
              (p) => p.copyWith(lineweight: v),
              label: 'Lineweight',
            );
          },
        ),
      ),
    ];
  }

  static const _lineweights = [
    CadLineweight.byLayer,
    CadLineweight.byBlock,
    CadLineweight.byDefault,
    0,
    5,
    9,
    13,
    15,
    18,
    20,
    25,
    30,
    35,
    40,
    50,
    53,
    60,
    70,
    80,
    90,
    100,
    106,
    120,
    140,
    158,
    200,
    211,
  ];

  static String _lwLabel(int w) => switch (w) {
    CadLineweight.byLayer => 'ByLayer',
    CadLineweight.byBlock => 'ByBlock',
    CadLineweight.byDefault => 'Default',
    _ => '${(w / 100).toStringAsFixed(2)} mm',
  };

  List<Widget> _geometry(CadViewController c, CadEntity e, ThemeData theme) {
    String f(double v) => c.formatCoordinate(v);
    Widget num(String label, double v, CadEntity Function(double) apply) =>
        _Row(
          label,
          _NumberField(
            value: v,
            format: f,
            onSubmit: (x) => c.replaceEntity(e, apply(x), label: label),
          ),
        );
    Widget ro(String label, String v) => _Row(label, SelectableText(v));
    double deg(double r) {
      final d = r * 180 / math.pi % 360;
      return d < 0 ? d + 360 : d;
    }

    final out = <Widget>[_Section('Geometry', theme)];
    switch (e) {
      case CadLine(:final start, :final end):
        final d = end - start;
        out.addAll([
          num(
            'Start X',
            start.x,
            (v) =>
                CadLine(e.props, start: CadVec3(v, start.y, start.z), end: end),
          ),
          num(
            'Start Y',
            start.y,
            (v) =>
                CadLine(e.props, start: CadVec3(start.x, v, start.z), end: end),
          ),
          num(
            'End X',
            end.x,
            (v) =>
                CadLine(e.props, start: start, end: CadVec3(v, end.y, end.z)),
          ),
          num(
            'End Y',
            end.y,
            (v) =>
                CadLine(e.props, start: start, end: CadVec3(end.x, v, end.z)),
          ),
          ro('Length', c.formatLength(math.sqrt(d.x * d.x + d.y * d.y))),
          ro('Angle', '${deg(math.atan2(d.y, d.x)).toStringAsFixed(2)}°'),
        ]);
      case CadCircle(:final center, :final radius) when e.normal.isUnitZ:
        CadCircle mk({CadVec3? cen, double? r}) =>
            CadCircle(e.props, center: cen ?? center, radius: r ?? radius);
        out.addAll([
          num(
            'Center X',
            center.x,
            (v) => mk(cen: CadVec3(v, center.y, center.z)),
          ),
          num(
            'Center Y',
            center.y,
            (v) => mk(cen: CadVec3(center.x, v, center.z)),
          ),
          num('Radius', radius, (v) => mk(r: v.abs())),
          num('Diameter', radius * 2, (v) => mk(r: v.abs() / 2)),
          ro('Circumference', c.formatLength(2 * math.pi * radius)),
          ro('Area', (math.pi * radius * radius).toStringAsFixed(3)),
        ]);
      case CadArc(:final center, :final radius) when e.normal.isUnitZ:
        CadArc mk({CadVec3? cen, double? r, double? a0, double? a1}) => CadArc(
          e.props,
          center: cen ?? center,
          radius: r ?? radius,
          startAngle: a0 ?? e.startAngle,
          endAngle: a1 ?? e.endAngle,
        );
        var sweep = e.endAngle - e.startAngle;
        while (sweep <= 0) {
          sweep += 2 * math.pi;
        }
        out.addAll([
          num(
            'Center X',
            center.x,
            (v) => mk(cen: CadVec3(v, center.y, center.z)),
          ),
          num(
            'Center Y',
            center.y,
            (v) => mk(cen: CadVec3(center.x, v, center.z)),
          ),
          num('Radius', radius, (v) => mk(r: v.abs())),
          num(
            'Start angle',
            deg(e.startAngle),
            (v) => mk(a0: v * math.pi / 180),
          ),
          num('End angle', deg(e.endAngle), (v) => mk(a1: v * math.pi / 180)),
          ro('Arc length', c.formatLength(radius * sweep)),
        ]);
      case CadPolyline(:final vertices) when !e.is3d:
        var len = 0.0, area = 0.0;
        final n = vertices.length;
        for (var i = 0; i < (e.closed ? n : n - 1); i++) {
          final a = vertices[i], b = vertices[(i + 1) % n];
          len += math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
          area += a.x * b.y - b.x * a.y;
        }
        out.addAll([
          ro('Vertices', '$n'),
          _Row(
            'Closed',
            Align(
              alignment: Alignment.centerLeft,
              child: Switch(
                value: e.closed,
                onChanged: (v) => c.replaceEntity(
                  e,
                  CadPolyline(
                    e.props,
                    vertices: vertices,
                    closed: v,
                    elevation: e.elevation,
                    constantWidth: e.constantWidth,
                    normal: e.normal,
                  ),
                  label: 'Closed',
                ),
              ),
            ),
          ),
          num(
            'Global width',
            e.constantWidth,
            (v) => CadPolyline(
              e.props,
              vertices: vertices,
              closed: e.closed,
              elevation: e.elevation,
              constantWidth: v.abs(),
              normal: e.normal,
            ),
          ),
          ro('Length', c.formatLength(len)),
          if (e.closed) ro('Area', (area.abs() / 2).toStringAsFixed(3)),
        ]);
      case CadText():
        out.addAll([
          _Row(
            'Contents',
            _TextField(
              value: e.text,
              onSubmit: (v) =>
                  c.replaceEntity(e, copyText(e, text: v), label: 'Text'),
            ),
          ),
          num('Height', e.height, (v) => copyText(e, height: v.abs())),
          num(
            'Rotation',
            deg(e.rotation),
            (v) => copyText(e, rotation: v * math.pi / 180),
          ),
          ro('Position', '${f(e.position.x)}, ${f(e.position.y)}'),
          ro('Style', e.style),
        ]);
      case CadMText():
        out.addAll([
          _Row(
            'Contents',
            _TextField(
              value: e.text,
              multiline: true,
              onSubmit: (v) => c.replaceEntity(
                e,
                CadMText(
                  e.props,
                  text: v,
                  position: e.position,
                  height: e.height,
                  xAxis: e.xAxis,
                  width: e.width,
                  attachment: e.attachment,
                  style: e.style,
                  normal: e.normal,
                ),
                label: 'Text',
              ),
            ),
          ),
          ro('Height', c.formatLength(e.height)),
          ro('Position', '${f(e.position.x)}, ${f(e.position.y)}'),
        ]);
      case CadInsert():
        out.addAll([
          ro('Name', e.block),
          ro('Position', '${f(e.position.x)}, ${f(e.position.y)}'),
          ro(
            'Scale',
            '${e.scale.x.toStringAsPrecision(4)}, ${e.scale.y.toStringAsPrecision(4)}',
          ),
          ro('Rotation', '${deg(e.rotation).toStringAsFixed(2)}°'),
          if (e.attributes.isNotEmpty)
            for (final a in e.attributes) ro('Attribute', a.text),
        ]);
      case CadPoint(:final position):
        out.addAll([
          num(
            'X',
            position.x,
            (v) =>
                CadPoint(e.props, position: CadVec3(v, position.y, position.z)),
          ),
          num(
            'Y',
            position.y,
            (v) =>
                CadPoint(e.props, position: CadVec3(position.x, v, position.z)),
          ),
        ]);
      default:
        final b = c.pickIndex.boundsOf(e);
        if (b != null) {
          out.addAll([
            ro('Extents min', '${f(b.minX)}, ${f(b.minY)}'),
            ro('Extents max', '${f(b.maxX)}, ${f(b.maxY)}'),
          ]);
        }
    }
    return out;
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text, this.theme);
  final String text;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
    child: Text(text, style: theme.textTheme.titleSmall),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.text, this.theme);
  final String text;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
    color: theme.colorScheme.surfaceContainerHigh,
    child: Text(
      text,
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.child);
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: DefaultTextStyle.merge(
              style: theme.textTheme.bodyMedium,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Align(alignment: Alignment.centerLeft, child: child),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LayerDropdown extends StatelessWidget {
  const _LayerDropdown({
    required this.c,
    required this.value,
    required this.onChanged,
  });
  final CadViewController c;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final names = {...c.drawing.layers.keys, ?value}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return DropdownButton<String>(
      isExpanded: true,
      isDense: true,
      underline: const SizedBox.shrink(),
      value: value,
      hint: const Text('*VARIES*'),
      items: [
        for (final n in names)
          DropdownMenuItem(
            value: n,
            child: Row(
              children: [
                _Swatch(c.drawing.layer(n)?.color.rgb),
                const SizedBox(width: 8),
                Flexible(child: Text(n, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.rgb);
  final int? rgb;

  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      color: rgb == null ? null : Color(0xFF000000 | rgb!),
      border: Border.all(color: Theme.of(context).colorScheme.outline),
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

class _ColorDropdown extends StatelessWidget {
  const _ColorDropdown({required this.value, required this.onChanged});
  final CadColor? value;
  final ValueChanged<CadColor> onChanged;

  static const _named = <(CadColor, String)>[
    (CadColor.byLayer, 'ByLayer'),
    (CadColor.byBlock, 'ByBlock'),
    (CadIndexColor(1), 'Red'),
    (CadIndexColor(2), 'Yellow'),
    (CadIndexColor(3), 'Green'),
    (CadIndexColor(4), 'Cyan'),
    (CadIndexColor(5), 'Blue'),
    (CadIndexColor(6), 'Magenta'),
    (CadIndexColor(7), 'White'),
    (CadIndexColor(8), 'Grey'),
    (CadIndexColor(9), 'Light grey'),
  ];

  @override
  Widget build(BuildContext context) {
    final v = value;
    final entries = [
      ..._named,
      if (v != null && !_named.any((n) => n.$1 == v)) (v, v.toString()),
    ];
    return DropdownButton<CadColor>(
      isExpanded: true,
      isDense: true,
      underline: const SizedBox.shrink(),
      value: v,
      hint: const Text('*VARIES*'),
      items: [
        for (final (col, name) in entries)
          DropdownMenuItem(
            value: col,
            child: Row(
              children: [
                _Swatch(col.rgb),
                const SizedBox(width: 8),
                Text(name),
              ],
            ),
          ),
      ],
      onChanged: (c) {
        if (c != null) onChanged(c);
      },
    );
  }
}

/// A number that commits on Enter or when focus leaves.
class _NumberField extends StatefulWidget {
  const _NumberField({
    required this.value,
    required this.format,
    required this.onSubmit,
  });
  final double value;
  final String Function(double) format;
  final ValueChanged<double> onSubmit;

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final _text = TextEditingController(text: widget.format(widget.value));
  final _focus = FocusNode();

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
    if (!_focus.hasFocus) _text.text = widget.format(widget.value);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit() {
    final v = double.tryParse(_text.text.trim());
    if (v == null || !v.isFinite) {
      _text.text = widget.format(widget.value);
      return;
    }
    if (widget.format(v) != widget.format(widget.value)) widget.onSubmit(v);
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    focusNode: _focus,
    keyboardType: const TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    ),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[-0-9.eE]'))],
    decoration: const InputDecoration(isDense: true, border: InputBorder.none),
    onSubmitted: (_) => _commit(),
  );
}

class _TextField extends StatefulWidget {
  const _TextField({
    required this.value,
    required this.onSubmit,
    this.multiline = false,
  });
  final String value;
  final bool multiline;
  final ValueChanged<String> onSubmit;

  @override
  State<_TextField> createState() => _TextFieldState();
}

class _TextFieldState extends State<_TextField> {
  late final _text = TextEditingController(text: widget.value);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _text.text != widget.value) {
        widget.onSubmit(_text.text);
      }
    });
  }

  @override
  void didUpdateWidget(_TextField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus) _text.text = widget.value;
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    focusNode: _focus,
    minLines: 1,
    maxLines: widget.multiline ? 4 : 1,
    decoration: const InputDecoration(isDense: true, border: InputBorder.none),
    onSubmitted: (v) {
      if (v != widget.value) widget.onSubmit(v);
    },
  );
}

/// Edits a text entity's contents in a dialog (double-click on text).
Future<void> editTextDialog(
  BuildContext context,
  CadViewController c,
  CadEntity e,
) async {
  final String current;
  if (e is CadText) {
    current = e.text;
  } else if (e is CadMText) {
    current = e.text;
  } else {
    return;
  }
  final text = TextEditingController(text: current);
  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Edit text'),
      content: SizedBox(
        width: 420,
        child: TextField(
          controller: text,
          autofocus: true,
          minLines: 1,
          maxLines: e is CadMText ? 6 : 1,
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, text.text),
          child: const Text('OK'),
        ),
      ],
    ),
  );
  text.dispose();
  if (result == null || result == current) return;
  c.replaceEntity(
    e,
    e is CadText
        ? copyText(e, text: result)
        : CadMText(
            e.props,
            text: result,
            position: (e as CadMText).position,
            height: e.height,
            xAxis: e.xAxis,
            width: e.width,
            attachment: e.attachment,
            style: e.style,
            normal: e.normal,
          ),
    label: 'Edit text',
  );
}
