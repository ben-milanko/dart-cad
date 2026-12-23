import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'dock.dart';
import 'dock_layout.dart';
import 'part_widgets.dart';
import 'preferences.dart';
import 'shortcuts.dart';
import 'sketch_model.dart';
import 'sketch_view.dart';
import 'sketch_widgets.dart';

/// Draws and constrains the sketch behind a part.
class SketchPage extends StatefulWidget {
  const SketchPage({
    super.key,
    required this.model,
    required this.onFinish,
    this.startHint,
    this.ground = const [],
  });

  final SketchModel model;

  /// Takes the finished sketch. Returns why it can't be used, or null, which
  /// closes the page.
  final String? Function(Sketch) onFinish;

  /// What to draw, shown until something is, where something new starts from
  /// the sketch.
  final String? startHint;

  /// What it is drawn on, shown behind it: lines through these points.
  final List<List<(double, double)>> ground;

  @override
  State<SketchPage> createState() => _SketchPageState();
}

class _SketchPageState extends State<SketchPage> {
  final _view = GlobalKey<SketchViewState>();
  final _menu = GlobalKey<CadContextMenuState>();
  final _focus = FocusNode();
  late final DockLayout _dock;
  SketchModel get _m => widget.model;

  /// Why finishing was refused, until something changes.
  String? _problem;

  @override
  void initState() {
    super.initState();
    _dock = DockLayout(
      key: 'dockSketch',
      preferences: Preferences.of(context),
      defaults: const {
        DockSide.end: [
          ['constraints'],
        ],
      },
    );
    _m.addListener(_changed);
  }

  @override
  void dispose() {
    _m.removeListener(_changed);
    _focus.dispose();
    _dock.dispose();
    super.dispose();
  }

  void _changed() => setState(() => _problem = null);

  void _finish() {
    final problem = widget.onFinish(_m.sketch);
    if (problem == null) {
      Navigator.pop(context);
    } else {
      setState(() => _problem = problem);
    }
  }

  void _tool(SketchTool t) {
    _m.tool = t;
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final message = sketchMessage(context, _m, problem: _problem);
    final canvas = Stack(
      children: [
        Positioned.fill(
          child: SketchView(
            key: _view,
            model: _m,
            format: (c) => sketchSize(context, c),
            ground: widget.ground,
            focusNode: _focus,
            onContextMenu: (at) => _menu.currentState?.open(
              at,
              sketchMenuItems(
                context,
                _m,
                onTool: _tool,
                onFit: () => _view.currentState?.fit(),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: 8,
          start: 8,
          end: 8,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: SketchToolBar(
              model: _m,
              onTool: _tool,
              onFit: () => _view.currentState?.fit(),
            ),
          ),
        ),
        PositionedDirectional(
          bottom: 8,
          start: 16,
          end: 16,
          child: IgnorePointer(
            child: Text(
              sketchHint(context, _m, start: widget.startHint),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CadContextMenu(key: _menu, child: const SizedBox.expand()),
        ),
      ],
    );

    final panels = [
      DockPanel(
        id: 'constraints',
        title: l.sketchConstraints,
        builder: (_) => SketchPanel(_m),
      ),
    ];
    return CallbackShortcuts(
      bindings: undoShortcuts(_m.undo, _m.redo),
      child: PopScope(
        canPop: !_m.dirty,
        onPopInvokedWithResult: (popped, _) async {
          if (popped) return;
          if (await askDiscard(context) && context.mounted) {
            Navigator.pop(context);
          }
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(l.sketch),
            actions: [
              IconButton(
                tooltip: tipWithShortcut(l.undo, LogicalKeyboardKey.keyZ),
                icon: const Icon(Icons.undo),
                onPressed: _m.canUndo ? _m.undo : null,
              ),
              IconButton(
                tooltip: tipWithShortcut(
                  l.redo,
                  LogicalKeyboardKey.keyZ,
                  shift: true,
                ),
                icon: const Icon(Icons.redo),
                onPressed: _m.canRedo ? _m.redo : null,
              ),
              if (wide) DockMenuButton(layout: _dock, panels: panels),
              const SizedBox(width: 8),
              FilledButton(onPressed: _finish, child: Text(l.sketchFinish)),
              const SizedBox(width: 12),
            ],
          ),
          body: Column(
            children: [
              if (message != null)
                Material(
                  color: theme.colorScheme.errorContainer,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Text(
                      message,
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: wide
                    ? DockArea(
                        layout: _dock,
                        sideWidth: CadDensity.of(context).dense ? 270 : 320,
                        panels: panels,
                        child: canvas,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 3, child: canvas),
                          const Divider(height: 1),
                          Expanded(flex: 2, child: SketchPanel(_m)),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
