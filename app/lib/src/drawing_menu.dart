import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show PartSource, isForeignSolid;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'layout_menu.dart';
import 'parts.dart';
import 'properties_panel.dart';
import 'scene_pane.dart';
import 'shortcuts.dart';
import 'tools.dart';

/// What a right-click in the drawing offers: what can be done to the
/// selection, or to the drawing when nothing is selected.
class DrawingMenu {
  DrawingMenu({
    required this.context,
    required this.controller,
    required this.scene,
    required this.canPaste,
    required this.onCut,
    required this.onCopy,
    required this.onCopyBase,
    required this.onPaste,
    required this.onZoomExtents,
    required this.onChangeView,
    required this.onPlan,
    required this.onInfo,
    required this.onDone,
    this.onProperties,
  });

  /// Outlives the menu: dialogs open from it.
  final BuildContext context;
  final CadViewController controller;

  /// The turned view, when the menu opens in that.
  final CadSceneController? scene;

  final bool canPaste;
  final VoidCallback onCut, onCopy, onCopyBase, onPaste;
  final VoidCallback onZoomExtents, onPlan, onInfo;
  final ChangeView onChangeView;

  /// Shows the properties; null where there is no place for them.
  final VoidCallback? onProperties;

  /// Called after any item has done its work.
  final VoidCallback onDone;

  AppLocalizations get _l => appL10n(context);
  DartCadViewerLocalizations get _s => cadL10n(context);

  /// What most work on a selection starts with; the rest of the commands
  /// that change objects are in a menu of their own.
  static const _first = ['ERASE', 'MOVE', 'COPY', 'ROTATE', 'SCALE', 'MIRROR'];

  Widget _item(
    String label,
    VoidCallback? onPressed, {
    Widget? icon,
    LogicalKeyboardKey? key,
    bool shift = false,
  }) {
    return MenuItemButton(
      leadingIcon: SizedBox(width: 16, child: icon),
      // Only shown: the page listens for the keys.
      shortcut: key == null ? null : platformShortcut(key, shift: shift),
      onPressed: onPressed == null
          ? null
          : () {
              onPressed();
              onDone();
            },
      child: Text(label),
    );
  }

  Widget _command(String command, {String? label}) {
    return _item(
      label ?? commandLabel(command, _s),
      () => controller.runCommand(command),
      icon: tools[command]?.iconWidget(),
    );
  }

  Widget _submenu(String label, List<Widget> items, {required IconData icon}) =>
      CadSubmenu(icon: Icon(icon, size: 16), items: items, child: Text(label));

  /// The groups of items, with lines between those that have any.
  List<Widget> items() {
    final selected = controller.selection.isNotEmpty;
    final groups = [
      _again(),
      if (selected) _edit(),
      _clipboard(selected),
      if (selected) ...[
        _change(),
        _choose(),
        [_zoom(), _zoomSelection()],
      ] else ...[
        _space(),
        _view(),
      ],
      _end(selected),
    ];
    final out = <Widget>[];
    for (final g in groups) {
      if (g.isEmpty) continue;
      if (out.isNotEmpty) out.add(const CadMenuDivider());
      out.addAll(g);
    }
    return out;
  }

  List<Widget> _again() {
    final c = controller, last = c.lastCommand;
    final undo = c.undoLabel, redo = c.session.redoLabel;
    return [
      if (last != null)
        _item(
          _l.repeatCommand(last),
          () => c.runCommand(last),
          icon: const Icon(Icons.replay, size: 16),
        ),
      _item(
        undo == null ? _l.undo : _l.undoNamed(undo),
        c.canUndo ? () => c.runCommand('U') : null,
        icon: const Icon(Icons.undo, size: 16),
        key: LogicalKeyboardKey.keyZ,
      ),
      if (c.session.canRedo)
        _item(
          redo == null ? _l.redo : _l.redoNamed(redo),
          () => c.runCommand('REDO'),
          icon: const Icon(Icons.redo, size: 16),
          key: LogicalKeyboardKey.keyZ,
          shift: true,
        ),
    ];
  }

  /// What only the one object selected has.
  List<Widget> _edit() {
    final c = controller;
    final e = c.selection.length == 1 ? c.selection.single : null;
    if (e == null) return const [];
    final block = e is CadInsert ? c.drawing.block(e.block) : null;
    final part = partIn(c.drawing, [e]);
    const pencil = Icon(Icons.edit_outlined, size: 16);
    return [
      if (part != null && part.kind == PartSource.solidsKind)
        _item(
          _l.editPart,
          () => c.runCommand('SOLIDS'),
          icon: const Icon(Icons.view_in_ar, size: 16),
        )
      // Another program's solid may be sheet metal too.
      else if (part != null || block != null && isForeignSolid(block))
        _item(
          _l.editPart,
          () => c.runCommand('SHEETMETAL'),
          icon: const Icon(Icons.layers_outlined, size: 16),
        ),
      if (e is CadInsert && e.attributes.isNotEmpty)
        _item(
          _l.editAttributes,
          () => editAttributesDialog(context, c, e),
          icon: pencil,
        ),
      if (c.canEditBlock(e)) _command('BEDIT'),
      if (e is CadAttributeDefinition)
        _item(
          _l.editDefinition,
          () => editEntityDialog(context, c, e),
          icon: pencil,
        )
      else if (e is CadText || e is CadMText)
        _item(_l.editText, () => editEntityDialog(context, c, e), icon: pencil),
      if (e is CadPolyline) _command('PEDIT'),
      if (e is CadDimension)
        _item(
          _l.dimStyleEdit,
          () => c.runCommand('DIMSTYLE'),
          icon: const Icon(Icons.straighten, size: 16),
        ),
      if (e is CadViewport) ...[
        _item(
          _s.keywordLock,
          () => c.changeViewport(e, copyViewport(e, locked: !e.locked)),
          icon: Icon(e.locked ? Icons.check : Icons.lock_outline, size: 16),
        ),
        _command('VPSET'),
        _command('VPLAYER'),
        _command('VPCLIP'),
      ],
    ];
  }

