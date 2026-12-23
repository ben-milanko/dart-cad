// How near traced sizes come to the true ones, on photos made by computer:
//
//   dart run tool/accuracy.dart [width in pixels]
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:cad_trace/cad_trace.dart';

import '../test/support/scene.dart';

Future<void> main(List<String> args) async {
  final width = args.isEmpty ? 4000 : int.parse(args.first);
  final height = width * 3 ~/ 4;
  const deg = math.pi / 180;
  final cases = <String, (Scene, double?, double)>{};
  for (final (kind, t, plate) in [
    for (final t in [0.0, 1.5, 3.0, 6.0])
      ('', t, Plate(bracket(105, 150, 12 * deg), t)),
    for (final (name, gloss, shadow) in [
      (' shadow', 0.0, 0.3),
      (' deep shadow', 0.0, 0.6),
      (' shiny', 0.4, 0.0),
      (' shiny and shadow', 0.4, 0.3),
    ])
      (
        name,
        2.0,
        Plate(bracket(105, 150, 12 * deg), 2, gloss: gloss, shadow: shadow),
      ),
  ]) {
    void add(String name, Scene s, {double? focal = 26}) =>
        cases['${t}mm$kind $name'] = (s, focal, t);
    add(
      'above',
      Scene(plate: plate, width: width, height: height, turn: 90 * deg),
    );
    add(
      'tilted',
      Scene(
        plate: plate,
        width: width,
        height: height,
        turn: 90 * deg,
        at: (180, 40, 380),
        lookAt: (108, 140),
      ),
    );
    add(
      'bent lens, no focal length',
      Scene(
        plate: plate,
        width: width,
        height: height,
        turn: 90 * deg,
        at: (130, 100, 400),
        bend: -0.06,
      ),
      focal: null,
    );
  }
  final results = await Future.wait([
    for (final MapEntry(key: name, value: (scene, focal, thickness))
        in cases.entries)
      Isolate.run(() => _report(name, scene, focal, thickness)),
  ]);
  results.forEach(stdout.write);
}

String _report(String name, Scene scene, double? focal, double thickness) {
  final out = StringBuffer();
  final photo = scene.take();
  final clock = Stopwatch()..start();
  final flat = flattenPhoto(photo, focal35: focal);
  final trace = traceParts(flat, TraceOptions(thickness: thickness));
  clock.stop();
  out.writeln(
    '$name: markers ${flat.camera.markersUsed} '
    '±${flat.camera.error.toStringAsFixed(3)} mm, '
    '${flat.perMm.toStringAsFixed(1)} px/mm, '
    '${clock.elapsedMilliseconds} ms, threshold '
    '${trace.threshold.toStringAsFixed(2)}',
  );
  for (final p in trace.parts) {
    for (final o in p.shape.outlines) {
      final c = o.circle;
      out.writeln(
        '  ${o.isHole ? 'hole' : 'outside'} '
        '±${o.error.toStringAsFixed(3)}: '
        '${c != null ? 'Ø${(c.radius * 2).toStringAsFixed(3)} at '
                  '${c.center.x.toStringAsFixed(2)}, '
                  '${c.center.y.toStringAsFixed(2)}' : [for (final v in o.vertices) '${v.x.toStringAsFixed(2)},${v.y.toStringAsFixed(2)}'
                    '${v.bulge == 0 ? '' : '(${v.bulge.toStringAsFixed(2)})'}'].join(' ')}',
      );
    }
  }
  return out.toString();
}
