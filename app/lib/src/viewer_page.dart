import 'dart:io' show Directory, File;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'command_line.dart';
import 'info_dialog.dart';
import 'properties_panel.dart';
import 'recent_files.dart';
import 'text_prompt.dart';
import 'start_view.dart';
import 'tool_palette.dart';

/// Below this width the layer panel becomes a drawer and the tools move to
/// a bottom bar.
const _compactWidth = 720.0;

class ViewerPage extends StatefulWidget {
  const ViewerPage({super.key, required this.recents, this.startupFile});

  final RecentFiles recents;

  /// Opened on launch (desktop development, `--dart-define=CAD_FILE=...`).
  final String? startupFile;

  @override
  State<ViewerPage> createState() => _ViewerPageState();
}

class _ViewerPageState extends State<ViewerPage> {
  final _scaffold = GlobalKey<ScaffoldState>();
  CadViewController? _controller;
  String? _name;

  /// Where the open drawing lives on disk (desktop/mobile), if anywhere.
  String? _path;
  String? _error;
  String? _loading;
  bool _showLayers = true;
  bool _dragging = false;

  /// Side panel tab: 0 properties, 1 layers.
  int _panelTab = 0;
  final _canvasFocus = FocusNode(debugLabel: 'drawing');
  final _commandLine = GlobalKey<CommandLineState>();

  /// Entities copied with Cmd/Ctrl+C, pasted with Cmd/Ctrl+V.
  List<CadEntity> _clipboard = const [];

  @override
  void initState() {
    super.initState();
    final f = widget.startupFile;
    if (f != null && f.isNotEmpty && !kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openPath(f));
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _canvasFocus.dispose();
    super.dispose();
  }

  /// Asks before dropping unsaved edits. True to go ahead.
  Future<bool> _confirmDiscard() async {
    final c = _controller;
    if (c == null || !c.session.dirty) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: Text(
          '${_name ?? 'This drawing'} has changes that haven\'t been saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _setController(CadViewController next, String name, {String? path}) {
    final old = _controller;
    setState(() {
      _controller = next;
      _name = name;
      _path = path;
    });
    old?.dispose();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _canvasFocus.requestFocus(),
    );
  }

  /// Starts an empty drawing (millimetres, layer 0).
  Future<void> _newDrawing() async {
    if (!await _confirmDiscard()) return;
    final d = CadDrawing(
      units: CadUnits.millimeters,
      layers: {'0': const CadLayer('0')},
    );
    final old = _controller;
    _setController(
      CadViewController(d, darkBackground: old?.darkBackground ?? true),
      'Untitled',
    );
    setState(() => _error = null);
  }

  void _focusCanvas() => _canvasFocus.requestFocus();

  static bool get _desktop =>
      !kIsWeb &&
      const {
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      }.contains(defaultTargetPlatform);

  String get _dxfName {
    final n = _name ?? 'Untitled';
    final dot = n.lastIndexOf('.');
    return '${dot > 0 ? n.substring(0, dot) : n}.dxf';
  }

  /// Saves over the open file when it is a DXF on disk, else asks where.
  Future<void> _save() async {
    final c = _controller;
    final path = _path;
    if (c == null) return;
    if (path != null &&
        path.toLowerCase().endsWith('.dxf') &&
        !kIsWeb &&
        _desktop) {
      await _writeTo(path);
    } else {
      await _saveAs();
    }
  }

