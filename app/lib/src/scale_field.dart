import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'property_grid.dart';

/// The number typed after "1 :", or null when it isn't one.
double? scaleOf(String text) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  return v != null && v.isFinite && v > 0 ? v : null;
}

/// Asks for a scale, 1 to something, typed or from the usual ones.
class ScaleField extends StatelessWidget {
  const ScaleField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.onSubmitted,
    this.helper,
    this.emptyLabel,
    this.autofocus = false,
    this.boxed = true,
  });

  final TextEditingController controller;
  final VoidCallback onChanged;
  final VoidCallback? onSubmitted;
  final String? helper;

  /// What leaving it empty means, if that is allowed.
  final String? emptyLabel;
  final bool autofocus;

  /// Whether it draws a box with its name, where no [PropertyRow] does.
  final bool boxed;

  static const _usual = [1, 2, 5, 10, 20, 25, 50, 100, 200, 250, 500, 1000];

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final empty = emptyLabel != null && controller.text.isEmpty;
    return TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
      style: boxed ? null : Theme.of(context).textTheme.bodyMedium,
      decoration: (boxed ? const InputDecoration() : propertyField(context))
          .copyWith(
            labelText: boxed ? l.importPdfScale : null,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            hintText: emptyLabel,
            prefixText: empty ? null : '1 : ',
            helperText: helper,
            helperMaxLines: 3,
            suffixIcon: PopupMenuButton<int>(
              tooltip: l.importPdfScale,
              padding: EdgeInsets.zero,
              // No taller than the field.
              style: IconButton.styleFrom(
                minimumSize: Size.square(CadDensity.of(context).field),
              ),
              icon: const Icon(Icons.arrow_drop_down),
              itemBuilder: (context) => [
                if (emptyLabel case final label?)
                  PopupMenuItem(
                    value: 0,
                    height: CadDensity.of(context).menuRow,
                    child: Text(label),
                  ),
                for (final v in _usual)
                  PopupMenuItem(
                    value: v,
                    height: CadDensity.of(context).menuRow,
                    child: Text('1 : $v'),
                  ),
              ],
              onSelected: (v) {
                controller.text = v == 0 ? '' : '$v';
                onChanged();
              },
            ),
          ),
      onChanged: (_) => onChanged(),
      onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
    );
  }
}
