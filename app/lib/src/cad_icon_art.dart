import 'dart:ui';

import 'cad_icons.dart';

const _ink = IconInk.ink,
    _soft = IconInk.soft,
    _blue = IconInk.blue,
    _orange = IconInk.orange,
    _red = IconInk.red;

/// Draws [glyph]. In all of them dark lines are what is there already, blue
/// is what the tool makes, orange the points picked, red what goes away.
void paintGlyph(CadGlyph glyph, IconPen p) {
  switch (glyph) {
    // --- draw ---
    case CadGlyph.line:
      p
        ..line([6, 26, 26, 6], _blue)
        ..node(6, 26)
        ..node(26, 6);
    case CadGlyph.polyline:
      p.line([4, 25, 11, 9, 20, 21, 28, 7], _blue);
      for (final (x, y) in [
        (4.0, 25.0),
        (11.0, 9.0),
        (20.0, 21.0),
        (28.0, 7.0),
      ]) {
        p.node(x, y);
      }
    case CadGlyph.circle:
      p.circle(16, 16, 12, _blue);
      if (p.big) p.line([16, 16, 24, 8], _soft);
      p.node(16, 16);
    case CadGlyph.arc:
      p
        ..arc(16, 22, 12, 180, 180, _blue)
        ..node(4, 22)
        ..node(16, 10)
        ..node(28, 22);
    case CadGlyph.rectangle:
      p
        ..shape([5, 8, 27, 8, 27, 24, 5, 24], _blue)
        ..node(5, 24)
        ..node(27, 8);
    case CadGlyph.ellipse:
      p.oval(16, 16, 13, 8, _blue);
      if (p.big) p.dashes(16, 16, 28, 16);
      p
        ..node(16, 16)
        ..node(29, 16)
        ..node(16, 8);
    case CadGlyph.polygon:
      p
        ..shape([28, 16, 22, 26, 10, 26, 4, 16, 10, 6, 22, 6], _blue)
        ..node(16, 16);
    case CadGlyph.point:
      p
        ..line([16, 5, 16, 27], _soft)
        ..line([5, 16, 27, 16], _soft)
        ..disc(16, 16, 5);
    case CadGlyph.spline:
      p
        ..path(
          (q) => q
            ..moveTo(4, 24)
            ..cubicTo(8, 2, 14, 4, 16, 16)
            ..cubicTo(18, 28, 24, 30, 28, 8),
          _blue,
        )
        ..node(4, 24)
        ..node(16, 16)
        ..node(28, 8);
    case CadGlyph.constructionLine:
      p
        ..arrow(16, 16, 3, 29)
        ..arrow(16, 16, 29, 3)
        ..node(16, 16);
    case CadGlyph.ray:
      p
        ..arrow(6, 26, 28, 4)
        ..node(6, 26);
    case CadGlyph.donut:
      p.path(
        (q) => q
          ..fillType = .evenOdd
          ..addOval(.fromCircle(center: const .new(16, 16), radius: 12))
          ..addOval(.fromCircle(center: const .new(16, 16), radius: 5)),
        _blue,
        _blue,
        0.45,
      );
    case CadGlyph.cloud:
      p.path((q) {
        q.moveTo(8, 25);
        for (final (x, y) in [
          (5.0, 16.0),
          (10.0, 8.0),
          (20.0, 7.0),
          (27.0, 13.0),
          (26.0, 22.0),
          (17.0, 26.0),
          (8.0, 25.0),
        ]) {
          q.arcToPoint(.new(x, y), radius: const .circular(5.2));
        }
      }, _red);
    case CadGlyph.hatch:
      p
        ..fill([5, 5, 27, 5, 27, 27, 5, 27], _blue, 0.15)
        ..line([5, 15, 15, 5], _blue)
        ..line([5, 27, 27, 5], _blue)
        ..line([17, 27, 27, 17], _blue)
        ..shape([5, 5, 27, 5, 27, 27, 5, 27]);
    case CadGlyph.divide:
      p.line([3, 20, 29, 20]);
      for (final x in [9.5, 16.0, 22.5]) {
        p
          ..line([x, 9, x, 14], _soft)
          ..node(x, 20);
      }
    case CadGlyph.measurePoints:
      p
        ..line([3, 22, 29, 22])
        ..node(11, 22)
        ..node(19, 22)
        ..node(27, 22);
      if (p.big) {
        p
          ..line([3, 8, 3, 15], _soft)
          ..line([11, 8, 11, 15], _soft);
      }
      p.line([3, 11, 11, 11], _blue);

    // --- modify ---
    case CadGlyph.move:
      p
        ..arrow(16, 16, 16, 2)
        ..arrow(16, 16, 16, 30)
        ..arrow(16, 16, 2, 16)
        ..arrow(16, 16, 30, 16);
      if (p.big) p.node(16, 16);
    case CadGlyph.copy:
      p
        ..circle(12, 12, 8)
        ..circle(20, 20, 8, _blue);
      if (p.big) p.disc(20, 20, 7, _blue, 0.18);
    case CadGlyph.rotate:
      p
        ..arc(16, 17, 11, -50, -260, _blue)
        ..head(26, 11, 50)
        ..node(16, 17);
    case CadGlyph.scale:
      p
        ..shape([5, 5, 27, 5, 27, 27, 5, 27], _blue)
        ..fill([5, 17, 15, 17, 15, 27, 5, 27], _ink, 0.2)
        ..shape([5, 17, 15, 17, 15, 27, 5, 27])
        ..arrow(16, 16, 24, 8, _orange);
    case CadGlyph.mirror:
      p
        ..shape([12, 8, 12, 25, 3, 25])
        ..fill([20, 8, 20, 25, 29, 25], _blue, 0.25)
        ..shape([20, 8, 20, 25, 29, 25], _blue)
        ..dashes(16, 3, 16, 29, _orange);
    case CadGlyph.offset:
      p
        ..path(
          (q) => q
            ..moveTo(13, 28)
            ..lineTo(13, 20)
            ..arcToPoint(const .new(20, 13), radius: const .circular(7))
            ..lineTo(28, 13),
        )
        ..path(
          (q) => q
            ..moveTo(5, 28)
            ..lineTo(5, 18)
            ..arcToPoint(const .new(18, 5), radius: const .circular(13))
            ..lineTo(28, 5),
          _blue,
        );
    case CadGlyph.stretch:
      p
        ..line([17, 9, 5, 9, 5, 23, 17, 23])
        ..line([17, 9, 23, 9, 23, 23, 17, 23], _blue)
        ..arrow(13, 16, 30, 16, _orange);
      if (p.big) {
        p
          ..dashes(14, 4, 27, 4)
          ..dashes(14, 28, 27, 28);
      }
    case CadGlyph.trim:
      p
        ..line([21, 3, 21, 29])
        ..line([3, 16, 21, 16])
        ..dashes(23, 16, 30, 16, _red)
        ..line([24, 7, 29, 12], _red)
        ..line([29, 7, 24, 12], _red);
    case CadGlyph.extend:
      p
        ..line([27, 3, 27, 29])
        ..line([3, 16, 12, 16])
        ..arrow(12, 16, 26, 16);
    case CadGlyph.fillet:
      p
        ..line([6, 28, 6, 20])
        ..line([20, 6, 28, 6])
        ..arc(20, 20, 14, 180, 90, _blue);
      if (p.big) {
        p
          ..dashes(6, 17, 6, 6)
          ..dashes(6, 6, 17, 6);
      }
      p
        ..node(6, 20)
        ..node(20, 6);
    case CadGlyph.chamfer:
      p
        ..line([6, 28, 6, 20])
        ..line([20, 6, 28, 6])
        ..line([6, 20, 20, 6], _blue);
      if (p.big) {
        p
          ..dashes(6, 17, 6, 6)
          ..dashes(6, 6, 17, 6);
      }
      p
        ..node(6, 20)
        ..node(20, 6);
    case CadGlyph.breakLine:
      p
        ..line([2, 16, 10, 16])
        ..line([22, 16, 30, 16]);
      if (p.big) p.dashes(13, 16, 20, 16, _red);
      p
        ..node(10, 16)
        ..node(22, 16);
    case CadGlyph.array:
      for (final x in [4.0, 13.0, 22.0]) {
        for (final y in [4.0, 13.0, 22.0]) {
          final first = x == 4 && y == 22;
          final s = [x, y, x + 6, y, x + 6, y + 6, x, y + 6];
          p.fill(s, first ? _ink : _blue, p.small ? 1 : 0.3);
          if (p.big) p.shape(s, first ? _ink : _blue, 1.5);
        }
      }
    case CadGlyph.polarArray:
      if (p.big) p.circle(16, 16, 11, _soft);
      for (final (i, (x, y)) in [
        (16.0, 5.0),
        (25.5, 10.5),
        (25.5, 21.5),
        (16.0, 27.0),
        (6.5, 21.5),
        (6.5, 10.5),
      ].indexed) {
        p.disc(x, y, 3.8, i == 0 ? _ink : _blue);
      }
      p.node(16, 16);
    case CadGlyph.join:
      p
        ..line([3, 24, 13, 12])
        ..line([19, 12, 29, 24])
        ..line([13, 12, 19, 12], _blue)
        ..node(13, 12)
        ..node(19, 12);
    case CadGlyph.explode:
      p
        ..arrow(12, 12, 3, 3, _orange)
        ..arrow(20, 12, 29, 3, _orange)
        ..arrow(12, 20, 3, 29, _orange)
        ..arrow(20, 20, 29, 29, _orange)
        ..fill([11, 11, 21, 11, 21, 21, 11, 21], _blue, 0.3)
        ..shape([11, 11, 21, 11, 21, 21, 11, 21], _blue);
    case CadGlyph.matchProperties:
      p
        ..line([28, 4, 20, 12], _ink, 4)
        ..fill([14, 11, 21, 18, 16, 23, 9, 16], _soft)
        ..fill([9, 16, 16, 23, 10, 28, 3, 27, 5, 21], _blue)
        ..shape([14, 11, 21, 18, 16, 23, 9, 16]);
    case CadGlyph.erase:
      p
        ..fill([12, 9, 23, 20, 16, 27, 5, 16], _red, 0.3)
        ..shape([19, 2, 30, 13, 16, 27, 5, 16], _red)
        ..line([12, 9, 23, 20], _red)
        ..line([10, 28, 29, 28], _soft);
    case CadGlyph.lengthen:
      p
        ..line([3, 25, 14, 14])
        ..arrow(14, 14, 28, 4)
        ..node(14, 14);
    case CadGlyph.align:
      p
        ..line([4, 28, 28, 28])
        ..shape([4, 14, 13, 5, 20, 12, 11, 21], _soft)
        ..fill([15, 17, 27, 17, 27, 26, 15, 26], _blue, 0.3)
        ..shape([15, 17, 27, 17, 27, 26, 15, 26], _blue);
    case CadGlyph.editPolyline:
      p
        ..line([3, 26, 9, 10, 18, 20])
        ..line([18, 20, 28, 6], _blue)
        ..node(9, 10)
        ..node(18, 20)
        ..arrow(18, 20, 27, 28, _orange);
    case CadGlyph.removeDuplicates:
      p
        ..shape([4, 4, 20, 4, 20, 20, 4, 20])
        ..line([12, 24, 12, 28, 28, 28, 28, 12, 24, 12], _red);
      if (p.big) {
        p
          ..line([9, 9, 15, 15], _blue)
          ..line([15, 9, 9, 15], _blue);
      }
    case CadGlyph.purge:
      p
        ..line([26, 4, 17, 15], _ink, 3)
        ..fill([12, 13, 21, 20, 15, 29, 3, 23], _orange, 0.35)
        ..shape([12, 13, 21, 20, 15, 29, 3, 23], _orange);
      if (p.big) {
        p
          ..line([14, 19, 9, 26], _orange)
          ..disc(24, 27, 1.6, _soft)
          ..disc(28, 23, 1.6, _soft);
      }

    // --- annotate ---
    case CadGlyph.text:
      p.letterA(6, 27, 22, _blue);
    case CadGlyph.mtext:
      p
        ..letterA(3, 17, 13, _blue)
        ..line([18, 7, 29, 7])
        ..line([18, 15, 29, 15])
        ..line([3, 23, 29, 23]);
      if (p.big) p.line([3, 29, 20, 29]);
    case CadGlyph.find:
      p
        ..letterA(8, 19, 11)
        ..circle(13, 14, 11, _blue)
        ..line([21, 22, 29, 30], _blue, 3.5);
    case CadGlyph.dimension:
      _dimension(p, 6, 26);
      p.line([5, 27, 27, 27]);
    case CadGlyph.dimAligned:
      p
        ..line([9, 29, 29, 9])
        ..line([9, 29, 2, 22], _soft)
        ..line([29, 9, 22, 2], _soft)
        ..line([8, 20, 20, 8], _blue)
        ..head(4, 24, 135)
        ..head(24, 4, -45);
    case CadGlyph.dimRadius:
      p
        ..circle(16, 16, 12)
        ..arrow(16, 16, 24.5, 7.5)
        ..node(16, 16);
    case CadGlyph.dimDiameter:
      p
        ..circle(16, 16, 12)
        ..line([11, 21, 21, 11], _blue)
        ..head(24.5, 7.5, -45)
        ..head(7.5, 24.5, 135);
    case CadGlyph.dimAngular:
      p
        ..line([26, 5, 5, 27, 29, 27])
        ..arc(5, 27, 20, -14, -20, _blue)
        ..head(25, 27, 98)
        ..head(18.5, 12, -138);
    case CadGlyph.dimOrdinate:
      p
        ..line([4, 3, 4, 28, 29, 28])
        ..line([15, 17, 15, 28], _soft)
        ..line([15, 17, 22, 17, 22, 10, 29, 10], _blue)
        ..node(15, 17);
    case CadGlyph.dimContinue:
      _dimension(p, 3, 16, y: 12);
      _dimension(p, 16, 29, y: 12);
      p.line([3, 27, 29, 27]);
    case CadGlyph.dimBaseline:
      p
        ..line([4, 3, 4, 28], _soft)
        ..line([17, 14, 17, 28], _soft)
        ..line([28, 5, 28, 28], _soft)
        ..line([4, 18, 15, 18], _blue)
        ..head(17, 18, 0)
        ..line([4, 8, 26, 8], _blue)
        ..head(28, 8, 0)
        ..line([4, 28, 28, 28]);
    case CadGlyph.dimStyle:
      _dimension(p, 4, 28, y: 9);
      _pencil(p);
    case CadGlyph.textStyle:
      p.letterA(4, 25, 19, _blue);
      _pencil(p);
    case CadGlyph.leader:
      p
        ..arrow(18, 11, 4, 27)
        ..line([18, 11, 23, 11], _blue)
        ..letterA(22, 14, 9);

    // --- blocks and files brought in ---
    case CadGlyph.block:
      p
        ..shape([4, 14, 18, 14, 18, 28, 4, 28], _blue)
        ..circle(20, 11, 8, _blue)
        ..node(4, 28);
    case CadGlyph.insert:
      p
        ..shape([4, 13, 19, 13, 19, 28, 4, 28], _blue)
        ..fill([4, 13, 19, 13, 19, 28, 4, 28], _blue, 0.2)
        ..arrow(29, 3, 14, 18, _orange);
    case CadGlyph.blockPanel:
      p
        ..shape([3, 5, 29, 5, 29, 27, 3, 27], _soft)
        ..fill([7, 9, 13, 9, 13, 15, 7, 15], _blue, 0.25)
        ..shape([7, 9, 13, 9, 13, 15, 7, 15], _blue)
        ..circle(10, 21, 3, _blue)
        ..line([17, 12, 25, 12], _blue)
        ..line([17, 21, 25, 21], _blue);
    case CadGlyph.devTools:
      p
        ..shape([3, 5, 29, 5, 29, 27, 3, 27], _soft)
        ..fill([7, 18, 11, 18, 11, 24, 7, 24], _blue)
        ..fill([14, 14, 18, 14, 18, 24, 14, 24], _blue)
        ..fill([21, 9, 25, 9, 25, 24, 21, 24], _orange);
    case CadGlyph.linkFile:
      p
        ..shape([6, 3, 17, 3, 23, 9, 23, 20, 6, 20], _soft)
        ..line([17, 3, 17, 9, 23, 9], _soft);
      _chain(p, 25);
    case CadGlyph.linkPanel:
      p
        ..shape([3, 5, 29, 5, 29, 27, 3, 27], _soft)
        ..line([16, 11, 25, 11], _blue)
        ..line([16, 21, 25, 21], _blue)
        ..circle(8, 11, 2.5, _blue)
        ..circle(11, 11, 2.5, _blue)
        ..circle(8, 21, 2.5, _blue)
        ..circle(11, 21, 2.5, _blue);
    case CadGlyph.editBlock:
      p
        ..shape([3, 11, 15, 11, 15, 23, 3, 23], _blue)
        ..circle(17, 9, 6, _blue);
      _pencil(p);
    case CadGlyph.closeBlock:
      p
        ..shape([4, 13, 17, 13, 17, 26, 4, 26], _blue)
        ..circle(17, 11, 7, _blue)
        ..line([21, 21, 29, 29], _red, 3)
        ..line([29, 21, 21, 29], _red, 3);
    case CadGlyph.attribute:
      _tag(p);
      p.letterA(12.5, 20, 9);
    case CadGlyph.editAttributes:
      _tag(p, bottom: 21);
      _pencil(p);
    case CadGlyph.updateAttributes:
      _tag(p, bottom: 19, top: 5);
      p
        ..arc(20, 22, 7, 180, 130, _orange)
        ..head(26.5, 20, 60, _orange)
        ..arc(20, 22, 7, 20, 110, _orange);
    case CadGlyph.importPdf:
      p.page();
      _pdfMark(p);
      p.arrow(30, 25, 15, 25, _blue);
    case CadGlyph.fonts:
      p
        ..letterA(3, 25, 19, _blue)
        ..line([25, 15, 25, 27], _orange)
        ..line([19, 21, 31, 21], _orange);

    // --- layers and selection ---
    case CadGlyph.layers:
      _layer(p, 23, _soft, 0.35);
      _layer(p, 17, _soft, 0.6);
      _layer(p, 11, _blue, 0.5);
    case CadGlyph.layerIsolate:
      p
        ..dashes(4, 25, 16, 31)
        ..dashes(16, 31, 28, 25);
      if (p.big) {
        p
          ..dashes(4, 19, 16, 25)
          ..dashes(16, 25, 28, 19);
      }
      _layer(p, 11, _blue, 0.5);
    case CadGlyph.layerRestore:
      _layer(p, 22, _blue, 0.5);
      _layer(p, 15, _blue, 0.5);
      p.arrow(16, 13, 16, 1, _orange);
    case CadGlyph.layerOff:
      _layer(p, 22, _soft, 0.4);
      _layer(p, 14, _soft, 0.4);
      p.line([4, 28, 28, 4], _red, 3);
    case CadGlyph.layerOn:
      _layer(p, 23, _blue, 0.5);
      p
        ..circle(16, 9, 5, _orange)
        ..disc(16, 9, 4, _orange, 0.5);
      if (p.big) {
        p
          ..line([5, 9, 8, 9], _orange)
          ..line([24, 9, 27, 9], _orange);
      }
    case CadGlyph.layerFreeze || CadGlyph.layerThaw:
      final thaw = glyph == CadGlyph.layerThaw;
      _layer(p, 24, thaw ? _blue : _soft, thaw ? 0.5 : 0.4);
      p
        ..line([16, 1, 16, 17], thaw ? _soft : _blue)
        ..line([9, 5, 23, 13], thaw ? _soft : _blue)
        ..line([9, 13, 23, 5], thaw ? _soft : _blue);
      if (thaw) p.arrow(27, 17, 27, 3, _orange);
    case CadGlyph.layerLock || CadGlyph.layerUnlock:
      final open = glyph == CadGlyph.layerUnlock;
      _layer(p, 24, open ? _blue : _soft, open ? 0.5 : 0.4);
      p
        ..arc(open ? 21 : 16, 8, 4, 180, 180, _ink)
        ..fill([9, 9, 23, 9, 23, 19, 9, 19], _orange, 0.5)
        ..shape([9, 9, 23, 9, 23, 19, 9, 19], _orange);
    case CadGlyph.layerCurrent:
      _layer(p, 22, _soft, 0.4);
      _layer(p, 14, _blue, 0.6);
      p.line([18, 23, 22, 28, 30, 17], _orange, 3);
    case CadGlyph.toCurrentLayer:
      _layer(p, 24, _blue, 0.6);
      p
        ..circle(8, 7, 4, _ink)
        ..arrow(18, 4, 18, 19, _orange);
    case CadGlyph.historyTree:
      p
        ..line([7, 9, 7, 26, 15, 26], _soft)
        ..line([7, 17, 15, 17], _soft)
        ..shape([3, 3, 11, 3, 11, 10, 3, 10], _blue)
        ..fill([3, 3, 11, 3, 11, 10, 3, 10], _blue, 0.45)
        ..line([17, 17, 29, 17], _ink)
        ..line([17, 26, 26, 26], _ink);
      if (p.big) p.line([16, 6.5, 29, 6.5], _ink);
      p
        ..node(15, 17)
        ..node(15, 26);
    case CadGlyph.selectSimilar:
      p
        ..circle(9, 9, 5.5, _blue)
        ..circle(24, 9, 5.5, _blue)
        ..disc(9, 9, 4.5, _blue, 0.35)
        ..disc(24, 9, 4.5, _blue, 0.35)
        ..shape([4, 19, 14, 19, 14, 28, 4, 28], _soft);
      _cursor(p, 18, 15, 0.62);
    case CadGlyph.isolate:
      p
        ..circle(16, 16, 6, _blue)
        ..disc(16, 16, 5, _blue, 0.4);
      _corners(p, _ink);
    case CadGlyph.hide:
      _eye(p, _soft);
      p.line([5, 27, 27, 5], _red, 3);
    case CadGlyph.show:
      _eye(p, _blue);
    case CadGlyph.selectAll:
      p
        ..dashes(3, 4, 29, 4, _blue)
        ..dashes(29, 4, 29, 28, _blue)
        ..dashes(29, 28, 3, 28, _blue)
        ..dashes(3, 28, 3, 4, _blue)
        ..fill([9, 10, 23, 10, 23, 22, 9, 22], _blue, 0.3)
        ..shape([9, 10, 23, 10, 23, 22, 9, 22]);

    // --- inquiry ---
    case CadGlyph.measure:
      p
        ..fill([22, 2, 30, 10, 10, 30, 2, 22], _orange, 0.3)
        ..shape([22, 2, 30, 10, 10, 30, 2, 22]);
      for (final (i, t)
          in (p.small ? [6.0, 13.0] : [4.0, 8.0, 12.0, 16.0]).indexed) {
        final n = p.small || i.isOdd ? 5.0 : 3.0;
        p.line([2 + t, 22 - t, 2 + t + n, 22 - t + n]);
      }
    case CadGlyph.area:
      p
        ..fill([4, 27, 4, 11, 15, 5, 28, 12, 24, 27], _blue, 0.3)
        ..shape([4, 27, 4, 11, 15, 5, 28, 12, 24, 27], _blue);
      for (final (x, y) in [
        (4.0, 27.0),
        (4.0, 11.0),
        (15.0, 5.0),
        (28.0, 12.0),
        (24.0, 27.0),
      ]) {
        p.node(x, y);
      }
    case CadGlyph.list:
      for (final y in [7.0, 16.0, 25.0]) {
        p
          ..node(6, y, _blue)
          ..line([13, y, 28, y]);
      }
    case CadGlyph.id:
      p
        ..line([11, 3, 11, 29], _soft)
        ..line([3, 21, 29, 21], _soft)
        ..circle(11, 21, 5, _orange)
        ..line([19, 5, 27, 13], _blue)
        ..line([27, 5, 19, 13], _blue);
    case CadGlyph.calculator:
      p
        ..shape([6, 3, 26, 3, 26, 29, 6, 29])
        ..fill([10, 7, 22, 7, 22, 12, 10, 12], _blue);
      for (final y in p.small ? [18.0, 25.0] : [17.0, 21.0, 25.0]) {
        for (final x in p.small ? [12.0, 20.0] : [11.5, 16.0, 20.5]) {
          p.disc(
            x,
            y,
            p.small ? 2.2 : 1.5,
            x > 20 || p.small && x > 16 ? _orange : _ink,
          );
        }
      }
    case CadGlyph.info:
      p
        ..circle(16, 16, 12, _blue)
        ..disc(16, 10, 2.2)
        ..line([16, 15, 16, 23], _blue, 3);

    // --- layouts ---
    case CadGlyph.newLayout:
      p
        ..page()
        ..line([16, 13, 16, 25], _blue, 3)
        ..line([10, 19, 22, 19], _blue, 3);
    case CadGlyph.newView:
      p
        ..shape([3, 5, 21, 5, 21, 19, 3, 19], _soft)
        ..fill([11, 13, 29, 13, 29, 27, 11, 27], _blue, 0.25)
        ..shape([11, 13, 29, 13, 29, 27, 11, 27], _blue);
      if (p.big) p.line([15, 23, 25, 17]);
    case CadGlyph.viewport:
      p
        ..shape([3, 5, 29, 5, 29, 27, 3, 27])
        ..fill([7, 9, 19, 9, 19, 21, 7, 21], _blue, 0.25)
        ..shape([7, 9, 19, 9, 19, 21, 7, 21], _blue);
      if (p.big) p.line([22, 23, 26, 23], _soft);
    case CadGlyph.clipViewport:
      p
        ..dashes(4, 5, 28, 5)
        ..dashes(28, 5, 28, 27)
        ..dashes(28, 27, 4, 27)
        ..dashes(4, 27, 4, 5)
        ..fill([16, 5, 28, 15, 22, 27, 8, 25, 5, 13], _blue, 0.25)
        ..shape([16, 5, 28, 15, 22, 27, 8, 25, 5, 13], _blue);
    case CadGlyph.viewportPanel:
      p
        ..shape([3, 5, 29, 5, 29, 27, 3, 27], _soft)
        ..line([7, 11, 13, 11], _blue)
        ..line([7, 16, 13, 16], _blue)
        ..line([7, 21, 13, 21], _blue)
        ..fill([17, 9, 26, 9, 26, 15, 17, 15], _blue, 0.25)
        ..shape([17, 9, 26, 9, 26, 15, 17, 15], _blue)
        ..shape([17, 18, 26, 18, 26, 24, 17, 24], _blue);
    case CadGlyph.fourViews:
      p
        ..shape([3, 4, 15, 4, 15, 15, 3, 15], _blue)
        ..shape([17, 4, 29, 4, 29, 15, 17, 15], _blue)
        ..shape([3, 17, 15, 17, 15, 28, 3, 28], _blue)
        ..shape([17, 17, 29, 17, 29, 28, 17, 28], _blue);
      if (p.big) {
        p
          ..line([6, 9.5, 12, 9.5], _soft)
          ..line([6, 22.5, 12, 22.5], _soft)
          ..line([23, 20, 23, 25], _soft)
          ..cube(23, 9.5, 3.5, 3);
      }
    case CadGlyph.alignViewports:
      p
        ..shape([3, 8, 13, 8, 13, 24, 3, 24], _blue)
        ..shape([19, 5, 29, 5, 29, 21, 19, 21], _soft)
        ..line([1, 16, 31, 16])
        ..node(8, 16)
        ..node(24, 16);
    case CadGlyph.viewportSettings:
      p
        ..fill([4, 5, 28, 5, 28, 19, 4, 19], _blue, 0.25)
        ..shape([4, 5, 28, 5, 28, 19, 4, 19], _blue)
        ..line([4, 25, 28, 25])
        ..node(20, 25);
      if (p.big) {
        p
          ..line([8, 14, 20, 14], _soft)
          ..line([8, 10, 16, 10], _soft);
      }
    case CadGlyph.viewportLayers:
      p.shape([3, 3, 29, 3, 29, 29, 3, 29], _soft);
      if (p.big) _layer(p, 19, _soft, 0.4);
      _layer(p, p.big ? 13 : 16, _orange, 0.5);
    case CadGlyph.modelSpace:
      p
        ..shape([3, 5, 29, 5, 29, 27, 3, 27], _soft)
        ..cube(16, 16, 8, 7);
    case CadGlyph.paperSpace:
      p
        ..page()
        ..shape([10, 14, 22, 14, 22, 24, 10, 24], _blue);
    case CadGlyph.pageSetup:
      p.page(3, 3, 19, 25);
      _pencil(p);

    // --- files and editing ---
    case CadGlyph.newFile:
      p
        ..page(4, 3, 18, 25)
        ..line([24, 18, 24, 30], _orange, 3)
        ..line([18, 24, 30, 24], _orange, 3);
    case CadGlyph.open:
      p
        ..line([4, 26, 4, 6, 12, 6, 15, 10, 25, 10, 25, 14])
        ..fill([9, 14, 30, 14, 25, 27, 4, 27], _orange, 0.45)
        ..shape([9, 14, 30, 14, 25, 27, 4, 27], _orange);
    case CadGlyph.sampleModel:
      p
        ..page()
        ..cube(16, 18, 7, 7, left: _orange, right: _orange);
    case CadGlyph.save:
      _disk(p, 4, 4, 24);
    case CadGlyph.saveAs:
      _disk(p, 3, 3, 21);
      _pencil(p);
    case CadGlyph.saveDwg:
      _disk(p, 3, 3, 21);
      p.cube(23, 23, 7, 7, left: _blue, right: _blue);
    case CadGlyph.exportPdf:
      p.page();
      _pdfMark(p);
      p.arrow(14, 25, 30, 25, _blue);
    case CadGlyph.print:
      p
        ..shape([9, 12, 9, 3, 23, 3, 23, 12])
        ..fill([3, 12, 29, 12, 29, 23, 3, 23], _soft, 0.45)
        ..shape([3, 12, 29, 12, 29, 23, 3, 23])
        ..fill([9, 19, 23, 19, 23, 29, 9, 29], IconInk.top)
        ..shape([9, 19, 23, 19, 23, 29, 9, 29], _blue);
    case CadGlyph.undo:
      p
        ..arc(17, 19, 10, 205, 215, _blue)
        ..head(4, 19, 115);
    case CadGlyph.redo:
      p
        ..arc(15, 19, 10, -25, -215, _blue)
        ..head(28, 19, 65);
    case CadGlyph.cut:
      p
        ..line([9, 3, 21, 22])
        ..line([23, 3, 11, 22])
        ..circle(8, 25, 4.5, _blue)
        ..circle(24, 25, 4.5, _blue);
    case CadGlyph.paste:
      p
        ..shape([5, 6, 21, 6, 21, 27, 5, 27])
        ..fill([9, 3, 17, 3, 17, 9, 9, 9], _ink)
        ..fill([13, 13, 28, 13, 28, 30, 13, 30], IconInk.top)
        ..shape([13, 13, 28, 13, 28, 30, 13, 30], _blue);

    case CadGlyph.copyBase:
      p
        ..shape([5, 4, 19, 4, 19, 21, 5, 21])
        ..fill([12, 11, 27, 11, 27, 29, 12, 29], IconInk.top)
        ..shape([12, 11, 27, 11, 27, 29, 12, 29], _blue)
        ..node(12, 29);
    case CadGlyph.pasteOriginal:
      p
        ..line([4, 3, 4, 28, 29, 28])
        ..fill([13, 5, 27, 5, 27, 20, 13, 20], IconInk.top)
        ..shape([13, 5, 27, 5, 27, 20, 13, 20], _blue)
        ..dashes(13, 20, 4, 28, _orange)
        ..node(13, 20);

    // --- getting around, and what is shown ---
    case CadGlyph.select:
      _cursor(p, 8, 3, 1);
    case CadGlyph.pan:
      p.path(
        (q) => q
          ..moveTo(10, 19)
          ..lineTo(10, 8)
          ..arcToPoint(const .new(14, 8), radius: const .circular(2))
          ..lineTo(14, 5)
          ..arcToPoint(const .new(18, 5), radius: const .circular(2))
          ..lineTo(18, 7)
          ..arcToPoint(const .new(22, 7), radius: const .circular(2))
          ..lineTo(22, 11)
          ..arcToPoint(const .new(26, 11), radius: const .circular(2))
          ..lineTo(26, 21)
          ..cubicTo(26, 27, 22, 29, 18, 29)
          ..cubicTo(13, 29, 11, 27, 9, 24)
          ..lineTo(5, 18)
          ..cubicTo(4, 15, 7, 14, 10, 19)
          ..close(),
        _ink,
        _blue,
        0.2,
      );
      if (p.big) {
        p
          ..line([14, 8, 14, 15])
          ..line([18, 7, 18, 15])
          ..line([22, 11, 22, 16]);
      }
    case CadGlyph.zoomWindow:
      p
        ..dashes(3, 4, 23, 4, _orange)
        ..dashes(3, 4, 3, 21, _orange)
        ..dashes(3, 21, 9, 21, _orange)
        ..dashes(23, 4, 23, 8, _orange);
      _lens(p, 18, 17, 7);
    case CadGlyph.zoomExtents:
      p
        ..arrow(11, 11, 3, 3)
        ..arrow(21, 11, 29, 3)
        ..arrow(11, 21, 3, 29)
        ..arrow(21, 21, 29, 29)
        ..shape([12, 12, 20, 12, 20, 20, 12, 20]);
    case CadGlyph.zoomSelection:
      p
        ..shape([4, 5, 18, 5, 18, 17, 4, 17])
        ..disc(4, 5, 2, _orange)
        ..disc(18, 5, 2, _orange)
        ..disc(4, 17, 2, _orange);
      _lens(p, 19, 18, 7);
    case CadGlyph.zoomIn:
      _lens(p, 13, 13, 9);
      p
        ..line([13, 9, 13, 17], _blue)
        ..line([9, 13, 17, 13], _blue);
    case CadGlyph.zoomOut:
      _lens(p, 13, 13, 9);
      p.line([9, 13, 17, 13], _blue);
    case CadGlyph.lineweights:
      p
        ..line([4, 6, 28, 6], _ink, 1.5)
        ..line([4, 14, 28, 14], _ink, 3)
        ..line([5, 24, 27, 24], _blue, 6);
    case CadGlyph.darkBackground:
      p
        ..circle(16, 16, 12)
        ..path(
          (q) => q
            ..moveTo(16, 4)
            ..arcToPoint(const .new(16, 28), radius: const .circular(12))
            ..close(),
          _ink,
          _ink,
        );
    case CadGlyph.backgroundColors:
      p
        ..fill([3, 4, 20, 4, 20, 19, 3, 19], _ink)
        ..fill([12, 12, 29, 12, 29, 28, 12, 28], IconInk.top)
        ..shape([12, 12, 29, 12, 29, 28, 12, 28], _blue);
    case CadGlyph.sidePanel:
      p
        ..fill([20, 5, 29, 5, 29, 27, 20, 27], _blue, 0.4)
        ..shape([3, 5, 29, 5, 29, 27, 3, 27])
        ..line([20, 5, 20, 27]);
    case CadGlyph.properties:
      p
        ..fill([5, 3, 27, 3, 27, 10, 5, 10], _blue, 0.4)
        ..shape([5, 3, 27, 3, 27, 29, 5, 29])
        ..line([5, 10, 27, 10])
        ..line([9, 16, 14, 16], _soft)
        ..line([17, 16, 23, 16], _blue)
        ..line([9, 23, 14, 23], _soft)
        ..line([17, 23, 23, 23], _blue);
    case CadGlyph.layerPanel:
      p.shape([3, 3, 29, 3, 29, 29, 3, 29]);
      for (final y in p.big ? [9.0, 16.0, 23.0] : [11.0, 21.0]) {
        p
          ..disc(9, y, 2.5, y < 16 ? _orange : _soft)
          ..line([15, y, 25, y], _blue, 3);
      }
    case CadGlyph.commandLine:
      p
        ..fill([3, 19, 29, 19, 29, 27, 3, 27], _blue, 0.3)
        ..shape([3, 5, 29, 5, 29, 27, 3, 27])
        ..line([8, 14, 12, 18, 8, 22], _orange)
        ..line([16, 22, 24, 22], _blue);
    case CadGlyph.resetPanels:
      p
        ..fill([22, 5, 29, 5, 29, 27, 22, 27], _blue, 0.4)
        ..shape([3, 5, 29, 5, 29, 27, 3, 27])
        ..line([22, 5, 22, 27])
        ..arc(12.5, 16, 5.5, 200, 270, _orange, 7);

    // --- seen from ---
    case CadGlyph.orbit:
      p
        ..cube(16, 16, 7, 7)
        ..arc(16, 16, 14, 25, 130, _orange, 9)
        ..arc(16, 16, 14, 205, 100, _orange, 9)
        ..head(3, 20, -125, _orange);
    case CadGlyph.plan:
      p
        ..shape([5, 5, 27, 5, 27, 27, 5, 27], _blue)
        ..line([5, 17, 14, 17], _blue)
        ..line([19, 17, 27, 17], _blue)
        ..line([16, 5, 16, 11], _blue);
    case CadGlyph.viewTop:
      _face(p, top: true);
    case CadGlyph.viewBottom:
      _face(p, bottom: true);
    case CadGlyph.viewFront:
      _face(p, front: true);
    case CadGlyph.viewBack:
      _face(p, back: true);
    case CadGlyph.viewLeft:
      _face(p, left: true);
    case CadGlyph.viewRight:
      _face(p, right: true);
    case CadGlyph.viewSouthwest:
      _corner(p, 5, 27);
    case CadGlyph.viewSoutheast:
      _corner(p, 27, 27);
    case CadGlyph.viewNortheast:
      _corner(p, 27, 5);
    case CadGlyph.viewNorthwest:
      _corner(p, 5, 5);
    case CadGlyph.perspective:
      p
        ..fill([4, 7, 18, 4, 18, 28, 4, 25], _blue, 0.25)
        ..shape([18, 4, 18, 28, 4, 24, 4, 8], _blue)
        ..shape([18, 4, 28, 10, 28, 22, 18, 28]);

    // --- drawn as ---
    case CadGlyph.styleWireframe:
      p
        ..cube(16, 15, 11, 12, top: null, left: null, right: null)
        ..line([5, 21.5, 16, 16, 27, 21.5], _soft, 1.5)
        ..line([16, 4, 16, 16], _soft, 1.5);
    case CadGlyph.styleHidden:
      p.cube(16, 15, 11, 12, top: null, left: null, right: null);
    case CadGlyph.styleShaded:
      p.cube(16, 15, 12, 13, edges: null);
    case CadGlyph.styleShadedEdges:
      p.cube(16, 15, 11, 12);
    case CadGlyph.styleXray:
      p
        ..fill([5, 9.5, 16, 4, 27, 9.5, 27, 21.5, 16, 27, 5, 21.5], _blue, 0.3)
        ..cube(16, 15, 11, 12, top: null, left: null, right: null, edges: _blue)
        ..line([5, 21.5, 16, 16, 27, 21.5], _blue, 1.5)
        ..line([16, 4, 16, 16], _blue, 1.5);
    case CadGlyph.styleRealistic:
      p
        ..disc(15, 14, 11, IconInk.right)
        ..disc(13.5, 12.5, 8.5, IconInk.left)
        ..disc(11.5, 10.5, 4, IconInk.top)
        ..oval(17, 28, 11, 1, _soft);
    case CadGlyph.styleConceptual:
      p
        ..cube(16, 15, 11, 12, top: _orange, edges: null)
        ..line([5, 9.5, 16, 15, 27, 9.5], IconInk.top, 1.5)
        ..line([16, 15, 16, 27], IconInk.top, 1.5);
    case CadGlyph.styleGrays:
      p
        ..cube(16, 15, 11, 12, top: null, left: _soft, right: _ink, edges: null)
        ..fill([16, 15, 5, 9.5, 16, 4, 27, 9.5], _soft, 0.45);

    case CadGlyph.styleSketchy:
      p
        ..fill([16, 15, 27, 9.5, 27, 21.5, 16, 27], _soft, 0.45)
        ..line([3, 9, 17, 16, 29, 8.5], _ink, 1.6)
        ..line([4, 10.5, 16, 3, 28, 10.5], _ink, 1.6)
        ..line([5, 7, 5.5, 23], _ink, 1.6)
        ..line([27.5, 7, 26.5, 23], _ink, 1.6)
        ..line([16, 13, 15.5, 29], _ink, 1.6)
        ..line([3, 20.5, 17, 28, 29, 20.5], _ink, 1.6);

    // --- solids ---
    case CadGlyph.solids:
      p
        ..cube(11, 19, 8, 9)
        ..disc(23, 9, 6.5, IconInk.left)
        ..circle(23, 9, 6.5);
    case CadGlyph.box:
      p.cube(16, 15, 12, 13);
    case CadGlyph.wedge:
      p
        ..fill([4, 21, 14, 7, 28, 13, 18, 27], IconInk.top)
        ..fill([18, 27, 28, 13, 28, 24], IconInk.right)
        ..shape([4, 21, 14, 7, 28, 13, 18, 27], _ink, 1.8)
        ..line([18, 27, 28, 24, 28, 13], _ink, 1.8);
    case CadGlyph.cylinder:
      p
        ..path(
          (q) => q
            ..moveTo(6, 8)
            ..lineTo(6, 24)
            ..arcToPoint(
              const .new(26, 24),
              radius: const .elliptical(10, 4.5),
              clockwise: false,
            )
            ..lineTo(26, 8)
            ..close(),
          _ink,
          IconInk.left,
        )
        ..oval(16, 8, 10, 4.5, _ink, IconInk.top);
    case CadGlyph.cone:
      p.path(
        (q) => q
          ..moveTo(5, 24)
          ..lineTo(16, 3)
          ..lineTo(27, 24)
          ..arcToPoint(const .new(5, 24), radius: const .elliptical(11, 4.5))
          ..close(),
        _ink,
        IconInk.left,
      );
      if (p.big) p.arc(16, 24, 11, 180, 180, _soft, 4);
    case CadGlyph.sphere:
      p
        ..disc(16, 16, 12, IconInk.left)
        ..disc(12, 11, 4, IconInk.top)
        ..arc(16, 16, 12, 0, 180, _ink, 4.5)
        ..circle(16, 16, 12);
    case CadGlyph.torus:
      p
        ..oval(16, 16, 13, 9, _ink, IconInk.left)
        ..arc(16, 13, 6, 10, 160, _ink, 3.5)
        ..arc(16, 17, 5, 205, 130, _ink, 3);
    case CadGlyph.extrude:
      p
        ..cube(12, 19, 9, 9, top: IconInk.top)
        ..arrow(26, 25, 26, 5, _orange);
    case CadGlyph.revolve:
      p
        ..dashes(16, 2, 16, 30, _orange)
        ..fill([16, 7, 23, 7, 27, 16, 21, 25, 16, 25], IconInk.left)
        ..line([16, 7, 23, 7, 27, 16, 21, 25, 16, 25])
        ..arc(16, 16, 12, 110, 130, _orange, 6)
        ..head(9, 11, -20, _orange);
    case CadGlyph.sweep:
      p
        ..path(
          (q) => q
            ..moveTo(4, 23)
            ..cubicTo(12, 23, 10, 5, 22, 4)
            ..lineTo(28, 10)
            ..cubicTo(18, 12, 20, 29, 10, 29)
            ..close(),
          _ink,
          IconInk.left,
        )
        ..oval(7, 26, 4.2, 4.2, _ink, IconInk.top);
    case CadGlyph.helix:
      p
        ..path(
          (q) => q
            ..moveTo(6, 27)
            ..cubicTo(14, 32, 30, 25, 25, 21)
            ..moveTo(7, 19)
            ..cubicTo(14, 25, 30, 18, 25, 14)
            ..moveTo(7, 12)
            ..cubicTo(14, 18, 30, 11, 25, 7),
          _blue,
        )
        ..path(
          (q) => q
            ..moveTo(25, 21)
            ..cubicTo(20, 16, 2, 14, 7, 19)
            ..moveTo(25, 14)
            ..cubicTo(20, 9, 2, 7, 7, 12)
            ..moveTo(25, 7)
            ..cubicTo(20, 3, 12, 3, 8, 5),
          _blue,
        )
        ..node(6, 27);
    case CadGlyph.loft:
      p
        ..fill([4, 25, 10, 6, 22, 6, 28, 25], IconInk.left)
        ..line([4, 25, 10, 6])
        ..line([28, 25, 22, 6])
        ..oval(16, 25, 12, 4, _ink, IconInk.right)
        ..oval(16, 6, 6, 2.6, _ink, IconInk.top);
    case CadGlyph.ruledShell:
      // From a square to a round, with the bends to its corners.
      p
        ..fill([3, 23, 11, 7, 21, 7, 17, 29], IconInk.left)
        ..fill([17, 29, 21, 7, 29, 21], IconInk.right)
        ..line([3, 23, 17, 29, 29, 21])
        ..line([3, 23, 9, 7])
        ..line([29, 21, 23, 7])
        ..line([17, 29, 13, 9])
        ..line([17, 29, 19, 9])
        ..oval(16, 7, 7, 3, _ink, IconInk.top);
    case CadGlyph.pressPull:
      // A block whose top goes up, or down.
      p
        ..cube(12, 21, 9, 7, top: IconInk.top)
        ..arrow(26, 15, 26, 3, _orange)
        ..arrow(26, 17, 26, 29, _orange);
    case CadGlyph.shell:
      // A box without a lid.
      p
        ..fill([3, 11, 16, 17, 16, 30, 3, 24], IconInk.left)
        ..fill([16, 17, 29, 11, 29, 24, 16, 30], IconInk.right)
        ..fill([3, 11, 16, 5, 29, 11, 16, 17], IconInk.top)
        ..fill([7, 11, 16, 7, 16, 15], IconInk.right)
        ..fill([16, 7, 25, 11, 16, 15], IconInk.left)
        ..shape([7, 11, 16, 7, 25, 11, 16, 15], _orange);
    case CadGlyph.material:
      // A ball as materials are shown on, half of it of another one.
      p
        ..disc(16, 16, 12, IconInk.left)
        ..arc(16, 16, 6, 90, 180, _orange, 12)
        ..disc(11, 11, 3, IconInk.top)
        ..circle(16, 16, 12);
    case CadGlyph.cutView:
      // A box with the front of it cut away, and what is inside.
      p
        ..shape([3, 13, 20, 13, 20, 29, 3, 29], _orange)
        ..shape([7, 17, 16, 17, 16, 25, 7, 25])
        ..line([3, 13, 12, 4, 29, 4, 20, 13])
        ..line([29, 4, 29, 20, 20, 29]);
    case CadGlyph.light:
      // The sun, and what it shines on.
      p
        ..disc(9, 9, 4, _orange)
        ..line([9, 1, 9, 3], _orange)
        ..line([1, 9, 3, 9], _orange)
        ..line([3.5, 3.5, 4.5, 4.5], _orange)
        ..line([14.5, 3.5, 13.5, 4.5], _orange)
        ..line([3.5, 14.5, 4.5, 13.5], _orange)
        ..disc(20, 20, 9, IconInk.left)
        ..disc(17, 17, 3, IconInk.top)
        ..circle(20, 20, 9);
    case CadGlyph.union:
      p.path(
        (q) => _two(q, (a, b) => .combine(.union, a, b)),
        _ink,
        _blue,
        0.6,
      );
    case CadGlyph.subtract:
      p
        ..circle(20, 20, 8.5, _soft)
        ..path(
          (q) => _two(q, (a, b) => .combine(.difference, a, b)),
          _ink,
          _blue,
          0.6,
        );
    case CadGlyph.intersect:
      p
        ..circle(12, 12, 8.5, _soft)
        ..circle(20, 20, 8.5, _soft)
        ..path(
          (q) => _two(q, (a, b) => .combine(.intersect, a, b)),
          _ink,
          _blue,
          0.7,
        );
    case CadGlyph.filletEdge:
      p
        ..path(
          (q) => q
            ..moveTo(4, 28)
            ..lineTo(4, 14)
            ..arcToPoint(const .new(14, 4), radius: const .circular(10))
            ..lineTo(28, 4)
            ..lineTo(28, 28)
            ..close(),
          _ink,
          IconInk.left,
        )
        ..arc(14, 14, 10, 180, 90, _orange);
    case CadGlyph.chamferEdge:
      p
        ..fill([4, 28, 4, 14, 14, 4, 28, 4, 28, 28], IconInk.left)
        ..shape([4, 28, 4, 14, 14, 4, 28, 4, 28, 28])
        ..line([4, 14, 14, 4], _orange);
    case CadGlyph.thread:
      p
        ..fill([10, 3, 22, 3, 22, 29, 10, 29], IconInk.left)
        ..shape([10, 3, 22, 3, 22, 29, 10, 29])
        ..line([8, 11, 24, 7], _orange)
        ..line([8, 18, 24, 14], _orange)
        ..line([8, 25, 24, 21], _orange);

    // --- assemblies ---
    case CadGlyph.move3d:
      p
        ..cube(16, 19, 6, 6)
        ..arrow(16, 12, 16, 1, _orange)
        ..arrow(22, 21, 31, 26, _orange)
        ..arrow(10, 21, 1, 26, _orange);
    case CadGlyph.rotate3d:
      p
        ..cube(16, 12, 8, 8)
        ..arc(16, 19, 13, -10, 195, _orange, 9)
        ..head(3, 16, -75, _orange);
    case CadGlyph.rotateAxis:
      p
        ..cube(20, 21, 7, 7)
        ..dashes(3, 30, 25, 2)
        ..arc(14, 16, 12, 165, 125, _orange)
        ..head(19, 5, 20, _orange);
    case CadGlyph.scale3d:
      p
        ..cube(16, 15, 13, 13, top: null, left: null, right: null, edges: _soft)
        ..cube(11, 21, 7, 7)
        ..arrow(17, 14, 25, 6, _orange);
    case CadGlyph.mirror3d:
      p
        ..cube(7, 18, 5, 8, top: _soft, left: _soft, right: _soft)
        ..cube(25, 18, 5, 8)
        ..fill([13, 9, 19, 3, 19, 24, 13, 30], _orange, 0.3)
        ..shape([13, 9, 19, 3, 19, 24, 13, 30], _orange);
    case CadGlyph.array3d:
      for (final (x, y) in [(8.0, 24.0), (24.0, 24.0), (24.0, 9.0)]) {
        p.cube(x, y, 6, 6);
      }
      p.cube(8, 9, 6, 6, top: _soft, left: _soft, right: _soft);
    case CadGlyph.assemble:
      p
        ..cube(10, 21, 7, 7)
        ..cube(22, 11, 7, 7, top: _soft, left: _soft, right: _soft);
      if (p.big) p.arrow(27, 29, 19, 24, _orange);
    case CadGlyph.mate:
      p
        ..fill([3, 6, 12, 6, 12, 26, 3, 26], _soft, 0.6)
        ..shape([3, 6, 12, 6, 12, 26, 3, 26])
        ..fill([20, 6, 29, 6, 29, 26, 20, 26], IconInk.left)
        ..shape([20, 6, 29, 6, 29, 26, 20, 26])
        ..line([12, 6, 12, 26], _orange)
        ..line([20, 6, 20, 26], _orange);
      if (p.big) p.line([13, 16, 19, 16], _orange);
    case CadGlyph.clash:
      p
        ..shape([3, 3, 19, 3, 19, 19, 3, 19])
        ..shape([13, 13, 29, 13, 29, 29, 13, 29])
        ..fill([12, 12, 20, 12, 20, 20, 12, 20], _red);
    case CadGlyph.partsList:
      p.shape([3, 5, 29, 5, 29, 27, 3, 27]);
      p
        ..fill([3, 5, 29, 5, 29, 12, 3, 12], _blue, 0.4)
        ..line([3, 12, 29, 12])
        ..line([3, 19.5, 29, 19.5])
        ..line([12, 5, 12, 27]);

    // --- sheet metal ---
    case CadGlyph.sheetMetal:
      _bracket(p);
    case CadGlyph.newSheetMetal:
      _bracket(p, 0.8);
      p
        ..line([25, 18, 25, 30], _orange, 3)
        ..line([19, 24, 31, 24], _orange, 3);
    case CadGlyph.sheetSketch:
      p
        ..fill([16, 3, 30, 10, 16, 17, 2, 10], IconInk.top)
        ..shape([16, 3, 30, 10, 16, 17, 2, 10])
        ..line([2, 10, 2, 13, 16, 20]);
      if (p.big) p.oval(16, 10, 5, 2.5, _blue, IconInk.right);
      _pencil(p);
    case CadGlyph.exportSheet:
      _bracket(p, 0.8);
      p.arrow(16, 28, 31, 28, _orange);
    case CadGlyph.flange:
      p
        ..fill([3, 22, 15, 28, 27, 21, 15, 15], _soft, 0.7)
        ..shape([3, 22, 15, 28, 27, 21, 15, 15])
        ..fill([15, 15, 27, 21, 27, 9, 15, 3], IconInk.left)
        ..shape([15, 15, 27, 21, 27, 9, 15, 3], _blue);
      if (p.big) p.arrow(8, 17, 8, 5, _orange);
    case CadGlyph.addEdge:
      p
        ..fill([3, 17, 15, 23, 27, 16, 15, 10], IconInk.top)
        ..shape([3, 17, 15, 23, 27, 16, 15, 10])
        ..fill([15, 10, 27, 16, 27, 8, 15, 2], IconInk.left)
        ..shape([15, 10, 27, 16, 27, 8, 15, 2], _blue)
        ..line([3, 17, 15, 23], _orange, 3)
        ..line([24, 22, 24, 30], _orange, 2.5)
        ..line([20, 26, 28, 26], _orange, 2.5);
    case CadGlyph.stiffener:
      p
        ..fill([3, 22, 15, 28, 27, 21, 15, 15], IconInk.top)
        ..shape([3, 22, 15, 28, 27, 21, 15, 15])
        ..fill([15, 15, 27, 21, 27, 9, 15, 3], IconInk.left)
        ..shape([15, 15, 27, 21, 27, 9, 15, 3])
        ..fill([19, 7, 23, 9, 14, 25, 10, 23], _blue)
        ..fill([23, 9, 23, 19, 14, 25], IconInk.right)
        ..shape([19, 7, 23, 9, 23, 19, 14, 25, 10, 23], _blue)
        ..line([23, 9, 14, 25], _blue);
    case CadGlyph.hem:
      p
        ..line([3, 24, 22, 24], _ink, 3)
        ..path(
          (q) => q
            ..moveTo(22, 24)
            ..arcToPoint(
              const .new(22, 12),
              radius: const .circular(6),
              clockwise: false,
            )
            ..lineTo(12, 12),
          _blue,
        )
        ..head(8, 12, 180);
    case CadGlyph.jog:
      p
        ..line([3, 24, 11, 24], _ink, 3)
        ..line([11, 24, 20, 10], _blue, 3)
        ..line([20, 10, 29, 10], _ink, 3)
        ..node(11, 24)
        ..node(20, 10);
    case CadGlyph.bend:
      p
        ..fill([3, 19, 14, 25, 24, 19, 13, 13], IconInk.top)
        ..shape([3, 19, 14, 25, 24, 19, 13, 13])
        ..fill([13, 13, 24, 19, 29, 9, 18, 3], IconInk.right)
        ..shape([13, 13, 24, 19, 29, 9, 18, 3])
        ..line([13, 13, 24, 19], _orange, 3);
    case CadGlyph.closeCorner:
      p
        ..fill([4, 8, 15, 13, 15, 28, 4, 23], IconInk.left)
        ..shape([4, 8, 15, 13, 15, 28, 4, 23])
        ..fill([17, 13, 28, 8, 28, 23, 17, 28], IconInk.right)
        ..shape([17, 13, 28, 8, 28, 23, 17, 28])
        ..arrow(6, 3, 14, 7, _orange)
        ..arrow(26, 3, 18, 7, _orange);
    case CadGlyph.miter:
      p
        ..fill([4, 9, 21, 9, 28, 23, 4, 23], IconInk.left)
        ..shape([4, 9, 21, 9, 28, 23, 4, 23])
        ..line([21, 9, 28, 23], _orange)
        ..dashes(21, 9, 28, 9)
        ..dashes(28, 9, 28, 20);
    case CadGlyph.holeRound:
      _plate(p);
      p.oval(16, 15.5, 6, 3.6, _orange, IconInk.right);
    case CadGlyph.holeRectangular:
      _plate(p);
      p
        ..fill([16, 11.5, 24, 15.5, 16, 20, 8, 15.5], IconInk.right)
        ..shape([16, 11.5, 24, 15.5, 16, 20, 8, 15.5], _orange);
    case CadGlyph.stampRound:
      _plate(p);
      p
        ..oval(16, 17, 7, 4.2, _blue, IconInk.right)
        ..oval(16, 14, 5, 2.8, _blue, IconInk.top);
    case CadGlyph.stampRectangular:
      _plate(p);
      p.cube(16, 16, 7, 4, edges: _blue);
    case CadGlyph.louvre:
      _plate(p);
      for (final d in p.small ? [0.0] : [-4.0, 3.0]) {
        p.path(
          (q) => q
            ..moveTo(10 + d, 17 + d / 2)
            ..quadraticBezierTo(17 + d, 6 + d / 2, 21 + d, 13 + d / 2)
            ..close(),
          _blue,
          IconInk.right,
        );
      }
    case CadGlyph.bead:
      _plate(p);
      p.path(
        (q) => q
          ..moveTo(9, 15)
          ..lineTo(20, 20.5)
          ..arcToPoint(const .new(23, 17), radius: const .circular(2.6))
          ..lineTo(12, 11.5)
          ..arcToPoint(const .new(9, 15), radius: const .circular(2.6)),
        _blue,
        IconInk.right,
      );
      if (p.big) p.line([11.5, 13.5, 20.5, 18], _blue);
    case CadGlyph.unbend:
      p
        ..line([4, 5, 4, 14, 13, 14], _soft)
        ..arrow(9, 9, 19, 9, _orange)
        ..fill([3, 19, 29, 19, 29, 28, 3, 28], IconInk.top)
        ..shape([3, 19, 29, 19, 29, 28, 3, 28], _blue)
        ..dashes(16, 19, 16, 28, _ink);
    case CadGlyph.bendTable:
      p
        ..line([4, 3, 4, 11, 14, 11], _blue)
        ..shape([3, 16, 29, 16, 29, 29, 3, 29])
        ..line([3, 22.5, 29, 22.5])
        ..line([16, 16, 16, 29]);
      if (p.big) p.arc(4, 11, 6, -80, 70, _orange);
    case CadGlyph.history:
      p
        ..line([7, 5, 7, 27], _soft)
        ..node(7, 6, _blue)
        ..node(7, 16, _blue)
        ..node(7, 26)
        ..line([14, 6, 28, 6])
        ..line([14, 16, 28, 16])
        ..line([14, 26, 23, 26], _orange);
    case CadGlyph.placeFlat:
      p
        ..fill(
          [9, 3, 19, 3, 19, 9, 25, 9, 25, 19, 3, 19, 3, 9, 9, 9],
          _blue,
          0.3,
        )
        ..shape([9, 3, 19, 3, 19, 9, 25, 9, 25, 19, 3, 19, 3, 9, 9, 9], _blue)
        ..arrow(27, 17, 27, 30, _orange)
        ..line([4, 28, 20, 28]);
    case CadGlyph.tracePhoto:
      // A camera over a plate with a hole in it.
      p
        ..fill(
          [3, 7, 10, 7, 12, 3, 20, 3, 22, 7, 29, 7, 29, 18, 3, 18],
          _soft,
          0.35,
        )
        ..shape([3, 7, 10, 7, 12, 3, 20, 3, 22, 7, 29, 7, 29, 18, 3, 18])
        ..arc(16, 12, 4, 0, 360, _blue)
        ..shape([5, 23, 27, 23, 27, 30, 5, 30], _orange);
    case CadGlyph.tracePaper:
      // The lines on a sheet found again.
      p.page();
      p
        ..arc(10, 24, 10, -90, 90, _blue)
        ..line([10, 14, 10, 24, 20, 24], _orange, 2.5);
    case CadGlyph.scan:
      _dots(p);
      p.arrow(30, 4, 19, 15, _orange);
    case CadGlyph.scanAlign:
      _dots(p);
      p
        ..line([3, 3, 3, 29, 29, 29], _orange, 2.5)
        ..node(3, 29);
    case CadGlyph.scanSlice:
      _dots(p);
      p.shape([1, 19, 16, 26, 31, 19, 16, 12], _red, 2);
    case CadGlyph.scanFit:
      // A bent sheet over the points it was found in.
      _dots(p);
      p
        ..fill([3, 21, 16, 28, 29, 21, 16, 14], _soft)
        ..shape([3, 21, 16, 28, 29, 21, 16, 14], _orange, 2)
        ..fill([16, 14, 29, 21, 29, 10, 16, 3], _soft)
        ..shape([16, 14, 29, 21, 29, 10, 16, 3], _orange, 2);
    case CadGlyph.scanCompare:
      // The points of a face against its line, near and far.
      p.line([3, 20, 29, 20], _ink, 2.5);
      for (final (i, y) in const [20.0, 15.0, 9.0, 15.0, 24.0].indexed) {
        p.disc(
          4 + i * 6,
          y,
          2.6,
          const [_blue, _blue, _red, _orange, _blue][i],
        );
      }
    case CadGlyph.lasercut:
      p
        ..fill([11, 2, 21, 2, 18, 11, 14, 11], _soft)
        ..shape([11, 2, 21, 2, 18, 11, 14, 11])
        ..line([16, 13, 16, 22], _red, 2.5)
        ..line([3, 24, 13, 24], _ink, 3)
        ..line([19, 24, 29, 24], _ink, 3)
        ..line([12, 29, 14, 26], _orange)
        ..line([20, 29, 18, 26], _orange);
    case CadGlyph.workshopDrawing:
      p
        ..shape([3, 5, 29, 5, 29, 27, 3, 27])
        ..line([18, 27, 18, 22, 29, 22])
        ..line([7, 9, 7, 17, 14, 17], _blue)
        ..cube(22, 13, 4, 4, edges: null);
      if (p.big) p.line([7, 22, 14, 22], _orange);
    case CadGlyph.viewBase:
      p
        ..cube(10, 11, 7, 7)
        ..shape([17, 18, 30, 18, 30, 29, 17, 29])
        ..line([17, 24, 24, 24, 24, 18], _blue);
    case CadGlyph.viewProjected:
      p
        ..shape([3, 17, 14, 17, 14, 28, 3, 28])
        ..line([3, 23, 9, 23, 9, 17], _blue)
        ..shape([21, 17, 29, 17, 29, 28, 21, 28])
        ..shape([3, 4, 14, 4, 14, 10, 3, 10])
        ..line([14, 22, 21, 22], _orange)
        ..line([8, 17, 8, 10], _orange);
    case CadGlyph.viewSection:
      p
        ..shape([6, 9, 26, 9, 26, 26, 6, 26])
        ..line([6, 19, 16, 9], _blue)
        ..line([7, 26, 24, 9], _blue)
        ..line([16, 26, 26, 16], _blue)
        ..line([2, 4, 30, 4], _orange)
        ..line([2, 4, 2, 9], _orange)
        ..line([30, 4, 30, 9], _orange);
    case CadGlyph.viewDetail:
      p
        ..shape([3, 14, 15, 14, 15, 28, 3, 28])
        ..circle(12, 18, 4, _orange)
        ..line([15, 15, 17, 13], _orange)
        ..circle(22, 9, 7, _orange)
        ..circle(22, 9, 2.5, _blue);
    case CadGlyph.viewBreak:
      p
        ..line([12, 10, 3, 10, 3, 22, 12, 22])
        ..line([20, 10, 29, 10, 29, 22, 20, 22])
        ..line([12, 5, 12, 13, 9, 15, 15, 18, 12, 20, 12, 27], _orange)
        ..line([20, 5, 20, 13, 17, 15, 23, 18, 20, 20, 20, 27], _orange);
    case CadGlyph.viewUpdate:
      p
        ..shape([9, 11, 23, 11, 23, 21, 9, 21])
        ..line([3, 13, 3, 4, 26, 4], _orange)
        ..arrow(24, 4, 30, 4, _orange)
        ..line([29, 19, 29, 28, 6, 28], _orange)
        ..arrow(8, 28, 2, 28, _orange);
    case CadGlyph.viewEdit:
      p
        ..shape([4, 6, 24, 6, 24, 26, 4, 26])
        ..line([14, 3, 14, 13], _orange)
        ..line([14, 17, 14, 19], _orange)
        ..line([1, 16, 11, 16], _orange);
      _pencil(p);
    case CadGlyph.flatLines:
      p
        ..cube(16, 9, 7, 6)
        ..arrow(16, 17, 16, 23, _orange)
        ..line([4, 28, 28, 28], _blue, 3);
    case CadGlyph.importStep:
      p
        ..cube(12, 15, 9, 10)
        ..arrow(31, 27, 17, 27, _blue);
    case CadGlyph.exportStep:
      p
        ..cube(12, 15, 9, 10)
        ..arrow(17, 27, 31, 27, _orange);
    case CadGlyph.exportStl:
      p
        ..fill([12, 3, 22, 22, 2, 22], IconInk.left)
        ..shape([12, 3, 22, 22, 2, 22])
        ..shape([7, 12.5, 17, 12.5, 12, 22])
        ..arrow(17, 28, 31, 28, _orange);

    // --- sketches ---
    case CadGlyph.sketch:
      p.line([4, 20, 4, 5, 20, 5], _blue);
      p.arc(4, 20, 16, -90, 60, _blue);
      p
        ..node(4, 20)
        ..node(20, 5);
      _pencil(p);
    case CadGlyph.coincident:
      p
        ..line([4, 27, 16, 16, 28, 27])
        ..circle(16, 16, 4.5, _orange)
        ..disc(16, 16, 2, _orange);
    case CadGlyph.midpoint:
      p
        ..line([3, 21, 29, 21], _blue, 3)
        ..line([3, 16, 3, 26], _soft)
        ..line([29, 16, 29, 26], _soft)
        ..fill([16, 8, 23, 21, 9, 21], _orange);
    case CadGlyph.horizontal:
      p
        ..line([4, 11, 28, 11], _blue, 3)
        ..line([4, 23, 28, 23], _soft)
        ..node(4, 11)
        ..node(28, 11);
    case CadGlyph.vertical:
      p
        ..line([11, 4, 11, 28], _blue, 3)
        ..line([23, 4, 23, 28], _soft)
        ..node(11, 4)
        ..node(11, 28);
    case CadGlyph.parallel:
      p
        ..line([4, 24, 18, 4], _blue, 3)
        ..line([14, 28, 28, 8], _blue, 3);
    case CadGlyph.perpendicular:
      p
        ..line([4, 27, 28, 27], _ink, 3)
        ..line([16, 5, 16, 27], _blue, 3)
        ..line([16, 20, 23, 20, 23, 27], _orange);
    case CadGlyph.tangent:
      p
        ..circle(14, 19, 9)
        ..line([3, 10, 29, 10], _blue, 3)
        ..node(14, 10);
    case CadGlyph.collinear:
      p
        ..line([3, 29, 10, 22], _blue, 3.5)
        ..line([22, 10, 29, 3], _blue, 3.5)
        ..dashes(13, 19, 19, 13, _soft)
        ..node(10, 22)
        ..node(22, 10);
    case CadGlyph.equal:
      p
        ..line([6, 11, 26, 11], _blue, 4)
        ..line([6, 21, 26, 21], _blue, 4);
    case CadGlyph.symmetric:
      p
        ..dashes(16, 3, 16, 29, _orange)
        ..line([10, 7, 4, 16, 10, 25], _blue)
        ..line([22, 7, 28, 16, 22, 25], _blue);
    case CadGlyph.concentric:
      p
        ..circle(16, 16, 12, _blue)
        ..circle(16, 16, 6.5, _blue)
        ..disc(16, 16, 2.4, _orange);
    case CadGlyph.fixed:
      p
        ..arc(16, 13, 6, 180, 180)
        ..fill([7, 14, 25, 14, 25, 28, 7, 28], _orange, 0.45)
        ..shape([7, 14, 25, 14, 25, 28, 7, 28], _orange);
    case CadGlyph.construction:
      p
        ..dashes(4, 28, 28, 4, _orange)
        ..line([4, 6, 4, 18], _soft)
        ..line([14, 28, 26, 28], _soft);
  }
}

