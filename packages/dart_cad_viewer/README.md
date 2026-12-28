# dart_cad_viewer

Display a drawing with pan, zoom and selection. For file input, await `openCadDrawing(bytes)` before creating the controller. Dispose the controller with its widget. Use `editable: false` for a read-only view.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later, and Flutter 3.50 or later.

## Install

```sh
flutter pub add dart_cad_viewer cad_model material_ui
```

## Example

See the [full example](example/main.dart).

```dart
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
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
