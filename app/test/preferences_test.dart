import 'package:cad_edit/cad_edit.dart' show CadOsnapMode;
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/l10n/app_l10n.dart';
import 'package:dartcad/src/corner_bar.dart';
import 'package:dartcad/src/dock_layout.dart';
import 'package:dartcad/src/part_widgets.dart';
import 'package:dartcad/src/preferences.dart';
import 'package:dartcad/src/solid_model.dart';
import 'package:dartcad/src/workshop_drawing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  CadViewController drawing() {
    final c = CadViewController(CadDrawing());
    addTearDown(c.dispose);
    return c;
  }

  test('drawing aids are kept, and shared by every window', () {
    final p = Preferences.memory();
    final a = drawing(), b = drawing(), later = drawing();
    final one = SharedAids(p)..controller = a;
    final two = SharedAids(p)..controller = b;
    addTearDown(one.dispose);
    addTearDown(two.dispose);
    a.toggleGrid();
    a.setOsnapMode(CadOsnapMode.defaults.first, false);
    a.darkBackground = false;
    expect(b.aids, a.aids);
    expect(b.gridOn, isFalse);
    // Back again from the other one.
    b.toggleGrid();
    expect(a.gridOn, isTrue);
    a.toggleGrid();
    expect(b.gridOn, isFalse);
    // A drawing that isn't on screen any more is let go.
    one.controller = later;
    expect(later.aids, b.aids);
    a.toggleGrid();
    expect(b.gridOn, isFalse);
  });

  test('damaged aids are as at first', () {
    expect(CadAids.fromJson(null), const CadAids());
    expect(
      CadAids.fromJson(const {
        'osnap': 3,
        'polarStep': -2,
        'osnapModes': 'x',
        'ortho': true,
        'polar': false,
      }),
      const CadAids(ortho: true, polar: false),
    );
    expect(
      CadAids.fromJson(const {'modelColor': -1, 'sheetColor': 0x1000000}),
      const CadAids(),
    );
    // Kept before there were colours: sheets are white either way.
    expect(
      CadAids.fromJson(const {'darkBackground': false}),
      const CadAids(modelColor: 0xFFFFFF),
    );
    expect(CadAids.fromJson(const {'darkBackground': true}), const CadAids());
    const chosen = CadAids(modelColor: 0x102030, sheetColor: 0xFBF6E6);
    expect(CadAids.fromJson(chosen.toJson()), chosen);
  });

  Widget app(Preferences p, Widget child) => PreferencesScope(
    preferences: p,
    child: MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      home: child,
    ),
  );

  testWidgets('a part page keeps its style and its panel', (t) async {
    setWindow(t, const Size(1200, 800));
    final p = Preferences.memory();
    Future<CadPartController> open() async {
      final view = CadPartController(SolidModel().mesh);
      addTearDown(view.dispose);
      await t.pumpWidget(
        app(
          p,
          PartScaffold(
            key: UniqueKey(),
            title: 'Part',
            view: view,
            message: null,
            onUndo: null,
            onRedo: null,
            onOpen: () {},
            onSave: () {},
            menu: const [],
            panel: const Text('numbers'),
          ),
        ),
      );
      await settle(t);
      return view;
    }

    (await open()).style = CadViewStyle.xRay;
    await t.tap(find.byTooltip('Close'));
    await settle(t);
    expect(find.text('numbers'), findsNothing);
    expect((await open()).style, CadViewStyle.xRay);
    expect(find.text('numbers'), findsNothing);
    await t.tap(find.byTooltip('Panels'));
    await settle(t);
    await t.tap(find.text('Properties'));
    await settle(t);
    expect(find.text('numbers'), findsOneWidget);
    expect(DockLayout(defaults: const {}, preferences: p).floating, isEmpty);
  });

  testWidgets('a workshop drawing starts from the last one', (t) async {
    setWindow(t, const Size(900, 1000));
    final p = Preferences.memory();
    late BuildContext context;
    await t.pumpWidget(
      app(
        p,
        Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final first = askWorkshopDrawing(context, name: 'A');
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'Material'), 'Zinc');
    await t.tap(find.text('Section view'));
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    final chosen = (await first)!;
    expect(chosen.block.material, 'Zinc');

    final second = askWorkshopDrawing(context, name: 'B');
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    final again = (await second)!;
    expect(again.block.material, 'Zinc');
    expect(again.block.title, 'B');
    expect(again.section, chosen.section);
    expect(again.section, isNot(const WorkshopOptions().section));
  });

  testWidgets('a bar over the drawing goes to the corner it is dragged to', (
    t,
  ) async {
    setWindow(t, const Size(800, 600));
    final p = Preferences.memory();
    await t.pumpWidget(
      app(
        p,
        const CornerBar(
          preferenceKey: 'bar',
          child: SizedBox(width: 100, height: 20, child: Text('bar')),
        ),
      ),
    );
    expect(t.getTopLeft(find.text('bar')).dx, lessThan(40));
    await t.drag(find.byIcon(Icons.drag_indicator), const Offset(600, 400));
    await t.pump();
    expect(t.getTopLeft(find.text('bar')), const Offset(692, 572));
    expect(p.get<String>('bar'), 'bottomEnd');
    await t.drag(find.byIcon(Icons.drag_indicator), const Offset(-250, 60));
    await t.pump();
    expect(p.get<String>('bar'), 'bottomCenter');
  });
}
