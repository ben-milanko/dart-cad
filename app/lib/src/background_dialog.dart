import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'filter_dropdown.dart';
import 'property_grid.dart';

/// Lets the person choose what the model and the sheets are drawn on. The
/// drawing behind shows each choice at once.
Future<void> backgroundDialog(BuildContext context, CadViewController c) =>
    showDialog<void>(
      context: context,
      builder: (context) => ListenableBuilder(
        listenable: c.changes,
        builder: (context, _) {
          final l = appL10n(context);
          return CadAlertDialog(
            title: Text(l.backgroundColors),
            content: SizedBox(
              width: 340,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PropertyRow(
                    cadL10n(context).modelSpace,
                    _BackgroundField(
                      value: c.modelColor,
                      onChanged: (v) => c.modelColor = v,
                    ),
                  ),
                  PropertyRow(
                    l.pdfSheets,
                    _BackgroundField(
                      value: c.sheetColor,
                      onChanged: (v) => c.sheetColor = v,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.colorTypedHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.close),
              ),
            ],
          );
        },
      ),
    );

/// The colour written as `#F5F0E1`, `F5F0E1` or `245,240,225`, as 0xRRGGBB.
/// Null when it is none of these.
int? parseRgb(String text) {
  final t = text.trim();
  if (RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(t) case final m?) {
    return int.parse(m[1]!, radix: 16);
  }
  final m = RegExp(r'^(\d{1,3})[\s,;]+(\d{1,3})[\s,;]+(\d{1,3})$')
      .firstMatch(t);
  if (m == null) return null;
  var rgb = 0;
  for (var i = 1; i <= 3; i++) {
    final v = int.parse(m[i]!);
    if (v > 255) return null;
    rgb = rgb << 8 | v;
  }
  return rgb;
}

class _BackgroundField extends StatelessWidget {
  const _BackgroundField({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context), s = cadL10n(context);
    final named = {
      CadAids.sheetColorAtFirst: s.colorWhite,
      0xFBF6E6: l.colorCream,
      0xD9DCE0: s.colorLightGray,
      0x808080: s.colorGray,
      CadAids.modelColorAtFirst: l.themeDark,
      0x000000: l.colorBlack,
    };
    final hex = value.toRadixString(16).padLeft(6, '0').toUpperCase();
    return FilterDropdown<int>(
      value: value,
      choices: [
        for (final MapEntry(:key, value: name) in named.entries)
          DropdownChoice(key, name, leading: ColorSwatchBox(key)),
        if (!named.containsKey(value))
          DropdownChoice(value, '#$hex', leading: ColorSwatchBox(value)),
      ],
      onChanged: onChanged,
      onText: (text) {
        final rgb = parseRgb(text);
        if (rgb != null) onChanged(rgb);
        return rgb != null;
      },
    );
  }
}
