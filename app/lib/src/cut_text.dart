import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Text that ends in dots where there is no room for all of it, and then shows
/// the whole under a resting mouse.
class CutText extends StatefulWidget {
  const CutText(this.text, {super.key, this.style, this.maxLines = 1});

  final String text;
  final TextStyle? style;
  final int maxLines;

  @override
  State<CutText> createState() => _CutTextState();
}

class _CutTextState extends State<CutText> {
  bool _cut = false;

  void _look() {
    RenderParagraph? text;
    void find(RenderObject at) {
      if (at is RenderParagraph) {
        text = at;
      } else {
        at.visitChildren(find);
      }
    }

    find(context.findRenderObject()!);
    final cut = text?.didExceedMaxLines ?? false;
    if (cut != _cut) setState(() => _cut = cut);
  }

  @override
  Widget build(BuildContext context) {
    final text = Text(
      widget.text,
      maxLines: widget.maxLines,
      overflow: TextOverflow.ellipsis,
      style: widget.style,
    );
    return MouseRegion(
      opaque: false,
      onEnter: (_) => _look(),
      child: _cut
          ? Tooltip(
              message: widget.text,
              excludeFromSemantics: true,
              waitDuration: const Duration(milliseconds: 600),
              child: text,
            )
          : text,
    );
  }
}
