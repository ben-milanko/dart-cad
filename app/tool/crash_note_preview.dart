// flutter run -d windows -t tool/crash_note_preview.dart
//   --dart-define=LOCALE=zh_Hant --dart-define=DARK=true --dart-define=WEB=true
import 'dart:convert';

import 'package:dartcad/l10n/app_l10n.dart';
import 'package:dartcad/l10n/app_localizations.dart';
import 'package:dartcad/src/app_theme.dart';
import 'package:dartcad/src/crash_note.dart';
import 'package:dartcad/src/crash_note_dialog.dart';
import 'package:dartcad/src/open_session.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/start_view.dart';
import 'package:dartcad/src/windows.dart';
import 'package:material_ui/material_ui.dart';

const example = '''DartCAD crash note 1
App: 0.1.2 (4), Microsoft Store
System: Windows 10.0.26100.2894, x64
Graphics: NVIDIA 10de:2504, driver 31.0.15.3623
Stopped: c0000005
Where:
flutter_windows.dll+0x12ab34
dartcad.exe+0x1f20''';

const webExample = '''DartCAD crash note 1
App: 0.1.2 (4), Web
System: Web Firefox 131
Graphics: unknown
Stopped: error
Where:
main.dart.js:1234:56''';

void main() {
  const web = bool.fromEnvironment('WEB');
  const tag = String.fromEnvironment('LOCALE', defaultValue: 'en');
  const dark = bool.fromEnvironment('DARK');
  final recents = RecentFiles.memory();
  var shown = false;
  AppWindows.enable();
  WidgetsFlutterBinding.ensureInitialized();
  final preview = MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: AppLocalizations.supportedLocales.firstWhere(
      (locale) => locale.toLanguageTag() == tag.replaceAll('_', '-'),
    ),
    theme: appTheme(dark ? Brightness.dark : Brightness.light),
    home: Builder(
      builder: (context) {
        if (!shown) {
          shown = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              showCrashNote(
                context,
                CrashNote.parse(ascii.encode(web ? webExample : example))!,
                (send) async => send ? CrashAnswer.sent : CrashAnswer.declined,
              );
            }
          });
        }
        return Scaffold(
          body: StartView(
            recents: recents,
            onOpen: () {},
            onOpenRecent: (_) {},
          ),
        );
      },
    ),
  );
  if (AppWindows.enabled) {
    AppWindows.run(OpenSession.memory(), (_) => preview);
  } else {
    runApp(preview);
  }
}