  /// Saves a copy as DXF (AutoCAD 2000), choosing where: a save dialog on
  /// desktop, a download on the web, the share sheet on phones.
  Future<void> _saveAs() async {
    final c = _controller;
    if (c == null) return;
    final name = _dxfName;
    try {
      if (kIsWeb) {
        final bytes = encodeDxf(c.drawing);
        await XFile.fromData(
          bytes,
          mimeType: 'image/vnd.dxf',
          name: name,
        ).saveTo(name);
        _saved(name, null);
        return;
      }
      if (!_desktop) {
        final bytes = encodeDxf(c.drawing);
        final box = context.findRenderObject() as RenderBox?;
        final result = await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(bytes, mimeType: 'image/vnd.dxf', name: name),
            ],
            fileNameOverrides: [name],
            sharePositionOrigin: box == null
                ? null
                : box.localToGlobal(Offset.zero) & box.size,
          ),
        );
        if (result.status == ShareResultStatus.success) _saved(name, null);
        return;
      }
      final loc = await getSaveLocation(
        suggestedName: name,
        acceptedTypeGroups: const [
          XTypeGroup(label: 'DXF drawing', extensions: ['dxf']),
        ],
      );
      if (loc == null) return;
      var path = loc.path;
      if (!path.toLowerCase().endsWith('.dxf')) path = '$path.dxf';
      await _writeTo(path);
    } catch (e) {
      setState(() => _error = 'Could not save $name: $e');
    }
  }

  Future<void> _writeTo(String path) async {
    final c = _controller;
    if (c == null) return;
    try {
      await File(path).writeAsBytes(encodeDxf(c.drawing), flush: true);
      _saved(baseName(path), path);
      widget.recents.add(path);
    } catch (e) {
      setState(() => _error = 'Could not save ${baseName(path)}: $e');
    }
  }

  void _saved(String name, String? path) {
    final c = _controller;
    if (c == null) return;
    c.session.markSaved();
    setState(() {
      _name = name;
      _path = path ?? _path;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved $name'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _undo() {
    final c = _controller;
    if (c != null && c.undo()) _focusCanvas();
  }

  void _redo() {
    final c = _controller;
    if (c != null && c.redo()) _focusCanvas();
  }

  void _copy() {
    final c = _controller;
    if (c == null || c.selection.isEmpty) return;
    _clipboard = c.selection;
  }

  /// Pastes the clipboard so its extents' lower-left corner lands at the
  /// cursor (or in place when the cursor isn't over the drawing).
  void _paste() {
    final c = _controller;
    if (c == null || _clipboard.isEmpty) return;
    final at = c.pointer.value?.world;
    var dx = 0.0, dy = 0.0;
    if (at != null) {
      var minX = double.infinity, minY = double.infinity;
      for (final e in _clipboard) {
        for (final g in gripsOf(e)) {
          if (g.x < minX) minX = g.x;
          if (g.y < minY) minY = g.y;
        }
      }
      if (minX.isFinite) {
        dx = at.dx - minX;
        dy = at.dy - minY;
      }
    }
    final m = CadTransforms.move(dx, dy);
    c.addEntities(
      [for (final e in _clipboard) transformEntity(e, m)],
      label: 'Paste',
      select: true,
    );
  }

  Future<void> _contextMenu(Offset global) async {
    final c = _controller;
    if (c == null) return;
    final has = c.selection.isNotEmpty;
    final last = c.lastCommand;
    final pick = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        global.dx,
        global.dy,
        global.dx,
        global.dy,
      ),
      items: [
        if (last != null)
          PopupMenuItem(value: last, child: Text('Repeat $last')),
        PopupMenuItem(
          value: 'U',
          enabled: c.session.canUndo,
          child: Text('Undo ${c.session.undoLabel ?? ''}'),
        ),
        if (has) ...[
          const PopupMenuDivider(),
          for (final it in modifyItems)
            PopupMenuItem(
              value: it.command,
              child: Row(
                children: [
                  it.iconWidget(18),
                  const SizedBox(width: 12),
                  Text(it.label),
                ],
              ),
            ),
          const PopupMenuDivider(),
          const PopupMenuItem(value: '_deselect', child: Text('Deselect all')),
        ] else
          const PopupMenuItem(value: '_all', child: Text('Select all')),
      ],
    );
    if (pick == null) return;
    switch (pick) {
      case '_deselect':
        c.clearSelection();
      case '_all':
        c.selectAll();
      default:
        c.runCommand(pick);
    }
    _focusCanvas();
  }

  Future<void> _pick() async {
    if (!await _confirmDiscard()) return;
    const group = XTypeGroup(
      label: 'Drawings',
      extensions: ['dwg', 'dgn'],
      uniformTypeIdentifiers: ['public.data'],
    );
    final XFile? file;
    try {
      file = await openFile(acceptedTypeGroups: [group]);
    } catch (e) {
      setState(() => _error = 'Could not open the file picker: $e');
      return;
    }
    if (file == null) return;
    await _load(
      file.name,
      await file.readAsBytes(),
      path: kIsWeb ? null : file.path,
    );
  }

  Future<void> _openPath(String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      await _load(baseName(path), bytes, path: path);
    } catch (e) {
      widget.recents.remove(path);
      setState(
        () => _error =
            'Could not read ${baseName(path)}. '
            'It may have been moved or deleted.',
      );
    }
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
          f.uri.pathSegments.last.toLowerCase(): f,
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
      _loading = name;
      _error = null;
    });
    try {
      final drawing = await openCadDrawing(
        bytes,
        references: _siblings(bytes, path),
      );
      final old = _controller;
      final errors = drawing.diagnostics
          .where((d) => d.level == CadDiagnosticLevel.error)
          .length;
      _setController(
        CadViewController(drawing, darkBackground: old?.darkBackground ?? true)
          ..showLineweights = old?.showLineweights ?? true,
        name,
        path: path,
      );
      setState(() {
        _error = errors == 0
            ? null
            : 'Parts of this drawing could not be read ($errors '
                  '${errors == 1 ? 'error' : 'errors'}). See drawing info.';
      });
      if (path != null) widget.recents.add(path);
    } on CadOpenException catch (e) {
      setState(() => _error = '$name: ${e.message}');
    } catch (e) {
      setState(() => _error = 'Could not read $name: $e');
    } finally {
      if (mounted) setState(() => _loading = null);
    }
  }

  Future<void> _close() async {
    if (!await _confirmDiscard()) return;
    final old = _controller;
    setState(() {
      _controller = null;
      _name = null;
      _error = null;
    });
    old?.dispose();
  }

  void _toggleLayers(bool compact) {
    if (compact) {
      _scaffold.currentState?.openEndDrawer();
    } else {
      setState(() => _showLayers = !_showLayers);
    }
  }

  void _info() {
    final c = _controller;
    if (c != null) showDrawingInfo(context, _name ?? 'Drawing', c);
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < _compactWidth;
    final theme = Theme.of(context);

    Widget body = Stack(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: c == null
                  ? StartView(
                      onOpen: _pick,
                      onNew: _newDrawing,
                      onOpenRecent: _openPath,
                      recents: widget.recents,
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!compact && c.editable) ...[
                          SizedBox(
                            width: 52,
                            child: ToolPalette(
                              controller: c,
                              onUsed: _focusCanvas,
                            ),
                          ),
                          const VerticalDivider(width: 1),
                        ],
                        Expanded(
                          child: Column(
                            children: [
                              Expanded(
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: CadView(
                                        controller: c,
                                        focusNode: _canvasFocus,
                                        keyInterceptor: compact
                                            ? null
                                            : (e) =>
                                                  _commandLine.currentState
                                                      ?.handleKey(e) ??
                                                  false,
                                        onContextMenu: _contextMenu,
                                        onEntityDoubleTap: (e) =>
                                            editTextDialog(context, c, e),
                                      ),
                                    ),
                                    Positioned(
                                      top: 12,
                                      left: 12,
                                      right: 12,
                                      child: _ToolHint(
                                        controller: c,
                                        showCommand: compact,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!compact) ...[
                                const Divider(height: 1),
                                CommandLine(
                                  key: _commandLine,
                                  controller: c,
                                  onDone: _focusCanvas,
                                ),
                                _StatusBar(controller: c),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            if (c != null && !compact && _showLayers) ...[
              const VerticalDivider(width: 1),
              SizedBox(
                width: 300,
                child: Material(
                  color: theme.colorScheme.surfaceContainerLow,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: SegmentedButton<int>(
                          showSelectedIcon: false,
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                          ),
                          segments: const [
                            ButtonSegment(value: 0, label: Text('Properties')),
                            ButtonSegment(value: 1, label: Text('Layers')),
                          ],
                          selected: {_panelTab},
                          onSelectionChanged: (s) =>
                              setState(() => _panelTab = s.first),
                        ),
                      ),
                      Expanded(
                        child: _panelTab == 0
                            ? PropertiesPanel(controller: c)
                            : CadLayerList(controller: c),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        if (_error != null)
          Positioned(
            left: 16,
            right: 16,
            top: 16,
            child: Material(
              elevation: 3,
              borderRadius: BorderRadius.circular(12),
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                    if (c != null && problemCount(c.drawing) > 0)
                      TextButton(onPressed: _info, child: const Text('Info')),
                    IconButton(
                      tooltip: 'Dismiss',
                      icon: const Icon(Icons.close),
                      color: theme.colorScheme.onErrorContainer,
                      onPressed: () => setState(() => _error = null),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_loading != null)
          Positioned.fill(
            child: ColoredBox(
              color: theme.colorScheme.surface.withValues(alpha: 0.7),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text('Opening $_loading…'),
                  ],
                ),
              ),
            ),
          ),
        if (_dragging)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  border: Border.all(
                    color: theme.colorScheme.primary,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Drop a DWG, DXF or DGN file to open it',
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
          ),
      ],
    );

    if (!compact || kIsWeb) {
      body = DropTarget(
        onDragEntered: (_) => setState(() => _dragging = true),
        onDragExited: (_) => setState(() => _dragging = false),
        onDragDone: (details) async {
          setState(() => _dragging = false);
          if (details.files.isEmpty) return;
          final f = details.files.first;
          await _load(
            f.name,
            await f.readAsBytes(),
            path: kIsWeb ? null : f.path,
          );
        },
        child: body,
      );
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyO, meta: true): _pick,
        const SingleActivator(LogicalKeyboardKey.keyO, control: true): _pick,
        const SingleActivator(LogicalKeyboardKey.keyI, meta: true): _info,
        const SingleActivator(LogicalKeyboardKey.keyI, control: true): _info,
        const SingleActivator(LogicalKeyboardKey.keyL, meta: true): () =>
            _toggleLayers(compact),
        const SingleActivator(LogicalKeyboardKey.keyL, control: true): () =>
            _toggleLayers(compact),
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): _save,
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true, shift: true):
            _saveAs,
        const SingleActivator(
          LogicalKeyboardKey.keyS,
          control: true,
          shift: true,
        ): _saveAs,
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): _newDrawing,
        const SingleActivator(LogicalKeyboardKey.keyN, control: true):
            _newDrawing,
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): _undo,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): _undo,
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true, shift: true):
            _redo,
        const SingleActivator(LogicalKeyboardKey.keyY, control: true): _redo,
        const SingleActivator(LogicalKeyboardKey.keyA, meta: true): () =>
            _controller?.selectAll(),
        const SingleActivator(LogicalKeyboardKey.keyA, control: true): () =>
            _controller?.selectAll(),
        const SingleActivator(LogicalKeyboardKey.keyC, meta: true): _copy,
        const SingleActivator(LogicalKeyboardKey.keyC, control: true): _copy,
        const SingleActivator(LogicalKeyboardKey.keyV, meta: true): _paste,
        const SingleActivator(LogicalKeyboardKey.keyV, control: true): _paste,
      },
      child: Scaffold(
        key: _scaffold,
        appBar: AppBar(
          titleSpacing: c == null ? null : 0,
          leading: c == null
              ? null
              : IconButton(
                  tooltip: 'Close drawing',
                  icon: const Icon(Icons.close),
                  onPressed: _close,
                ),
          title: _Title(name: _name, controller: c),
          actions: [
            if (c != null && c.editable)
              _UndoRedo(controller: c, onUndo: _undo, onRedo: _redo),
            if (c != null && !compact) ..._wideActions(c, roomy: width >= 1000),
            if (c != null && compact) ..._compactActions(c),
            _FileMenu(
              onNew: _newDrawing,
              onOpen: _pick,
              onSave: c == null ? null : _save,
              onSaveAs: c == null ? null : _saveAs,
            ),
            const SizedBox(width: 8),
          ],
        ),
        endDrawer: c != null && compact
            ? Drawer(
                width: 320,
                child: SafeArea(child: CadLayerList(controller: c)),
              )
            : null,
        bottomNavigationBar: c != null && compact
            ? _CompactToolbar(controller: c)
            : null,
        body: body,
      ),
    );
  }

  List<Widget> _wideActions(CadViewController c, {required bool roomy}) => [
    _ToolSelector(controller: c),
    const SizedBox(width: 8),
    if (roomy) ...[
      IconButton(
        tooltip: 'Zoom out (−)',
        icon: const Icon(Icons.zoom_out),
        onPressed: () => c.zoomBy(0.8),
      ),
      IconButton(
        tooltip: 'Zoom in (+)',
        icon: const Icon(Icons.zoom_in),
        onPressed: () => c.zoomBy(1.25),
      ),
    ],
    IconButton(
      tooltip: 'Zoom extents (Home)',
      icon: const Icon(Icons.fit_screen),
      onPressed: c.zoomExtents,
    ),
    _DisplayMenu(controller: c),
    _InfoButton(controller: c, onPressed: _info),
    IconButton(
      tooltip: 'Properties and layers',
      icon: const Icon(Icons.view_sidebar_outlined),
      selectedIcon: const Icon(Icons.view_sidebar),
      isSelected: _showLayers,
      onPressed: () => _toggleLayers(false),
    ),
  ];

  List<Widget> _compactActions(CadViewController c) => [
    _InfoButton(controller: c, onPressed: _info),
    _DisplayMenu(controller: c),
  ];
}

