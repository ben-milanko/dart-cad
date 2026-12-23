// Arranging the ribbon: the changes, how they are saved, and the dialog.
import 'dart:convert';

import 'package:dartcad/l10n/app_localizations_en.dart';
import 'package:dartcad/src/ribbon.dart';
import 'package:dartcad/src/ribbon_choices.dart';
import 'package:dartcad/src/ribbon_layout.dart';
import 'package:dartcad/src/tools.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'support.dart';

RibbonPlace _at(int tab, [int? group, int? item]) =>
    (tab: tab, group: group, item: item);

List<String> _commands(RibbonGroup g) => [for (final i in g.items) i.command];

Map<String, dynamic> _saved(RibbonChoices c) =>
    jsonDecode(jsonEncode(RibbonChoices.encode(c.tabs)))
        as Map<String, dynamic>;

final _desktop = TargetPlatformVariant.only(TargetPlatform.windows);

Finder _inRibbon(Finder f) =>
    find.descendant(of: find.byType(Ribbon), matching: f);
Finder _inDialog(Finder f) =>
    find.descendant(of: find.byType(Dialog), matching: f);

void main() {
  test('tabs, groups and buttons move', () {
    final c = RibbonChoices();
    final draw = _commands(c.tabs[0].groups[0]);
    // Within a group, both ways.
    expect(c.step(_at(0, 0, 0), 1), _at(0, 0, 1));
    expect(_commands(c.tabs[0].groups[0]).take(2), ['PLINE', 'LINE']);
    expect(c.step(_at(0, 0, 1), -1), _at(0, 0, 0));
    expect(_commands(c.tabs[0].groups[0]), draw);
    expect(c.canStep(_at(0, 0, 0), -1), isFalse);
    // Into the next group and back.
    final last = draw.length - 1;
    expect(c.step(_at(0, 0, last), 1), _at(0, 1, 0));
    expect(_commands(c.tabs[0].groups[1]).first, 'DONUT');
    expect(c.step(_at(0, 1, 0), -1), _at(0, 0, last));
    expect(_commands(c.tabs[0].groups[0]), draw);
    // A group into the next tab, and a tab past another.
    final end = c.tabs[0].groups.length - 1;
    expect(c.step(_at(0, end), 1), _at(1, 0));
    expect(c.tabs[1].groups.first.id, 'home.clipboard');
    expect(c.step(_at(1), -1), _at(0));
    expect(c.tabs.first.id, 'insert');
    // The standard ribbon is untouched.
    expect(ribbonTabs.first.id, 'home');
    expect(_commands(ribbonTabs[0].groups[0]), draw);
  });

  test('dropped before its own kind, or at the end of what holds it', () {
    final c = RibbonChoices();
    expect(c.drop(_at(0, 0, 0), _at(0, 0, 3)), _at(0, 0, 2));
    expect(_commands(c.tabs[0].groups[0]).take(4), [
      'PLINE',
      'CIRCLE',
      'LINE',
      'ARC',
    ]);
    expect(c.drop(_at(0, 0, 3), _at(0, 0, 0)), _at(0, 0, 0));
    expect(_commands(c.tabs[0].groups[0]).first, 'ARC');
    final n = c.tabs[0].groups[0].items.length;
    expect(c.drop(_at(0, 0, 0), _at(0, 0)), _at(0, 0, n - 1));
    final to = c.drop(_at(0, 0, n - 1), _at(1, 0));
    expect(c.itemAt(to)!.command, 'ARC');
    expect(c.drop(_at(0, 0), _at(1)), _at(1, c.tabs[1].groups.length - 1));
    expect(c.drop(_at(0), _at(2)), _at(1));
    expect(c.canDrop(_at(0), _at(1, 0)), isFalse);
    expect(c.canDrop(_at(0, 0), _at(1, 0, 0)), isFalse);
    expect(c.canDrop(_at(0, 0, 0), _at(1)), isFalse);
  });

  test('one tab always shows', () {
    final c = RibbonChoices();
    for (var i = 0; i < c.tabs.length; i++) {
      c.remove(_at(i));
    }
    expect(c.tabs, hasLength(ribbonTabs.length));
    expect(
      c.tabs.where((t) => !t.hidden && t.context == .always),
      hasLength(1),
    );
  });

  test('what is saved comes back', () {
    final l = AppLocalizationsEn();
    final c = RibbonChoices();
    final own = c.addTab('Mine', after: 0);
    final group = c.addGroup('Often', own);
    c.addTool('LINE', group);
    final at = c.addTool('SMFLANGE', group)!;
    expect(c.addTool('LINE', group), _at(1, 0, 0));
    c
      ..setLarge(at, true)
      ..rename(_at(0), 'Start')
      ..setHidden(2, true);
    final back = RibbonChoices.decode(_saved(c))!;
    expect(RibbonChoices.encode(back), RibbonChoices.encode(c.tabs));
    expect(back[0].labelIn(l), 'Start');
    expect(back[1].groups.single.labelIn(l), 'Often');
    expect(back[1].groups.single.items.last.large, isTrue);
    expect(back[2].hidden, isTrue);
    expect(back[3].labelIn(l), 'Annotate');
  });

  test('tools and tabs added since turn up, removed ones stay away', () {
    final c = RibbonChoices()..remove(_at(0, 0, 1));
    final json = _saved(c);
    (json['known'] as List).removeWhere((n) => n == 'ARC' || n == 'RAY');
    for (final t in json['tabs'] as List) {
      for (final g in (t as Map)['groups'] as List) {
        ((g as Map)['items'] as List).removeWhere(
          (i) => (i as Map)['tool'] == 'ARC',
        );
        for (final i in g['items'] as List) {
          ((i as Map)['more'] as List?)?.remove('RAY');
        }
      }
    }
    (json['tabs'] as List).removeWhere((t) => (t as Map)['id'] == 'view');
    final back = RibbonChoices.decode(json)!;
    final draw = _commands(back[0].groups[0]);
    expect(draw, containsAll(['ARC', 'RAY']));
    expect(draw, isNot(contains('PLINE')));
    expect([for (final t in back) t.id], [for (final t in ribbonTabs) t.id]);
  });

  test('what makes no sense is left out', () {
    expect(RibbonChoices.decode(null), isNull);
    expect(RibbonChoices.decode({'tabs': 3}), isNull);
    expect(
      RibbonChoices.decode({
        'known': [...tools.keys],
        'tabs': [
          3,
          {'id': 'gone', 'groups': <Object>[]},
          {
            'id': 'home',
            'name': 7,
            'groups': [
              null,
              {'id': 'home.draw', 'items': 'x'},
              {
                'id': 'home.modify',
                'items': [
                  4,
                  {'tool': 'NOSUCH'},
                  {
                    'tool': 'NOSUCH',
                    'more': ['MOVE', 5],
                  },
                ],
              },
              {'id': 'home.modify', 'items': <Object>[]},
            ],
          },
        ],
      })!.firstWhere((t) => t.id == 'home').groups.map(_commands),
      [
        ['MOVE'],
      ],
    );
  });

  testWidgets('arranged in the dialog, and kept', (t) async {
    final prefs = InMemorySharedPreferencesAsync.empty();
    SharedPreferencesAsyncPlatform.instance = prefs;
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    await newDrawing(t);
    await t.tap(find.byTooltip('Customize the ribbon'));
    await settle(t);
    await t.tap(find.byTooltip('New tab'));
    await settle(t);
    // Found by name or by command.
    await t.enterText(_inDialog(find.byType(TextField)), 'smfl');
    await settle(t);
    await t.tap(_inDialog(find.text('Add flange')));
    await settle(t);
    await t.tap(find.byTooltip('Add to the ribbon'));
    await settle(t);
    await t.tap(find.byTooltip('Large button').last);
    await settle(t);
    // Seen on the ribbon already.
    expect(_inRibbon(find.text('Add\nflange')), findsOne);
    expect(_inRibbon(find.text('New section')), findsOne);

    // Dragged in, before the first.
    await t.enterText(_inDialog(find.byType(TextField)), 'circle');
    await settle(t);
    final from = t.getCenter(_inDialog(find.text('Circle')).first);
    final drag = await t.startGesture(from, kind: PointerDeviceKind.mouse);
    await drag.moveBy(const Offset(20, 0));
    await t.pump();
    await drag.moveTo(t.getCenter(_inDialog(find.text('Add flange'))));
    await t.pump();
    await drag.up();
    await settle(t);
    expect(
      t.getCenter(_inRibbon(find.text('Circle'))).dx,
      lessThan(t.getCenter(_inRibbon(find.text('Add\nflange'))).dx),
    );
    await t.tap(find.text('OK'));
    await settle(t);
    expect(find.byType(Dialog), findsNothing);

    await t.pumpWidget(const SizedBox());
    await newDrawing(t);
    await ribbonTab(t, 'New tab');
    expect(_inRibbon(find.text('Add\nflange')), findsOne);

    // Cancelled, it is as it was; reset, as at first.
    await t.tap(find.byTooltip('Customize the ribbon'));
    await settle(t);
    await t.tap(find.text('Reset to standard'));
    await settle(t);
    expect(_inRibbon(find.text('New tab')), findsNothing);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(_inRibbon(find.text('New tab')), findsOne);
    await t.tap(find.byTooltip('Customize the ribbon'));
    await settle(t);
    await t.tap(find.text('Reset to standard'));
    await settle(t);
    await t.tap(find.text('OK'));
    await settle(t);
    expect(_inRibbon(find.text('New tab')), findsNothing);
  }, variant: _desktop);

  testWidgets('changed with a right-click', (t) async {
    await newDrawing(t);
    Future<void> menu(Finder on, String entry) async {
      await t.tap(on, buttons: kSecondaryButton);
      await settle(t);
      await t.tap(find.text(entry));
      await settle(t);
    }

    final line = t.getSize(find.byTooltip(RegExp(r'^Line \(L\)')));
    await menu(_inRibbon(find.text('Line')), 'Large button');
    expect(
      t.getSize(find.byTooltip(RegExp(r'^Line \(L\)'))).height,
      lessThan(line.height / 2),
    );
    await menu(_inRibbon(find.text('Circle')), 'Remove from the ribbon');
    expect(_inRibbon(find.text('Circle')), findsNothing);
    await menu(_inRibbon(find.text('Output')), 'Hide this tab');
    expect(_inRibbon(find.text('Output')), findsNothing);
    await menu(_inRibbon(find.text('View')), 'Customize the ribbon');
    expect(find.byType(Dialog), findsOne);
    await t.tap(find.text('Cancel'));
    await settle(t);
  }, variant: _desktop);
}
