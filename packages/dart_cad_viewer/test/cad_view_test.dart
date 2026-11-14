import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CadView fits the drawing and zooms about the pointer', (
    tester,
  ) async {
    final d = CadDrawing(
      modelSpace: [
        const CadLine(
          CadEntityProps(),
          start: CadVec3(0, 0),
          end: CadVec3(100, 50),
        ),
      ],
    );
    final c = CadViewController(d);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 400,
            height: 300,
            child: CadView(controller: c),
          ),
        ),
      ),
    );
    expect(c.center, const Offset(50, 25));
    // 400 / 100 * 0.92
    expect(c.scale, closeTo(3.68, 1e-9));
    final before = c.toWorld(const Offset(100, 100));
    c.zoomAt(const Offset(100, 100), 2);
    expect(c.toWorld(const Offset(100, 100)).dx, closeTo(before.dx, 1e-9));
    expect(c.scale, closeTo(7.36, 1e-9));
  });
}
