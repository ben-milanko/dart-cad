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
    final p = sizes.dialogPadding;
    return AlertDialog(
      title: title,
      titlePadding: sizes.dense ? EdgeInsets.fromLTRB(p, p, p, 0) : null,
      content: content,
      contentPadding: sizes.dense
          ? EdgeInsets.fromLTRB(p, sizes.padding, p, sizes.gap)
          : null,
      actions: actions,
    );
  }
}
