import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/l10n/app_l10n.dart';
import 'package:dartcad/src/filter_dropdown.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _layers = [
  '0',
  'Defpoints',
  'ISO_DIMENSIONS',
  'ISO_SOURCE_AXES',
  'ISO_SOURCE_PLANES',
  'WORKING_EDGES_AND_CONSTRUCTION_GEOMETRY',
];

/// A narrow dropdown at [align], and what it was last set to.
Future<ValueNotifier<String?>> _pump(
  WidgetTester t, {
  AlignmentGeometry align = Alignment.topRight,
  String? value = 'Defpoints',
  bool enabled = true,
  bool Function(String)? onText,
  InputDecoration? decoration,
}) async {
  final picked = ValueNotifier<String?>(value);
  addTearDown(picked.dispose);
  await t.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      theme: CadDensity.desktop.applyTo(ThemeData()),
      home: Scaffold(
        body: Align(
          alignment: align,
          child: SizedBox(
            width: 110,
            child: ValueListenableBuilder(
              valueListenable: picked,
              builder: (context, v, _) => FilterDropdown<String>(
                value: v,
                hint: 'Varies',
                decoration: decoration,
                choices: [for (final n in _layers) DropdownChoice(n, n)],
                onChanged: enabled ? (v) => picked.value = v : null,
                onText: onText,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return picked;
}

Finder get _drop => find.byType(FilterDropdown<String>);
Finder get _list => find.byType(ListView);

Future<void> _key(WidgetTester t, LogicalKeyboardKey k) async {
  await t.sendKeyEvent(k);
  await t.pump();
}

Future<void> _open(WidgetTester t) async {
  await t.tap(_drop);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('typing filters and Enter picks', (t) async {
    final v = await _pump(t);
    await _open(t);
    expect(
      find.descendant(of: _list, matching: find.byType(Text)),
      findsNWidgets(_layers.length),
    );
    // Every word, in any order and case.
    await t.enterText(find.byType(TextField), 'planes iso');
    await t.pump();
    expect(
      find.descendant(of: _list, matching: find.byType(Text)),
      findsOneWidget,
    );
    await _key(t, LogicalKeyboardKey.enter);
    expect(v.value, 'ISO_SOURCE_PLANES');
    await t.pumpAndSettle();
    expect(_list, findsNothing);
  });

  testWidgets('arrows move from the value in use', (t) async {
    final v = await _pump(t);
    await _open(t);
    await _key(t, LogicalKeyboardKey.arrowDown);
    await _key(t, LogicalKeyboardKey.arrowDown);
    await _key(t, LogicalKeyboardKey.arrowUp);
    await _key(t, LogicalKeyboardKey.enter);
    expect(v.value, 'ISO_DIMENSIONS');
    await _open(t);
    await _key(t, LogicalKeyboardKey.pageDown);
    await _key(t, LogicalKeyboardKey.enter);
    expect(v.value, _layers.last);
    await _open(t);
    await _key(t, LogicalKeyboardKey.pageUp);
    await _key(t, LogicalKeyboardKey.enter);
    expect(v.value, '0');
  });

  testWidgets('a name that starts with the text is marked first', (t) async {
    final v = await _pump(t);
    await _open(t);
    await t.enterText(find.byType(TextField), 'w');
    await t.pump();
    await _key(t, LogicalKeyboardKey.enter);
    expect(v.value, _layers.last);
    // Not ISO_DIMENSIONS, which only has it inside a word.
    await _open(t);
    await t.enterText(find.byType(TextField), 'so');
    await t.pump();
    await _key(t, LogicalKeyboardKey.enter);
    expect(v.value, 'ISO_SOURCE_AXES');
  });

  testWidgets('Escape and a click elsewhere change nothing', (t) async {
    final v = await _pump(t);
    await _open(t);
    await t.enterText(find.byType(TextField), 'iso');
    await t.pump();
    await _key(t, LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(_list, findsNothing);
    await _open(t);
    await t.tapAt(const Offset(20, 500));
    await t.pumpAndSettle();
    expect(_list, findsNothing);
    expect(v.value, 'Defpoints');
  });

  testWidgets('nothing found', (t) async {
    final v = await _pump(t);
    await _open(t);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pump();
    expect(find.text('No matches'), findsOneWidget);
    await _key(t, LogicalKeyboardKey.arrowDown);
    await _key(t, LogicalKeyboardKey.enter);
    expect(v.value, 'Defpoints');
  });

  testWidgets('from the keyboard alone', (t) async {
    final v = await _pump(t);
    await _key(t, LogicalKeyboardKey.tab);
    await t.sendKeyEvent(LogicalKeyboardKey.keyW, character: 'w');
    await t.pumpAndSettle();
    expect(_list, findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, 'w');
    await _key(t, LogicalKeyboardKey.enter);
    expect(v.value, _layers.last);
    await t.pumpAndSettle();
    // The keyboard is back on the dropdown.
    await _key(t, LogicalKeyboardKey.arrowDown);
    await t.pumpAndSettle();
    expect(_list, findsOneWidget);
  });

  testWidgets('the list fits its longest name and the window', (t) async {
    for (final align in [Alignment.topRight, Alignment.bottomLeft]) {
      await _pump(t, align: align);
      await _open(t);
      final list = t.getRect(_list), window = Offset.zero & t.view.physicalSize;
      expect(list.width, greaterThan(200));
      expect(list.left, greaterThanOrEqualTo(0));
      expect(list.right, lessThanOrEqualTo(window.width));
      expect(list.bottom, lessThanOrEqualTo(window.height));
      final long = t.renderObject<RenderParagraph>(find.text(_layers.last));
      expect(long.didExceedMaxLines, isFalse);
      expect(
        long.size.width,
        greaterThanOrEqualTo(long.getMaxIntrinsicWidth(double.infinity)),
      );
      await _key(t, LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
    }
  });

  testWidgets('text beyond the choices', (t) async {
    final typed = <String>[];
    final v = await _pump(
      t,
      value: null,
      onText: (s) {
        typed.add(s);
        return s != 'bad';
      },
    );
    expect(find.text('Varies'), findsOneWidget);
    await _open(t);
    await t.enterText(find.byType(TextField), 'bad');
    await _key(t, LogicalKeyboardKey.enter);
    expect(
      _list.evaluate().length + find.text('No matches').evaluate().length,
      1,
      reason: 'still open',
    );
    await t.enterText(find.byType(TextField), 'iso');
    await _key(t, LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(typed, ['bad', 'iso']);
    expect(v.value, isNull);
    // One of the choices by its whole name, or by the arrows.
    await _open(t);
    await t.enterText(find.byType(TextField), 'defpoints');
    await _key(t, LogicalKeyboardKey.enter);
    expect(v.value, 'Defpoints');
    await _open(t);
    await t.enterText(find.byType(TextField), 'iso');
    await t.pump();
    await _key(t, LogicalKeyboardKey.arrowDown);
    await _key(t, LogicalKeyboardKey.enter);
    expect(v.value, 'ISO_SOURCE_AXES');
    expect(typed, hasLength(2));
  });

  testWidgets('disabled, and in a box', (t) async {
    final v = await _pump(
      t,
      enabled: false,
      decoration: const InputDecoration(labelText: 'Layer'),
    );
    expect(find.text('Layer'), findsOneWidget);
    await _open(t);
    expect(_list, findsNothing);
    expect(v.value, 'Defpoints');
  });
}
