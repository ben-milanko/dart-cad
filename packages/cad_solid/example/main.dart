import 'package:cad_solid/cad_solid.dart';

void main() {
  final plate = boxSolid(120, 80, 2);
  final step = encodeStep([(name: 'Plate', solid: plate)]);
  print(step.split('\n').first);
}
