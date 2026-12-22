import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';

/// Model space in 3D, in place of the plan, with what it is seen from and
/// how over its top.
class ScenePane extends StatelessWidget {
  const ScenePane({
    super.key,
    required this.scene,
    required this.onClose,
    this.focusNode,
    this.keyInterceptor,
  });

  final CadSceneController scene;

  /// Back to the plan.
  final VoidCallback onClose;
  final FocusNode? focusNode;

  /// See [CadSceneView.keyInterceptor].
  final bool Function(KeyEvent event)? keyInterceptor;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    void then(VoidCallback act) {
      act();
      focusNode?.requestFocus();
    }

    final views = [
      (l.viewSouthwest, CadSceneController.southWest),
      (l.viewSoutheast, CadSceneController.southEast),
      (l.viewNortheast, CadSceneController.northEast),
      (l.viewNorthwest, CadSceneController.northWest),
      null,
      (l.sheetViewTop, CadSceneController.top),
      (l.viewBottom, CadSceneController.bottom),
      (l.sheetViewFront, CadSceneController.front),
      (l.viewBack, CadSceneController.back),
      (l.viewLeft, CadSceneController.left),
      (l.sheetViewRight, CadSceneController.right),
    ];
    String styleName(CadViewStyle s) => switch (s) {
      CadViewStyle.wireframe => l.styleWireframe,
      CadViewStyle.hidden => l.styleHidden,
      CadViewStyle.shaded => l.styleShaded,
      CadViewStyle.shadedWithEdges => l.styleShadedWithEdges,
    };

    return Stack(
      children: [
        Positioned.fill(
          child: CadSceneView(
            controller: scene,
            focusNode: focusNode,
            keyInterceptor: keyInterceptor,
          ),
        ),
        PositionedDirectional(
          top: 8,
          start: 8,
          end: 8,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(8),
              clipBehavior: Clip.antiAlias,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _Menu(
                    icon: Icons.view_in_ar,
                    label: l.viewFrom,
                    items: [
                      for (final v in views)
                        if (v == null)
                          const Divider(height: 1)
                        else
                          MenuItemButton(
                            onPressed: () => then(() => scene.fit(v.$2)),
                            child: Text(v.$1),
                          ),
                    ],
                  ),
                  ListenableBuilder(
                    listenable: scene,
                    builder: (context, _) => _Menu(
                      icon: Icons.contrast,
                      label: styleName(scene.style),
                      items: [
                        for (final s in CadViewStyle.values)
                          MenuItemButton(
                            leadingIcon: Icon(
                              s == scene.style ? Icons.check : null,
                              size: 18,
                            ),
                            onPressed: () => then(() => scene.style = s),
                            child: Text(styleName(s)),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l.zoomExtentsHome,
                    icon: const Icon(Icons.fit_screen),
                    onPressed: () => then(scene.fit),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.close, size: 18),
                    label: Text(l.backToPlan),
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({required this.icon, required this.label, required this.items});

  final IconData icon;
  final String label;
  final List<Widget> items;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: items,
    builder: (context, menu, _) => TextButton.icon(
      icon: Icon(icon, size: 18),
      label: Text(label),
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );
}
