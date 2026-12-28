import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'export_file.dart';
import 'preferences.dart';

/// Asks how many of [parts] to cut from what, and saves a DXF for each
/// thickness, named after the [drawing]. [leftOut] solids can't be cut.
/// Returns the names of the files, or null when cancelled.
Future<String?> makeLasercut(
  BuildContext context, {
  required List<LasercutPart> parts,
  required String drawing,
  int leftOut = 0,
}) async {
  final files = await showDialog<List<_CutFile>>(
    context: context,
    builder: (context) =>
        _LasercutDialog(parts: parts, drawing: drawing, leftOut: leftOut),
  );
  final saved = <String>[];
  for (final f in files ?? const <_CutFile>[]) {
    if (!context.mounted) break;
    final name = await exportFile(
      context,
      encodeDxf(lasercutDrawing(f.parts)),
      name: f.name(drawing),
      label: appL10n(context).dxfFileType,
      mimeType: 'image/vnd.dxf',
    );
    if (name == null) break;
    saved.add(name);
  }
  return saved.isEmpty ? null : saved.join(', ');
}

/// The parts cut from one sheet.
class _CutFile {
  _CutFile(this.parts, this.material);

  List<LasercutPart> parts;
  String material;

  double get thickness => parts.first.thickness;
  bool get empty => parts.every((p) => p.quantity == 0);
  String name(String drawing) => lasercutFileName(drawing, thickness, material);
}

/// What was typed last, by thickness, for the next file.
const _materialsKey = 'lasercutMaterials';

class _LasercutDialog extends StatefulWidget {
  const _LasercutDialog({
    required this.parts,
    required this.drawing,
    required this.leftOut,
  });

  final List<LasercutPart> parts;
  final String drawing;
  final int leftOut;

  @override
  State<_LasercutDialog> createState() => _LasercutDialogState();
}

class _LasercutDialogState extends State<_LasercutDialog> {
  late final _preferences = Preferences.of(context);
  late final _materials = {
    if (_preferences.getJson(_materialsKey) case final Map<Object?, Object?> m)
      for (final MapEntry(:key, :value) in m.entries)
        if (value is String) '$key': value,
  };
  late final List<_CutFile> _files = () {
    final groups = <(String, String), List<LasercutPart>>{};
    for (final p in widget.parts) {
      (groups[(lasercutThickness(p.thickness), p.material)] ??= []).add(p);
    }
    return [
      for (final MapEntry(key: (thickness, material), value: parts)
          in groups.entries)
        _CutFile(
          parts,
          material.isEmpty ? _materials[thickness] ?? '' : material,
        ),
    ];
  }();

  void _save() {
    final files = [
      for (final f in _files)
        if (!f.empty) f,
    ];
    for (final f in files) {
      _materials[lasercutThickness(f.thickness)] = f.material;
    }
    _preferences.setJson(_materialsKey, _materials);
    // The same sheet after all, now that the materials are known.
    final merged = <String, _CutFile>{};
    for (final f in files) {
      final name = f.name(widget.drawing);
      final other = merged[name];
      merged[name] = other == null
          ? f
          : _CutFile([...other.parts, ...f.parts], f.material);
    }
    Navigator.pop(context, [...merged.values]);
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final size = NumberFormat('0.##', l.localeName);
    final small = theme.textTheme.bodySmall;

    Widget part(_CutFile f, int i) {
      final p = f.parts[i];
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 120,
              height: 64,
              child: CustomPaint(
                painter: _BlankPainter(
                  p,
                  theme.colorScheme.onSurface,
                  theme.colorScheme.error,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.name.isNotEmpty) Text(p.name),
                  Text('${size.format(p.width)} × ${size.format(p.height)}'),
                  for (final problem in p.problems)
                    Text(
                      flatProblemText(l, problem),
                      style: small?.copyWith(color: theme.colorScheme.error),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 80,
              child: TextFormField(
                initialValue: '${p.quantity}',
                decoration: InputDecoration(
                  labelText: l.lasercutQuantity,
                  isDense: true,
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                onChanged: (v) => setState(
                  () => f.parts[i] = p.copyWith(quantity: int.tryParse(v) ?? 0),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return CadAlertDialog(
      title: Text(l.lasercutFile),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, f) in _files.indexed) ...[
                if (i > 0) const Divider(height: 32),
                const SizedBox(height: 4),
                TextFormField(
                  initialValue: f.material,
                  decoration: InputDecoration(
                    labelText:
                        '${l.workshopMaterial}, '
                        '${lasercutThickness(f.thickness)}',
                    isDense: true,
                    helperText: f.empty ? ' ' : f.name(widget.drawing),
                    helperMaxLines: 3,
                  ),
                  onChanged: (v) => setState(() => f.material = v.trim()),
                ),
                const SizedBox(height: 8),
                for (var j = 0; j < f.parts.length; j++) part(f, j),
              ],
              if (widget.leftOut > 0) ...[
                const SizedBox(height: 12),
                Text(l.lasercutLeftOut(widget.leftOut), style: small),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: _files.every((f) => f.empty) ? null : _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}

String flatProblemText(AppLocalizations l, FlatPatternProblem p) => switch (p) {
  FlatPatternProblem.overlap => l.sheetProblemOverlap,
  FlatPatternProblem.holeOutside => l.sheetProblemHoleOutside,
  FlatPatternProblem.holeNearBend => l.sheetProblemHoleNearBend,
  FlatPatternProblem.formNoRoom => l.sheetProblemFormNoRoom,
};

/// A blank, as large as fits.
class _BlankPainter extends CustomPainter {
  const _BlankPainter(this.part, this.cut, this.bend);

  final LasercutPart part;
  final Color cut, bend;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      (size.width - 2) / part.width,
      (size.height - 2) / part.height,
    );
    Offset at(double x, double y) => Offset(
      size.width / 2 + (x - part.width / 2) * scale,
      size.height / 2 - (y - part.height / 2) * scale,
    );
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..color = cut;
    for (final loop in [part.outline, ...part.holes, ...part.forms]) {
      canvas.drawPath(
        Path()..addPolygon([
          for (final v in flattenLoop(loop, tolerance: 0.2 / scale))
            at(v.x, v.y),
        ], true),
        pen,
      );
    }
    pen.color = bend;
    for (final (CadVec3 a, CadVec3 b) in part.bends) {
      canvas.drawLine(at(a.x, a.y), at(b.x, b.y), pen);
    }
  }

  @override
  bool shouldRepaint(_BlankPainter old) =>
      old.part != part || old.cut != cut || old.bend != bend;
}
