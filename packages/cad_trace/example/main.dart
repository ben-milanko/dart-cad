import 'package:cad_trace/cad_trace.dart';

void main() {
  final circle = fitCircle([
    (x: 5, y: 0),
    (x: 0, y: 5),
    (x: -5, y: 0),
    (x: 0, y: -5),
  ]);
  if (circle != null) print(circle.radius);
}