class _Title extends StatelessWidget {
  const _Title({required this.name, required this.controller});
  final String? name;
  final CadViewController? controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c == null) return const Text('DartCAD');
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${name ?? 'Drawing'}${c.session.dirty ? ' •' : ''}',
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            c.drawing.format == CadFormat.unknown
                ? 'New drawing'
                : describeDrawing(c.drawing),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Undo and redo, labelled with what they'd change.
class _UndoRedo extends StatelessWidget {
  const _UndoRedo({
    required this.controller,
    required this.onUndo,
    required this.onRedo,
  });
  final CadViewController controller;
  final VoidCallback onUndo, onRedo;

  @override
  Widget build(BuildContext context) {
    final s = controller.session;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: s.canUndo ? 'Undo ${s.undoLabel}' : 'Undo',
            icon: const Icon(Icons.undo),
            onPressed: s.canUndo ? onUndo : null,
          ),
          IconButton(
            tooltip: s.canRedo ? 'Redo ${s.redoLabel}' : 'Redo',
            icon: const Icon(Icons.redo),
            onPressed: s.canRedo ? onRedo : null,
          ),
        ],
      ),
    );
  }
}

/// New, open (and save, where available).
class _FileMenu extends StatelessWidget {
  const _FileMenu({
    required this.onNew,
    required this.onOpen,
    this.onSave,
    this.onSaveAs,
  });
  final VoidCallback onNew, onOpen;
  final VoidCallback? onSave, onSaveAs;

