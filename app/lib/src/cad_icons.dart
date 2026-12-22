import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Drawn icons for the CAD commands Material has no symbol for, in the
/// style of AutoCAD's ribbon (geometry with its defining points).
enum CadGlyph {
  line,
  polyline,
  circle,
  arc,
  rectangle,
  ellipse,
  polygon,
  text,
  point,
  offset,
  chamfer,
  breakLine,
  dimension,
}

class CadIcon extends StatelessWidget {
  const CadIcon(this.glyph, {super.key, this.size = 20});

  final CadGlyph glyph;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color =
        IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GlyphPainter(glyph, color)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color);
  final CadGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    Offset p(double x, double y) => Offset(x * s, y * s);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s / 12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()..color = color;
    void node(Offset o) => canvas.drawRect(
      Rect.fromCenter(center: o, width: s / 6.5, height: s / 6.5),
      dot,
    );

    switch (glyph) {
      case CadGlyph.line:
        canvas.drawLine(p(0.18, 0.82), p(0.82, 0.18), line);
        node(p(0.18, 0.82));
        node(p(0.82, 0.18));
      case CadGlyph.polyline:
        final pts = [p(0.12, 0.8), p(0.35, 0.3), p(0.62, 0.68), p(0.88, 0.2)];
        canvas.drawPath(Path()..addPolygon(pts, false), line);
        pts.forEach(node);
      case CadGlyph.circle:
        canvas.drawCircle(p(0.5, 0.5), s * 0.36, line);
        node(p(0.5, 0.5));
      case CadGlyph.arc:
        canvas.drawArc(
          Rect.fromCircle(center: p(0.5, 0.62), radius: s * 0.38),
          math.pi,
          math.pi,
          false,
          line,
        );
        node(p(0.12, 0.62));
        node(p(0.5, 0.24));
        node(p(0.88, 0.62));
      case CadGlyph.rectangle:
        canvas.drawRect(Rect.fromPoints(p(0.14, 0.26), p(0.86, 0.74)), line);
        node(p(0.14, 0.74));
        node(p(0.86, 0.26));
      case CadGlyph.ellipse:
        canvas.drawOval(Rect.fromPoints(p(0.1, 0.26), p(0.9, 0.74)), line);
        node(p(0.1, 0.5));
        node(p(0.9, 0.5));
      case CadGlyph.polygon:
        final pts = [
          for (var i = 0; i < 6; i++)
            p(
              0.5 + 0.4 * math.cos(i * math.pi / 3),
              0.5 + 0.4 * math.sin(i * math.pi / 3),
            ),
        ];
        canvas.drawPath(Path()..addPolygon(pts, true), line);
        node(p(0.5, 0.5));
      case CadGlyph.text:
        final tp = TextPainter(
          text: TextSpan(
            text: 'A',
            style: TextStyle(
              color: color,
              fontSize: s * 0.82,
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset((s - tp.width) / 2, (s - tp.height) / 2 - s * 0.04),
        );
        tp.dispose();
        canvas.drawLine(p(0.14, 0.9), p(0.86, 0.9), line..strokeWidth = s / 16);
      case CadGlyph.point:
        canvas.drawLine(p(0.2, 0.5), p(0.8, 0.5), line..strokeWidth = s / 16);
        canvas.drawLine(p(0.5, 0.2), p(0.5, 0.8), line);
        canvas.drawCircle(p(0.5, 0.5), s * 0.12, dot);
      case CadGlyph.dimension:
        canvas.drawLine(p(0.14, 0.3), p(0.14, 0.86), line);
        canvas.drawLine(p(0.86, 0.3), p(0.86, 0.86), line);
        canvas.drawLine(p(0.14, 0.62), p(0.86, 0.62), line);
        for (final (tip, dir) in [
          (p(0.14, 0.62), 1.0),
          (p(0.86, 0.62), -1.0),
        ]) {
          canvas.drawPath(
            Path()
              ..moveTo(tip.dx, tip.dy)
              ..lineTo(tip.dx + dir * s * 0.18, tip.dy - s * 0.08)
              ..lineTo(tip.dx + dir * s * 0.18, tip.dy + s * 0.08)
              ..close(),
            dot,
          );
        }
        canvas.drawLine(p(0.38, 0.4), p(0.62, 0.4), line..strokeWidth = s / 16);
      case CadGlyph.chamfer:
        final pts = [
          p(0.16, 0.86),
          p(0.16, 0.48),
          p(0.52, 0.16),
          p(0.86, 0.16),
        ];
        canvas.drawPath(Path()..addPolygon(pts, false), line);
        node(pts[1]);
        node(pts[2]);
      case CadGlyph.breakLine:
        canvas.drawLine(p(0.1, 0.5), p(0.34, 0.5), line);
        canvas.drawLine(p(0.66, 0.5), p(0.9, 0.5), line);
        node(p(0.34, 0.5));
        node(p(0.66, 0.5));
      case CadGlyph.offset:
        canvas.drawArc(
          Rect.fromCircle(center: p(0.85, 0.85), radius: s * 0.62),
          math.pi,
          math.pi / 2,
          false,
          line,
        );
        canvas.drawArc(
          Rect.fromCircle(center: p(0.85, 0.85), radius: s * 0.36),
          math.pi,
          math.pi / 2,
          false,
          line..color = color.withValues(alpha: 0.6),
        );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}
