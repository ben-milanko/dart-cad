import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'dim_style_dialog.dart';
import 'filter_dropdown.dart';
import 'property_grid.dart';
import 'system_fonts.dart';
import 'text_prompt.dart';
import 'text_style_dialog.dart';
import 'viewport_panel.dart';

/// AutoCAD's Properties palette: common properties of the selection
/// (layer, colour, linetype, lineweight) and the geometry of a single
/// object, all editable. With nothing selected it sets the current layer.
class PropertiesPanel extends StatefulWidget {
  const PropertiesPanel({
    super.key,
    required this.controller,
    required this.fonts,
  });

  final CadViewController controller;

  /// What text can be put in.
  final SystemFonts fonts;

  @override
  State<PropertiesPanel> createState() => _PropertiesPanelState();
}

class _PropertiesPanelState extends State<PropertiesPanel> {
  CadViewController get _c => widget.controller;
  int _propsRevision = -1;
  Object? _key;
  int _depGen = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _depGen++;
  }

  Object _keyNow() {
    final c = _c;
    if (c.selection.isEmpty) {
      // With nothing selected, only the current layer and style lists show;
      // edits, undo/redo and space switches leave all of those alone unless
      // their tables themselves change.
      return (
        false,
        c.currentLayer,
        c.editable,
        c.dimStyle,
        c.textStyle,
        c.drawing.layers,
        c.drawing.dimStyles,
        c.drawing.textStyles,
      );
    }
    // Layer visibility/lock toggles don't change anything shown here.
    if (c.session.revision != _propsRevision &&
        c.session.lastLayerChange?.redraw != false) {
      _propsRevision = c.session.revision;
    }
    return (
      true,
      c.selectionVersion,
      _propsRevision,
      c.currentLayer,
      c.editable,
      c.space,
      c.activeViewport,
      c.dimStyle,
      c.textStyle,
    );
  }

  @override
  void initState() {
    super.initState();
    _c.changes.addListener(_changed);
  }

  @override
  void didUpdateWidget(PropertiesPanel old) {
    super.didUpdateWidget(old);
    if (identical(old.controller, _c)) return;
    old.controller.changes.removeListener(_changed);
    _propsRevision = -1;
    _key = null;
    _c.changes.addListener(_changed);
  }

  @override
  void dispose() {
    _c.changes.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    final next = _keyNow();
    if (next != _key) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final fonts = widget.fonts;
    _key = _keyNow();
    final sel = c.selection;
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    final l = appL10n(context);
    final s = cadL10n(context);
    final children = <Widget>[];
    if (sel.isEmpty) {
      children.addAll([
        _Header(l.noSelection, theme),
        PropertyRow(
          l.currentLayer,
          _LayerDropdown(
            c: c,
            value: c.currentLayer,
            onChanged: (l) => c.currentLayer = l,
          ),
        ),
        if (c.editable) ...[
          PropertyRow(l.dimStyle, DimStyleRow(controller: c)),
          ...textStyleRows(context, c, fonts),
        ],
        if (c.editable)
          Padding(
            padding: EdgeInsets.all(sizes.padding),
            child: Text(
              l.selectionHelp,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ]);
    } else {
      final byType = <Type, (CadEntity, int)>{};
      var allDim = true, allText = true, allInsert = true;
      for (final e in sel) {
        final t = e.runtimeType;
        final prev = byType[t];
        if (prev == null) {
          byType[t] = (e, 1);
          if (e is! CadDimension) allDim = false;
          if (e is! CadText && e is! CadMText) allText = false;
          if (e is! CadInsert) allInsert = false;
        } else {
          byType[t] = (prev.$1, prev.$2 + 1);
        }
      }
      final types = <String, int>{};
      for (final (sample, count) in byType.values) {
        types.update(
          entityTypeLabel(sample, s),
          (n) => n + count,
          ifAbsent: () => count,
        );
      }
      children.addAll([
        _Header(
          sel.length == 1
              ? types.keys.single
              : types.length == 1
              ? l.selectionOfType(types.keys.single, sel.length)
              : l.selectionAll(sel.length),
          theme,
        ),
        if (types.length > 1)
          Padding(
            padding: EdgeInsets.fromLTRB(sizes.padding, 0, sizes.padding, 6),
            child: Text(
              [
                for (final MapEntry(:key, :value) in types.entries)
                  l.typeCount(key, value),
              ].join(' · '),
              style: theme.textTheme.bodySmall,
            ),
          ),
        PropertySection(l.sectionGeneral, [
          ..._general(c, sel, l, s),
          if (allDim)
            PropertyRow(
              l.dimStyle,
              DimStyleRow(controller: c, dimensions: sel.cast()),
            ),
          if (allText) ...textStyleRows(context, c, fonts, texts: sel),
        ]),
        if (allInsert) ..._material(c, sel, l, s),
        if (sel.length == 1) ..._geometry(c, sel.single, l),
      ]);
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: children,
    );
  }

  List<Widget> _general(
    CadViewController c,
    List<CadEntity> sel,
    AppLocalizations l,
    DartCadViewerLocalizations s,
  ) {
    final first = sel.first.props;
    var layer = first.layer as String?;
    var color = first.color as CadColor?;
    var lw = first.lineweight as int?;
    var ltRef = first.linetype as CadLinetypeRef?;
    for (var i = 1; i < sel.length; i++) {
      final p = sel[i].props;
      if (layer != null && p.layer != layer) layer = null;
      if (color != null && p.color != color) color = null;
      if (lw != null && p.lineweight != lw) lw = null;
      if (ltRef != null && p.linetype != ltRef) ltRef = null;
      if (layer == null && color == null && lw == null && ltRef == null) break;
    }
    final lt = ltRef?.toString();
    final gen = _depGen;
    return [
      _Keep(
        key: const ValueKey('gen.layer'),
        when: (gen, c, c.drawing.layers, layer),
        builder: (_) => PropertyRow(
          l.propLayer,
          _LayerDropdown(
            c: c,
            value: layer,
            onChanged: (v) => c.setSelectionProps(
              (p) => p.copyWith(layer: v),
              label: l.propLayer,
            ),
          ),
        ),
      ),
      _Keep(
        key: const ValueKey('gen.color'),
        when: (gen, c, color),
        builder: (_) => PropertyRow(
          l.propColor,
          _ColorDropdown(
            value: color,
            onChanged: (v) => c.setSelectionProps(
              (p) => p.copyWith(color: v),
              label: l.propColor,
            ),
          ),
        ),
      ),
      _Keep(
        key: const ValueKey('gen.linetype'),
        when: (gen, c, c.drawing.linetypes, lt),
        builder: (_) => PropertyRow(
          l.propLinetype,
          FilterDropdown<String>(
            value: lt,
            hint: l.varies,
            choices: [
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
                DropdownChoice(name, switch (name) {
                  'ByLayer' => s.colorByLayer,
                  'ByBlock' => s.colorByBlock,
                  'Continuous' => s.linetypeContinuous,
                  _ => name,
                }),
            ],
            onChanged: (v) {
              final ref = switch (v) {
                'ByLayer' => CadLinetypeRef.byLayer,
                'ByBlock' => CadLinetypeRef.byBlock,
                _ => CadLinetypeRef.named(v),
              };
              c.setSelectionProps(
                (p) => p.copyWith(linetype: ref),
                label: l.propLinetype,
              );
            },
          ),
        ),
      ),
      _Keep(
        key: const ValueKey('gen.lineweight'),
        when: (gen, c, lw),
        builder: (_) => PropertyRow(
          l.propLineweight,
          FilterDropdown<int>(
            value: lw,
            hint: l.varies,
            choices: _lineweightChoices(lw, l, s),
            onChanged: (v) => c.setSelectionProps(
              (p) => p.copyWith(lineweight: v),
              label: l.propLineweight,
            ),
          ),
        ),
      ),
    ];
  }

  static String? _lwLocale;
  static List<DropdownChoice<int>> _lwBaseChoices = const [];

  static List<DropdownChoice<int>> _lineweightChoices(
    int? lw,
    AppLocalizations l,
    DartCadViewerLocalizations s,
  ) {
    if (_lwLocale != l.localeName) {
      _lwLocale = l.localeName;
      _lwBaseChoices = [
        for (final w in _lineweights) DropdownChoice(w, _lwLabel(w, l, s)),
      ];
    }
    if (lw == null || _lineweights.contains(lw)) return _lwBaseChoices;
    return [..._lwBaseChoices, DropdownChoice(lw, _lwLabel(lw, l, s))];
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

  static String _lwLabel(
    int w,
    AppLocalizations l,
    DartCadViewerLocalizations s,
  ) => switch (w) {
    CadLineweight.byLayer => s.colorByLayer,
    CadLineweight.byBlock => s.colorByBlock,
    CadLineweight.byDefault => s.lineweightDefault,
    _ => l.lineweightMm(formatDecimal(w / 100, 2, l.localeName)),
  };

  /// What the parts of [sel] are made of, when all of it is parts.
  List<Widget> _material(
    CadViewController c,
    List<CadEntity> sel,
    AppLocalizations l,
    DartCadViewerLocalizations s,
  ) {
    final counts = <CadBlock, int>{};
    for (final e in sel) {
      final block = e is CadInsert ? c.drawing.block(e.block) : null;
      if (block == null || !takesMaterial(block)) return const [];
      counts[block] = (counts[block] ?? 0) + 1;
    }
    final blocks = counts.keys.toList();
    final blocksKey = blocks.length == 1
        ? (blocks.single, counts[blocks.single]!)
        : Object.hashAll([
            for (final MapEntry(:key, :value) in counts.entries) ...[
              identityHashCode(key),
              value,
            ],
          ]);
    final gen = _depGen;
    return [
      _Keep(
        key: const ValueKey('section.material'),
        when: (gen, c, c.editable, blocksKey),
        builder: (_) {
          final parts = [for (final b in blocks) PartSource.decode(b.source)!];
          final first = parts.first;
          final material = first.material, density = first.density;
          final finish = first.look?.finish ?? CadFinish.plain;
          final same = parts.every((p) => p.material == material);
          final names = {
            for (final m in PartMaterial.all) m: materialName(m, s),
          };
          void change(PartSource Function(PartSource) to) =>
              changeMaterial(c, counts.keys.toSet(), to);
          double? totalMass = 0;
          for (final MapEntry(key: b, value: n) in counts.entries) {
            final m = massOfBlock(b, c.drawing.block);
            if (m == null) {
              totalMass = null;
              break;
            }
            totalMass = totalMass! + m * n;
          }
          return PropertySection(s.commandMaterial, [
            PropertyRow(
              s.commandMaterial,
              FilterDropdown<String>(
                value:
                    same && (material.isEmpty || names.containsValue(material))
                    ? material
                    : null,
                hint: same ? material : l.varies,
                choices: [
                  DropdownChoice('', s.keywordNone),
                  for (final MapEntry(key: m, value: name) in names.entries)
                    DropdownChoice(
                      name,
                      name,
                      leading: ColorSwatchBox(m.look.color),
                    ),
                ],
                onChanged: c.editable
                    ? (name) => change((p) => madeOfNamed(p, name))
                    : null,
                // One of their own, which weighs the same until told otherwise.
                onText: (name) {
                  if (name.trim().isEmpty) return false;
                  change((p) => madeOfNamed(p, name));
                  return true;
                },
              ),
            ),
            PropertyRow(
              s.keywordFinish,
              FilterDropdown<CadFinish>(
                value:
                    parts.every(
                      (p) => (p.look?.finish ?? CadFinish.plain) == finish,
                    )
                    ? finish
                    : null,
                hint: l.varies,
                choices: [
                  for (final f in CadFinish.values)
                    DropdownChoice(f, finishName(f, s)),
                ],
                onChanged: c.editable
                    ? (f) => change((p) => finishedAs(p, f))
                    : null,
              ),
            ),
            if (parts.every((p) => p.density == density))
              PropertyRow(
                l.propDensity,
                c.editable
                    ? _NumberField(
                        value: density ?? 0,
                        format: (v) => v == 0 ? '' : '$v',
                        onSubmit: (v) {
                          if (v > 0) change((p) => p.copyWith(density: v));
                        },
                      )
                    : Text(density == null ? '' : '$density'),
              ),
            if (totalMass != null)
              PropertyRow(l.propWeight, Text(massText(totalMass))),
          ]);
        },
      ),
    ];
  }

  List<Widget> _geometry(CadViewController c, CadEntity e, AppLocalizations l) {
    String f(double v) => c.formatCoordinate(v);
    final gen = _depGen;
    final kind = e.runtimeType;
    Widget num(
      String label,
      double v,
      CadEntity Function(CadEntity, double) apply,
    ) => _Keep(
      key: ValueKey((kind, label)),
      when: (gen, c, v, f(v)),
      builder: (_) => PropertyRow(
        label,
        _NumberField(
          value: v,
          format: f,
          onSubmit: (x) {
            if (c.selection.length != 1) return;
            final now = c.selection.single;
            if (now.runtimeType != kind) return;
            c.replaceEntity(now, apply(now, x), label: label);
          },
        ),
      ),
    );
    Widget ro(String label, String v) => _Keep(
      key: ValueKey((kind, label)),
      when: (gen, v),
      builder: (_) => PropertyRow(label, SelectableText(v), fixed: true),
    );
    double deg(double r) {
      final d = r * 180 / math.pi % 360;
      return d < 0 ? d + 360 : d;
    }

    final out = <Widget>[], attributes = <Widget>[];
    switch (e) {
      case CadLine(:final start, :final end):
        final d = end - start;
        out.addAll([
          num(l.propStartX, start.x, (now, v) {
            final cur = now as CadLine;
            return CadLine(
              cur.props,
              start: CadVec3(v, cur.start.y, cur.start.z),
              end: cur.end,
            );
          }),
          num(l.propStartY, start.y, (now, v) {
            final cur = now as CadLine;
            return CadLine(
              cur.props,
              start: CadVec3(cur.start.x, v, cur.start.z),
              end: cur.end,
            );
          }),
          num(l.propEndX, end.x, (now, v) {
            final cur = now as CadLine;
            return CadLine(
              cur.props,
              start: cur.start,
              end: CadVec3(v, cur.end.y, cur.end.z),
            );
          }),
          num(l.propEndY, end.y, (now, v) {
            final cur = now as CadLine;
            return CadLine(
              cur.props,
              start: cur.start,
              end: CadVec3(cur.end.x, v, cur.end.z),
            );
          }),
          ro(
            l.propLength,
            c.formatMeasurement(math.sqrt(d.x * d.x + d.y * d.y)),
          ),
          ro(l.propAngle, c.formatAngle(deg(math.atan2(d.y, d.x)), 2)),
        ]);
      case CadCircle(:final center, :final radius) when e.normal.isUnitZ:
        CadCircle mk(CadEntity now, {CadVec3? cen, double? r}) {
          final cur = now as CadCircle;
          return CadCircle(
            cur.props,
            center: cen ?? cur.center,
            radius: r ?? cur.radius,
          );
        }
        out.addAll([
          num(
            l.propCenterX,
            center.x,
            (now, v) => mk(
              now,
              cen: CadVec3(v, (now as CadCircle).center.y, now.center.z),
            ),
          ),
          num(
            l.propCenterY,
            center.y,
            (now, v) => mk(
              now,
              cen: CadVec3((now as CadCircle).center.x, v, now.center.z),
            ),
          ),
          num(l.propRadius, radius, (now, v) => mk(now, r: v.abs())),
          num(l.propDiameter, radius * 2, (now, v) => mk(now, r: v.abs() / 2)),
          ro(l.propCircumference, c.formatMeasurement(2 * math.pi * radius)),
          ro(l.propArea, c.formatArea(math.pi * radius * radius)),
        ]);
      case CadArc(:final center, :final radius) when e.normal.isUnitZ:
        CadArc mk(
          CadEntity now, {
          CadVec3? cen,
          double? r,
          double? a0,
          double? a1,
        }) {
          final cur = now as CadArc;
          return CadArc(
            cur.props,
            center: cen ?? cur.center,
            radius: r ?? cur.radius,
            startAngle: a0 ?? cur.startAngle,
            endAngle: a1 ?? cur.endAngle,
          );
        }
        var sweep = e.endAngle - e.startAngle;
        while (sweep <= 0) {
          sweep += 2 * math.pi;
        }
        out.addAll([
          num(
            l.propCenterX,
            center.x,
            (now, v) => mk(
              now,
              cen: CadVec3(v, (now as CadArc).center.y, now.center.z),
            ),
          ),
          num(
            l.propCenterY,
            center.y,
            (now, v) => mk(
              now,
              cen: CadVec3((now as CadArc).center.x, v, now.center.z),
            ),
          ),
          num(l.propRadius, radius, (now, v) => mk(now, r: v.abs())),
          num(
            l.propStartAngle,
            deg(e.startAngle),
            (now, v) => mk(now, a0: v * math.pi / 180),
          ),
          num(
            l.propEndAngle,
            deg(e.endAngle),
            (now, v) => mk(now, a1: v * math.pi / 180),
          ),
          ro(l.propArcLength, c.formatMeasurement(radius * sweep)),
        ]);
      case CadPolyline(:final vertices) when !e.is3d:
        final area = areaOf(e);
        final n = vertices.length;
        final len = polylineLength(e);
        out.addAll([
          ro(
            l.propVertices,
            NumberFormat.decimalPattern(l.localeName).format(n),
          ),
          PropertyRow(
            l.propClosed,
            OnOff(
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
                label: l.propClosed,
              ),
            ),
          ),
          num(l.propGlobalWidth, e.constantWidth, (now, v) {
            final cur = now as CadPolyline;
            return CadPolyline(
              cur.props,
              vertices: cur.vertices,
              closed: cur.closed,
              elevation: cur.elevation,
              constantWidth: v.abs(),
              normal: cur.normal,
            );
          }),
          ro(l.propLength, c.formatMeasurement(len)),
          if (area != null) ro(l.propArea, c.formatArea(area.area)),
        ]);
      case CadText():
        Widget toggle(
          String label,
          bool value,
          CadEntity Function(bool) apply,
        ) => PropertyRow(
          label,
          OnOff(
            value: value,
            onChanged: (v) => c.replaceEntity(e, apply(v), label: label),
          ),
        );
        out.addAll([
          if (e is CadAttributeDefinition) ...[
            PropertyRow(
              l.propTag,
              PropertyTextField(
                value: e.tag,
                onSubmit: (v) =>
                    c.replaceEntity(e, _defined(e, tag: v), label: l.propTag),
              ),
            ),
            PropertyRow(
              l.propPrompt,
              PropertyTextField(
                value: e.prompt,
                onSubmit: (v) => c.replaceEntity(
                  e,
                  _defined(e, prompt: v),
                  label: l.propPrompt,
                ),
              ),
            ),
            toggle(
              l.propInvisible,
              e.hidden,
              (v) => copyDefinition(e, hidden: v),
            ),
            toggle(
              l.propConstant,
              e.constant,
              (v) => copyDefinition(e, constant: v),
            ),
          ],
          PropertyRow(
            e is CadAttributeDefinition ? l.propDefault : l.propContents,
            PropertyTextField(
              value: e.text,
              onSubmit: (v) =>
                  c.replaceEntity(e, copyText(e, text: v), label: l.editText),
            ),
          ),
          num(
            l.propHeight,
            e.height,
            (now, v) => copyText(now as CadText, height: v.abs()),
          ),
          num(
            l.propRotation,
            deg(e.rotation),
            (now, v) => copyText(now as CadText, rotation: v * math.pi / 180),
          ),
          ro(l.propPosition, '${f(e.position.x)}, ${f(e.position.y)}'),
        ]);
      case CadMText():
        out.addAll([
          PropertyRow(
            l.propContents,
            PropertyTextField(
              value: e.text,
              multiline: true,
              onSubmit: (v) =>
                  c.replaceEntity(e, copyMText(e, text: v), label: l.editText),
            ),
          ),
          num(
            l.propHeight,
            e.height,
            (now, v) => copyMText(now as CadMText, height: v.abs()),
          ),
          ro(l.propPosition, '${f(e.position.x)}, ${f(e.position.y)}'),
        ]);
      case CadInsert(:final position, :final scale):
        // A dimension's block sits at the origin, and one turned out of the
        // drawing plane has coordinates of its own.
        final placeable = e.normal.isUnitZ && !e.block.startsWith('*');
        out.addAll([
          ro(l.propName, e.block),
          if (placeable) ...[
            num(
              l.propPointX,
              position.x,
              (now, v) => placeInsert(now as CadInsert, x: v),
            ),
            num(
              l.propPointY,
              position.y,
              (now, v) => placeInsert(now as CadInsert, y: v),
            ),
            num(
              l.propScaleX,
              scale.x,
              (now, v) => placeInsert(now as CadInsert, scaleX: v),
            ),
            num(
              l.propScaleY,
              scale.y,
              (now, v) => placeInsert(now as CadInsert, scaleY: v),
            ),
            num(
              l.propRotation,
              deg(e.rotation),
              (now, v) =>
                  placeInsert(now as CadInsert, rotation: v * math.pi / 180),
            ),
          ] else ...[
            ro(l.propPosition, '${f(position.x)}, ${f(position.y)}'),
            ro(
              l.propScale,
              '${scale.x.toStringAsPrecision(4)}, ${scale.y.toStringAsPrecision(4)}',
            ),
            ro(l.propRotation, c.formatAngle(deg(e.rotation), 2)),
          ],
        ]);
        attributes.addAll([
          for (final (i, a) in e.attributes.indexed)
            if (_isConstant(a))
              ro(_attributeName(a, l), a.text)
            else
              PropertyRow(
                _attributeName(a, l),
                PropertyTextField(
                  value: a.text,
                  onSubmit: (v) => c.replaceEntity(
                    e,
                    withAttributeValues(e, [
                      for (var k = 0; k < i; k++) null,
                      v,
                    ]),
                    label: l.editAttributes,
                  ),
                ),
              ),
        ]);
      case CadDimension():
        out.addAll([
          PropertyRow(
            l.propContents,
            PropertyTextField(
              // What was typed over the measurement, or the measurement.
              value: e.text.isEmpty ? '<>' : e.text,
              onSubmit: (v) {
                final next = e
                    .copyWith(text: v.trim() == '<>' ? '' : v)
                    .redrawn();
                if (next != null) c.replaceEntity(e, next, label: l.editText);
              },
            ),
          ),
          if (e.measurement case final m?)
            ro(
              e.isAngular ? l.propAngle : l.propLength,
              e.isAngular ? c.formatAngle(deg(m), 2) : c.formatMeasurement(m),
            ),
        ]);
      case CadViewport(:final center):
        CadViewport sized(CadViewport cur, double width, double height) {
          final b = viewportBounds(cur);
          return resizeViewport(
            cur,
            CadBounds()
              ..add(b.minX, b.maxY)
              ..add(b.minX + width, b.maxY - height),
          );
        }
        out.addAll([
          ...viewportRows(l, c, e),
          num(
            l.propCenterX,
            center.x,
            (now, v) => transformEntity(
              now,
              CadTransforms.move(v - (now as CadViewport).center.x, 0),
            ),
          ),
          num(
            l.propCenterY,
            center.y,
            (now, v) => transformEntity(
              now,
              CadTransforms.move(0, v - (now as CadViewport).center.y),
            ),
          ),
          num(l.propWidth, e.width, (now, v) {
            final cur = now as CadViewport;
            return sized(cur, v.abs(), cur.height);
          }),
          num(l.propHeight, e.height, (now, v) {
            final cur = now as CadViewport;
            return sized(cur, cur.width, v.abs());
          }),
          if (e.frozenLayers.isNotEmpty)
            ro(l.propFrozenLayers, e.frozenLayers.join(', ')),
        ]);
      case CadPoint(:final position):
        out.addAll([
          num(l.propPointX, position.x, (now, v) {
            final cur = now as CadPoint;
            return CadPoint(
              cur.props,
              position: CadVec3(v, cur.position.y, cur.position.z),
            );
          }),
          num(l.propPointY, position.y, (now, v) {
            final cur = now as CadPoint;
            return CadPoint(
              cur.props,
              position: CadVec3(cur.position.x, v, cur.position.z),
            );
          }),
        ]);
      default:
        final b = c.pickIndex.boundsOf(e);
        if (b != null) {
          out.addAll([
            ro(l.propExtentsMin, '${f(b.minX)}, ${f(b.minY)}'),
            ro(l.propExtentsMax, '${f(b.maxX)}, ${f(b.maxY)}'),
            if (areaOf(e) case final a?) ro(l.propArea, c.formatArea(a.area)),
          ]);
        }
    }
    return [
      PropertySection(l.sectionGeometry, out),
      if (attributes.isNotEmpty)
        PropertySection(l.sectionAttributes, attributes),
    ];
  }
}

/// Caches the widget built by [builder] as long as [when] is equal to the
/// previous build's [when], so Flutter skips rebuilding unchanged property rows.
class _Keep extends StatefulWidget {
  const _Keep({super.key, required this.when, required this.builder});

  final Object when;
  final WidgetBuilder builder;

  @override
  State<_Keep> createState() => _KeepState();
}

class _KeepState extends State<_Keep> {
  Widget? _built;

  @override
  void didUpdateWidget(_Keep old) {
    super.didUpdateWidget(old);
    if (old.when != widget.when) _built = null;
  }

  @override
  Widget build(BuildContext context) => _built ??= widget.builder(context);
}

class _Header extends StatelessWidget {
  const _Header(this.text, this.theme);
  final String text;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final sizes = CadDensity.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        sizes.padding,
        sizes.dense ? 4 : 14,
        sizes.padding,
        sizes.dense ? 4 : 6,
      ),
      child: Text(text, style: theme.textTheme.titleSmall),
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

  static final _cachedChoices = Expando<List<DropdownChoice<String>>>();

  static List<DropdownChoice<String>> _choicesFor(CadDrawing d, String? value) {
    final base = _cachedChoices[d.layers] ??= () {
      final names = d.layers.keys.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return [
        for (final n in names)
          DropdownChoice(n, n, leading: ColorSwatchBox(d.layer(n)?.color.rgb)),
      ];
    }();
    if (value == null || d.layers.containsKey(value)) return base;
    final out = [
      ...base,
      DropdownChoice(value, value, leading: const ColorSwatchBox(null)),
    ]..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return FilterDropdown<String>(
      value: value,
      hint: appL10n(context).varies,
      choices: _choicesFor(c.drawing, value),
      onChanged: onChanged,
    );
  }
}

