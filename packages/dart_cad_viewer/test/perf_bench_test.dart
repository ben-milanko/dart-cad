// Timing of the interactive paths on real drawings:
//
//   PERF=/abs/a.dgn,/abs/b.dwg fvm flutter test test/perf_bench_test.dart
//
// and on made-up drawings of many short lines (large selections, and
// picking when one object is far from the rest):
//
//   PERF_LINES=40000,100000 fvm flutter test test/perf_bench_test.dart
//
// Each is skipped unless its variable is set (corpus files aren't in the
// repo).
import 'dart:io';
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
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

/// [n] short lines in a square, plus one far away when [outlier].
CadDrawing _lines(int n, {bool outlier = false}) {
  const props = CadEntityProps();
  final w = math.sqrt(n).ceil();
  return CadDrawing(layers: {'0': const CadLayer('0')})
    ..modelSpace.addAll([
      for (var i = 0; i < n; i++)
        CadLine(
          props,
          start: CadVec3((i % w) * 10.0, (i ~/ w) * 10.0),
          end: CadVec3((i % w) * 10.0 + 8, (i ~/ w) * 10.0 + 5),
        ),
      if (outlier)
        const CadLine(
          props,
          start: CadVec3(1e8, 1e8),
          end: CadVec3(1e8 + 1, 1e8),
        ),
    ]);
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
      final c = CadViewController(d)..attachViewport(const Size(1600, 1000));
      for (final space in c.spaces) {
        c.space = space;
        if (c.entities.isEmpty) {
          // ignore: avoid_print
          print('$name [$space]  parse ${parse.toStringAsFixed(0)} ms, empty');
          continue;
        }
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
          '$name [$space]  ${(bytes.length / 1e6).toStringAsFixed(1)} MB  '
          '${c.entities.length} ents  $prims prims  $points pts\n'
          '  parse ${parse.toStringAsFixed(0)} ms  build ${build.toStringAsFixed(0)} ms  '
          'robustBounds ${bounds.toStringAsFixed(1)} ms  record ${record.toStringAsFixed(0)} ms\n'
          '  pickIndex ${pickBuild.toStringAsFixed(0)} ms  snapIndex ${snapBuild.toStringAsFixed(0)} ms  '
          'pick ${(pickQ * 1000).toStringAsFixed(0)} µs  osnap ${(snapQ * 1000).toStringAsFixed(0)} µs  '
          'edit+undo ${edit.toStringAsFixed(0)} ms',
        );
      }
      c.dispose();
    }
  });

  final sizes = [
    for (final n in (Platform.environment['PERF_LINES'] ?? '').split(','))
      ?int.tryParse(n),
  ];
  test('large selections', skip: sizes.isEmpty ? 'set PERF_LINES=n' : null, () {
    for (final n in sizes) {
      final c = CadViewController(_lines(n))
        ..attachViewport(const Size(1600, 1000));
      c.pickIndex;
      final out = StringBuffer('$n lines');
      void t(String name, void Function() f) {
        out.write('\n  $name ${_ms(f, runs: 1).toStringAsFixed(1)} ms');
      }

      final move = CadTransforms.move(1, 0);
      t('select all', c.selectAll);
      t('move all', () => c.transformSelection(move));
      t('undo', c.undo);
      c.selectAll();
      t('erase all', c.eraseSelection);
      t('undo', c.undo);
      c.select([for (var i = 0; i < c.entities.length; i += 2) c.entities[i]]);
      t('move every second', () => c.transformSelection(move));
      t('undo', c.undo);
      c.select([for (var i = 0; i < c.entities.length; i += 2) c.entities[i]]);
      t('erase every second', c.eraseSelection);
      t('undo', c.undo);
      // Everything after an edit, down to the index the next hover needs.
      c.select([c.entities.first]);
      final one = _ms(() {
        c.transformSelection(move);
        c.pickIndex;
      }, runs: 15);
      out.write('\n  move one ${one.toStringAsFixed(1)} ms');
      c.dispose();

      for (final outlier in [false, true]) {
        final list = CadDisplayListBuilder(_lines(n, outlier: outlier))
            .buildModel();
        final build = _ms(() => CadPickIndex(list));
        final snapBuild = _ms(() => CadSnapIndex(list));
        final pick = CadPickIndex(list);
        final snaps = CadSnapIndex(list);
        final osnap = CadOsnap(pick);
        double each(void Function(double x, double y) f) =>
            _ms(() {
              for (var i = 0; i < 20; i++) {
                f(1000.0 + i * 13, 1000);
              }
            }) *
            1000 /
            20;
        out.write(
          '\n  ${outlier ? 'one far away' : 'none far away'}: '
          'pickIndex ${build.toStringAsFixed(0)} ms  '
          'snapIndex ${snapBuild.toStringAsFixed(0)} ms  '
          'pick ${each((x, y) => pick.pick(x, y, 2)).toStringAsFixed(1)} µs  '
          'osnap ${each((x, y) => osnap.find(x, y, 2)).toStringAsFixed(1)} µs  '
          'vertex snap '
          '${each((x, y) => snaps.nearest(x, y, 2)).toStringAsFixed(1)} µs',
        );
      }
      // ignore: avoid_print
      print(out);
    }
  });
}
