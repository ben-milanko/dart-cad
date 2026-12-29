import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: DrawingPage()));

class DrawingPage extends StatefulWidget {
  const DrawingPage({super.key});

  @override
  State<DrawingPage> createState() => _DrawingPageState();
}

class _DrawingPageState extends State<DrawingPage> {
  late final controller = CadViewController(
    CadDrawing(
      modelSpace: [
        const CadLine(
          CadEntityProps(),
          start: CadVec3(0, 0),
          end: CadVec3(120, 40),
        ),
        const CadCircle(CadEntityProps(), center: CadVec3(60, 20), radius: 25),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: CadView(controller: controller)),
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}
