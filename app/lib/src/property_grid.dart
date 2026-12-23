import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

/// Marks the label of a [PropertyRow] among what is read out, for agents to
/// tell which value is whose.
const propertyLabel = 'propertyLabel';

/// A label with a value beside it, as in the property lists of AutoCAD and
/// nanoCAD: with a mouse a ruled row whose value lights up when it can be
/// changed, and with a finger the same without the lines.
class PropertyRow extends StatefulWidget {
  const PropertyRow(
    this.label,
    this.child, {
    super.key,
    this.fixed = false,
    this.share = 0.4,
    this.onLabelTap,
  });

  final String label;
  final Widget child;

  /// Whether the value is only to be read.
  final bool fixed;

  /// Of the width, for the label.
  final double share;

  /// A click on the label, for a value that a click changes.
  final VoidCallback? onLabelTap;

  @override
  State<PropertyRow> createState() => _PropertyRowState();
}

class _PropertyRowState extends State<PropertyRow> {
  bool _hover = false, _focus = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sizes = CadDensity.of(context);
    Widget label = Text(
      widget.label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodySmall?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    );
    if (widget.onLabelTap case final tap?) {
      label = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: label,
      );
    }
    // Not run together with those of the other rows.
    label = Semantics(container: true, identifier: propertyLabel, child: label);
    final value = DefaultTextStyle.merge(
      style: theme.textTheme.bodyMedium?.copyWith(
        color: widget.fixed && sizes.dense ? scheme.onSurfaceVariant : null,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: sizes.dense ? sizes.row : 32),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(container: true, child: widget.child),
        ),
      ),
    );
    final start = (widget.share * 100).round();
    if (!sizes.dense) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: sizes.padding, vertical: 2),
        child: Row(
          children: [
            Expanded(flex: start, child: label),
            const SizedBox(width: 8),
            Expanded(flex: 100 - start, child: value),
          ],
        ),
      );
    }
    final lit = !widget.fixed && (_hover || _focus);
    final line = BorderSide(
      color: scheme.outlineVariant.withValues(alpha: 0.6),
    );
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: line)),
      child: Row(
        children: [
          Expanded(
            flex: start,
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: sizes.padding,
                end: sizes.gap,
              ),
              child: label,
            ),
          ),
          Expanded(
            flex: 100 - start,
            child: MouseRegion(
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              child: Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onFocusChange: (v) => setState(() => _focus = v),
                child: Container(
                  padding: const EdgeInsetsDirectional.only(start: 6, end: 2),
                  // Never null, which would build the value afresh.
                  foregroundDecoration: BoxDecoration(
                    border: _focus && !widget.fixed
                        ? Border.all(color: scheme.primary)
                        : null,
                  ),
                  decoration: BoxDecoration(
                    color: lit ? scheme.surfaceContainerLowest : null,
                    border: BorderDirectional(start: line),
                  ),
                  child: value,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A heading over [PropertyRow]s. With [open], a click folds them away.
class PropertyHeading extends StatelessWidget {
  const PropertyHeading(this.text, {super.key, this.open, this.onTap});

  final String text;
  final bool? open;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sizes = CadDensity.of(context);
    return Material(
      color: scheme.surfaceContainerHigh,
      child: InkWell(
        canRequestFocus: false,
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: sizes.row),
          padding: EdgeInsetsDirectional.only(
            start: open == null ? sizes.padding : 4,
            end: sizes.padding,
          ),
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            children: [
              if (open case final open?)
                Icon(
                  open ? Icons.arrow_drop_down : Icons.arrow_right,
                  size: sizes.icon + 2,
                  color: scheme.onSurfaceVariant,
                ),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [PropertyRow]s under a heading that folds them away. What is folded stays
/// so for other objects.
class PropertySection extends StatefulWidget {
  const PropertySection(this.title, this.children, {super.key});

  final String title;
  final List<Widget> children;

  @override
  State<PropertySection> createState() => _PropertySectionState();
}

class _PropertySectionState extends State<PropertySection> {
  static final _folded = <String>{};

  @override
  Widget build(BuildContext context) {
    final open = !_folded.contains(widget.title);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PropertyHeading(
          widget.title,
          open: open,
          onTap: () => setState(
            () =>
                open ? _folded.add(widget.title) : _folded.remove(widget.title),
          ),
        ),
        if (open) ...widget.children,
      ],
    );
  }
}

/// A field without a box of its own, for a [PropertyRow].
InputDecoration propertyField(BuildContext context) =>
    CadDensity.of(context).dense
    ? const InputDecoration(
        isDense: true,
        filled: false,
        border: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(vertical: 3),
      )
    : const InputDecoration(isDense: true, border: InputBorder.none);

/// On or off, as the value of a [PropertyRow]: a tick box for a mouse, a
/// switch for a finger.
class OnOff extends StatelessWidget {
  const OnOff({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final sizes = CadDensity.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: sizes.dense
          ? SizedBox.square(
              dimension: sizes.icon + 2,
              child: Transform.scale(
                scale: 0.8,
                child: Checkbox(value: value, onChanged: (v) => onChanged(v!)),
              ),
            )
          : Switch(value: value, onChanged: onChanged),
    );
  }
}

/// A small square of the colour [rgb], empty when it is null.
class ColorSwatchBox extends StatelessWidget {
  const ColorSwatchBox(this.rgb, {super.key});
  final int? rgb;

  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      color: rgb == null ? null : Color(0xFF000000 | rgb!),
      border: Border.all(color: Theme.of(context).colorScheme.outline),
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