/// A dimension line between two extension lines.
void _dimension(IconPen p, double x0, double x1, {double y = 13}) {
  final wide = x1 - x0 > 16;
  p
    ..line([x0, y - 6, x0, y + 9], _soft)
    ..line([x1, y - 6, x1, y + 9], _soft)
    ..line([x0 + 3, y, x1 - 3, y], _blue);
  if (wide || p.big) {
    p
      ..head(x0, y, 180)
      ..head(x1, y, 0);
  }
}

/// A pencil in the bottom right corner: the tool changes something.
void _pencil(IconPen p) => p
  ..fill([26, 13, 31, 18, 20, 29, 14, 30, 15, 24], _orange)
  ..line([24, 15, 29, 20], _ink, 1.5);

/// Two links of a chain in the bottom right corner: it stays tied to a file.
void _chain(IconPen p, double y) => p
  ..circle(18, y, 4, _orange)
  ..circle(25, y, 4, _orange);

void _tag(IconPen p, {double top = 7, double bottom = 25}) {
  final m = (top + bottom) / 2;
  p
    ..fill([11, top, 29, top, 29, bottom, 11, bottom, 3, m], _blue, 0.2)
    ..shape([11, top, 29, top, 29, bottom, 11, bottom, 3, m], _blue);
  if (p.big) p.disc(9.5, m, 1.8, _ink);
}

