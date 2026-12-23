import 'package:material_ui/material_ui.dart';

/// The sizes of the interface: one place for how tall a row is, how large
/// its text and icons are and how much room lies between them.
///
/// Desktop programs for drawing are dense, as the pointer is exact and the
/// drawing wants the screen. Fingers need more, so phones and tablets keep
/// Material's sizes. [CadDensity.of] gives the ones to use, and [applyTo]
/// makes the ordinary widgets (buttons, menus, fields, lists) follow them,
/// so most code needs neither sizes nor a visual density of its own.
@immutable
class CadDensity extends ThemeExtension<CadDensity> {
  const CadDensity({
    required this.dense,
    required this.text,
    required this.smallText,
    required this.titleText,
    required this.icon,
    required this.button,
    required this.row,
    required this.menuRow,
    required this.field,
    required this.topBar,
    required this.statusBar,
    required this.palette,
    required this.gap,
    required this.padding,
    required this.dialogPadding,
    required this.radius,
  });

  /// For a mouse: close to nanoCAD and AutoCAD.
  static const desktop = CadDensity(
    dense: true,
    text: 12,
    smallText: 11,
    titleText: 14,
    icon: 16,
    button: 24,
    row: 22,
    menuRow: 24,
    field: 24,
    topBar: 36,
    statusBar: 22,
    palette: 34,
    gap: 4,
    padding: 8,
    dialogPadding: 12,
    radius: 3,
  );

  /// For fingers.
  static const touch = CadDensity(
    dense: false,
    text: 14,
    smallText: 12,
    titleText: 16,
    icon: 20,
    button: 40,
    row: 36,
    menuRow: 48,
    field: 40,
    topBar: 56,
    statusBar: 28,
    palette: 52,
    gap: 8,
    padding: 16,
    dialogPadding: 24,
    radius: 8,
  );

  /// Whether these are the sizes for a mouse.
  final bool dense;

  /// Text of rows, menus, fields and buttons.
  final double text;

  /// Labels beside values, section headings and hints.
  final double smallText;

  /// Titles of dialogs and pages.
  final double titleText;

  /// Icons in buttons, rows and menus.
  final double icon;

  /// Width and height of an icon button, and height of any other.
  final double button;

  /// Height of a row in a panel or list.
  final double row;

  /// Height of an item in a menu or dropdown.
  final double menuRow;

  /// Height of a boxed text field or dropdown.
  final double field;

  /// Height of the bar along the top of a page.
  final double topBar;

  /// Height of the bar along the bottom.
  final double statusBar;

  /// Width of a vertical strip of tools.
  final double palette;

  /// Between things that belong together, such as an icon and its text.
  final double gap;

  /// From the edge of a panel to what is in it.
  final double padding;

  /// From the edge of a dialog to what is in it.
  final double dialogPadding;

  /// Corners of buttons and fields.
  final double radius;

  /// For buttons that name a visual density themselves: tight with
  /// Material's sizes, while the desktop sizes are already final.
  VisualDensity get tight =>
      dense ? VisualDensity.standard : VisualDensity.compact;

  /// The sizes for [platform]: [touch] on phones and tablets.
  static CadDensity forPlatform(TargetPlatform platform) => switch (platform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.fuchsia => touch,
    TargetPlatform.linux ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => desktop,
  };

