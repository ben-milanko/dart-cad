import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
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
  final session = CadEditSession(drawing);
  final model = session.entitiesOf(null);
  session.transform(
    model,
    model.toList(),
    CadMatrix.translation(0, 80),
    copy: true,
  );
  print(model.length);
  session.undo();
  print(model.length);
}