  List<Widget> _clipboard(bool selected) => [
    if (selected) ...[
      _item(
        _l.cut,
        onCut,
        icon: tools['_cut']?.iconWidget(),
        key: LogicalKeyboardKey.keyX,
      ),
      _item(
        _s.commandCopy,
        onCopy,
        icon: tools['_copy']?.iconWidget(),
        key: LogicalKeyboardKey.keyC,
      ),
      _item(
        commandLabel('COPYBASE', _s),
        onCopyBase,
        icon: tools['COPYBASE']?.iconWidget(),
      ),
    ],
    if (selected || canPaste)
      _item(
        _l.undoPaste,
        canPaste ? onPaste : null,
        icon: tools['_paste']?.iconWidget(),
        key: LogicalKeyboardKey.keyV,
      ),
    if (canPaste) _command('PASTEORIG'),
  ];

  List<Widget> _change() => [
    for (final command in _first)
      _command(command, label: command == 'COPY' ? _s.helpCopy : null),
    _submenu(_l.paletteModify, [
      for (final it in modifyItems)
        if (!_first.contains(it.command)) _command(it.command),
    ], icon: Icons.tune),
  ];

  List<Widget> _choose() {
    final c = controller;
    final layers = {for (final e in c.selection) e.props.layer};
    return [
      _submenu(
        layers.length == 1 ? '${_l.propLayer}: ${layers.single}' : _l.layersTab,
        _layerItems(layers),
        icon: Icons.layers_outlined,
      ),
      _command('SELECTSIMILAR'),
      _command('ISOLATEOBJECTS'),
      _command('HIDEOBJECTS'),
      if (c.hiddenCount > 0) _command('UNISOLATEOBJECTS'),
      _item(_l.deselectAll, c.clearSelection),
    ];
  }

  List<Widget> _layerItems(Set<String> layers) {
    final c = controller;
    final one = layers.length == 1 ? layers.single : null;
    final isCurrent = one?.toUpperCase() == c.currentLayer.toUpperCase();
    return [
      _item(
        _s.makeLayerCurrent,
        one == null || isCurrent ? null : () => c.currentLayer = one,
        icon: const Icon(Icons.check_circle_outline, size: 16),
      ),
      _item(
        _s.showOnlyThisLayer,
        one == null ? null : () => c.soloLayer(one),
        icon: const Icon(Icons.center_focus_strong, size: 16),
      ),
      _item(
        _l.turnOffLayer,
        () => c.runCommand('LAYOFF'),
        icon: const Icon(Icons.visibility_off_outlined, size: 16),
      ),
      _item(
        _s.freezeLayer,
        one == null || isCurrent ? null : () => c.setLayerFrozen(one, true),
        icon: const Icon(Icons.ac_unit, size: 16),
      ),
      _item(
        _s.lockLayer,
        one == null ? null : () => c.setLayerLocked(one, true),
        icon: const Icon(Icons.lock_outline, size: 16),
      ),
    ];
  }

  /// Where the menu was opened: a block, a viewport or a sheet.
  List<Widget> _space() {
    final c = controller;
    return [
      if (c.editedBlock != null)
        _item(
          _l.closeBlock,
          c.closeBlock,
          icon: const Icon(Icons.close, size: 16),
        ),
      if (c.activeViewport != null)
        _item(
          _l.viewportLeave,
          c.leaveViewport,
          icon: const Icon(Icons.close, size: 16),
        )
      else if (c.layout case final layout?) ...[
        for (final it in layoutItems) _command(it.command),
        _submenu(
          layout.name,
          layoutMenuItems(context, c, layout),
          icon: Icons.description_outlined,
        ),
      ],
      _submenu(_l.paletteDraw, [
        for (final it in drawItems) _command(it.command),
      ], icon: Icons.draw_outlined),
      _item(_l.selectAll, c.selectAll, key: LogicalKeyboardKey.keyA),
      if (c.hiddenCount > 0) _command('UNISOLATEOBJECTS'),
    ];
  }

  Widget _zoom() => _item(
    _l.zoomExtents,
    onZoomExtents,
    icon: tools['_zoomExtents']?.iconWidget(),
  );

  Widget _zoomSelection() => _item(
    _l.zoomSelection,
    controller.zoomToSelection,
    icon: tools['_zoomSelection']?.iconWidget(),
  );

  List<Widget> _view() => [
    _zoom(),
    if (scene == null)
      _item(
        _l.toolPan,
        () => controller.tool = CadTool.pan,
        icon: const Icon(Icons.pan_tool_outlined, size: 16),
      ),
    if (controller.space is CadModelSpace) ...[
      _submenu(_l.viewFrom, viewItems(_l, _changeView), icon: Icons.view_in_ar),
      _submenu(
        _l.displayMenu,
        styleItems(_l, scene, _changeView),
        icon: Icons.contrast,
      ),
    ],
    if (scene != null)
      _item(_l.backToPlan, onPlan, icon: const Icon(Icons.close, size: 16)),
  ];

  void _changeView(void Function(CadSceneController scene) change) {
    onChangeView(change);
    onDone();
  }

  List<Widget> _end(bool selected) => [
    if (!selected)
      _item(
        _l.drawingInfo,
        onInfo,
        icon: const Icon(Icons.info_outline, size: 16),
        key: LogicalKeyboardKey.keyI,
      ),
    if (onProperties case final show?)
      _item(_l.propertiesTab, show, icon: const Icon(Icons.list_alt, size: 16)),
  ];
}
