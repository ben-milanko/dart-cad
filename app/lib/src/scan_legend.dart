import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import 'view_styles.dart';

/// Says what the colours of scans mean while they are compared with parts,
/// and how far the numbers can be trusted.
class ScanLegend extends StatelessWidget {
  const ScanLegend({super.key, required this.controller, this.onClosed});

  final CadViewController controller;
  final VoidCallback? onClosed;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final shown = controller.comparison;
      if (shown == null) return const SizedBox.shrink();
      final s = cadL10n(context);
      final theme = Theme.of(context);
      final sizes = CadDensity.of(context);
      final text = theme.textTheme.labelMedium;
      final faint = text?.copyWith(color: theme.colorScheme.onSurfaceVariant);
      // A round size needs no zeros at its end.
      final far = controller
          .formatLength(shown.scale)
          .replaceFirstMapped(
            RegExp(r'(\.\d*?)0+(?!\d)'),
            (m) => m[1] == '.' ? '' : m[1]!,
          );
      Widget part(Widget child) => Padding(
        padding: EdgeInsets.symmetric(
          horizontal: sizes.dense ? 6 : 10,
          vertical: sizes.dense ? 3 : 6,
        ),
        child: child,
      );
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: FloatingBar(
          children: [
            part(
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Text('${s.scanLegendInside} $far', style: text),
                  Container(
                    width: sizes.dense ? 110 : 130,
                    height: 10,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: LinearGradient(
                        colors: [
                          for (var i = -4; i <= 4; i++)
                            Color(0xFF000000 | shadeOf(i / 4)),
                        ],
                      ),
                    ),
                  ),
                  Text('$far ${s.scanLegendOutside}', style: text),
                ],
              ),
            ),
            if (shown.beyond >= 0.005)
              part(Text(s.scanLegendFar, style: faint)),
            TextButton(
              style: compactButton(context),
              onPressed: () {
                controller.comparison = null;
                onClosed?.call();
              },
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
            part(
              Text(
                s.noteScanDiffers(
                  controller.formatLength(shown.half),
                  controller.formatLength(shown.most),
                ),
                style: text,
              ),
            ),
            part(Text(s.noteScanUnproven, style: faint)),
          ],
        ),
      );
    },
  );
}
