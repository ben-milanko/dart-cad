import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart' show CadDensity;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';

/// The styles in the order nanoCAD lists them.
const viewStyles = [
  CadViewStyle.wireframe,
  CadViewStyle.hidden,
  CadViewStyle.shaded,
  CadViewStyle.shadedWithEdges,
  CadViewStyle.realistic,
  CadViewStyle.conceptual,
  CadViewStyle.shadesOfGray,
  CadViewStyle.xRay,
  CadViewStyle.sketchy,
];

String viewStyleName(AppLocalizations l, CadViewStyle s) => switch (s) {
  CadViewStyle.wireframe => l.styleWireframe,
  CadViewStyle.hidden => l.styleHidden,
  CadViewStyle.shaded => l.styleShaded,
  CadViewStyle.shadedWithEdges => l.styleShadedWithEdges,
  CadViewStyle.realistic => l.styleRealistic,
  CadViewStyle.conceptual => l.styleConceptual,
  CadViewStyle.shadesOfGray => l.styleShadesOfGray,
  CadViewStyle.xRay => l.styleXRay,
  CadViewStyle.sketchy => l.styleSketchy,
};

/// A button that names the [style] and opens a list of the others, with
/// [more] below them.
class ViewStyleMenu extends StatelessWidget {
  const ViewStyleMenu({
    super.key,
    required this.style,
    required this.onChanged,
    this.menu,
    this.onClose,
    this.more = const [],
  });

  final CadViewStyle style;
  final ValueChanged<CadViewStyle> onChanged;

  /// Opens the list from elsewhere.
  final MenuController? menu;

  /// When the list closes, with or without a choice.
  final VoidCallback? onClose;
  final List<Widget> more;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    return MenuAnchor(
      controller: menu,
      onClose: onClose,
      menuChildren: [
        for (final s in viewStyles)
          MenuItemButton(
            style: compactButton(context),
            autofocus: s == style,
            leadingIcon: Icon(s == style ? Icons.check : null, size: 14),
            onPressed: () => onChanged(s),
            child: Text(viewStyleName(l, s)),
          ),
        ...more,
      ],
      builder: (context, menu, _) => Tooltip(
        message: '${l.visualStyle} (VSCURRENT)',
        child: TextButton.icon(
          style: compactButton(context),
          icon: const Icon(Icons.contrast, size: 14),
          label: Text(viewStyleName(l, style)),
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      ),
    );
  }
}

/// The commands that set the styles.
const viewStyleCommands = {
  'VSWIREFRAME': CadViewStyle.wireframe,
  'VSHIDDEN': CadViewStyle.hidden,
  'VSSHADED': CadViewStyle.shaded,
  'VSSHADEDEDGES': CadViewStyle.shadedWithEdges,
  'VSREALISTIC': CadViewStyle.realistic,
  'VSCONCEPTUAL': CadViewStyle.conceptual,
  'VSGRAY': CadViewStyle.shadesOfGray,
  'VSXRAY': CadViewStyle.xRay,
  'VSSKETCHY': CadViewStyle.sketchy,
};

/// For the small bars over a drawing, and their menus: dense, but for
/// fingers.
ButtonStyle compactButton(BuildContext context) {
  final sizes = CadDensity.of(context);
  final texts = Theme.of(context).textTheme;
  return ButtonStyle(
    visualDensity: VisualDensity.standard,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    minimumSize: WidgetStatePropertyAll(Size(0, sizes.button)),
    padding: WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: sizes.dense ? 6 : 12),
    ),
    textStyle: WidgetStatePropertyAll(
      sizes.dense ? texts.labelMedium : texts.labelLarge,
    ),
    // The drawing is what should stand out.
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? null
          : Theme.of(context).colorScheme.onSurface,
    ),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(sizes.radius)),
    ),
  );
}

/// A small bar of buttons over a drawing.
class FloatingBar extends StatelessWidget {
  const FloatingBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow.withValues(alpha: 0.92),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CadDensity.of(context).radius),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    );
  }
}
