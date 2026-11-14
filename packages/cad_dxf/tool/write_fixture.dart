import 'dart:io';

import 'package:cad_dxf/cad_dxf.dart';

import '../test/fixtures.dart';

/// Writes the test fixture drawing to a DXF for checking with external
/// tools (ezdxf audit, dxf2dwg, ogrinfo).
void main(List<String> args) {
  final out = args.isEmpty ? 'fixture.dxf' : args.first;
  File(out).writeAsBytesSync(encodeDxf(richDrawing()));
  stdout.writeln('wrote $out');
}
