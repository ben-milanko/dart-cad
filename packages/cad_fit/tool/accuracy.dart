import 'dart:math' as math;

import 'package:cad_fit/cad_fit.dart';
import 'package:cad_solid/cad_solid.dart';

import '../test/scanner.dart';

/// Scans known parts by computer, fits parts to the scans, and prints how
/// near they come. Says nothing about real scanners, which are off in ways
/// of their own.
void main(List<String> arguments) {
  final parts = {'bracket': bracket(), 'tray': tray(), 'offset': offset()};
  final only = arguments.firstOrNull;
  parts.forEach((name, part) {
    for (final (how, scan) in [
      ('all round', () => scanOf(part, noise: 0.05)),
      ('surface', () => scanOf(part, noise: 0.03, mesh: true)),
      ('gaps', () => scanOf(part, from: allRound, gaps: 12, strays: 0.01)),
      ('noisy', () => scanOf(part, noise: 0.15, from: allRound)),
      ('from above', () => scanOf(part, from: fromAbove)),
    ]) {
      if (only != null && !'$name $how'.contains(only)) continue;
      final made = scan();
      final w = Stopwatch()..start();
      print('$name, $how: ${made.pointCount} points');
      try {
        show(
          fitSheetMetal(
            made,
            SheetFitOptions(
              roundTo: arguments.length > 1 ? double.parse(arguments[1]) : 0,
            ),
          ),
        );
      } on SheetFitException catch (e, at) {
        print("  $e ${at.toString().split("\n").first}");
      }
      print('  ${w.elapsedMilliseconds} ms');
    }
  });
}

String _n(double v) => v.toStringAsFixed(2);

void show(SheetFit f) {
  String loop(Loop l) => l.length == 2 && l.every((v) => v.bulge == 1)
      ? 'circle ${_n((l[0].x - l[1].x).abs())} at '
            '${_n((l[0].x + l[1].x) / 2)},${_n((l[0].y + l[1].y) / 2)}'
      : [
          for (final v in l)
            '${_n(v.x)},${_n(v.y)}${v.bulge == 0 ? '' : ' (${_n(v.bulge)})'}',
        ].join('  ');
  print(
    '  t ${_n(f.part.thickness)} (${f.thickness?.toStringAsFixed(3)}), '
    'side ${f.sideKnown}, left out ${f.leftOut}, gaps ${f.gaps}, '
    'edges ${(f.edgesSeen * 100).round()} %, off ${_n(f.deviation.within(0.5))}'
    ' / ${_n(f.deviation.within(0.95))}, beyond ${_n(f.deviation.beyond * 100)} %',
  );
  for (final b in f.bends) {
    print(
      '  bend ${_n(b.measuredAngle * 180 / math.pi)} r '
      '${_n(b.measuredRadius)} -> ${_n(b.radius)}, ${_n(b.length)} long',
    );
  }
  print('  base ${loop(f.part.outline)}');
  for (final h in f.part.holes) {
    print('    hole ${loop(h)}');
  }
  void flange(SheetFlange g, String indent) {
    print(
      '${indent}flange on ${g.edge}, ${_n(g.angle * 180 / math.pi)} deg, '
      '${g.down ? 'down' : 'up'}, long ${_n(g.length)}, insets '
      '${_n(g.startInset)} ${_n(g.endInset)}',
    );
    if (g.outline case final o?) print('$indent  ${loop(o)}');
    for (final h in g.holes) {
      print('$indent  hole ${loop(h)}');
    }
    for (final c in g.flanges) {
      flange(c, '$indent  ');
    }
  }

  for (final g in f.part.flanges) {
    flange(g, '  ');
  }
}
