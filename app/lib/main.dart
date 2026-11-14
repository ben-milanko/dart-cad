import 'dart:io' show Directory, File;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Opens this file on launch (desktop development):
/// `--dart-define=CAD_FILE=/path/to/drawing.dwg`.
const _startupFile = String.fromEnvironment('CAD_FILE');

void main() => runApp(const DartCadApp());

class DartCadApp extends StatelessWidget {
  const DartCadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DartCAD',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF2F6FDE),
        brightness: Brightness.dark,
      ),
      home: const ViewerPage(),
    );
  }
}

class ViewerPage extends StatefulWidget {
  const ViewerPage({super.key});

  @override
  State<ViewerPage> createState() => _ViewerPageState();
}

class _ViewerPageState extends State<ViewerPage> {
  CadViewController? _controller;
  String? _name;
  String? _error;
  bool _loading = false;
  bool _showLayers = true;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    if (_startupFile.isNotEmpty && !kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final bytes = await File(_startupFile).readAsBytes();
          await _load(_startupFile.split('/').last, bytes, path: _startupFile);
        } catch (e) {
          setState(() => _error = 'Could not read $_startupFile: $e');
        }
      });
    }
  }

  Future<void> _pick() async {
    const group = XTypeGroup(
      label: 'Drawings',
      extensions: ['dwg', 'dgn'],
      uniformTypeIdentifiers: ['public.data'],
    );
    final file = await openFile(acceptedTypeGroups: [group]);
    if (file == null) return;
    _load(file.name, await file.readAsBytes(), path: kIsWeb ? null : file.path);
  }

  /// Reads the files [bytes] references from the folder of [path] (desktop
  /// only; matched case-insensitively, as DGN references often are).
  Map<String, Uint8List> _siblings(Uint8List bytes, String? path) {
    final wanted = cadReferencedFiles(bytes);
    if (path == null || kIsWeb || wanted.isEmpty) return const {};
    final dir = File(path).parent;
    final found = <String, Uint8List>{};
    try {
      final files = {
        for (final f in Directory(dir.path).listSync().whereType<File>())
          f.uri.pathSegments.last.toLowerCase(): f
      };
      for (final name in wanted) {
        final f = files[name.toLowerCase()];
        if (f != null) found[name] = f.readAsBytesSync();
      }
    } catch (_) {
      // Unreadable folder (e.g. sandboxed): open without references.
    }
    return found;
  }

  Future<void> _load(String name, Uint8List bytes, {String? path}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final drawing =
          await openCadDrawing(bytes, references: _siblings(bytes, path));
      final errors = drawing.diagnostics
          .where((d) => d.level == CadDiagnosticLevel.error)
          .map((d) => d.message)
          .toList();
      final old = _controller;
      setState(() {
        _controller = CadViewController(drawing,
            darkBackground: old?.darkBackground ?? true);
        _name = name;
        _error = errors.isEmpty ? null : errors.join('\n');
      });
      old?.dispose();
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(_name ?? 'DartCAD'),
        actions: [
          if (c != null) ...[
            ListenableBuilder(
              listenable: c,
              builder: (context, _) => DropdownButton<CadSpace>(
                value: c.space,
                underline: const SizedBox(),
                items: [
                  for (final s in c.spaces)
                    DropdownMenuItem(value: s, child: Text('$s')),
                ],
                onChanged: (s) => c.space = s ?? c.space,
              ),
            ),
            IconButton(
              tooltip: 'Zoom extents',
              icon: const Icon(Icons.fit_screen),
              onPressed: c.zoomExtents,
            ),
            ListenableBuilder(
              listenable: c,
              builder: (context, _) => IconButton(
                tooltip: 'Lineweights',
                icon: const Icon(Icons.line_weight),
                isSelected: c.showLineweights,
                onPressed: () => c.showLineweights = !c.showLineweights,
              ),
            ),
            IconButton(
              tooltip: 'Background',
              icon: const Icon(Icons.contrast),
              onPressed: () => c.darkBackground = !c.darkBackground,
            ),
            IconButton(
              tooltip: 'Layers',
              icon: const Icon(Icons.layers),
              isSelected: _showLayers,
              onPressed: () => setState(() => _showLayers = !_showLayers),
            ),
          ],
          IconButton(
            tooltip: 'Open drawing',
            icon: const Icon(Icons.folder_open),
            onPressed: _pick,
          ),
        ],
      ),
      body: DropTarget(
        onDragEntered: (_) => setState(() => _dragging = true),
        onDragExited: (_) => setState(() => _dragging = false),
        onDragDone: (details) async {
          setState(() => _dragging = false);
          if (details.files.isEmpty) return;
          final f = details.files.first;
          _load(f.name, await f.readAsBytes(), path: kIsWeb ? null : f.path);
        },
        child: Stack(
          children: [
            Row(
              children: [
                Expanded(
                  child: c == null
                      ? _Empty(onOpen: _pick)
                      : CadView(controller: c),
                ),
                if (c != null && _showLayers)
                  SizedBox(
                    width: 260,
                    child: Material(
                      elevation: 1,
                      child: CadLayerList(controller: c),
                    ),
                  ),
              ],
            ),
            if (c != null)
              Positioned(
                left: 8,
                bottom: 8,
                child: Text(describeDrawing(c.drawing),
                    style: Theme.of(context).textTheme.bodySmall),
              ),
            if (_error != null)
              Positioned(
                left: 16,
                right: 16,
                top: 16,
                child: MaterialBanner(
                  content: Text(_error!),
                  actions: [
                    TextButton(
                      onPressed: () => setState(() => _error = null),
                      child: const Text('Dismiss'),
                    ),
                  ],
                ),
              ),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_dragging)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.blue.withValues(alpha: 0.15),
                    alignment: Alignment.center,
                    child: const Text('Drop a DWG or DGN file'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.architecture, size: 64),
          const SizedBox(height: 16),
          const Text('Open or drop a DWG drawing'),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onOpen,
            icon: const Icon(Icons.folder_open),
            label: const Text('Open drawing'),
          ),
        ],
      ),
    );
  }
}
