// Writes a small STEP file, a cone of 40 mm radius and 60 mm height, to try the
// app with:
//   dart run tool/write_step.dart out.step
import 'dart:io';

import 'package:cad_solid/cad_solid.dart';

void main(List<String> args) => File(
  args[0],
).writeAsStringSync(encodeStep([(name: 'cone', solid: coneSolid(40, 60))]));