class _ColorDropdown extends StatelessWidget {
  const _ColorDropdown({required this.value, required this.onChanged});
  final CadColor? value;
  final ValueChanged<CadColor> onChanged;

  static const _named = <CadColor>[
    CadColor.byLayer,
    CadColor.byBlock,
    CadIndexColor(1),
    CadIndexColor(2),
    CadIndexColor(3),
    CadIndexColor(4),
    CadIndexColor(5),
    CadIndexColor(6),
    CadIndexColor(7),
    CadIndexColor(8),
    CadIndexColor(9),
  ];

  @override
  Widget build(BuildContext context) {
    final v = value;
    final s = cadL10n(context);
    final entries = [
      for (final c in _named) (c, colorLabel(c, s)!),
      if (v != null && !_named.contains(v)) (v, v.toString()),
    ];
    return FilterDropdown<CadColor>(
      value: v,
      hint: appL10n(context).varies,
      choices: [
        for (final (col, name) in entries)
          DropdownChoice(col, name, leading: ColorSwatchBox(col.rgb)),
      ],
      onChanged: onChanged,
    );
  }
}

/// Menu items for the usual plot scales, the current one ticked.
List<Widget> plotScaleItems(double scale, ValueChanged<double> onPick) => [
  for (final s in plotScales)
    MenuItemButton(
      trailingIcon: (s - scale).abs() <= 1e-9 * s
          ? const Icon(Icons.check, size: 18)
          : null,
      onPressed: () => onPick(s),
      child: Text(formatPlotScale(s)),
    ),
];

