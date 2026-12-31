import 'package:dart_cad_viewer/dart_cad_viewer.dart' show CadView;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_l10n.dart';
import 'src/app_language.dart';
import 'src/app_theme.dart';
import 'src/control_click.dart';
import 'src/crash_note_dialog.dart';
import 'src/devtools.dart';
import 'src/devtools_panel.dart';
import 'src/drawing_links.dart';
import 'src/file_access.dart';
import 'src/notices.dart';
import 'src/open_session.dart';
import 'src/preferences.dart';
import 'src/recent_files.dart';
import 'src/system_fonts.dart';
import 'src/viewer_page.dart';
import 'src/windows.dart';

/// Opens this file on launch (desktop development):
/// `--dart-define=CAD_FILE=/path/to/drawing.dwg`.
const _startupFile = String.fromEnvironment('CAD_FILE');

/// macOS hands files over in another way, and has arguments of its own.
final _takesFiles =
    !kIsWeb &&
    const {
      TargetPlatform.windows,
      TargetPlatform.linux,
    }.contains(defaultTargetPlatform);

/// [args] are the files to open, as Windows and Linux pass them for a drawing
/// that was double-clicked.
Future<void> main(List<String> args) async {
  AppWindows.enable();
  DartCadBinding.ensureInitialized();
  DevTools.instance.install();
  final crashPrompt = CrashPrompt.start();
  // The browser's own menu would cover the app's.
  if (kIsWeb) await BrowserContextMenu.disableContextMenu();
  final access = await FileAccess.load();
  final recents = await RecentFiles.load(access);
  final language = await AppLanguage.load();
  final preferences = await Preferences.load();
  final session = await OpenSession.load(access);
  access.keepOnly([
    recents.paths,
    session.paths,
    DrawingLinks.allowed(preferences),
  ]);
  if (kIsWeb) CadView.defaultFontFamily = SystemFonts.standIn;
  final shared = SharedTools();
  final first = session.windows.firstOrNull ?? session.add();
  Widget app(SessionWindow files, [AppWindow? window]) => DartCadApp(
    recents: recents,
    language: language,
    preferences: preferences,
    session: files,
    crashPrompt: files == first ? crashPrompt : null,
    shared: shared,
    window: window,
    startupFile: files == first ? _startupFile : null,
    // Those who have used the app before have opened files.
    firstRun: files == first && recents.paths.isEmpty,
    openFiles: [
      if (files == first && _takesFiles)
        for (final a in args)
          if (!a.startsWith('-')) a,
    ],
  );
  if (AppWindows.enabled) {
    AppWindows.run(session, (w) => app(w.session, w));
  } else {
    runApp(app(first));
  }
}

class DartCadApp extends StatefulWidget {
  const DartCadApp({
    super.key,
    required this.recents,
    this.language,
    this.preferences,
    this.session,
    this.shared,
    this.window,
    this.startupFile,
    this.openFiles = const [],
    this.firstRun = false,
    this.crashPrompt,
  });

  final RecentFiles recents;

  /// The chosen UI language; an unsaved system-default choice when null.
  final AppLanguage? language;

  /// How the interface is set up; forgotten when it closes if null.
  final Preferences? preferences;

  /// The files open in the last run; none are remembered when null.
  final SessionWindow? session;

  /// What the app's windows have in common; its own when null.
  final SharedTools? shared;

  /// The window this is in, where there can be several.
  final AppWindow? window;
  final String? startupFile;

  /// Opened on launch too: what the app was started with.
  final List<String> openFiles;

  /// See [ViewerPage.firstRun].
  final bool firstRun;
  final CrashPrompt? crashPrompt;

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
        listenable: Listenable.merge([
          _language,
          _preferences.changesOf(themeModeKey),
        ]),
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
          // The boundary is for pictures of the window with its dialogs.
          builder: (context, child) => NoticeScope(
            child: RepaintBoundary(child: DevToolsOverlay(child: child!)),
          ),
          home: ViewerPage(
            recents: widget.recents,
            language: _language,
            session: widget.session,
            shared: widget.shared,
            window: widget.window,
            startupFile: widget.startupFile,
            openFiles: widget.openFiles,
            firstRun: widget.firstRun,
            crashPrompt: widget.crashPrompt,
          ),
        ),
      ),
    );
  }
}
