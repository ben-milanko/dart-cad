import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';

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
  final pdf = exportCadPdf(drawing);
  print('${pdf.pages.length} pages, ${pdf.bytes.length} bytes');
}
