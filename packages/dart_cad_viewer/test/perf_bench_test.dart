// Timing of the interactive paths on real drawings:
//
//   PERF=/abs/a.dgn,/abs/b.dwg fvm flutter test test/perf_bench_test.dart
//
// Skipped unless PERF is set (corpus files aren't in the repo).
import 'dart:io';
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/cad_painter.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

double _ms(void Function() f, {int runs = 5}) {
  final times = <int>[];
  for (var i = 0; i < runs; i++) {
    final sw = Stopwatch()..start();
    f();
    times.add(sw.elapsedMicroseconds);
  }
  times.sort();
  return times[times.length ~/ 2] / 1000;
}

void main() {
  final files = (Platform.environment['PERF'] ?? '')
      .split(',')
      .where((f) => f.isNotEmpty)
      .toList();
  test('perf', skip: files.isEmpty ? 'set PERF=files' : null, () {
    for (final f in files) {
      final bytes = File(f).readAsBytesSync();
      final name = f.split('/').last;
      final parse = _ms(() => parseCadDrawing(bytes), runs: 3);
      final d = parseCadDrawing(bytes);
      final c = CadViewController(d);
      c.attachViewport(const Size(1600, 1000));
      final list = c.displayList;
      var prims = 0, points = 0, texts = 0;
      void count(List<CadPrimitive> ps) {
        for (final p in ps) {
          prims++;
          if (p is CadStroke) points += p.length;
          if (p is CadTextRun) texts++;
          if (p is CadClipGroup) count(p.children);
        }
      }

      count(list.primitives);
      final build = _ms(() {
        final b = CadDisplayListBuilder(d);
        if (c.space is CadLayoutSpace) {
          b.buildLayout((c.space as CadLayoutSpace).layout);
        } else {
          b.buildModel();
        }
      });
      final bounds = _ms(() => list.robustBounds());
      CadPictureRecorder.clearLayoutCache();
      final recordCold = _ms(
        () => CadPictureRecorder(
          displayList: list,
          origin: Offset.zero,
          isLayerVisible: (_) => true,
          foreground: const Color(0xFFFFFFFF),
        ).record().dispose(),
        runs: 1,
      );
      // ignore: avoid_print
      print(
        '  record cold ${recordCold.toStringAsFixed(0)} ms, ${CadPictureRecorder.cachedLayouts} layouts',
      );
      final record = _ms(
        () => CadPictureRecorder(
          displayList: list,
          origin: Offset.zero,
          isLayerVisible: (_) => true,
          foreground: const Color(0xFFFFFFFF),
        ).record().dispose(),
      );
      List<CadPrimitive> strip(List<CadPrimitive> ps) => [
        for (final p in ps)
          if (p is CadClipGroup)
            CadClipGroup(p.layer, p.clip, strip(p.children))
          else if (p is! CadTextRun)
            p,
      ];
      final noText = CadDisplayList(
        strip(list.primitives),
        layers: list.layers,
      );
      final recordNoText = _ms(
        () => CadPictureRecorder(
          displayList: noText,
          origin: Offset.zero,
          isLayerVisible: (_) => true,
          foreground: const Color(0xFFFFFFFF),
        ).record().dispose(),
      );
      // ignore: avoid_print
      print(
        '  texts $texts  record without text ${recordNoText.toStringAsFixed(0)} ms',
      );
      final pickBuild = _ms(() => CadPickIndex(list));
      final pick = CadPickIndex(list);
      final snapBuild = _ms(() => CadSnapIndex(list));
      final osnap = CadOsnap(pick);
      final b = list.bounds;
      final rnd = math.Random(1);
      final pts = [
        for (var i = 0; i < 200; i++)
          (
            b.minX + rnd.nextDouble() * b.width,
            b.minY + rnd.nextDouble() * b.height,
          ),
      ];
      final r = b.width / 160; // ~10 px on a 1600 px view of the whole
      final pickQ =
          _ms(() {
            for (final (x, y) in pts) {
              pick.pick(x, y, r / 2);
            }
          }) /
          pts.length;
      final snapQ =
          _ms(() {
            for (final (x, y) in pts) {
              osnap.find(x, y, r);
            }
          }) /
          pts.length;
      // One edit: move the first entity, which rebuilds everything.
      final first = c.entities.firstWhere(
        (e) => pick.boundsOf(e) != null,
        orElse: () => c.entities.first,
      );
      final edit = _ms(() {
        c.select([first]);
        c.transformSelection(CadTransforms.move(1, 0));
        c.undo();
      }, runs: 3);
      // ignore: avoid_print
      print(
        '$name  ${(bytes.length / 1e6).toStringAsFixed(1)} MB  '
        '${d.modelSpace.length} ents  $prims prims  $points pts\n'
        '  parse ${parse.toStringAsFixed(0)} ms  build ${build.toStringAsFixed(0)} ms  '
        'robustBounds ${bounds.toStringAsFixed(1)} ms  record ${record.toStringAsFixed(0)} ms\n'
        '  pickIndex ${pickBuild.toStringAsFixed(0)} ms  snapIndex ${snapBuild.toStringAsFixed(0)} ms  '
        'pick ${(pickQ * 1000).toStringAsFixed(0)} µs  osnap ${(snapQ * 1000).toStringAsFixed(0)} µs  '
        'edit+undo ${edit.toStringAsFixed(0)} ms',
      );
      c.dispose();
    }
  });
}
