import 'package:material_ui/material_ui.dart';

/// What of a button lights up: a little less than takes clicks, so that two
/// beside or under each other don't run together.
class InsetBorder extends RoundedRectangleBorder {
  const InsetBorder()
    : super(borderRadius: const BorderRadius.all(Radius.circular(4)));

  static const gap = 2.0;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      super.getOuterPath(rect.deflate(gap / 2), textDirection: textDirection);

  @override
  void paintInterior(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    TextDirection? textDirection,
  }) => super.paintInterior(
    canvas,
    rect.deflate(gap / 2),
    paint,
    textDirection: textDirection,
  );
}
