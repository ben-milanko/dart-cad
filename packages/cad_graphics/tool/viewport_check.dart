// Compares layouts built with and without the plan-viewport cache:
//   fvm dart run tool/viewport_check.dart FILE...
import 'dart:io';
import 'dart:math' as math;

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

void main(List<String> files) {
  var worst = 0.0;
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    final CadDrawing d;
    try {
      d = sniffCadFormat(bytes) == CadFormat.dwg
          ? readDwg(bytes)
          : readDgn(bytes);
    } catch (_) {
      continue;
    }
    for (final l in d.layouts) {
      CadDisplayListBuilder.planViewportCache = true;
      final sw = Stopwatch()..start();
      final a = CadDisplayListBuilder(d).buildLayout(l);
      final ta = sw.elapsedMicroseconds;
      CadDisplayListBuilder.planViewportCache = false;
      sw.reset();
      final b = CadDisplayListBuilder(d).buildLayout(l);
      final tb = sw.elapsedMicroseconds;
      final (n, diff, msg) = _compare(a.primitives, b.primitives);
      worst = math.max(worst, diff);
      if (msg != null || diff > 1e-6) {
        print('${f.split('/').last} ${l.name}: $msg max diff $diff');
      }
      if (tb > 20000) {
        print(
          '${f.split('/').last} ${l.name}: $n prims cached ${ta ~/ 1000} ms direct ${tb ~/ 1000} ms',
        );
      }
    }
  }
  print('worst coordinate difference $worst');
}

(int, double, String?) _compare(List<CadPrimitive> a, List<CadPrimitive> b) {
  if (a.length != b.length) return (0, 0, 'count ${a.length} vs ${b.length}');
  var n = 0;
  var worst = 0.0;
  for (var i = 0; i < a.length; i++) {
    final p = a[i], q = b[i];
    n++;
    if (p.runtimeType != q.runtimeType ||
        p.layer != q.layer ||
        p.color != q.color) {
      return (n, worst, 'primitive $i differs: $p $q');
    }
    double rel(double x, double y) =>
        (x - y).abs() / math.max(1, math.max(x.abs(), y.abs()));
    switch ((p, q)) {
      case (CadClipGroup(), CadClipGroup()):
        final (m, d, msg) = _compare(
          (p as CadClipGroup).children,
          (q as CadClipGroup).children,
        );
        n += m;
        worst = math.max(worst, d);
        if (msg != null) return (n, worst, msg);
      case (CadStroke(), CadStroke()) || (CadSegments(), CadSegments()):
        final x = p is CadStroke ? p.points : (p as CadSegments).points;
        final y = q is CadStroke ? q.points : (q as CadSegments).points;
        if (x.length != y.length) return (n, worst, 'points differ at $i');
        for (var k = 0; k < x.length; k++) {
          worst = math.max(worst, rel(x[k], y[k]));
        }
      case (CadTextRun(), CadTextRun()):
        final s = p as CadTextRun, t = q as CadTextRun;
        if (s.text != t.text) return (n, worst, 'text differs');
        worst = math.max(worst, rel(s.x, t.x));
        worst = math.max(worst, rel(s.height, t.height));
        worst = math.max(worst, (math.sin(s.rotation - t.rotation)).abs());
      default:
        break;
    }
  }
  return (n, worst, null);
}