  @override
  Widget build(BuildContext context) {
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.note_add_outlined, size: 18),
          shortcut: SingleActivator(
            LogicalKeyboardKey.keyN,
            meta: mac,
            control: !mac,
          ),
          onPressed: onNew,
          child: const Text('New drawing'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.folder_open, size: 18),
          shortcut: SingleActivator(
            LogicalKeyboardKey.keyO,
            meta: mac,
            control: !mac,
          ),
          onPressed: onOpen,
          child: const Text('Open…'),
        ),
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: const Icon(Icons.save_outlined, size: 18),
          shortcut: SingleActivator(
            LogicalKeyboardKey.keyS,
            meta: mac,
            control: !mac,
          ),
          onPressed: onSave,
          child: const Text('Save'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.save_as_outlined, size: 18),
          shortcut: SingleActivator(
            LogicalKeyboardKey.keyS,
            meta: mac,
            control: !mac,
            shift: true,
          ),
          onPressed: onSaveAs,
          child: const Text('Save as DXF…'),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        tooltip: 'File',
        icon: const Icon(Icons.folder_open),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}

/// Model space and the drawing's layouts (hidden when there are none).
class _SpaceMenu extends StatelessWidget {
  const _SpaceMenu({required this.controller});
  final CadViewController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final spaces = c.spaces;
        if (spaces.length < 2) return const SizedBox.shrink();
        return MenuAnchor(
          menuChildren: [
            for (final s in spaces)
              MenuItemButton(
                leadingIcon: Icon(
                  s is CadModelSpace
                      ? Icons.public
                      : Icons.insert_drive_file_outlined,
                  size: 18,
                ),
                trailingIcon: s == c.space
                    ? const Icon(Icons.check, size: 18)
                    : null,
                onPressed: () => c.space = s,
                child: Text('$s'),
              ),
          ],
          builder: (context, menu, _) => TextButton.icon(
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            icon: Icon(
              c.space is CadModelSpace
                  ? Icons.public
                  : Icons.insert_drive_file_outlined,
            ),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text('${c.space}', overflow: TextOverflow.ellipsis),
                  ),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ToolSelector extends StatelessWidget {
  const _ToolSelector({required this.controller, this.compact = false});
  final CadViewController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => SegmentedButton<CadTool>(
        showSelectedIcon: false,
        style: ButtonStyle(
          visualDensity: compact
              ? const VisualDensity(horizontal: -4, vertical: -2)
              : VisualDensity.compact,
          padding: compact
              ? const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 4),
                )
              : null,
        ),
        segments: [
          if (c.editable)
            const ButtonSegment(
              value: CadTool.select,
              icon: Icon(Icons.near_me_outlined, size: 18),
              tooltip: 'Select',
            ),
          const ButtonSegment(
            value: CadTool.pan,
            icon: Icon(Icons.pan_tool_outlined, size: 18),
            tooltip: 'Pan',
          ),
          // Pinch does this on phones, and the bar has no room for it.
          if (!compact)
            const ButtonSegment(
              value: CadTool.zoomWindow,
              icon: Icon(Icons.crop_free, size: 18),
              tooltip: 'Zoom to box (Z)',
            ),
          const ButtonSegment(
            value: CadTool.measure,
            icon: Icon(Icons.straighten, size: 18),
            tooltip: 'Measure (DI)',
          ),
        ],
        selected: {c.tool},
        onSelectionChanged: (s) => c.tool = s.first,
      ),
    );
  }
}

