import 'dart:convert';

import 'package:dartcad/src/dock.dart';
import 'package:dartcad/src/dock_layout.dart';
import 'package:dartcad/src/preferences.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'support.dart';

const _defaults = {
  DockSide.end: [
    ['props', 'layers'],
  ],
  DockSide.bottom: [
    ['command'],
  ],
};
const _all = {'props', 'layers', 'command'};

const _sizes = DockSizes(
  side: 260,
  bar: 60,
  rail: 22,
  minWidth: 140,
  minHeight: 44,
);

DockLayout _layout([Preferences? p]) =>
    DockLayout(defaults: _defaults, preferences: p);

/// Keeps a count, to see whether its state survives.
class _Counter extends StatefulWidget {
  const _Counter(this.name);
  final String name;
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int n = 0;
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => n++),
    child: Text('${widget.name} $n'),
  );
}

void main() {
  group('layout', () {
    DockGeometry at(DockLayout l, [Size size = const Size(1000, 700)]) =>
        DockGeometry(l, _all, size, _sizes);

    test('sides take their room from the middle', () {
      final g = at(_layout());
      expect(g.center, const Rect.fromLTRB(0, 0, 739, 639));
      expect(g.strips[DockSide.end], const Rect.fromLTWH(740, 0, 260, 700));
      expect(g.strips[DockSide.bottom], const Rect.fromLTWH(0, 640, 739, 60));
    });

    test('past an edge counts as at it', () {
      final g = at(_layout());
      DockSide? side(Offset p) => switch (g.target(p)) {
        DockAtSide(:final side) => side,
        _ => null,
      };
      expect(side(const Offset(10, 300)), DockSide.start);
      expect(side(const Offset(-40, 300)), DockSide.start);
      expect(side(const Offset(300, -40)), DockSide.top);
      expect(side(const Offset(300, 300)), isNull);
    });

    test('a small window keeps some room for the drawing', () {
      final l = _layout()..strip(DockSide.end).size = 900;
      expect(at(l, const Size(500, 400)).center.width, greaterThan(90));
    });

    test('is saved as it changes, and starts from what was saved', () {
      final p = Preferences.memory();
      final a = _layout(p);
      a.move(['layers'], const DockAtSide(DockSide.start));
      a.move(['props'], const DockFloat(Rect.fromLTWH(10, 20, 300, 200)));
      a.close('command');
      a.setCollapsed(DockSide.start, true);
      final b = _layout(p);
      expect(jsonEncode(b.toJson()), jsonEncode(a.toJson()));
      expect(b.isOpen('command'), isFalse);
      expect(b.floating.single.rect, const Rect.fromLTWH(10, 20, 300, 200));
      expect(b.strip(DockSide.start).collapsed, isTrue);
      b.reset();
      expect(jsonEncode(b.toJson()), jsonEncode(_layout().toJson()));
      expect(jsonEncode(_layout(p).toJson()), jsonEncode(b.toJson()));
    });

    test('reads what it can of a damaged layout', () {
      for (final json in <Object?>[
        null,
        3,
        'x',
        <String, Object?>{},
        {
          'end': 5,
          'floating': [
            {
              'panels': ['props'],
              'rect': [1, 2, -3, 'a'],
            },
            {'panels': 3},
            7,
          ],
          'closed': 'no',
        },
        {
          'end': {
            'size': double.nan,
            'groups': [
              {
                'panels': ['props', 'props', 4],
                'share': -1,
              },
            ],
          },
        },
      ]) {
        final l = DockLayout(defaults: _defaults, json: json);
        for (final id in _all) {
          expect(l.isOpen(id), isTrue, reason: '$id in $json');
        }
        expect(at(l).center.isEmpty, isFalse);
      }
    });

    test('a panel that is new joins those it belongs with', () {
      final l = DockLayout(
        defaults: _defaults,
        json: {
          'start': {
            'groups': [
              {
                'panels': ['props'],
              },
            ],
          },
        },
      );
      expect(l.sideOf(l.groupOf('layers')!), DockSide.start);
      expect(l.sideOf(l.groupOf('command')!), DockSide.bottom);
    });

    test('a closed panel comes back to its place', () {
      final l = _layout()..close('props');
      expect(l.front(l.groupOf('props')!, _all), 'layers');
      l.close('layers');
      expect(at(l).strips.keys, [DockSide.bottom]);
      l.show('props');
      expect(l.isShown('props', _all), isTrue);
      expect(l.isShown('layers', _all), isFalse);
      expect(l.sideOf(l.groupOf('props')!), DockSide.end);
    });

    test('tabs are put in order', () {
      final l = _layout();
      final g = l.groupOf('props')!;
      l.move(['command'], DockAsTab(g, 1));
      expect(g.panels, ['props', 'command', 'layers']);
      l.move(['props'], DockAsTab(g, 3));
      expect(g.panels, ['command', 'layers', 'props']);
      l.move(['props'], DockAsTab(g, 0));
      expect(g.panels, ['props', 'command', 'layers']);
      expect(l.strip(DockSide.bottom).groups, isEmpty);
    });

    test('the line between two panels stops at the least size', () {
      final l = _layout();
      l.move(['layers'], DockBeside(l.groupOf('props')!, after: true));
      final g = at(l);
      final s = g.splitters.singleWhere((s) => s.before != null);
      g.drag(l, s, const Offset(0, 100));
      final rects = at(l).groups;
      expect(rects[l.groupOf('props')]!.height, closeTo(449.5, 0.1));
      g.drag(l, s, const Offset(0, 5000));
      expect(at(l).groups[l.groupOf('layers')]!.height, closeTo(44, 0.1));
    });
  });

  test('preferences are read back, and written in order', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'old': true});
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final a = await Preferences.load();
    expect(a.get<bool>('old'), isTrue);
    var told = 0;
    a.addListener(() => told++);
    a
      ..set('n', 1.5)
      ..set('n', 1.5)
      ..set('i', 2)
      ..set('s', 'x')
      ..set('s', 'y')
      ..set('old', null)
      ..setEnum('side', DockSide.top)
      ..setJson('j', {
        'a': [1],
      });
    expect(told, 7);
    await a.saved;
    final b = await Preferences.load();
    expect(b.get<double>('n'), 1.5);
    expect(b.get<double>('i'), 2.0);
    expect(b.get<String>('s'), 'y');
    expect(b.get<bool>('s'), isNull);
    expect(b.get<bool>('old'), isNull);
    expect(b.getEnum('side', DockSide.values), DockSide.top);
    expect(b.getEnum('s', DockSide.values), isNull);
    expect(b.getJson('j'), {
      'a': [1],
    });
    expect(b.getJson('s'), isNull);
  });

  test('a preference tells those who listen to it alone', () {
    final p = Preferences.memory();
    var a = 0, b = 0;
    p.changesOf('a').addListener(() => a++);
    p.changesOf('b').addListener(() => b++);
    p
      ..set('a', 1)
      ..set('a', 1)
      ..set('b', 1)
      ..set('a', null)
      ..set('c', 1);
    expect((a, b), (2, 1));
  });

  test('preferences do without storage', () async {
    SharedPreferencesAsyncPlatform.instance = null;
    final p = await Preferences.load();
    p.set('a', true);
    expect(p.get<bool>('a'), isTrue);
  });

  group('area', () {
    Future<DockLayout> show(
      WidgetTester t, {
      TextDirection direction = TextDirection.ltr,
      List<DockPanel> extra = const [],
      DockLayout? layout,
    }) async {
      setWindow(t, const Size(1000, 700));
      final l = layout ?? _layout();
      await t.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: Material(
              child: DockArea(
                layout: l,
                barHeight: 80,
                panels: [
                  for (final (id, title) in [
                    ('props', 'Properties'),
                    ('layers', 'Layers'),
                    ('command', 'Command'),
                  ])
                    DockPanel(
                      id: id,
                      title: title,
                      builder: (_) => _Counter('in $id'),
                    ),
                  ...extra,
                ],
                child: const _Counter('drawing'),
              ),
            ),
          ),
        ),
      );
      return l;
    }

    Future<TestGesture> dragTo(WidgetTester t, Finder from, Offset to) async {
      final g = await t.startGesture(
        t.getCenter(from),
        kind: PointerDeviceKind.mouse,
      );
      await g.moveBy(const Offset(30, 0));
      await g.moveBy(const Offset(-5, 5));
      await g.moveTo(to);
      await t.pump();
      return g;
    }

    testWidgets('a title dragged to a free edge docks there', (t) async {
      final l = await show(t);
      await t.tap(find.text('in props 0'));
      await t.tap(find.text('drawing 0'));
      await t.pump();
      final g = await dragTo(t, find.text('Properties'), const Offset(5, 300));
      expect(find.byKey(const ValueKey('preview')), findsOneWidget);
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
      expect(l.sideOf(l.groupOf('props')!), DockSide.start);
      expect(find.byKey(const ValueKey('preview')), findsNothing);
      expect(t.getTopLeft(find.text('Properties')).dx, lessThan(300));
      // What was in both is still there.
      expect(find.text('in props 1'), findsOneWidget);
      expect(find.text('drawing 1'), findsOneWidget);
      expect(find.text('in layers 0'), findsOneWidget);
    });

    testWidgets('dropped over the drawing it floats, and moves', (t) async {
      final l = await show(t);
      var g = await dragTo(t, find.text('Layers'), const Offset(300, 300));
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
      expect(l.sideOf(l.groupOf('layers')!), isNull);
      final before = t.getTopLeft(find.text('Layers'));
      g = await dragTo(t, find.text('Layers'), const Offset(400, 100));
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
      final moved = t.getTopLeft(find.text('Layers')) - before;
      expect(moved.dx, greaterThan(60));
      expect(l.floating, hasLength(1));

      // Made larger by its corner.
      final r = l.floating.single.rect!;
      final corner = await t.startGesture(
        r.bottomRight - const Offset(3, 3),
        kind: PointerDeviceKind.mouse,
      );
      await corner.moveBy(const Offset(50, 40));
      await corner.up();
      await t.pump(const Duration(milliseconds: 400));
      expect(l.floating.single.rect!.width, closeTo(r.width + 50, 1));
      expect(l.floating.single.rect!.height, closeTo(r.height + 40, 1));

      // And back beside the other, as a tab.
      g = await dragTo(
        t,
        find.text('Layers'),
        t.getCenter(find.text('in props 0')),
      );
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
      expect(l.groupOf('layers'), l.groupOf('props'));
      expect(l.front(l.groupOf('props')!, _all), 'layers');
    });

    testWidgets('Escape leaves a dragged panel where it was', (t) async {
      final l = await show(t);
      final g = await dragTo(t, find.text('Layers'), const Offset(300, 300));
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump();
      expect(find.byKey(const ValueKey('preview')), findsNothing);
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
      expect(l.sideOf(l.groupOf('layers')!), DockSide.end);
    });

    testWidgets('an edge lights up under the pointer and while held', (
      t,
    ) async {
      final l = await show(t);
      final color = Theme.of(t.element(find.byType(DockArea)))
          .colorScheme
          .primary;
      int lit() => find
          .descendant(
            of: find.byType(DockArea),
            matching: find.byWidgetPredicate(
              (w) => switch (w) {
                AnimatedContainer(decoration: BoxDecoration(color: final c)) =>
                  c == color,
                DecoratedBox(
                  decoration: BoxDecoration(:final BorderDirectional border),
                ) =>
                  [
                    border.start,
                    border.end,
                    border.top,
                    border.bottom,
                  ].any((b) => b.style != BorderStyle.none && b.color == color),
                _ => false,
              },
            ),
          )
          .evaluate()
          .length;
      final m = await t.createGesture(kind: PointerDeviceKind.mouse);
      await m.addPointer(location: const Offset(300, 300));
      await t.pump();
      expect(lit(), 0);
      await m.moveTo(const Offset(699, 200));
      await t.pump();
      expect(lit(), 1);
      // As far as it goes, and the pointer beyond that.
      await m.down(const Offset(699, 200));
      await m.moveTo(const Offset(800, 200));
      await m.moveTo(const Offset(990, 200));
      await t.pump();
      expect(lit(), 1);
      await m.up();
      await t.pump(const Duration(milliseconds: 400));
      await m.moveTo(const Offset(300, 300));
      await t.pump();
      expect(lit(), 0);

      l.move(['layers'], const DockFloat(Rect.fromLTWH(100, 100, 300, 200)));
      await t.pump();
      expect(lit(), 0);
      for (final at in const [Offset(102, 200), Offset(398, 298)]) {
        await m.moveTo(at);
        await t.pump();
        expect(lit(), 1);
      }
      await m.moveTo(const Offset(300, 500));
      await t.pump();
      expect(lit(), 0);
      await m.removePointer();
    });

    testWidgets('edges change sizes, and a double click undoes it', (t) async {
      final l = await show(t);
      final x = 1000.0 - 300;
      Future<void> drag(Offset by) async {
        final g = await t.startGesture(
          Offset(x - 1, 200),
          kind: PointerDeviceKind.mouse,
        );
        await g.moveBy(by / 2);
        await g.moveBy(by / 2);
        await g.up();
        await t.pump(const Duration(milliseconds: 400));
      }

      await drag(const Offset(-100, 0));
      expect(l.strip(DockSide.end).size, 400);
      await t.tapAt(const Offset(599, 200));
      await t.pump(const Duration(milliseconds: 80));
      await t.tapAt(const Offset(599, 200));
      await t.pumpAndSettle();
      expect(l.strip(DockSide.end).size, isNull);
    });

    testWidgets('right to left mirrors it all', (t) async {
      final l = await show(t, direction: TextDirection.rtl);
      expect(t.getCenter(find.text('Properties')).dx, lessThan(300));
      final g = await t.startGesture(
        const Offset(301, 200),
        kind: PointerDeviceKind.mouse,
      );
      await g.moveBy(const Offset(50, 0));
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
      expect(l.strip(DockSide.end).size, 350);
      final d = await dragTo(
        t,
        find.text('Properties'),
        const Offset(995, 300),
      );
      await d.up();
      await t.pump(const Duration(milliseconds: 400));
      expect(l.sideOf(l.groupOf('props')!), DockSide.start);
      expect(t.getCenter(find.text('Properties')).dx, greaterThan(700));
    });

    testWidgets('the menu docks, floats, collapses and closes', (t) async {
      final l = await show(t);
      Future<void> choose(String on, String item) async {
        await t.tap(find.text(on), buttons: kSecondaryButton);
        await t.pumpAndSettle();
        await t.tap(find.text(item));
        await t.pumpAndSettle();
      }

      await choose('Layers', 'Dock left');
      expect(l.sideOf(l.groupOf('layers')!), DockSide.start);
      await choose('Layers', 'Collapse');
      expect(find.text('in layers 0'), findsNothing);
      await t.tap(find.text('Layers'));
      await t.pumpAndSettle();
      expect(find.text('in layers 0'), findsOneWidget);
      await choose('Layers', 'Float');
      expect(l.floating, hasLength(1));
      await choose('Layers', 'Close');
      expect(find.text('Layers'), findsNothing);
      await choose('Properties', 'Reset panel layout');
      expect(find.text('Layers'), findsOneWidget);
      expect(l.floating, isEmpty);
    });

    test('a panel can be closed until it is asked for', () {
      DockLayout make([Object? json]) => DockLayout(
        defaults: {
          DockSide.end: [
            ['props', 'blocks'],
          ],
        },
        closedAtFirst: const {'blocks'},
        json: json,
      );
      final l = make();
      expect(l.isOpen('blocks'), isFalse);
      expect(l.isOpen('props'), isTrue);
      l.show('blocks');
      expect(make(l.toJson()).isOpen('blocks'), isTrue);
      l.reset();
      expect(l.isOpen('blocks'), isFalse);
      // From before there was such a panel.
      final old = DockLayout(
        defaults: {
          DockSide.end: [
            ['props'],
          ],
        },
      );
      expect(make(old.toJson()).isOpen('blocks'), isFalse);
    });

    testWidgets('a press on a tab shows its panel at once', (t) async {
      final l = await show(t);
      final drawing = t.widget(find.text('drawing 0'));
      final command = t.widget(find.text('in command 0'));
      final press = await t.startGesture(
        t.getCenter(find.text('Layers')),
        kind: PointerDeviceKind.mouse,
      );
      await t.pump();
      expect(find.text('in layers 0'), findsOneWidget);
      expect(find.text('in props 0'), findsNothing);
      // Nothing else was built again.
      expect(t.widget(find.text('drawing 0')), same(drawing));
      expect(t.widget(find.text('in command 0')), same(command));
      await press.up();

      // Another tab right after it is no double click.
      await t.pump(const Duration(milliseconds: 80));
      await t.tap(find.text('Properties'));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('in props 0'), findsOneWidget);
      expect(l.floating, isEmpty);

      // A right-click opens the menu and leaves the tabs alone.
      await t.tap(find.text('Layers'), buttons: kSecondaryButton);
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('in props 0'), findsOneWidget);
      await t.tapAt(const Offset(300, 300));
      await t.pump(const Duration(milliseconds: 400));

      // Twice on the same tab still floats the group.
      await t.tap(find.text('Properties'));
      await t.pump(const Duration(milliseconds: 80));
      await t.tap(find.text('Properties'));
      await t.pump(const Duration(milliseconds: 400));
      expect(l.floating, hasLength(1));
    });

    testWidgets('a panel for the task at hand comes to the front', (t) async {
      var closed = false;
      final l = await show(t);
      final parts = DockPanel(
        id: 'parts',
        title: 'Parts',
        onClose: () => closed = true,
        builder: (_) => const Text('in parts'),
      );
      // Not known to the layout: nothing to show, and nothing breaks.
      await show(t, layout: l, extra: [parts]);
      await t.pump();
      expect(find.text('Parts'), findsNothing);

      final own = DockLayout(
        defaults: {
          DockSide.end: [
            ['props', 'layers', 'parts'],
          ],
          DockSide.bottom: [
            ['command'],
          ],
        },
      );
      await show(t, layout: own);
      expect(find.text('Parts'), findsNothing);
      await show(t, layout: own, extra: [parts]);
      await t.pumpAndSettle();
      expect(find.text('in parts'), findsOneWidget);
      await t.tap(find.byTooltip('Close'));
      expect(closed, isTrue);
      expect(own.isOpen('parts'), isTrue);
    });
  });
}
