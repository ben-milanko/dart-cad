// Draws model space in 3D and says how long that takes.
//
//   dart run tool/scene.dart in.dwg out.ppm [style] [yaw] [pitch] [w] [h]
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

void main(List<String> args) {
  final bytes = File(args[0]).readAsBytesSync();
  final style = CadViewStyle.values.byName(
    args.length > 2 ? args[2] : 'shadedWithEdges',
  );
  double number(int i, double or) =>
      args.length > i ? double.parse(args[i]) : or;
  final yaw = number(3, -60) * math.pi / 180;
  final pitch = number(4, 30) * math.pi / 180;
  final w = number(5, 1600).round(), h = number(6, 1000).round();

  final clock = Stopwatch()..start();
  void lap(String what) {
    stderr.writeln('$what: ${clock.elapsedMicroseconds / 1000} ms');
    clock.reset();
  }

  final drawing = switch (args[0].split('.').last.toLowerCase()) {
    'dgn' => readDgn(bytes),
    'dxf' => readDxf(bytes),
    _ => readDwg(bytes),
  };
  lap('read');
  final scene = CadScene.of(drawing);
  lap('scene');
  stderr.writeln(
    '${scene.items.length} items, ${scene.faceCount} faces, '
    '${scene.lineCount} lines, ${scene.texts.length} texts',
  );
  final box = scene.box(
    (i) => drawing.layer(i.primitive.layer)?.visible ?? true,
  );
  if (box == null) return;
  final cy = math.cos(yaw), sy = math.sin(yaw);
  final cp = math.cos(pitch), sp = math.sin(pitch);
  final turn = CadMatrix(
    -sy,
    cy,
    0,
    0, //
    sp * cy,
    sp * sy,
    -cp,
    0,
    cp * cy,
    cp * sy,
    sp,
    0,
  );
  final mid = (box.$1 + box.$2) * 0.5, half = (box.$2 - box.$1) * 0.5;
  double reach(double a, double b, double c) =>
      a.abs() * half.x + b.abs() * half.y + c.abs() * half.z + 1e-9;
  final scale =
      0.45 *
      math.min(
        w / reach(turn.a, turn.b, turn.c),
        h / reach(turn.d, turn.e, turn.f),
      );
  final view =
      CadMatrix.translation(w / 2, h / 2) *
      CadMatrix.scale(scale, scale, scale) *
      turn *
      CadMatrix.translation(-mid.x, -mid.y, -mid.z);
  final renderer = CadSceneRenderer(scene);
  final times = <double>[];
  late CadSceneImage image;
  for (var i = 0; i < 30; i++) {
    clock.reset();
    image = renderer.render(
      view,
      w,
      h,
      style: style,
      colors: const CadSceneColors(background: 0x1E2430),
    );
    times.add(clock.elapsedMicroseconds / 1000);
  }
  times.sort();
  stderr.writeln('$w x $h: ${times[15]} ms a picture');
  final rgb = BytesBuilder()..add('P6 $w $h 255\n'.codeUnits);
  for (var i = 0; i < image.pixels.length; i += 4) {
    final clear = image.pixels[i + 3] == 0;
    rgb.add(clear ? const [0x1E, 0x24, 0x30] : image.pixels.sublist(i, i + 3));
  }
  File(args[1]).writeAsBytesSync(rgb.takeBytes());
}
