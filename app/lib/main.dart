import 'package:material_ui/material_ui.dart';

import 'src/recent_files.dart';
import 'src/viewer_page.dart';

/// Opens this file on launch (desktop development):
/// `--dart-define=CAD_FILE=/path/to/drawing.dwg`.
const _startupFile = String.fromEnvironment('CAD_FILE');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final recents = await RecentFiles.load();
  runApp(DartCadApp(recents: recents, startupFile: _startupFile));
}

class DartCadApp extends StatelessWidget {
  const DartCadApp({super.key, required this.recents, this.startupFile});

  final RecentFiles recents;
  final String? startupFile;

  static const _seed = Color(0xFF2F6FDE);

  static ThemeData _theme(Brightness b) => ThemeData(
    colorSchemeSeed: _seed,
    brightness: b,
    visualDensity: VisualDensity.adaptivePlatformDensity,
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 400),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DartCAD',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: ViewerPage(recents: recents, startupFile: startupFile),
    );
  }
}
