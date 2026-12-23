import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'part_sketch.dart';
import 'sketch_model.dart';
import 'sketch_view.dart';
import 'sketch_widgets.dart';

/// The sketch that is open with its tools, over the 3D view.
class PartSketchView extends StatefulWidget {
  const PartSketchView({super.key, required this.sketching});

  final PartSketching sketching;

  @override
  State<PartSketchView> createState() => _PartSketchViewState();
}

class _PartSketchViewState extends State<PartSketchView> {
  final _menu = GlobalKey<CadContextMenuState>();
  final _focus = FocusNode(debugLabel: 'sketch');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.sketching,
    builder: (context, _) {
      final sketch = widget.sketching.sketch;
      if (sketch == null) return const SizedBox.shrink();
      final m = sketch.model;
      void fit() => sketch.view.currentState?.fit();
      void use(SketchTool t) {
        m.tool = t;
        _focus.requestFocus();
      }

      return Stack(
        key: ObjectKey(sketch),
        children: [
          Positioned.fill(
            // In colours that show on the paper, not on the panels.
            child: Theme(
              data: appTheme(
                widget.sketching.drawing.darkBackground
                    ? Brightness.dark
                    : Brightness.light,
              ),
              child: Builder(
                builder: (context) => SketchView(
                  key: sketch.view,
                  model: m,
                  format: (c) => sketchSize(context, c),
                  focusNode: _focus,
                  onLook: sketch.look,
                  onContextMenu: (at) => _menu.currentState?.open(
                    at,
                    sketchMenuItems(this.context, m, onTool: use, onFit: fit),
                  ),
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
              child: SketchToolBar(model: m, onTool: use, onFit: fit),
            ),
          ),
          Positioned.fill(
            child: CadContextMenu(key: _menu, child: const SizedBox.expand()),
          ),
        ],
      );
    },
  );
}
