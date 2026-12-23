import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show OrbitCamera;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';

/// Where to look from; null for a line between them.
List<(String, OrbitCamera)?> _views(AppLocalizations l) => [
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

String _styleName(AppLocalizations l, CadViewStyle s) => switch (s) {
  CadViewStyle.wireframe => l.styleWireframe,
  CadViewStyle.hidden => l.styleHidden,
  CadViewStyle.shaded => l.styleShaded,
  CadViewStyle.shadedWithEdges => l.styleShadedWithEdges,
};

/// Changes a view that is turned in space, first turning it if it isn't.
typedef ChangeView = void Function(
  void Function(CadSceneController scene) change,
);

/// Menu items for where to look from.
List<Widget> viewItems(AppLocalizations l, ChangeView onChange) => [
  for (final v in _views(l))
    if (v == null)
      const Divider(height: 1)
    else
      MenuItemButton(
        onPressed: () => onChange((s) => s.fit(v.$2)),
        child: Text(v.$1),
      ),
];

/// Menu items for how [scene] is drawn, or the plan when that is null.
List<Widget> styleItems(
  AppLocalizations l,
  CadSceneController? scene,
  ChangeView onChange,
) {
  final style = scene?.style ?? CadViewStyle.wireframe;
  final perspective = scene?.perspective ?? false;
  return [
    for (final s in CadViewStyle.values)
      MenuItemButton(
        leadingIcon: Icon(s == style ? Icons.check : null, size: 18),
        onPressed: () => onChange((c) => c.style = s),
        child: Text(_styleName(l, s)),
      ),
    const Divider(height: 1),
    MenuItemButton(
      leadingIcon: Icon(perspective ? Icons.check : null, size: 18),
      onPressed: () => onChange((c) => c.perspective = !perspective),
      child: Text(l.viewPerspective),
    ),
  ];
}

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
  final ChangeView onChange;

  /// Back to the plan.
  final VoidCallback onPlan;

  /// Opens or closes the panel for putting parts together.
  final VoidCallback onAssembly;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final views = _views(l);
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
                items: viewItems(l, onChange),
              ),
              _Menu(
                icon: Icons.contrast,
                label: _styleName(l, style),
                items: styleItems(l, scene, onChange),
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
