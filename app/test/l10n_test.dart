// Localization: every ARB complete, the language picker, and the app laid
// out in long (German), right-to-left (Arabic) and CJK (Japanese) text at
// phone and desktop sizes. Layout overflow fails a test on its own.
import 'dart:convert';
import 'dart:io';

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/l10n/app_l10n.dart';
import 'package:dartcad/l10n/app_localizations.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/app_language.dart';
import 'package:dartcad/src/dock.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'support.dart';

const _bundles = [
  ('lib/l10n', 'app'),
  ('../packages/dart_cad_viewer/lib/l10n', 'dart_cad_viewer'),
];

const _locales = [
  'ar', 'de', 'en_AU', 'en_GB', 'es', 'fr', 'hi', 'id', 'it', 'ja', 'ko', //
  'nl', 'pl', 'pt', 'ru', 'th', 'tr', 'uk', 'vi', 'zh', 'zh_Hant',
];

Map<String, dynamic> _arb(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

/// Simple `{name}` interpolations and ICU argument names in [message],
/// skipping plural/select branch bodies' literal text.
Set<String> _args(String message) {
  final out = <String>{};
  void scan(String s) {
    for (var i = 0; i < s.length; i++) {
      if (s[i] != '{') continue;
      var depth = 0, j = i;
      for (; j < s.length; j++) {
        if (s[j] == '{') depth++;
        if (s[j] == '}' && --depth == 0) break;
      }
      final inner = s.substring(i + 1, j);
      final icu = RegExp(
        r'^\s*(\w+)\s*,\s*(plural|select)\s*,(.*)$',
        dotAll: true,
      ).firstMatch(inner);
      if (icu != null) {
        out.add(icu[1]!);
        final body = icu[3]!;
        for (var k = 0; k < body.length; k++) {
          if (body[k] != '{') continue;
          var d = 0, e = k;
          for (; e < body.length; e++) {
            if (body[e] == '{') d++;
            if (body[e] == '}' && --d == 0) break;
          }
          scan(body.substring(k + 1, e));
          k = e;
        }
      } else if (RegExp(r'^\w+$').hasMatch(inner.trim())) {
        out.add(inner.trim());
      } else {
        scan(inner);
      }
      i = j;
    }
  }

  scan(message);
  return out;
}

Future<void> _pumpApp(WidgetTester t, Size size, Locale locale) async {
  setWindow(t, size);
  await t.pumpWidget(
    DartCadApp(
      recents: RecentFiles.memory(['/Users/x/plans/site plan.dwg']),
      language: AppLanguage.memory(locale),
    ),
  );
  await settle(t);
}

/// Walks the main screens in [locale]: start, a drawing with a selection,
/// the side panel, a command with options, and the File and Language
/// menus.
Future<void> _tour(WidgetTester t, Size size, Locale locale) async {
  await _pumpApp(t, size, locale);
  final l = lookupAppLocalizations(locale);
  final s = lookupDartCadViewerLocalizations(locale);
  expect(find.text(l.openDrawing), findsOneWidget);
  await t.tap(find.text(l.newDrawing));
  await settle(t);
  final c = controllerOf(t);
  c.addEntities([line(0, 0, 100, 0), line(0, 0, 0, 50)]);
  c.select([c.entities.first]);
  await settle(t);
  final compact = size.width < 720;
  if (!compact) {
    expect(find.text(s.entityLine), findsWidgets);
    // The panel under it may say the same.
    Finder tab(String label) => find
        .descendant(of: find.byType(DockArea), matching: find.text(label))
        .first;
    await t.tap(tab(l.layersTab));
    await settle(t);
    expect(find.text(s.layersShowAll), findsOneWidget);
    await t.tap(tab(l.propertiesTab));
    await settle(t);
    c.select(c.entities, add: true);
    await settle(t);
    expect(find.text(l.selectionOfType(s.entityLine, 2)), findsOneWidget);
  } else {
    await t.tap(find.byTooltip(l.drawAndModify));
    await settle(t);
    expect(find.text(l.paletteModify), findsOneWidget);
    Navigator.of(t.element(find.text(l.paletteModify))).pop();
    await settle(t);
  }
  c.clearSelection();
  c.runCommand('LINE');
  for (final p in ['0,0', '10,0', '10,10']) {
    c.commandInput(p);
  }
  await settle(t);
  expect(find.text(s.keywordClose), findsOneWidget);
  expect(c.command!.prompt, s.promptNextPoint);
  c.cancel();
  await settle(t);
  await t.tap(find.byTooltip(l.fileMenu));
  await settle(t);
  await t.tap(find.text(l.language));
  await settle(t);
  expect(find.text(l.languageSystem), findsOneWidget);
  // Escape closes the submenu, then the menu (taps could land on items
  // where right-to-left layouts put them).
  await t.sendKeyEvent(LogicalKeyboardKey.escape);
  await t.sendKeyEvent(LogicalKeyboardKey.escape);
  await settle(t);
  expect(find.text(l.languageSystem), findsNothing);

  await t.tap(find.byTooltip(l.fileMenu));
  await settle(t);
  await t.tap(find.text(l.exportPdf));
  await settle(t);
  await t.tap(find.text(l.pdfPaperFromDrawing));
  await settle(t);
  await t.tap(find.text('A4').last);
  await settle(t);
  expect(find.text(l.pdfPaperFit), findsOneWidget);
  await t.tap(find.text(l.cancel));
  await settle(t);
}

void main() {
  test('every locale ARB has every key with matching placeholders', () {
    for (final (dir, prefix) in _bundles) {
      final template = _arb('$dir/${prefix}_en.arb');
      final keys = {
        for (final k in template.keys)
          if (!k.startsWith('@')) k,
      };
      for (final k in keys) {
        expect(template['@$k'], isA<Map<String, dynamic>>(), reason: k);
        expect(
          (template['@$k'] as Map)['description'],
          isNotEmpty,
          reason: '$prefix $k needs a description',
        );
      }
      for (final locale in _locales) {
        final arb = _arb('$dir/${prefix}_$locale.arb');
        expect(arb['@@locale'], locale);
        final got = {
          for (final k in arb.keys)
            if (!k.startsWith('@')) k,
        };
        expect(got, keys, reason: '$prefix $locale keys');
        for (final k in keys) {
          final value = arb[k] as String;
          final want = _args(template[k] as String);
          expect(_args(value), want, reason: '$prefix $locale $k placeholders');
          if (value.contains(', plural,')) {
            expect(value, contains('other{'), reason: '$locale $k');
          }
          expect(value.trim(), isNotEmpty, reason: '$locale $k');
        }
      }
    }
  });

  test('every app locale resolves', () {
    expect(appSupportedLocales.first, const Locale('en'));
    expect(appSupportedLocales, hasLength(22));
    for (final l in appSupportedLocales) {
      final s = lookupAppLocalizations(l);
      for (final n in [0, 1, 2, 3, 5, 11, 21]) {
        expect(s.partsUnreadable(n), isNotEmpty);
        expect(s.drawingInfoMessages(n), isNotEmpty);
        expect(s.statusLayers(1, n), isNotEmpty);
      }
      for (final u in CadUnits.values) {
        expect(s.unitName(u.name), isNotEmpty, reason: '$l $u');
      }
      expect(languageDisplayName(l), isNot(l.toLanguageTag()), reason: '$l');
    }
    expect(languageDisplayName(const Locale('xx')), 'xx');
    expect(
      lookupAppLocalizations(const Locale('en', 'GB')).unitName('meters'),
      'Metres',
    );
  });

  test('language tags', () {
    expect(localeFromTag('de'), const Locale('de'));
    expect(localeFromTag('en-GB'), const Locale('en', 'GB'));
    expect(
      localeFromTag('zh-Hant'),
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    );
    expect(
      localeFromTag('zh_Hant_TW'),
      const Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hant',
        countryCode: 'TW',
      ),
    );
  });

  test('the language choice persists', () async {
    final prefs = InMemorySharedPreferencesAsync.withData({'locale': 'ja'});
    SharedPreferencesAsyncPlatform.instance = prefs;
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final lang = await AppLanguage.load();
    expect(lang.locale, const Locale('ja'));
    lang.locale = const Locale('ja');
    lang.locale = const Locale('en', 'GB');
    await Future<void>.delayed(Duration.zero);
    const o = SharedPreferencesOptions();
    expect(await prefs.getString('locale', o), 'en-GB');
    lang.locale = null;
    await Future<void>.delayed(Duration.zero);
    expect(await prefs.getString('locale', o), isNull);
    expect((await AppLanguage.load()).locale, isNull);
    SharedPreferencesAsyncPlatform.instance = null;
    expect((await AppLanguage.load()).locale, isNull);
  });

  testWidgets('picking a language switches at once and is saved', (t) async {
    final prefs = InMemorySharedPreferencesAsync.empty();
    SharedPreferencesAsyncPlatform.instance = prefs;
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final lang = await t.runAsync(AppLanguage.load);
    setWindow(t, const Size(1280, 1600));
    await t.pumpWidget(
      DartCadApp(recents: RecentFiles.memory(), language: lang),
    );
    await settle(t);
    expect(find.text('Open drawing'), findsOneWidget);

    Future<void> pick(String fileMenu, String language, String item) async {
      await t.tap(find.byTooltip(fileMenu));
      await settle(t);
      await t.tap(find.text(language));
      await settle(t);
      await t.tap(find.text(item));
      await settle(t);
    }

    await pick('File', 'Language', 'Deutsch');
    final de = lookupAppLocalizations(const Locale('de'));
    expect(find.text(de.openDrawing), findsOneWidget);
    expect(lang!.locale, const Locale('de'));
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    const o = SharedPreferencesOptions();
    expect(await t.runAsync(() => prefs.getString('locale', o)), 'de');

    // The open drawing's prompts follow too.
    await t.tap(find.text(de.newDrawing));
    await settle(t);
    final c = controllerOf(t);
    c.runCommand('CIRCLE');
    await settle(t);
    expect(c.command!.prompt, startsWith(c.strings.promptCenterPoint));
    expect(c.strings.localeName, 'de');

    await pick(de.fileMenu, de.language, 'العربية');
    expect(
      Directionality.of(t.element(find.byType(CadView))),
      TextDirection.rtl,
    );
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(c.command!.prompt, c.strings.promptCenterPoint);
    expect(c.strings.localeName, 'ar');

    await pick(ar.fileMenu, ar.language, ar.languageSystem);
    expect(lang.locale, isNull);
    expect(find.text('New drawing'), findsOneWidget);
  });

  testWidgets('without a language the app follows the device', (t) async {
    setWindow(t, const Size(1280, 800));
    await t.pumpWidget(DartCadApp(recents: RecentFiles.memory()));
    await settle(t);
    expect(find.text('Open drawing'), findsOneWidget);
    // The File menu offers the language even then.
    await t.tap(find.byTooltip('File'));
    await settle(t);
    expect(find.text('Language'), findsOneWidget);
  });

  testWidgets('a host without the delegates reads English', (t) async {
    late AppLocalizations l;
    await t.pumpWidget(
      Builder(
        builder: (context) {
          l = appL10n(context);
          return const SizedBox();
        },
      ),
    );
    expect(l.localeName, 'en');
  });

  for (final (name, locale) in [
    ('German', const Locale('de')),
    ('Arabic', const Locale('ar')),
    ('Japanese', const Locale('ja')),
  ]) {
    for (final (where, size) in [
      ('phone', const Size(390, 844)),
      ('narrow desktop', const Size(760, 900)),
      ('desktop', const Size(1280, 800)),
    ]) {
      testWidgets('$name on a $where lays out without overflow', (t) async {
        await _tour(t, size, locale);
        final dir = Directionality.of(t.element(find.byType(Scaffold).first));
        expect(
          dir,
          locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
      });
    }
  }

  // Every other language, at the two tightest sizes.
  for (final locale in appSupportedLocales) {
    if (const ['ar', 'de', 'ja'].contains(locale.languageCode)) continue;
    for (final size in const [Size(390, 844), Size(760, 900)]) {
      testWidgets('${locale.toLanguageTag()} at ${size.width} wide fits', (
        t,
      ) async {
        await _tour(t, size, locale);
      });
    }
  }

  testWidgets('Arabic status bar keeps coordinates left to right', (t) async {
    await _pumpApp(t, const Size(1280, 800), const Locale('ar'));
    final l = lookupAppLocalizations(const Locale('ar'));
    await t.tap(find.text(l.newDrawing));
    await settle(t);
    final c = controllerOf(t);
    c.pointer.value = const CadPointer(Offset(12.5, 3));
    await settle(t);
    final coords = find.textContaining('X ');
    expect(coords, findsOneWidget);
    expect(t.widget<Text>(coords).textDirection, TextDirection.ltr);
    expect(find.text(l.statusOsnap), findsOneWidget);
  });
}