void _pdfMark(IconPen p) => p
  ..fill([3, 11, 19, 11, 19, 20, 3, 20], _red)
  ..line(p.small ? [7, 15.5, 15, 15.5] : [6, 15.5, 16, 15.5], IconInk.top);

void _layer(IconPen p, double y, IconInk ink, double alpha) => p
  ..fill([16, y - 7, 29, y, 16, y + 7, 3, y], ink, alpha)
  ..shape([16, y - 7, 29, y, 16, y + 7, 3, y], ink);

void _cursor(IconPen p, double x, double y, double s) {
  final xy = [
    for (final (i, v) in [
      0.0, 0.0, 0.0, 23.0, 5.5, 18.0, 9.5, 27.0, //
      13.5, 25.0, 9.5, 16.5, 17.0, 16.0,
    ].indexed)
      (i.isEven ? x : y) + v * s,
  ];
  p
    ..fill(xy, IconInk.top)
    ..shape(xy);
}

void _corners(IconPen p, IconInk ink) => p
  ..line([4, 10, 4, 4, 10, 4], ink)
  ..line([22, 4, 28, 4, 28, 10], ink)
  ..line([28, 22, 28, 28, 22, 28], ink)
  ..line([10, 28, 4, 28, 4, 22], ink);

void _eye(IconPen p, IconInk ink) => p
  ..path(
    (q) => q
      ..moveTo(3, 16)
      ..quadraticBezierTo(16, 1, 29, 16)
      ..quadraticBezierTo(16, 31, 3, 16)
      ..close(),
    ink,
  )
  ..disc(16, 16, 4.5, ink);