/// Lineweights and paper colour.
class _DisplayMenu extends StatelessWidget {
  const _DisplayMenu({required this.controller});
  final CadViewController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => MenuAnchor(
        menuChildren: [
          CheckboxMenuButton(
            value: c.showLineweights,
            onChanged: c.displayList.unitsPerMm == null
                ? null
                : (v) => c.showLineweights = v ?? true,
            child: const Text('Show lineweights'),
          ),
          CheckboxMenuButton(
            value: c.darkBackground,
            onChanged: (v) => c.darkBackground = v ?? true,
            child: const Text('Dark background'),
          ),
        ],
        builder: (context, menu, _) => IconButton(
          tooltip: 'Display',
          icon: const Icon(Icons.tune),
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      ),
    );
  }
}

class _InfoButton extends StatelessWidget {
  const _InfoButton({required this.controller, required this.onPressed});
  final CadViewController controller;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final n = problemCount(controller.drawing);
    return IconButton(
      tooltip: n == 0
          ? 'Drawing info'
          : 'Drawing info ($n reader ${n == 1 ? 'message' : 'messages'})',
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: n > 0,
        smallSize: 8,
        child: const Icon(Icons.info_outline),
      ),
    );
  }
}

/// Bottom bar on narrow screens.
class _CompactToolbar extends StatelessWidget {
  const _CompactToolbar({required this.controller});
  final CadViewController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return BottomAppBar(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _SpaceMenu(controller: c),
            ),
          ),
          _ToolSelector(controller: c, compact: true),
          if (c.editable)
            IconButton(
              tooltip: 'Draw and modify',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showCommandSheet(context, c),
            ),
          IconButton(
            tooltip: 'Zoom extents',
            icon: const Icon(Icons.fit_screen),
            onPressed: c.zoomExtents,
          ),
          IconButton(
            tooltip: 'Layers',
            icon: const Icon(Icons.layers_outlined),
            onPressed: () => Scaffold.of(context).openEndDrawer(),
          ),
        ],
      ),
    );
  }
}

