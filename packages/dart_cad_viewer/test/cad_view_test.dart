import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CadView builds', (tester) async {
    await tester.pumpWidget(const CadView(drawing: CadDrawing()));
    expect(find.byType(CadView), findsOneWidget);
  });
}
