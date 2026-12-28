import 'package:material_ui/material_ui.dart';

import 'cad_density.dart';

/// An [AlertDialog] whose edges follow [CadDensity], which no theme can set.
class CadAlertDialog extends StatelessWidget {
  const CadAlertDialog({super.key, this.title, this.content, this.actions});

  final Widget? title, content;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final sizes = CadDensity.of(context);
    if (!sizes.dense) {
      return AlertDialog(title: title, content: content, actions: actions);
    }
    // A title row and a row of buttons, each set off by a line, as desktop
    // programs have.
    final p = sizes.dialogPadding;
    final scheme = Theme.of(context).colorScheme;
    final line = BorderSide(color: scheme.outlineVariant);
    Widget bar(Widget child, Color? color, Border border) => DecoratedBox(
      decoration: BoxDecoration(color: color, border: border),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: p, vertical: sizes.padding),
        child: child,
      ),
    );
    return AlertDialog(
      clipBehavior: Clip.antiAlias,
      titlePadding: EdgeInsets.zero,
      title: title == null
          ? null
          : bar(
              SizedBox(width: double.infinity, child: title),
              scheme.surfaceContainerHigh,
              Border(bottom: line),
            ),
      titleTextStyle: Theme.of(context).textTheme.titleSmall,
      contentPadding: content == null
          ? EdgeInsets.zero
          : EdgeInsets.fromLTRB(p, p, p, p),
      content: content,
      actionsPadding: EdgeInsets.fromLTRB(p, 0, p, p),
      buttonPadding: EdgeInsets.zero,
      actions: actions,
    );
  }
}