void _lens(IconPen p, double x, double y, double r) => p
  ..disc(x, y, r, _blue, 0.15)
  ..circle(x, y, r)
  ..line([x + r * 0.75, y + r * 0.75, 29, 29], _ink, 3.5);

void _disk(IconPen p, double x, double y, double s) {
  final r = x + s, b = y + s;
  p
    ..fill([x, y, r - 5, y, r, y + 5, r, b, x, b], _blue, 0.3)
    ..shape([x, y, r - 5, y, r, y + 5, r, b, x, b], _blue)
    ..fill([x + 6, y, r - 7, y, r - 7, y + 7, x + 6, y + 7], _blue)
    ..fill([x + 5, b - 10, r - 5, b - 10, r - 5, b, x + 5, b], IconInk.top);
}

/// A box with the face looked at filled in.
void _face(
  IconPen p, {
  bool top = false,
  bool bottom = false,
  bool front = false,
  bool back = false,
  bool left = false,
  bool right = false,
}) {
  const a = [4.0, 11.0], b = [20.0, 11.0], c = [28.0, 4.0], d = [12.0, 4.0];
  const e = [4.0, 28.0], f = [20.0, 28.0], g = [28.0, 21.0], h = [12.0, 21.0];
  final hidden = bottom || back || left;
  if (hidden || p.big) {
    p
      ..line([...e, ...h, ...g], _soft, 1.5)
      ..line([...d, ...h], _soft, 1.5);
  }
  p.fill(
    [
      if (top) ...[...a, ...b, ...c, ...d],
      if (bottom) ...[...e, ...f, ...g, ...h],
      if (front) ...[...a, ...b, ...f, ...e],
      if (back) ...[...d, ...c, ...g, ...h],
      if (left) ...[...a, ...d, ...h, ...e],
      if (right) ...[...b, ...c, ...g, ...f],
    ],
    _blue,
    hidden ? 0.6 : 0.85,
  );
  p
    ..shape([...a, ...b, ...f, ...e], _ink, 1.8)
    ..line([...a, ...d, ...c, ...b], _ink, 1.8)
    ..line([...c, ...g, ...f], _ink, 1.8);
}

