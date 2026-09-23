import 'package:dartcad/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('starts on the open prompt', (tester) async {
    await tester.pumpWidget(const DartCadApp());
    expect(find.text('Open or drop a DWG drawing'), findsOneWidget);
  });
}