/// The scale of a viewport: typed as `1:50`, or picked from the usual ones.
class PlotScaleField extends StatelessWidget {
  const PlotScaleField({
    super.key,
    required this.scale,
    required this.locked,
    required this.onSubmit,
  });

  /// A fraction of true size.
  final double scale;
  final bool locked;
  final ValueChanged<double> onSubmit;

  @override
  Widget build(BuildContext context) {
    final text = formatPlotScale(scale);
    if (locked) return Text(text);
    return FilterDropdown<double>(
      tooltip: appL10n(context).propScale,
      value: plotScales.where((s) => (s - scale).abs() <= 1e-9 * s).firstOrNull,
      hint: text,
      choices: [
        for (final s in plotScales) DropdownChoice(s, formatPlotScale(s)),
      ],
      onChanged: onSubmit,
      onText: (v) {
        final next = parsePlotScale(v);
        if (next != null) onSubmit(next);
        return next != null;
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

  static final _formatters = [
    FilteringTextInputFormatter.allow(RegExp(r'[-0-9.eE]')),
  ];

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    focusNode: _focus,
    keyboardType: const TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    ),
    inputFormatters: _formatters,
    style: Theme.of(context).textTheme.bodyMedium,
    decoration: propertyField(context),
    onSubmitted: (_) => _commit(),
  );
}

/// A text that commits on Enter or when focus leaves.
class PropertyTextField extends StatefulWidget {
  const PropertyTextField({
    super.key,
    required this.value,
    required this.onSubmit,
    this.multiline = false,
  });
  final String value;
  final bool multiline;
  final ValueChanged<String> onSubmit;

