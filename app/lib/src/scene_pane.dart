import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';

/// Where model space is seen from and how, in a corner of the plan and of
/// the turned view alike: choosing anything but the top as wires turns the
/// drawing in space.
class ViewBar extends StatelessWidget {
  const ViewBar({
    super.key,
    required this.scene,
    required this.onChange,
    required this.onPlan,
    required this.onAssembly,
  });

  /// The turned view, or null while the plan shows.
  final CadSceneController? scene;

  /// Changes the turned view, which is to be shown first if it isn't.
  final void Function(void Function(CadSceneController scene) change) onChange;

  /// Back to the plan.
  final VoidCallback onPlan;

  /// Opens or closes the panel for putting parts together.
  final VoidCallback onAssembly;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final views = [
      (l.sheetViewTop, CadSceneController.top),
      (l.viewBottom, CadSceneController.bottom),
      (l.sheetViewFront, CadSceneController.front),
      (l.viewBack, CadSceneController.back),
      (l.viewLeft, CadSceneController.left),
      (l.sheetViewRight, CadSceneController.right),
      null,
      (l.viewSouthwest, CadSceneController.southWest),
      (l.viewSoutheast, CadSceneController.southEast),
      (l.viewNortheast, CadSceneController.northEast),
      (l.viewNorthwest, CadSceneController.northWest),
    ];
    String styleName(CadViewStyle s) => switch (s) {
      CadViewStyle.wireframe => l.styleWireframe,
      CadViewStyle.hidden => l.styleHidden,
      CadViewStyle.shaded => l.styleShaded,
      CadViewStyle.shadedWithEdges => l.styleShadedWithEdges,
    };
    String viewName() {
      final s = scene;
      if (s == null) return l.sheetViewTop;
      for (final v in views) {
        if (v != null && s.looksFrom(v.$2)) return v.$1;
      }
      return l.viewFrom;
    }

    return ListenableBuilder(
      listenable: Listenable.merge([scene]),
      builder: (context, _) {
        final style = scene?.style ?? CadViewStyle.wireframe;
        final perspective = scene?.perspective ?? false;
        return Material(
          elevation: 1,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Menu(
                icon: Icons.view_in_ar,
                label: viewName(),
                tooltip: l.viewFrom,
                items: [
                  for (final v in views)
                    if (v == null)
                      const Divider(height: 1)
                    else
                      MenuItemButton(
                        onPressed: () => onChange((s) => s.fit(v.$2)),
                        child: Text(v.$1),
                      ),
                ],
              ),
              _Menu(
                icon: Icons.contrast,
                label: styleName(style),
                items: [
                  for (final s in CadViewStyle.values)
                    MenuItemButton(
                      leadingIcon: Icon(
                        s == style ? Icons.check : null,
                        size: 18,
                      ),
                      onPressed: () => onChange((c) => c.style = s),
                      child: Text(styleName(s)),
                    ),
                  const Divider(height: 1),
                  MenuItemButton(
                    leadingIcon: Icon(
                      perspective ? Icons.check : null,
                      size: 18,
                    ),
                    onPressed: () =>
                        onChange((c) => c.perspective = !perspective),
                    child: Text(l.viewPerspective),
                  ),
                ],
              ),
              if (scene != null) ...[
                TextButton.icon(
                  style: _compact,
                  icon: const Icon(Icons.handyman_outlined, size: 16),
                  label: Text(l.assembly),
                  onPressed: onAssembly,
                ),
                TextButton.icon(
                  style: _compact,
                  icon: const Icon(Icons.close, size: 16),
                  label: Text(l.backToPlan),
                  onPressed: onPlan,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

const _compact = ButtonStyle(
  visualDensity: VisualDensity.compact,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

class _Menu extends StatelessWidget {
  const _Menu({
    required this.icon,
    required this.label,
    required this.items,
    this.tooltip,
  });

  final IconData icon;
  final String label;
  final String? tooltip;
  final List<Widget> items;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: items,
    builder: (context, menu, _) {
      final button = TextButton.icon(
        style: _compact,
        icon: Icon(icon, size: 16),
        label: Text(label),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      );
      return tooltip == null
          ? button
          : Tooltip(message: tooltip, child: button);
    },
  );
}
