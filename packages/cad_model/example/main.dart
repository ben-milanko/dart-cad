import 'package:cad_model/cad_model.dart';

void main() {
  final drawing = CadDrawing(
    modelSpace: [
      const CadLine(
        CadEntityProps(),
        start: CadVec3(0, 0),
        end: CadVec3(120, 40),
      ),
    ],
  );
  print(drawing.modelSpace.single.runtimeType);
}
