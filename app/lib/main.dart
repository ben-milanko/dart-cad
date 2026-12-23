import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_l10n.dart';
import 'src/app_language.dart';
import 'src/control_click.dart';
import 'src/open_session.dart';
import 'src/recent_files.dart';
import 'src/viewer_page.dart';
import 'src/windows.dart';

/// Opens this file on launch (desktop development):
/// `--dart-define=CAD_FILE=/path/to/drawing.dwg`.
const _startupFile = String.fromEnvironment('CAD_FILE');

Future<void> main() async {
  DartCadBinding.ensureInitialized();
  // The browser's own menu would cover the app's.
  if (kIsWeb) await BrowserContextMenu.disableContextMenu();
  final recents = await RecentFiles.load();
  final language = await AppLanguage.load();
  final session = await OpenSession.load();
  final shared = SharedTools();
  final first = session.windows.firstOrNull ?? session.add();
  Widget app(SessionWindow files, [AppWindow? window]) => DartCadApp(
    recents: recents,
    language: language,
    session: files,
    shared: shared,
    window: window,
    startupFile: files == first ? _startupFile : null,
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
    this.session,
    this.shared,
    this.window,
    this.startupFile,
  });

  final RecentFiles recents;

  /// The chosen UI language; an unsaved system-default choice when null.
  final AppLanguage? language;

  /// The files open in the last run; none are remembered when null.
  final SessionWindow? session;

  /// What the app's windows have in common; its own when null.
  final SharedTools? shared;

  /// The window this is in, where there can be several.
  final AppWindow? window;
  final String? startupFile;

  @override
  State<DartCadApp> createState() => _DartCadAppState();
}

class _DartCadAppState extends State<DartCadApp> {
  late final AppLanguage _ownLanguage = AppLanguage.memory();

  AppLanguage get _language => widget.language ?? _ownLanguage;

  static const _seed = Color(0xFF2F6FDE);

  static ThemeData _theme(Brightness b) =>
      CadDensity.forPlatform(defaultTargetPlatform).applyTo(
        ThemeData(
          colorSchemeSeed: _seed,
          brightness: b,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          tooltipTheme: const TooltipThemeData(
            waitDuration: Duration(milliseconds: 400),
          ),
        ),
      );

  @override
  void dispose() {
    _ownLanguage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _language,
      builder: (context, _) => MaterialApp(
        onGenerateTitle: (context) => appL10n(context).appTitle,
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        // Passed as `locale` (not only read in a resolution callback), so
        // WidgetsApp re-resolves as soon as the choice changes.
        locale: _language.locale,
        home: ViewerPage(
          recents: widget.recents,
          language: _language,
          session: widget.session,
          shared: widget.shared,
          window: widget.window,
          startupFile: widget.startupFile,
        ),
      ),
    );
  }
}