/// What the current tool wants next, and the measurement result.
class _ToolHint extends StatelessWidget {
  const _ToolHint({required this.controller, this.showCommand = false});
  final CadViewController controller;

  /// Also shows the running command's prompt and options (phones, which
  /// have no command line).
  final bool showCommand;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final theme = Theme.of(context);
    final touch = const {
      TargetPlatform.iOS,
      TargetPlatform.android,
    }.contains(defaultTargetPlatform);
    final verb = touch ? 'Tap' : 'Click';
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final m = c.measurement;
        final cmd = c.command;
        if (showCommand && cmd != null) {
          return _CommandPill(controller: c, verb: verb);
        }
        final String? text = switch (c.tool) {
          CadTool.pan || CadTool.select => null,
          CadTool.zoomWindow => 'Drag a box to zoom to it',
          CadTool.measure when m != null =>
            '${c.formatLength(m.distance)}   '
                'Δx ${c.formatLength(m.dx)}   Δy ${c.formatLength(m.dy)}   '
                '${m.angleDegrees.toStringAsFixed(1)}°',
          CadTool.measure when c.measureFrom != null =>
            '$verb the second point',
          CadTool.measure => '$verb the first point · snaps to vertices',
        };
        if (text == null) return const SizedBox.shrink();
        return Center(
          child: Material(
            elevation: 2,
            color: theme.colorScheme.inverseSurface,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: SelectableText(
                      text,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onInverseSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Done (Esc)',
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                    color: theme.colorScheme.onInverseSurface,
                    icon: const Icon(Icons.close),
                    onPressed: () => c.tool = c.defaultTool,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Space, units and pointer coordinates under the canvas.
class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.controller});
  final CadViewController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final units = c.unitLabel;
          return Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    _SpaceTabs(controller: c),
                    Flexible(
                      child: Text(
                        '${units.isEmpty ? '' : '$units · '}'
                        '${c.visibleLayerCount}/${c.layers.length} layers'
                        '${c.selection.isEmpty ? '' : '  ·  ${c.selection.length} selected'}',
                        style: style,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              // Coordinates and mode toggles scroll rather than overflow
              // in narrow windows.
              Flexible(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: Row(
                    children: [
                      ValueListenableBuilder(
                        valueListenable: c.pointer,
                        builder: (context, p, _) {
                          if (p == null) return const SizedBox.shrink();
                          final at = p.point;
                          return Text(
                            'X ${c.formatCoordinate(at.dx)}   '
                            'Y ${c.formatCoordinate(at.dy)}',
                            style: style,
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      _Toggle(
                        label: 'GRID',
                        tooltip: 'Grid display (F7)',
                        on: c.gridOn,
                        onTap: c.toggleGrid,
                      ),
                      _Toggle(
                        label: 'SNAP',
                        tooltip: 'Snap to grid (F9)',
                        on: c.gridSnapOn,
                        onTap: c.toggleGridSnap,
                      ),
                      _Toggle(
                        label: 'POLAR',
                        tooltip: 'Polar tracking, 45° (F10)',
                        on: c.polarOn,
                        onTap: c.togglePolar,
                      ),
                      _Toggle(
                        label: 'OSNAP',
                        tooltip: 'Object snap (F3)',
                        on: c.osnapOn,
                        onTap: c.toggleOsnap,
                      ),
                      _Toggle(
                        label: 'ORTHO',
                        tooltip: 'Ortho mode (F8)',
                        on: c.orthoOn,
                        onTap: c.toggleOrtho,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A status-bar mode toggle (OSNAP, ORTHO).
class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.tooltip,
    required this.on,
    required this.onTap,
  });
  final String label, tooltip;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? theme.colorScheme.primaryContainer : null,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: on
                  ? theme.colorScheme.onPrimaryContainer
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight: on ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

/// The running command on phones: prompt, options, a way to type a value,
/// Enter and Cancel.
class _CommandPill extends StatelessWidget {
  const _CommandPill({required this.controller, required this.verb});
  final CadViewController controller;
  final String verb;

  Future<void> _typeValue(BuildContext context) async {
    final c = controller;
    final v = await promptText(
      context,
      title: c.command?.prompt ?? '',
      hint: 'Value, x,y or @dx,dy',
    );
    if (v != null) c.commandInput(v);
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final cmd = c.command!;
    final theme = Theme.of(context);
    final on = theme.colorScheme.onInverseSurface;
    return Center(
      child: Material(
        elevation: 2,
        color: theme.colorScheme.inverseSurface,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Text(
                '${cmd.name}: ${cmd.prompt}',
                style: theme.textTheme.bodyMedium?.copyWith(color: on),
              ),
              for (final k in cmd.keywords)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: on),
                  onPressed: () => c.commandInput(k),
                  child: Text(k),
                ),
              IconButton(
                tooltip: 'Type a value',
                iconSize: 18,
                color: on,
                icon: const Icon(Icons.keyboard_outlined),
                onPressed: () => _typeValue(context),
              ),
              IconButton(
                tooltip: 'Enter',
                iconSize: 18,
                color: on,
                icon: const Icon(Icons.keyboard_return),
                onPressed: c.enter,
              ),
              IconButton(
                tooltip: 'Cancel',
                iconSize: 18,
                color: on,
                icon: const Icon(Icons.close),
                onPressed: c.cancel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Model and layout tabs, as along the bottom of AutoCAD's drawing area.
class _SpaceTabs extends StatelessWidget {
  const _SpaceTabs({required this.controller});
  final CadViewController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final spaces = c.spaces;
    if (spaces.length < 2) {
      return Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Text('Model', style: Theme.of(context).textTheme.labelMedium),
      );
    }
    final theme = Theme.of(context);
    return Flexible(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final s in spaces)
              Padding(
                padding: const EdgeInsets.only(right: 2),
                child: InkWell(
                  borderRadius: BorderRadius.circular(4),
                  onTap: () => c.space = s,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: s == c.space
                          ? theme.colorScheme.secondaryContainer
                          : null,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '$s',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: s == c.space
                            ? theme.colorScheme.onSecondaryContainer
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: s == c.space ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(width: 10),
          ],
        ),
      ),
    );
  }
}
