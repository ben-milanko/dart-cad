import 'dart:io' show Directory, File;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'info_dialog.dart';
import 'recent_files.dart';
import 'start_view.dart';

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
  String? _error;
  String? _loading;
  bool _showLayers = true;
  bool _dragging = false;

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
    super.dispose();
  }

  Future<void> _pick() async {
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
      setState(() {
        _controller = CadViewController(
          drawing,
          darkBackground: old?.darkBackground ?? true,
        )..showLineweights = old?.showLineweights ?? true;
        _name = name;
        _error = errors == 0
            ? null
            : 'Parts of this drawing could not be read ($errors '
                  '${errors == 1 ? 'error' : 'errors'}). See drawing info.';
      });
      old?.dispose();
      if (path != null) widget.recents.add(path);
    } on CadOpenException catch (e) {
      setState(() => _error = '$name: ${e.message}');
    } catch (e) {
      setState(() => _error = 'Could not read $name: $e');
    } finally {
      if (mounted) setState(() => _loading = null);
    }
  }

  void _close() {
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
                      onOpenRecent: _openPath,
                      recents: widget.recents,
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: Stack(
                            children: [
                              Positioned.fill(child: CadView(controller: c)),
                              Positioned(
                                top: 12,
                                left: 12,
                                right: 12,
                                child: _ToolHint(controller: c),
                              ),
                            ],
                          ),
                        ),
                        if (!compact) _StatusBar(controller: c),
                      ],
                    ),
            ),
            if (c != null && !compact && _showLayers) ...[
              const VerticalDivider(width: 1),
              SizedBox(
                width: 280,
                child: Material(
                  color: theme.colorScheme.surfaceContainerLow,
                  child: CadLayerList(controller: c),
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
                  'Drop a DWG or DGN file to open it',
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
            if (c != null && !compact) ..._wideActions(c, roomy: width >= 1000),
            if (c != null && compact) ..._compactActions(c),
            IconButton(
              tooltip: 'Open drawing',
              icon: const Icon(Icons.folder_open),
              onPressed: _pick,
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
    _SpaceMenu(controller: c),
    const SizedBox(width: 8),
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
      tooltip: 'Zoom extents (F)',
      icon: const Icon(Icons.fit_screen),
      onPressed: c.zoomExtents,
    ),
    _DisplayMenu(controller: c),
    _InfoButton(controller: c, onPressed: _info),
    IconButton(
      tooltip: 'Layers',
      icon: const Icon(Icons.layers_outlined),
      selectedIcon: const Icon(Icons.layers),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name ?? 'Drawing', overflow: TextOverflow.ellipsis),
        Text(
          describeDrawing(c.drawing),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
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
        segments: const [
          ButtonSegment(
            value: CadTool.pan,
            icon: Icon(Icons.pan_tool_outlined, size: 18),
            tooltip: 'Pan',
          ),
          ButtonSegment(
            value: CadTool.zoomWindow,
            icon: Icon(Icons.crop_free, size: 18),
            tooltip: 'Zoom to box (Z)',
          ),
          ButtonSegment(
            value: CadTool.measure,
            icon: Icon(Icons.straighten, size: 18),
            tooltip: 'Measure (M)',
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
  const _ToolHint({required this.controller});
  final CadViewController controller;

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
        final String? text = switch (c.tool) {
          CadTool.pan => null,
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
                    onPressed: () => c.tool = CadTool.pan,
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
              Text(
                '${c.space}'
                '${units.isEmpty ? '' : ' · $units'}'
                ' · ${c.visibleLayerCount}/${c.layers.length} layers',
                style: style,
              ),
              const Spacer(),
              ValueListenableBuilder(
                valueListenable: c.pointer,
                builder: (context, p, _) {
                  if (p == null) return const SizedBox.shrink();
                  final at = p.point;
                  return Text(
                    '${p.snap != null ? 'Snap  ' : ''}'
                    'X ${c.formatCoordinate(at.dx)}   '
                    'Y ${c.formatCoordinate(at.dy)}',
                    style: style,
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
