import 'package:dartcad/src/app_theme.dart';
import 'package:dartcad/src/property_grid.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Future<void> _desktop(WidgetTester t, Widget child) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  await t.pumpWidget(
    MaterialApp(
      theme: appTheme(Brightness.dark),
      home: Scaffold(body: child),
    ),
  );
  await settle(t);
}

void main() {
  testWidgets('a section folds, and stays folded for the next object', (
    t,
  ) async {
    Widget section(String value) =>
        PropertySection('Fold', [PropertyRow('Radius', Text(value))]);
    await _desktop(t, section('5'));
    expect(find.text('5'), findsOneWidget);
    await t.tap(find.text('Fold'));
    await settle(t);
    expect(find.text('5'), findsNothing);
    await _desktop(t, Center(child: section('6')));
    expect(find.text('6'), findsNothing);
    await t.tap(find.text('Fold'));
    await settle(t);
    expect(find.text('6'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a row keeps what is typed when it gets the focus', (t) async {
    await _desktop(
      t,
      PropertyRow(
        'Radius',
        Builder(
          builder: (context) => TextField(decoration: propertyField(context)),
        ),
      ),
    );
    final field = t.state(find.byType(TextField));
    await t.enterText(find.byType(TextField), '12');
    await settle(t);
    expect(t.state(find.byType(TextField)), same(field));
    expect(find.text('12'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}
