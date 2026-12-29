import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart' show CadSceneCut;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'part_widgets.dart';
import 'view_styles.dart';

/// Moves the plane that [scene] is cut open with, and turns it round or off.
/// Nothing while it isn't cut.
class CutBar extends StatelessWidget {
  const CutBar({super.key, required this.scene, this.onClosed});

  final CadSceneController scene;
  final VoidCallback? onClosed;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: scene.cutting,
    builder: (context, cut, _) {
      final box = cut == null ? null : scene.modelBox;
      if (cut == null || box == null) return const SizedBox.shrink();
      final l = appL10n(context);
      final s = cadL10n(context);
      final dense = CadDensity.of(context).dense;
      // The same way whichever side is gone, and with the axes where it is
      // level with two of them. Then this is the coordinate on the third.
      final n = cut.normal;
      final most = [n.x, n.y, n.z].reduce((a, b) => a.abs() > b.abs() ? a : b);
      final way = most < 0 ? n * -1 : n;
      final now = cut.at.dot(way), middle = box.center.dot(way);
      final half = box.size * 0.5;
      final reach =
          way.x.abs() * half.x + way.y.abs() * half.y + way.z.abs() * half.z;
      void put(double to) =>
          scene.cut = CadSceneCut(cut.at + way * (to - now), n);
      return FloatingBar(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: Text(
              s.commandCutView,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
          SizedBox(
            width: dense ? 180 : 200,
            height: dense ? 24 : 40,
            child: Slider(
              value: now.clamp(middle - reach, middle + reach),
              min: middle - reach,
              max: math.max(middle + reach, middle - reach + 1e-9),
              onChanged: put,
            ),
          ),
          SizedBox(
            width: 84,
            child: NumberField(
              label: s.commandCutView,
              value: now,
              onSubmit: put,
            ),
          ),
          TextButton.icon(
            style: compactButton(context),
            icon: const Icon(Icons.flip, size: 14),
            label: Text(s.keywordFlip),
            onPressed: () => scene.cut = cut.flipped,
          ),
          IconButton(
            tooltip: l.cutViewOff,
            icon: const Icon(Icons.close, size: 14),
            onPressed: () {
              scene.cut = null;
              onClosed?.call();
            },
          ),
        ],
      );
    },
  );
}