  /// The sizes in use at [context].
  static CadDensity of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<CadDensity>() ?? forPlatform(theme.platform);
  }

  /// [theme] with these sizes, here and in Material's own widgets.
  ThemeData applyTo(ThemeData theme) {
    if (!dense) {
      return theme.copyWith(extensions: [...theme.extensions.values, this]);
    }
    final scheme = theme.colorScheme;
    final t = theme.textTheme;
    TextStyle? size(TextStyle? s, double v, [FontWeight? w]) =>
        s?.copyWith(fontSize: v, height: 1.3, letterSpacing: 0, fontWeight: w);
    final texts = t.copyWith(
      headlineMedium: size(t.headlineMedium, titleText + 6),
      headlineSmall: size(t.headlineSmall, titleText, FontWeight.w600),
      titleLarge: size(t.titleLarge, titleText, FontWeight.w600),
      titleMedium: size(t.titleMedium, text + 1),
      titleSmall: size(t.titleSmall, text, FontWeight.w600),
      bodyLarge: size(t.bodyLarge, text),
      bodyMedium: size(t.bodyMedium, text),
      bodySmall: size(t.bodySmall, smallText),
      labelLarge: size(t.labelLarge, text),
      labelMedium: size(t.labelMedium, smallText),
      labelSmall: size(t.labelSmall, smallText - 1),
    );
    // Widgets take their text from the theme, so none is repeated below.
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    ButtonStyle style(double height, double side) => ButtonStyle(
      visualDensity: VisualDensity.standard,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      minimumSize: WidgetStatePropertyAll(Size(0, height)),
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: side)),
      iconSize: WidgetStatePropertyAll(icon),
      shape: WidgetStatePropertyAll(shape),
    );
    final button = style(this.button, padding + 2);
    final menuItem = style(menuRow, padding);
    // Thin lines, not shadows, set off what lies over the drawing.
    final line = BorderSide(color: scheme.outlineVariant);
    final raised = shape.copyWith(side: line);
    const tightest = VisualDensity(horizontal: -4, vertical: -4);
    const menuEdge = EdgeInsets.symmetric(vertical: 3);
    return theme.copyWith(
      extensions: [...theme.extensions.values, this],
      textTheme: texts,
      visualDensity: tightest,
      checkboxTheme: theme.checkboxTheme.copyWith(visualDensity: tightest),
      radioTheme: theme.radioTheme.copyWith(visualDensity: tightest),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      iconTheme: theme.iconTheme.copyWith(size: icon),
      appBarTheme: theme.appBarTheme.copyWith(
        toolbarHeight: topBar,
        iconTheme: IconThemeData(size: icon + 2, color: scheme.onSurface),
        actionsIconTheme: IconThemeData(
          size: icon + 2,
          color: scheme.onSurfaceVariant,
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: button),
      filledButtonTheme: FilledButtonThemeData(style: button),
      outlinedButtonTheme: OutlinedButtonThemeData(style: button),
      elevatedButtonTheme: ElevatedButtonThemeData(style: button),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: WidgetStatePropertyAll(Size.square(this.button)),
          padding: const WidgetStatePropertyAll(EdgeInsets.all(3)),
          iconSize: WidgetStatePropertyAll(icon),
          shape: WidgetStatePropertyAll(shape),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        // 40 pixels high unless the density says less, whatever its style.
        style: button.copyWith(
          visualDensity: VisualDensity(vertical: (this.button - 40) / 4),
        ),
      ),
      menuButtonTheme: MenuButtonThemeData(style: menuItem),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          visualDensity: VisualDensity.standard,
          padding: const WidgetStatePropertyAll(menuEdge),
          backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainer),
          shape: WidgetStatePropertyAll(raised),
        ),
      ),
      popupMenuTheme: theme.popupMenuTheme.copyWith(
        menuPadding: menuEdge,
        color: scheme.surfaceContainer,
        shape: raised,
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        isDense: true,
        visualDensity: VisualDensity.standard,
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        hoverColor: Colors.transparent,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(radius)),
        outlineBorder: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.disabled)
                ? scheme.outlineVariant
                : states.contains(WidgetState.error)
                ? scheme.error
                : states.contains(WidgetState.focused)
                ? scheme.primary
                : scheme.outline,
          ),
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        // Drawn at three quarters of it.
        floatingLabelStyle: TextStyle(
          fontSize: text + 1.5,
          color: scheme.onSurfaceVariant,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: padding - 2,
          vertical: (field - text * 1.3) / 2,
        ),
        prefixIconConstraints: BoxConstraints(
          minWidth: field,
          minHeight: field,
        ),
        suffixIconConstraints: BoxConstraints(
          minWidth: field,
          minHeight: field,
        ),
      ),
      listTileTheme: theme.listTileTheme.copyWith(
        dense: true,
        minTileHeight: menuRow,
        minVerticalPadding: 2,
        // The density above takes 8 of it.
        horizontalTitleGap: padding + 6,
        minLeadingWidth: icon,
        contentPadding: EdgeInsets.symmetric(horizontal: padding),
      ),
      dataTableTheme: theme.dataTableTheme.copyWith(
        headingRowHeight: menuRow,
        dataRowMinHeight: row,
        dataRowMaxHeight: row,
        columnSpacing: padding * 2,
        horizontalMargin: padding,
      ),
      chipTheme: theme.chipTheme.copyWith(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        side: line,
        shape: shape,
      ),
      dialogTheme: theme.dialogTheme.copyWith(
        actionsPadding: EdgeInsets.fromLTRB(
          dialogPadding,
          padding,
          dialogPadding,
          dialogPadding,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius * 2),
          side: line,
        ),
      ),
      sliderTheme: theme.sliderTheme.copyWith(
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
      ),
      tooltipTheme: theme.tooltipTheme.copyWith(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      ),
    );
  }

  @override
  CadDensity copyWith() => this;

  @override
  CadDensity lerp(CadDensity? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
