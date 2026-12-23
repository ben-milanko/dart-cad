import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_l10n.dart';
import 'src/app_language.dart';
import 'src/app_theme.dart';
import 'src/control_click.dart';
import 'src/open_session.dart';
import 'src/preferences.dart';
import 'src/recent_files.dart';
import 'src/viewer_page.dart';

/// Opens this file on launch (desktop development):
/// `--dart-define=CAD_FILE=/path/to/drawing.dwg`.
const _startupFile = String.fromEnvironment('CAD_FILE');

Future<void> main() async {
  DartCadBinding.ensureInitialized();
  // The browser's own menu would cover the app's.
  if (kIsWeb) await BrowserContextMenu.disableContextMenu();
  final recents = await RecentFiles.load();
  final language = await AppLanguage.load();
  final preferences = await Preferences.load();
  final session = await OpenSession.load();
  runApp(
    DartCadApp(
      recents: recents,
      language: language,
      preferences: preferences,
      session: session,
      startupFile: _startupFile,
    ),
  );
}

class DartCadApp extends StatefulWidget {
  const DartCadApp({
    super.key,
    required this.recents,
    this.language,
    this.preferences,
    this.session,
    this.startupFile,
  });

  final RecentFiles recents;

  /// The chosen UI language; an unsaved system-default choice when null.
  final AppLanguage? language;

  /// How the interface is set up; forgotten when it closes if null.
  final Preferences? preferences;

  /// The files open in the last run; none are remembered when null.
  final OpenSession? session;
  final String? startupFile;

  @override
  State<DartCadApp> createState() => _DartCadAppState();
}

class _DartCadAppState extends State<DartCadApp> {
  late final AppLanguage _ownLanguage = AppLanguage.memory();

  AppLanguage get _language => widget.language ?? _ownLanguage;

  late final Preferences _ownPreferences = Preferences.memory();

  Preferences get _preferences => widget.preferences ?? _ownPreferences;

  @override
  void dispose() {
    _ownLanguage.dispose();
    _ownPreferences.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PreferencesScope(
      preferences: _preferences,
      child: ListenableBuilder(
        listenable: Listenable.merge([_language, _preferences]),
        builder: (context, _) => MaterialApp(
          onGenerateTitle: (context) => appL10n(context).appTitle,
          debugShowCheckedModeBanner: false,
          theme: appTheme(Brightness.light),
          darkTheme: appTheme(Brightness.dark),
          themeMode: _preferences.getEnum(themeModeKey, ThemeMode.values),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          // Passed as `locale` (not only read in a resolution callback), so
          // WidgetsApp re-resolves as soon as the choice changes.
          locale: _language.locale,
          home: ViewerPage(
            recents: widget.recents,
            language: _language,
            session: widget.session,
            startupFile: widget.startupFile,
          ),
        ),
      ),
    );
  }
}
