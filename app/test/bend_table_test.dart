import 'dart:io';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dartcad/src/filter_dropdown.dart';
import 'package:dartcad/src/sheet_metal_model.dart';
import 'package:dartcad/src/sheet_metal_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _fileSelector = MethodChannel('plugins.flutter.io/file_selector');

/// A plate with a wall bent up at two edges, one with a radius of 5.
SheetMetalModel _tray() => SheetMetalModel.of(
  SheetHistory.of(
    SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      radius: 3,
      rule: const KFactorRule(0.4),
      flanges: const [
        SheetFlange(edge: 0, length: 20),
        SheetFlange(edge: 2, length: 20, radius: 5),
      ],
    ),
  ),
  units: CadUnits.millimeters,
);

Future<void> _show(WidgetTester t, SheetMetalModel m) async {
  setWindow(t, const Size(1280, 1500));
  await t.pumpWidget(
    MaterialApp(
      home: SheetMetalPage(
        model: m,
        name: 'tray',
        onOpen: (_) {},
        onPlace: (_) {},
        onDraw: (_, _) {},
      ),
    ),
  );
  await settle(t);
}

void main() {
  Future<void> tap(WidgetTester t, Finder f) async {
    await t.tap(f);
    await settle(t);
  }

  Future<void> pick(WidgetTester t, Finder dropdown, String choice) async {
    await tap(t, dropdown);
    // Its list belongs to it.
    await tap(
      t,
      find.descendant(of: dropdown, matching: find.text(choice)).last,
    );
  }

  final dialog = find.byType(Dialog);
  Finder inDialog(Finder f) => find.descendant(of: dialog, matching: f);
  Finder fields() => inDialog(find.byType(TextField));
  BendTableRule table(SheetMetalModel m) => m.part.rule as BendTableRule;

  testWidgets('the rule is chosen in the panel', (t) async {
    final m = _tray();
    await _show(t, m);
    final rules = find.byWidgetPredicate((w) => w is FilterDropdown);
    final before = m.flat.bends.first.allowance;
    await pick(t, rules.at(0), 'DIN 6935');
    expect(m.part.rule, isA<Din6935Rule>());
    expect(m.flat.bends.first.allowance, isNot(closeTo(before, 1e-3)));
    await pick(t, rules.at(0), 'K-factor');
    expect((m.part.rule as KFactorRule).k, 0.4);

    // An empty table changes nothing yet.
    await pick(t, rules.at(0), 'Bend table');
    expect(table(m).rows, isEmpty);
    expect(m.flat.bends.first.allowance, closeTo(before, 1e-9));
    expect(find.text('Bends not in the table: 2'), findsOneWidget);
    await pick(t, rules.at(1), 'DIN 6935');
    expect(table(m).otherwise, isA<Din6935Rule>());
    await pick(t, rules.at(1), 'K-factor');
    expect(table(m).otherwise, isA<KFactorRule>());
    m.undo();
    m.undo();
    m.undo();
    expect(m.part.rule, isA<KFactorRule>());
  });

  testWidgets('measured bends are typed in', (t) async {
    final m = _tray();
    m.change((p) => p.copyWith(rule: const BendTableRule([])));
    await _show(t, m);
    await tap(t, find.text('Edit bend table (0)…'));
    // The bends of the part come first, then more like the last.
    for (var i = 0; i < 3; i++) {
      await tap(t, inDialog(find.text('Add bend')));
    }
    String text(int i) =>
        (t.widget(fields().at(i)) as TextField).controller!.text;
    expect([for (var i = 0; i < 4; i++) text(i)], ['2', '3', '90', '0.44']);
    expect(text(5), '5');
    await tap(t, inDialog(find.byTooltip('Delete')).last);
    expect(fields(), findsNWidgets(8));

    // The same bend given another way, then as measured.
    await pick(
      t,
      inDialog(find.byWidgetPredicate((w) => w is FilterDropdown)).first,
      'Deduction',
    );
    final k = const KFactorRule().allowance(
      angle: math.pi / 2,
      radius: 3,
      thickness: 2,
    );
    expect(double.parse(text(3)), closeTo(10 - k, 1e-4));
    await t.enterText(fields().at(2), '200'); // no deduction for that
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(text(2), '90');
    // Not finished with Enter: OK takes it as well.
    await t.enterText(fields().at(3), '3.5');
    await tap(t, find.text('OK'));

    expect(table(m).rows, hasLength(2));
    expect(m.flat.bends.first.deduction, closeTo(3.5, 1e-9));
    expect(find.textContaining('Bends not in'), findsNothing);

    await tap(t, find.text('Edit bend table (2)…'));
    await tap(t, inDialog(find.byTooltip('Delete')).last);
    await tap(t, find.text('Cancel'));
    expect(table(m).rows, hasLength(2));
  });

  testWidgets('a table comes from a CSV file and goes to one', (t) async {
    final dir = Directory.systemTemp.createTempSync('bends');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/press.csv')
      ..writeAsStringSync('T;R;A;BD\n2;3;90;3,5\n2;5;90;4\n');
    final out = File('${dir.path}/out.csv');
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      _fileSelector,
      (call) async => call.method == 'openFile' ? [file.path] : out.path,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(_fileSelector, null));
    final m = _tray();
    m.change((p) => p.copyWith(rule: const BendTableRule([])));
    await _show(t, m);
    await tap(t, find.text('Edit bend table (0)…'));
    Future<void> import(bool Function() done) async {
      await t.tap(find.text('Import CSV…'));
      await waitUntil(t, done);
      await settle(t);
    }

    await import(() => fields().evaluate().length == 8);
    await t.tap(find.text('Export CSV…'));
    await waitUntil(t, () => out.existsSync() && out.lengthSync() > 60);
    expect(out.readAsStringSync(), contains('2,3,90,,,3.5\r\n'));

    // A file that can't be read leaves the table as it is.
    for (final (text, words) in [
      ('T;R;A;BD\n2;3;90;x\n', 'Line 2 is not a bend.'),
      ('hello', 'The first line has to name the columns'),
    ]) {
      file.writeAsStringSync(text);
      await import(() => find.textContaining(words).evaluate().isNotEmpty);
      expect(fields(), findsNWidgets(8));
    }
    await tap(t, find.text('OK'));
    expect(m.flat.bends.first.deduction, closeTo(3.5, 1e-9));
    debugDefaultTargetPlatformOverride = null;
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
