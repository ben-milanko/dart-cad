# cad_edit

Group changes to a drawing into undoable steps. Use the same session for command handling and preview, and keep the drawing alive for the lifetime of the session.

Part of [DartCAD](https://dart-cad.com/developers). Requires Dart 3.14 or later. Runs on the Dart VM and the web without Flutter.

## Install

```sh
dart pub add cad_edit cad_graphics cad_model
```

## Example

See the [full example](example/main.dart).

```dart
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
```

[Package guide](https://dart-cad.com/developers#packages) · [Support](https://dart-cad.com/support) · [Apache-2.0](LICENSE)