  @override
  State<PropertyTextField> createState() => _PropertyTextFieldState();
}

class _PropertyTextFieldState extends State<PropertyTextField> {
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
  void didUpdateWidget(PropertyTextField old) {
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
    style: Theme.of(context).textTheme.bodyMedium,
    decoration: propertyField(context),
    onSubmitted: (v) {
      if (v != widget.value) widget.onSubmit(v);
    },
  );
}

bool _isConstant(CadText a) => a is CadAttribute && a.constant;

String _attributeName(CadText a, AppLocalizations l) =>
    a is CadAttribute && a.tag.isNotEmpty ? a.tag : l.propAttribute;

/// Double-click on [e]: edits a text's contents, a block's attributes or an
/// attribute's definition. A block without attributes opens for editing.
Future<void> editEntityDialog(
  BuildContext context,
  CadViewController c,
  CadEntity e,
) => switch (e) {
  CadInsert(attributes: []) => Future.sync(() => c.editBlock(e.block)),
  CadInsert() => editAttributesDialog(context, c, e),
  CadAttributeDefinition() => editDefinitionDialog(context, c, e),
  _ => editTextDialog(context, c, e),
};

/// Edits the attribute values of [e], all in one step. Nothing happens
/// when it has none.
Future<void> editAttributesDialog(
  BuildContext context,
  CadViewController c,
  CadInsert e,
) async {
  if (e.attributes.isEmpty) return;
  final label = appL10n(context).editAttributes;
  final prompts = {
    for (final d
        in c.drawing.block(e.block)?.attributeDefinitions ??
            const <CadAttributeDefinition>[])
      d.tag.toUpperCase(): d.prompt,
  };
  // The block's question, unless it only repeats the tag.
  String? prompt(CadText a) {
    final tag = a is CadAttribute ? a.tag.toUpperCase() : '';
    final p = prompts[tag] ?? '';
    return p.isEmpty || p.toUpperCase() == tag ? null : p;
  }

  final l = appL10n(context);
  final values = await _promptFields(
    context,
    title: '$label: ${e.block}',
    fields: [
      for (final a in e.attributes)
        (
          label: _attributeName(a, l),
          value: a.text,
          helper: prompt(a),
          enabled: !_isConstant(a),
        ),
    ],
  );
  if (values == null) return;
  c.replaceEntity(e, withAttributeValues(e, values), label: label);
}

/// Edits what the attribute definition [e] is called and asks for.
Future<void> editDefinitionDialog(
  BuildContext context,
  CadViewController c,
  CadAttributeDefinition e,
) async {
  final l = appL10n(context);
  final values = await _promptFields(
    context,
    title: l.editDefinition,
    fields: [
      for (final (label, value) in [
        (l.propTag, e.tag),
        (l.propPrompt, e.prompt),
        (l.propDefault, e.text),
      ])
        (label: label, value: value, helper: null, enabled: true),
    ],
  );
  if (values == null) return;
  final [tag, prompt, text] = values;
  c.replaceEntity(
    e,
    _defined(e, tag: tag, prompt: prompt, text: text),
    label: l.editDefinition,
  );
}

/// [d] with what was typed. A tag has no spaces, and an empty one is
/// ignored.
CadAttributeDefinition _defined(
  CadAttributeDefinition d, {
  String? tag,
  String? prompt,
  String? text,
}) {
  final name = tag?.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '_');
  return copyDefinition(
    copyText(d, text: text) as CadAttributeDefinition,
    tag: name == null || name.isEmpty ? null : name,
    prompt: prompt,
  );
}