/// The plan of a box, and the corner it is looked at from.
void _corner(IconPen p, double x, double y) {
  // Towards the middle from the corner.
  final sx = x < 16 ? 1.0 : -1.0, sy = y < 16 ? 1.0 : -1.0;
  final mx = 16 + 3 * sx, my = 16 + 3 * sy;
  p
    ..fill([
      mx - 8,
      my - 8,
      mx + 8,
      my - 8,
      mx + 8,
      my + 8,
      mx - 8,
      my + 8,
    ], IconInk.left)
    ..shape([mx - 8, my - 8, mx + 8, my - 8, mx + 8, my + 8, mx - 8, my + 8])
    ..arrow(x - 2 * sx, y - 2 * sy, x + 9 * sx, y + 9 * sy, _orange);
}

/// A folded bracket.
/// A folded sheet; [k] makes it smaller, towards the top left.
void _bracket(IconPen p, [double k = 1]) {
  for (final (side, ink) in const [
    ([3.0, 19.0, 14.0, 25.0, 29.0, 17.0, 18.0, 11.0], IconInk.top),
    ([3.0, 19.0, 14.0, 25.0, 14.0, 30.0, 3.0, 24.0], IconInk.left),
    ([18.0, 11.0, 29.0, 17.0, 29.0, 8.0, 18.0, 2.0], IconInk.right),
  ]) {
    final at = [for (final v in side) v * k];
    p
      ..fill(at, ink)
      ..shape(at);
  }
}

void _plate(IconPen p) => p
  ..fill([16, 6, 30, 15, 16, 25, 2, 15], IconInk.top)
  ..shape([16, 6, 30, 15, 16, 25, 2, 15])
  ..line([2, 15, 2, 18, 16, 28, 30, 18, 30, 15]);

/// Two discs, put together by [combine].
void _two(Path q, Path Function(Path a, Path b) combine) => q.addPath(
  combine(
    Path()..addOval(.fromCircle(center: const .new(12, 12), radius: 8.5)),
    Path()..addOval(.fromCircle(center: const .new(20, 20), radius: 8.5)),
  ),
  .zero,
);

/// A box as a scanner sees it: points on its three sides.
void _dots(IconPen p) {
  final step = p.small ? 1.0 : 0.5;
  final r = p.small ? 1.7 : 1.3;
  for (var a = 0.0; a <= 1; a += step) {
    for (var b = 0.0; b <= 1; b += step) {
      p
        ..disc(6 + a * 10, 11 + a * 5 + b * 11, r, _blue)
        ..disc(16 + a * 10, 16 - a * 5 + b * 11, r, _ink)
        ..disc(16 + (a - b) * 10, 6 + (a + b) * 5, r, _soft);
    }
  }
}