typedef _Field = ({String label, String value, String? helper, bool enabled});

/// Asks for a line of text for each of [fields]. Null when cancelled or
/// nothing was changed.
Future<List<String>?> _promptFields(
  BuildContext context, {
  required String title,
  required List<_Field> fields,
}) async {
  final values = await showDialog<List<String>>(
    context: context,
    builder: (context) => _FieldsDialog(title: title, fields: fields),
  );
  if (values == null) return null;
  for (final (i, f) in fields.indexed) {
    if (values[i] != f.value) return values;
  }
  return null;
}

/// Pops the values in the order of [fields].
class _FieldsDialog extends StatefulWidget {
  const _FieldsDialog({required this.title, required this.fields});

  final String title;
  final List<_Field> fields;

  @override
  State<_FieldsDialog> createState() => _FieldsDialogState();
}

class _FieldsDialogState extends State<_FieldsDialog> {
  late final _texts = [
    for (final f in widget.fields) TextEditingController(text: f.value),
  ];

  @override
  void dispose() {
    for (final t in _texts) {
      t.dispose();
    }
    super.dispose();
  }

  void _accept() => Navigator.pop(context, [for (final t in _texts) t.text]);

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final first = widget.fields.indexWhere((f) => f.enabled);
    final last = widget.fields.lastIndexWhere((f) => f.enabled);
    return CadAlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, f) in widget.fields.indexed)
                TextField(
                  controller: _texts[i],
                  autofocus: i == first,
                  enabled: f.enabled,
                  textInputAction: i == last
                      ? TextInputAction.done
                      : TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: f.label,
                    helperText: f.helper,
                  ),
                  onSubmitted: i == last ? (_) => _accept() : null,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _accept, child: Text(l.ok)),
      ],
    );
  }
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
  final label = appL10n(context).editText;
  final result = await promptText(
    context,
    title: appL10n(context).editText,
    initial: current,
    maxLines: e is CadMText ? 6 : 1,
  );
  if (result == null || result == current) return;
  c.replaceEntity(
    e,
    e is CadText
        ? copyText(e, text: result)
        : copyMText(e as CadMText, text: result),
    label: label,
  );
}
