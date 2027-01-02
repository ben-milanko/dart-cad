import 'dart:async' show scheduleMicrotask, unawaited;
import 'dart:io'
    show File, FileSystemEntity, FileSystemException, PathNotFoundException;
import 'dart:ui' show AppExitResponse;

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart'
    show CadDisplayListBuilder, outlineFontsOf;
import 'package:cad_model/cad_model.dart';
import 'package:cad_pdf/cad_pdf.dart';
import 'package:cad_scan/cad_scan.dart' show scanFormatOf;
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_pdf_editor/dart_pdf_editor.dart'
    show PdfReader, PdfReaderFeatures;
import 'package:dart_pdf_printing/dart_pdf_printing.dart';
import 'package:dart_pdf_tabs/dart_pdf_tabs.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_cos/pdf_cos.dart' show CosPasswordException;
import 'package:pdf_document/pdf_document.dart' show PdfDocument;
import 'package:share_plus/share_plus.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'agent/agent_access.dart';
import 'agent/agent_dialogs.dart';
import 'agent/person_only.dart';
import 'app_language.dart';
import 'assembly_model.dart';
import 'assembly_panel.dart';
import 'background_dialog.dart';
import 'block_panel.dart';
import 'cad_icons.dart';
import 'command_line.dart';
import 'command_menu.dart';
import 'command_sheet.dart';
import 'corner_bar.dart';
import 'device_fonts.dart' show fontFolders;
import 'crash_note_dialog.dart';
import 'cut_bar.dart';
import 'dim_style_dialog.dart';
import 'dock.dart';
import 'dock_layout.dart';
import 'devtools.dart';
import 'devtools_panel.dart';
import 'document_tab.dart';
import 'drawing_links.dart';
import 'drawing_menu.dart';
import 'dwg_copy.dart';
import 'export_file.dart';
import 'file_drop.dart';
import 'history_tree.dart';
import 'info_dialog.dart';
import 'inset_border.dart';
import 'lasercut.dart';
import 'layout_menu.dart';
import 'link_panel.dart';
import 'linked_files.dart';
import 'notices.dart';
import 'open_session.dart';
import 'opened_files.dart';
import 'paper_page.dart';
import 'paper_trace.dart';
import 'part_editing.dart';
import 'part_editing_bar.dart';
import 'part_sketch.dart';
import 'part_sketch_view.dart';
import 'part_widgets.dart' show askChoice, askDiscard;
import 'parts.dart';
import 'pdf_export.dart';
import 'pdf_page.dart';
import 'photo_page.dart';
import 'preferences.dart';
import 'properties_panel.dart';
import 'recent_files.dart';
import 'ribbon.dart';
import 'safe_save.dart';
import 'sample_model.dart';
import 'scan_legend.dart';
import 'scan_open.dart';
import 'scene_pane.dart';
import 'sheet_context_menu.dart';
import 'sheet_metal_model.dart';
import 'sheet_metal_page.dart';
import 'sheet_part_dialogs.dart';
import 'sheet_toolbar.dart';
import 'shortcuts.dart';
import 'show_in_folder.dart';
import 'shx_fonts.dart';
import 'sibling_files.dart';
import 'sketch_model.dart';
import 'sketch_page.dart';
import 'solid_model.dart';
import 'solid_editing.dart';
import 'solid_editing_bar.dart';
import 'solid_files.dart';
import 'solids_page.dart';
import 'solids_panel.dart';
import 'start_view.dart';
import 'system_fonts.dart';
import 'tab_widgets.dart';
import 'text_prompt.dart';
import 'text_style_dialog.dart';
import 'tools.dart';
import 'unload_guard.dart';
import 'view_styles.dart';
import 'viewport_panel.dart';
import 'windows.dart';
import 'workshop_drawing.dart';

/// Below this width the layer panel becomes a drawer and the tools move to
/// a bottom bar.
const _compactWidth = 720.0;

enum _OverwriteChoice { cancel, copy, overwrite }

/// What to do with unsaved edits on closing.
enum _CloseChoice { save, dontSave }

enum _TabAction {
  showInFolder,
  newWindow,
  close,
  closeOthers,
  closeRight,
  closeAll,
  sortByName,
  newView,
}

/// What the pages of all windows share.
class SharedTools extends ChangeNotifier {
  SharedTools({AgentAccess? agents}) : agents = agents ?? AgentAccess();

  /// One, so that two saves of the same file can't mix.
  final saver = SafeSaver();
  final fonts = ShxFonts();

  /// All that text can be put in, [fonts] among them.
  late final systemFonts = SystemFonts(fonts);

  /// The way in for agents, one for all windows.
  final AgentAccess agents;

  /// Entities copied with Cmd/Ctrl+C, pasted with Cmd/Ctrl+V.
  final clipboard = ValueNotifier<CadClipboard?>(null);

  /// The drawings that were read, for each to be open only once: a second tab
  /// is another view of it.
  final files = <OpenFile>{};

  // Include tabs waiting to be read, which aren't in files yet.
  final _pages = <_ViewerPageState>{};

  @visibleForTesting
  Future<void> Function(XFile, String)? download;

  /// A file has got another name or number of views. Told a little later,
  /// because a window may just be going away.
  void changed() => scheduleMicrotask(notifyListeners);
}

class ViewerPage extends StatefulWidget {
  const ViewerPage({
    super.key,
    required this.recents,
    this.language,
    this.startupFile,
    this.openFiles = const [],
    this.firstRun = false,
    this.crashPrompt,
    this.shared,
    this.window,
    this.session,
  });

  final RecentFiles recents;

  /// The files of the last run, opened again, and where the open ones are
  /// remembered. Null does neither.
  final SessionWindow? session;

  /// The UI language the File menu's Language submenu sets (hidden when
  /// null).
  final AppLanguage? language;

  /// Opened on launch (desktop development, `--dart-define=CAD_FILE=...`).
  final String? startupFile;

  /// Opened on launch too: what the app was started with.
  final List<String> openFiles;

  /// Whether the app may be used for the first time. The sample model then
  /// opens if nothing else does, once.
  final bool firstRun;
  final CrashPrompt? crashPrompt;

  final SharedTools? shared;

  /// The window this is in, where there can be several.
  final AppWindow? window;

  @override
  State<ViewerPage> createState() => _ViewerPageState();
}

class _ViewerPageState extends State<ViewerPage>
    implements TabWindow, AgentWindow, OpensFiles {
  final _scaffold = GlobalKey<ScaffoldState>();
  late final _tabs = DocumentTabs<DocumentTab>()..addListener(_tabsChanged);
  final _strip = DocumentTabStripController(
    metrics: const DocumentTabStripMetrics(
      height: 30,
      maxTabWidth: 200,
      closeHideWidth: 84,
      buttonWidth: 30,
    ),
  );

  /// The tab on screen, and what is in it.
  DocumentTab? get _tab => _tabs.active;
  CadViewController? get _controller => _tab?.controller;
  String? get _name => _tab?.file.title;
  SheetMetalModel? get _part => _tab?.part;
  set _part(SheetMetalModel? part) => _tab?.part = part;
  RecognizedPart? get _recognized => _tab?.recognized;
  set _recognized(RecognizedPart? part) => _tab?.recognized = part;
  SolidModel? get _solids => _tab?.solids;
  set _solids(SolidModel? solids) => _tab?.solids = solids;
  CadSceneController? get _scene => _tab?.scene;

  /// For changing parts of the drawing on screen in the 3D view.
  PartEditing? get _editing {
    final tab = _tab, sketching = _sketching;
    return sketching == null ? null : tab!.editing ??= _editingFor(sketching);
  }

  /// For drawing sketches over that view.
  PartSketching? get _sketching {
    final tab = _tab, c = tab?.controller;
    return c == null ? null : tab!.sketching ??= PartSketching(c);
  }

  /// Ends the sketch that is open, if any, for something else. False when it
  /// says why it has to stay.
  bool _leaveSketch() => _sketching?.leave() ?? true;

  /// The tab that [_canvas] was last built for.
  DocumentTab? _shown;

  /// The drawing last on screen, which a PDF is imported into and new tabs
  /// take their settings from.
  DocumentTab? _lastDrawing;

  /// Round the drawing on screen, to keep a picture of it.
  final _canvas = GlobalKey();

  /// The sample model, when it opened by itself.
  DocumentTab? _welcome;

  /// Several tabs are being added, and only the last is to be shown.
  bool _adding = false;

  /// What went wrong with no tab open.
  String? _pageError;
  String? get _error => _tab == null ? _pageError : _tab!.error;
  set _error(String? error) {
    if (error != null) DevTools.instance.add(error, isError: true);
    if (_tab case final tab?) {
      tab.error = error;
    } else {
      _pageError = error;
    }
  }

  /// A PDF is being made.
  bool _makingPdf = false;
  bool _dragging = false;

  final _canvasFocus = FocusNode(debugLabel: 'drawing');

  /// Has the focus when no canvas can, for the shortcuts.
  final _pageFocus = FocusNode(debugLabel: 'page', skipTraversal: true);
  final _drawingMenu = GlobalKey<CadContextMenuState>();

  late final _shared = widget.shared ?? SharedTools();

  late final AppLifecycleListener _lifecycle;
  late final void Function() _removeUnloadGuard;
  bool _confirming = false;

  late final Preferences _preferences;
  late final SharedAids _aids;

  /// Where the panels around the drawing are.
  late final DockLayout _dock;

  @override
  void initState() {
    super.initState();
    _preferences = Preferences.of(context);
    _aids = SharedAids(_preferences);
    _dock = DockLayout(
      preferences: _preferences,
      json: widget.session?.layout,
      onSave: (json) => widget.session?.layout = json,
      defaults: const {
        DockSide.start: [
          ['history'],
          ['assembly'],
        ],
        DockSide.end: [
          ['properties', 'layers', 'viewports', 'blocks', 'links', 'devtools'],
        ],
        DockSide.bottom: [
          ['command'],
        ],
      },
      closedAtFirst: const {'blocks', 'links', 'devtools'},
    );
    _lifecycle = AppLifecycleListener(onExitRequested: _exitRequested);
    _removeUnloadGuard = guardUnload(() => _unsaved);
    HardwareKeyboard.instance.addHandler(_devToolsKey);
    _shared._pages.add(this);
    _shared.addListener(_filesChanged);
    _shared.agents.add(this, _preferences);
    OpenedFiles.add(this);
    _adding = true;
    final session = widget.session;
    for (final path in session?.paths ?? const <String>[]) {
      _tabs.add(_fileTab(path, fromLastRun: true), restored: true);
    }
    widget.window?.page = this;
    if (widget.window?.first case final tab?) receive(tab);
    final shown = _tabs.tabs.indexWhere((t) => t.path == session?.active);
    if (shown >= 0) _tabs.activate(shown);
    final f = widget.startupFile;
    if (f != null && f.isNotEmpty && !kIsWeb) _addFiles([_fileTab(f)]);
    if (!kIsWeb) _addFiles([for (final f in widget.openFiles) _fileTab(f)]);
    if (widget.firstRun &&
        _tabs.tabs.isEmpty &&
        _preferences.get<bool>(sampleShownKey) == null) {
      _preferences.set(sampleShownKey, true);
      _addFiles([_welcome = sampleTab()]);
    }
    _adding = false;
    // Reading needs the page's strings.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _tabsChanged();
      unawaited(
        widget.crashPrompt?.showWhenReady(
          context,
          busy: () => isBusy,
          open: () => widget.window?.isOpen ?? true,
        ),
      );
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_devToolsKey);
    if (widget.window?.page == this) widget.window!.page = null;
    _shared._pages.remove(this);
    _shared.agents.remove(this);
    OpenedFiles.remove(this);
    _watched?.changes.removeListener(_panelsChanged);
    _watchedLinks?.watch(this, null);
    _lifecycle.dispose();
    _removeUnloadGuard();
    _shared
      ..removeListener(_filesChanged)
      ..changed();
    if (widget.shared == null) _shared.systemFonts.dispose();
    _tabs
      ..removeListener(_tabsChanged)
      ..dispose();
    _strip.dispose();
    _canvasFocus.dispose();
    _aids.dispose();
    _panelSignal.dispose();
    _dock.dispose();
    _pageFocus.dispose();
    super.dispose();
  }

  // ---- For agents

  @override
  bool get isFront => widget.window?.isActive ?? true;

  @override
  List<DocumentTab> get openTabs => _tabs.tabs;

  @override
  DocumentTab? get shownTab => _tab;

  @override
  void showTab(DocumentTab tab) => _tabs.activate(_tabs.indexOf(tab));

  @override
  Map<String, ToolAction> get toolActions => switch (_controller) {
    final c? => _ribbonActions(c),
    null => {
      '_new': ToolAction(_newDrawing),
      '_open': ToolAction(_pick),
      '_sample': ToolAction(_openSample),
    },
  };

  @override
  bool get isBusy =>
      _makingPdf || (_tab?.reading ?? false) || _tab?.loading != null;

  @override
  RenderRepaintBoundary? get drawingBoundary =>
      (_tab?.pdf?.canvas ?? _canvas).currentContext?.findRenderObject()
          as RenderRepaintBoundary?;

  bool get _unsaved => _tabs.tabs.any((t) => t.isDirty);

  /// A tab was opened, closed, moved or shown.
  void _tabsChanged() {
    if (!mounted || _adding) return;
    final tab = _tab;
    if (_shown != tab) {
      // The old one is still on screen.
      _keepPreview();
      _shown = tab;
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusTab());
    }
    if (tab?.controller != null) _lastDrawing = tab;
    _aids.controller = tab?.controller;
    _watchPanels();
    setState(() {});
    if (tab != null && tab.read != null && !tab.reading) _read(tab);
    _remember();
  }

  /// The drawing on screen, and which panels it had: those for 3D parts, and
  /// the one for viewports.
  CadViewController? _watched;
  (bool, bool) _had = (false, false);
  final _panelSignal = _PanelSignal();

  static (bool, bool) _has(CadViewController c) =>
      (HistoryTree.hasParts(c), c.space is CadLayoutSpace);

  void _watchPanels() {
    final links = _linksOf(_tab);
    if (links != _watchedLinks) {
      _watchedLinks?.watch(this, null);
      _watchedLinks = links?..watch(this, _linksChanged);
    }
    final c = _tab?.controller;
    if (c == _watched) return;
    _watched?.changes.removeListener(_panelsChanged);
    _watched = c?..changes.addListener(_panelsChanged);
    _had = c == null ? (false, false) : _has(c);
  }

  /// The panel for parts comes with the first and goes with the last, and
  /// the one for viewports is only for layouts.
  void _panelsChanged() {
    // A panel can start a command that needs a point in the drawing.
    if (_watched?.command != null &&
        _watched?.command != _drawerCommand &&
        _scaffold.currentState?.isEndDrawerOpen == true) {
      _scaffold.currentState?.closeEndDrawer();
    }
    final has = _has(_watched!);
    if (has == _had || !mounted) return;
    _had = has;
    _panelSignal.fire();
  }

  void _filesChanged() {
    if (!mounted) return;
    setState(() {});
    _remember();
  }

  void _remember() {
    widget.session?.save([for (final t in _tabs.tabs) ?t.path], _tab?.path);
    widget.window?.title = _tab?.title ?? appL10n(context).appTitle;
  }

  /// Opens an empty window. Null where the app has only this one.
  VoidCallback? get _openWindow => switch (widget.window) {
    null => null,
    final w => () => w.windows.open(),
  };

  /// Round the row of tabs.
  final _row = GlobalKey();

  @override
  bool get isEmpty => _tabs.isEmpty;

  @override
  bool isOnly(DocumentTab tab) => _tabs.length == 1 && _tabs.contains(tab);

  @override
  int? slotAt(Offset point) {
    final box = _row.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final at = box.globalToLocal(point);
    if (!box.size.contains(at)) return null;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return _strip.insertionIndexAt(
      rtl ? box.size.width - at.dx : at.dx,
      _tabs.length,
    );
  }

  bool _canMove(DocumentTab tab) =>
      _tabs.contains(tab) && !tab.reading && tab.loading == null;

  @override
  bool release(DocumentTab tab) {
    if (!_canMove(tab)) return false;
    // What is being drawn isn't in the drawing yet, which says why.
    if (!(tab.sketching?.leave() ?? true)) return false;
    // It works in this window; the drawing has all it did.
    tab.editing
      ?..close()
      ..dispose();
    tab.editing = null;
    _keepPreview();
    tab.scene?.drawing.removeListener(_leaveScene);
    if (_lastDrawing == tab) _lastDrawing = null;
    tab.handOver();
    _tabs.remove([tab]);
    return true;
  }

  @override
  void receive(DocumentTab tab, [int? index]) {
    if (tab.controller case final c?) _setCommands(c);
    tab.scene?.drawing.addListener(_leaveScene);
    _tabs.insert(index ?? _tabs.length, tab);
  }

  @override
  void takeFocus() {
    final focus = FocusManager.instance.primaryFocus;
    // A scope by itself takes no keys: nothing in this window had them yet.
    final here =
        focus != null &&
        focus is! FocusScopeNode &&
        focus.context != null &&
        View.maybeOf(focus.context!) == View.of(context);
    if (!here && (ModalRoute.isCurrentOf(context) ?? true)) _focusTab();
  }

  @override
  Future<bool> mayClose() async {
    if (!await _confirmClose()) return false;
    await widget.recents.settled();
    return true;
  }

  /// The mouse is dragging [tab]. True outside the row of tabs.
  bool _dragTab(DocumentTab tab, Offset at, {required bool down}) {
    final window = widget.window!;
    final box = _row.currentContext?.findRenderObject() as RenderBox?;
    final outside =
        box != null &&
        !(Offset.zero & box.size).inflate(12).contains(box.globalToLocal(at));
    if (!outside || !_canMove(tab)) {
      window.windows.dragEnded();
    } else if (down) {
      window.windows.drag(window, tab);
    } else {
      window.windows.drop(window, tab);
    }
    return outside;
  }

  /// Keeps what is on screen as the picture of its tab.
  void _keepPreview() {
    final tab = _shown;
    if (tab == null || !_tabs.contains(tab)) return;
    if (tab.controller == null && tab.pdf == null) return;
    final box = (tab.pdf?.canvas ?? _canvas).currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary || !box.hasSize || box.size.isEmpty) {
      return;
    }
    var stale = false;
    assert(() {
      stale = box.debugNeedsPaint;
      return true;
    }());
    if (stale) return;
    tab.preview = box.toImageSync(
      pixelRatio: (480 / box.size.longestSide).clamp(0.05, 1.0),
    );
  }

  /// Gives the focus to what the tab on screen holds.
  void _focusTab() {
    // Another window may have the keyboard by the time a file has opened.
    if (!mounted || !(widget.window?.isActive ?? true)) return;
    (_controller == null ? _pageFocus : _canvasFocus).requestFocus();
  }

  /// The drawing to import a PDF into, if one is open.
  DocumentTab? get _importTarget {
    bool can(DocumentTab? t) =>
        t != null && _tabs.contains(t) && (t.controller?.editable ?? false);
    if (can(_tab?.importInto)) return _tab!.importInto;
    if (can(_lastDrawing)) return _lastDrawing;
    return _tabs.tabs.where(can).lastOrNull;
  }

  /// Desktop: the window is closing or the app is quitting.
  Future<AppExitResponse> _exitRequested() async {
    if (!await _confirmClose(_lost(_tabs.tabs, quitting: true))) {
      return AppExitResponse.cancel;
    }
    await widget.recents.settled();
    return AppExitResponse.exit;
  }

  /// Android: the back button or gesture, held back by unsaved edits.
  Future<void> _backBlocked() async {
    final scaffold = _scaffold.currentState;
    if (scaffold != null && scaffold.isEndDrawerOpen) {
      scaffold.closeEndDrawer();
      return;
    }
    if (await _confirmClose()) await SystemNavigator.pop();
  }

  /// Asks whether to save unsaved edits before they go, and does. True to go
  /// ahead. False when already asking or saving: closing the window again
  /// doesn't stack dialogs.
  Future<bool> _confirmClose([List<DocumentTab>? losing]) async {
    final dirty = losing ?? _lost(_tabs.tabs);
    if (dirty.isEmpty) return true;
    if (_confirming) return false;
    _confirming = true;
    // Quitting asks in every window that has something to lose.
    widget.window?.activate();
    try {
      switch (await _askSave(dirty)) {
        case null:
          return false;
        case _CloseChoice.dontSave:
          // Nothing is thrown away yet: another window may still say no.
          return true;
        case _CloseChoice.save:
          for (final tab in dirty) {
            if (!await _saveToClose(tab)) return false;
          }
          if (!mounted) return false;
          // Where they were saved, while there is time to keep it.
          _remember();
          return true;
      }
    } finally {
      _confirming = false;
    }
  }

  /// Which of [tabs] have edits that go when all of them close: not a drawing
  /// that has another view, unless [quitting] closes that too.
  static List<DocumentTab> _lost(
    List<DocumentTab> tabs, {
    bool quitting = false,
  }) => [
    for (final t in tabs)
      if (t.partDirty ||
          t.isDirty &&
              // Asked about once.
              (quitting
                  ? t == t.file.views.first
                  : t.file.views.every(tabs.contains) &&
                        t == tabs.firstWhere((o) => o.file == t.file)))
        t,
  ];

  /// Null to leave everything open.
  Future<_CloseChoice?> _askSave(List<DocumentTab> dirty) => PersonOnly.ask(
    'Save or discard the changes before closing?',
    () => showDialog<_CloseChoice>(
      context: context,
      builder: (context) {
        final l = appL10n(context);
        final one = dirty.length == 1;
        return CadAlertDialog(
          title: Text(l.saveChangesTitle),
          content: Text(
            one
                ? l.discardBody(dirty.single.file.title)
                : l.discardMany(dirty.length),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, _CloseChoice.dontSave),
              child: Text(l.dontSave),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.cancel),
            ),
            FilledButton(
              autofocus: true, // for Enter
              onPressed: () => Navigator.pop(context, _CloseChoice.save),
              child: Text(one ? l.save : l.saveAll),
            ),
          ],
        );
      },
    ),
  );

  /// Saves all that closing [tab] would lose. False when some of it still
  /// would be: saving failed or was cancelled, or the file can't hold it.
  Future<bool> _saveToClose(DocumentTab tab) async {
    final c = tab.controller;
    if (!mounted || c == null || !_tabs.contains(tab)) return false;
    // On screen, to see what is being asked about and what went wrong.
    _tabs.activate(_tabs.indexOf(tab));
    if (!_leaveSketch()) return false;
    if (keepsParts(c.drawing)) {
      try {
        if (tab.part?.dirty ?? false) _keepSheetMetal(c);
        if (tab.solids?.dirty ?? false) _keepSolids(c);
      } catch (e) {
        setState(() => tab.error = _l.couldNotSave(tab.file.title, '$e'));
        return false;
      }
    } else if (!await _savePartFiles(tab)) {
      return false;
    }
    if (c.session.dirty && !await _saveTab(tab)) return false;
    // It may have been edited meanwhile.
    return mounted && !tab.isDirty;
  }

  /// Saves the parts of [tab], whose drawing can't have them, as files of
  /// their own. False when that failed or was cancelled.
  Future<bool> _savePartFiles(DocumentTab tab) async {
    final stem = baseNameWithoutExtension(tab.file.title);
    Future<bool> save(Uint8List bytes, String extension, String label) async {
      final name = '$stem.$extension';
      try {
        return await exportFile(
              context,
              bytes,
              name: name,
              label: label,
              mimeType: 'application/json',
            ) !=
            null;
      } catch (e) {
        if (mounted) setState(() => tab.error = _l.couldNotSave(name, '$e'));
        return false;
      }
    }

    if (tab.part case final m? when m.dirty) {
      final saving = m.history;
      if (!await save(m.encode(), partExtension, _l.sheetPartFileType)) {
        return false;
      }
      m.markSaved(saving);
      if (!mounted) return false;
    }
    if (tab.solids case final m? when m.dirty) {
      final saving = m.solids;
      if (!await save(m.encode(), solidsExtension, _l.solids)) return false;
      m.markSaved(saving);
    }
    return mounted;
  }

  /// Closes [tabs], asking once if any has unsaved edits.
  Future<void> _closeTabs(List<DocumentTab> tabs) async {
    if (tabs.isEmpty) return;
    if (!await _confirmClose(_lost(tabs))) return;
    if (!mounted) return;
    _strip.holdWidthForClose();
    _tabs.remove(tabs);
    _shared.changed();
  }

  Future<void> _closeTab() async {
    if (_tab case final tab?) await _closeTabs([tab]);
  }

  /// Shows the tab [by] along, going round at the ends.
  void _stepTab(int by) {
    if (_tabs.length > 1) {
      _tabs.activate((_tabs.activeIndex + by) % _tabs.length);
    }
  }

  /// [onChanged] is called once something was done.
  Future<void> _tabMenu(
    DocumentTab tab,
    Offset at, {
    VoidCallback? onChanged,
  }) async {
    final l = _l;
    final index = _tabs.indexOf(tab);
    PopupMenuItem<_TabAction> item(
      _TabAction action,
      String label, {
      bool enabled = true,
    }) => PopupMenuItem(
      value: action,
      enabled: enabled,
      height: _desktop ? 28 : kMinInteractiveDimension,
      child: Text(label),
    );
    final action = await _menuAt<_TabAction>(context, at, [
      if (_desktop && tab.path != null) ...[
        item(_TabAction.showInFolder, l.showInFolder),
        const PopupMenuDivider(),
      ],
      if (widget.window != null) ...[
        item(
          _TabAction.newWindow,
          l.moveToNewWindow,
          enabled: _tabs.length > 1 && _canMove(tab),
        ),
        const PopupMenuDivider(),
      ],
      if (tab.controller != null) ...[
        item(_TabAction.newView, l.newView),
        const PopupMenuDivider(),
      ],
      item(_TabAction.close, l.closeTab),
      item(_TabAction.closeOthers, l.closeOtherTabs, enabled: _tabs.length > 1),
      item(
        _TabAction.closeRight,
        l.closeTabsToRight,
        enabled: index < _tabs.length - 1,
      ),
      item(_TabAction.closeAll, l.closeAllTabs),
      const PopupMenuDivider(),
      item(_TabAction.sortByName, l.sortTabsByName, enabled: _tabs.length > 1),
    ]);
    if (action == null || !mounted || !_tabs.contains(tab)) return;
    switch (action) {
      case _TabAction.showInFolder:
        await _showInFolder(tab.path!);
      case _TabAction.newWindow:
        widget.window!.windows.move(widget.window!, tab);
      case _TabAction.newView:
        _newView(tab);
      case _TabAction.close:
        await _closeTabs([tab]);
      case _TabAction.closeOthers:
        await _closeTabs(_tabs.tabs.where((t) => t != tab).toList());
      case _TabAction.closeRight:
        await _closeTabs(_tabs.tabs.sublist(_tabs.indexOf(tab) + 1));
      case _TabAction.closeAll:
        await _closeTabs(_tabs.tabs);
      case _TabAction.sortByName:
        _tabs.sortByName();
    }
    onChanged?.call();
  }

  /// All tabs with a picture of each: a dialog, or a sheet on phones.
  Future<void> _showTabs({required bool compact}) async {
    _keepPreview();
    Widget overview(BuildContext context, StateSetter refresh) {
      void changed() {
        if (!context.mounted) return;
        refresh(() {});
        if (_tabs.isEmpty) Navigator.pop(context);
      }

      void show(int index) {
        Navigator.pop(context);
        _tabs.activate(index);
      }

      // It goes with the last tab.
      if (_tabs.isEmpty) return const SizedBox.shrink();
      final labels = tabLabels(context);
      return DocumentTabsOverview<DocumentTab>(
        tabs: _tabs.tabs,
        activeIndex: _tabs.activeIndex,
        titleOf: (t) => t.title,
        labels: labels,
        headerTopPadding: compact ? 0 : 12,
        // On a phone this would bring up the keyboard.
        autofocusSearch: !compact,
        onOpen: () {
          Navigator.pop(context);
          _pick();
        },
        onActivate: show,
        shareLabel: _l.saveCopies,
        shareIcon: Icons.save_alt,
        // Phones have no folder to put them in.
        onShare: _desktop ? _saveCopies : null,
        onCloseTabs: (tabs) async {
          await _closeTabs(tabs);
          changed();
        },
        tileBuilder: (context, index, selection) {
          final tab = _tabs[index];
          return DocumentTabTile(
            key: ObjectKey(tab),
            title: tab.title,
            preview: TabPreview(tab: tab),
            isDirty: tab.isDirty,
            selected: index == _tabs.activeIndex,
            selection: selection,
            labels: labels,
            hidePdfExtension: false,
            onTap: () => show(index),
            onClose: () async {
              await _closeTabs([tab]);
              changed();
            },
            onContextMenu: (at) => _tabMenu(tab, at, onChanged: changed),
          );
        },
      );
    }

    if (compact) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: StatefulBuilder(builder: overview),
          ),
        ),
      );
    } else {
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 840,
            height: 640,
            child: StatefulBuilder(builder: overview),
          ),
        ),
      );
    }
    _focusTab();
  }

  /// Saves a copy of each of [tabs] in a folder: files that are as they were
  /// opened just so, changed drawings as Save as would.
  Future<void> _saveCopies(List<DocumentTab> tabs) async {
    var name = '';
    try {
      final folder = await getDirectoryPath();
      if (folder == null) return;
      final taken = <String>{};
      for (final tab in tabs) {
        final c = tab.controller;
        final path = tab.path;
        final asIs = !tab.isDirty && path != null;
        final extension = c == null || asIs
            ? null
            : canEncodeDgn(c.drawing)
            ? 'dgn'
            : 'dxf';
        name = extension == null
            ? tab.file.title
            : '${baseNameWithoutExtension(tab.file.title)}.$extension';
        final Uint8List bytes;
        if (asIs) {
          bytes = await File(path).readAsBytes();
        } else if (c != null) {
          await c.viewsDrawn;
          bytes = extension == 'dgn' ? _encodeDgn(c).bytes : _encodeDxf(tab);
        } else if (tab.pdf?.bytes ?? await tab.read?.call() case final b?) {
          bytes = b;
        } else {
          continue;
        }
        // Never over what is there, which may be the original.
        final dot = name.lastIndexOf('.');
        final stem = _stemOf(name);
        final end = dot > 0 ? name.substring(dot) : '';
        var to = '$folder/$name';
        for (
          var i = 2;
          taken.contains(to.toLowerCase()) || File(to).existsSync();
          i++
        ) {
          to = '$folder/$stem-$i$end';
        }
        taken.add(to.toLowerCase());
        await _shared.saver.write(to, bytes);
        if (extension == 'dxf') await _saveNewImages(tab, to);
      }
      if (mounted) _tell([_l.saved(baseName(folder))]);
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotSave(name, '$e'));
    }
  }

  static String _list(Map<String, int> counts) =>
      [for (final e in counts.entries) '${e.key} ×${e.value}'].join(', ');

  /// What writing over a DXF loses of what it held.
  List<String> _dxfLosses(CadDrawing d) => [
    if (d.omitted.isNotEmpty) _l.overwriteOmitted(_list(d.omitted)),
    if (d.simplified.isNotEmpty) _l.overwriteSimplified(_list(d.simplified)),
    if (DocumentTab.damaged(d)) _l.overwriteUnreadable,
  ];

  /// What a DGN doesn't hold as it was drawn. The original's own content
  /// is always kept.
  List<String> _dgnLosses(DgnSave save) => [
    if (save.unsaved.isNotEmpty) _l.dgnUnsaved(_list(save.unsaved)),
    if (save.simplified.isNotEmpty)
      _l.overwriteSimplified(_list(save.simplified)),
  ];

  /// Lists what to know before writing over the opened file, and asks.
  /// [_OverwriteChoice.copy] leaves the original alone.
  Future<_OverwriteChoice> _confirmOverwrite(
    String name,
    List<String> lines,
  ) async {
    final choice = await showDialog<_OverwriteChoice>(
      context: context,
      builder: (context) {
        final l = appL10n(context);
        return CadAlertDialog(
          title: Text(l.overwriteTitle(name)),
          content: SingleChildScrollView(child: Text(lines.join('\n\n'))),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, _OverwriteChoice.cancel),
              child: Text(l.cancel),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, _OverwriteChoice.overwrite),
              child: Text(l.overwrite),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, _OverwriteChoice.copy),
              child: Text(l.saveCopy),
            ),
          ],
        );
      },
    );
    return choice ?? _OverwriteChoice.cancel;
  }

  static bool _sameFile(String a, String b) {
    if (a == b) return true;
    try {
      return FileSystemEntity.identicalSync(a, b);
    } on FileSystemException {
      return false; // one of them doesn't exist
    }
  }

  AppLocalizations get _l => appL10n(context);

  SolidEditing? get _solidEditing {
    final tab = _tab, sketching = _sketching;
    return sketching == null
        ? null
        : tab!.solidEditing ??= SolidEditing(
            sketching,
            turn: () {
              _editing?.close();
              return _turnForPart(sketching.drawing);
            },
            label: () => _l.solids,
            onOther: _goOnWith,
          );
  }

  PartEditing _editingFor(PartSketching sketching) => PartEditing(
    sketching,
    turn: () {
      _solidEditing?.close();
      return _turnForPart(sketching.drawing);
    },
    label: () => _l.sheetMetal,
  );

  /// Shows the 3D view of [c] to work on a part in, and whether it was the
  /// plan before.
  (CadSceneController, {bool wasPlan})? _turnForPart(CadViewController c) {
    final wasPlan = _scene == null;
    if (c != _controller || !mounted) return null;
    _closeAssembly();
    if (c.space is! CadModelSpace) c.space = const CadModelSpace();
    final scene = _turnPlan();
    return scene == null ? null : (scene, wasPlan: wasPlan);
  }

  /// A controller for [d] speaking the UI language.
  CadViewController _controllerFor(CadDrawing d, [CadEditSession? session]) {
    final c = CadViewController(d, strings: cadL10n(context), session: session)
      ..clipboard = _shared.clipboard
      ..aids = _aids.saved;
    _setCommands(c);
    return c;
  }

  /// Has [c] run on this page the commands that need one.
  void _setCommands(CadViewController c) {
    c.reloadXrefs = _reloadLinks;
    c.hostCommands
      ..clear()
      ..addAll({
        for (final n in ['SHEETMETAL', 'SM']) n: () => _sheetMetal(),
        for (final t in SheetTool.values) t.command: () => _sheetTool(t),
        'SKETCH': _sketchNewPart,
        for (final n in ['PHOTOTRACE', 'PT']) n: _tracePhoto,
        for (final n in ['PAPERTRACE', 'PTD']) n: _tracePaper,
        'LC': _lasercut,
        for (final n in ['SOLIDS', '3D']) n: _openSolids,
        'FILLETEDGE': () => _blendEdges(SolidKind.fillet),
        'CHAMFEREDGE': () => _blendEdges(SolidKind.chamfer),
        'THREAD': () => _blendEdges(SolidKind.thread),
        for (final n in ['PRESSPULL', 'PULL']) n: _pull,
        for (final n in ['SHELL', 'HOLLOW']) n: _hollow,
        for (final n in ['3DCLIP', 'DVIEW', 'SECTIONPLANE'])
          n: () => _inScene((c, scene) => CutViewCommand(c, lens: scene)),
        for (final n in ['LIGHT', 'LIGHTS', 'DISTANTLIGHT']) n: _light,
        '3DHISTORY': _toggleParts,
        'VIEWPORTS': () => _openPanel('viewports'),
        'BLOCKS': () => _openPanel('blocks'),
        'DEVTOOLS': () => _dock.show('devtools'),
        if (keepsParts(c.drawing)) ...{
          for (final n in ['XATTACH', 'XA', 'ATTACH']) n: _attachLinks,
          for (final n in ['XREF', 'XR', 'EXTERNALREFERENCES'])
            n: () => _openPanel('links'),
        },
        for (final n in ['3DORBIT', '3DO', 'ORBIT', '3DVIEW']) n: _openScene,
        'PLAN': _closeScene,
        'ASSEMBLY': () => _openAssembly(AssemblyMode.fit),
        'ASSEMBLYMOVE': () => _openAssembly(AssemblyMode.drag),
        for (final n in ['INTERFERE', 'INF'])
          n: () => _openAssembly()?.checkClashes(),
        for (final n in ['VSCURRENT', 'VS', 'SHADEMODE', 'VISUALSTYLES'])
          n: _chooseStyle,
        for (final MapEntry(:key, value: style) in viewStyleCommands.entries)
          key: () => _setStyle(style),
        'PERSPECTIVE': () => _seeModel((s) => s.perspective = !s.perspective),
        for (final (name, matrix) in [
          ('TOP', CadSceneController.top),
          ('BOTTOM', CadSceneController.bottom),
          ('FRONT', CadSceneController.front),
          ('BACK', CadSceneController.back),
          ('LEFT', CadSceneController.left),
          ('RIGHT', CadSceneController.right),
          ('SWISO', CadSceneController.southWest),
          ('SEISO', CadSceneController.southEast),
          ('NEISO', CadSceneController.northEast),
          ('NWISO', CadSceneController.northWest),
        ])
          name: () => _lookFrom(matrix, (s) => s.turnTo(matrix)),
        for (final (kind, names) in [
          (SolidKind.box, ['BOX']),
          (SolidKind.wedge, ['WEDGE', 'WE']),
          (SolidKind.cylinder, ['CYLINDER', 'CYL']),
          (SolidKind.cone, ['CONE']),
          (SolidKind.sphere, ['SPHERE']),
          (SolidKind.torus, ['TORUS', 'TOR']),
          // Where the drawing can't keep them the page can.
          if (!keepsParts(c.drawing)) ...[
            (SolidKind.extrusion, ['EXTRUDE', 'EXT']),
            (SolidKind.revolution, ['REVOLVE', 'REV']),
            (SolidKind.union, ['UNION', 'UNI']),
            (SolidKind.subtraction, ['SUBTRACT', 'SU']),
            (SolidKind.intersection, ['INTERSECT', 'IN']),
          ],
        ])
          for (final n in names) n: () => _openSolids(kind),
        'NEWWINDOW': ?_openWindow,
        'NEWVIEW': _newView,
        for (final n in ['PDFIMPORT', 'PDFATTACH']) n: _pickPdf,
        for (final n in [
          'STEPIMPORT',
          'STEPIN',
          'IGESIMPORT',
          'IGESIN',
          'ACISIN',
          'SATIMPORT',
        ])
          n: _addSolidFile,
        for (final n in ['SCANATTACH', 'POINTCLOUDATTACH']) n: _addScan,
        for (final n in ['PLOT', 'PRINT']) n: _print,
        for (final n in ['EXPORTPDF', 'EPDF']) n: _exportPdf,
        for (final n in ['STYLE', 'ST', 'DDSTYLE']) n: _editTextStyles,
        for (final n in ['DIMSTYLE', 'DST', 'D', 'DDIM']) n: _editDimStyles,
        'BACKGROUND': _editBackgrounds,
        for (final n in ['LAYER', 'LA']) n: () => _openPanel('layers'),
        for (final n in ['PROPERTIES', 'PROPS', 'PR', 'MO', 'CH'])
          n: () => _openPanel('properties'),
        for (final n in ['NEW', 'QNEW']) n: _newDrawing,
        'OPEN': _pick,
        'SAMPLE': _openSample,
        for (final n in ['REGEN', 'RE', 'REGENALL', 'REA']) n: c.regenerate,
        for (final n in ['SAVE', 'QSAVE']) n: _save,
        'SAVEAS': _saveAs,
        'CLOSE': _closeTab,
        // AutoCAD's names, old and new.
        for (final name in const ['ATTEDIT', 'ATE', 'EATTEDIT', 'DDATTE'])
          name: _editAttributes,
        for (final n in ['DDEDIT', 'ED', 'TEXTEDIT']) n: _editText,
      });
  }

  /// What is only done in the plan: finding text, and anything on a sheet or
  /// in a block.
  bool _needsPlan(CadViewController c) =>
      c.finding || c.space is! CadModelSpace;

  /// The view of [tab] in space, drawn at first as the last one was.
  CadSceneController _sceneOf(DocumentTab tab, CadViewController c) =>
      tab.lastScene ??= CadSceneController(c)
        ..style =
            _preferences.getEnum(_styleKey, CadViewStyle.values) ??
            CadViewStyle.shadedWithEdges
        ..perspective = _preferences.get(_perspectiveKey) ?? false;

  /// Shows model space in space, at first just as the plan does. Null when
  /// something is going on that needs the plan.
  CadSceneController? _turnPlan() {
    final c = _controller;
    if (c == null || _scene != null || _needsPlan(c)) return _scene;
    final tab = _tab!;
    final scene = _sceneOf(tab, c);
    scene.lookAsPlan();
    if (c.command == null && c.tool != CadTool.measure) {
      c.tool = c.defaultTool;
    }
    setState(() {
      tab.scene = scene;
    });
    c.addListener(_leaveScene);
    _focusCanvas();
    return scene;
  }

  /// [scene] has its first picture: from now on the pointer goes through it.
  void _sceneShown(CadSceneController scene) {
    if (_scene == scene) scene.drawing.lens = scene;
  }

  /// Turns a drawing with parts the way it was last looked at, once it has
  /// been laid out.
  void _openAsSaved(DocumentTab tab) {
    final c = tab.controller!;
    final view = c.drawing.modelView;
    if (view == null || view.isPlan) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || tab != _tab || _scene != null || _needsPlan(c)) {
        return;
      }
      final scene = _sceneOf(tab, c);
      if (!scene.hasParts) return;
      _turnPlan()?.lookLike(view);
      _backIfPlan();
    });
  }

  void _openScene() {
    final c = _controller;
    if (c == null || _scene != null) return;
    if (c.command != null) c.cancel();
    if (c.finding) c.closeFind();
    c
      ..space = const CadModelSpace()
      ..tool = c.defaultTool;
    _turnPlan()?.fit(CadSceneController.southWest, true);
  }

  /// How a 3D view was drawn last, for the next one.
  static const _styleKey = 'viewStyle', _perspectiveKey = 'viewPerspective';

  /// Turns the plan if need be, changes how it is seen, and gives way to the
  /// plan again when that shows the same.
  void _changeView(void Function(CadSceneController scene) change) {
    final fromPlan = _scene == null;
    final scene = _turnPlan();
    if (scene == null) return;
    final style = scene.style;
    if (fromPlan) scene.style = CadViewStyle.wireframe;
    change(scene);
    // Turned away from the top, parts are shaded unless told otherwise.
    if (fromPlan && !scene.isPlan && !scene.perspective) scene.style = style;
    _backIfPlan();
    if (_scene == scene) {
      _preferences
        ..setEnum(_styleKey, scene.style)
        ..set(_perspectiveKey, scene.perspective);
    }
    scene.turning?.then((there) {
      if (there && mounted && _scene == scene) _backIfPlan();
    });
    _focusCanvas();
  }

  /// Everything, from straight above.
  Future<void> _resetView() async {
    final c = _controller, scene = _scene;
    if (c == null) return;
    if (scene == null) return c.zoomExtents();
    scene.turnTo(CadSceneController.top);
    if (await scene.turning == false) return;
    // The panel works on the turned view, and the plan can't show a scan.
    if (!mounted || _scene != scene || _assembly != null) return;
    if (!scene.showsScan) _closeScene();
  }

  /// For putting parts together, while the panel for that is open.
  AssemblyModel? get _assembly => _tab?.assembly;
  set _assembly(AssemblyModel? model) => _tab?.assembly = model;

  /// Opens the panel, turning the plan first if need be.
  AssemblyModel? _openAssembly([AssemblyMode? mode]) {
    if (!_leaveSketch()) return null;
    _editing?.close();
    _solidEditing?.close();
    final fromPlan = _scene == null;
    _openScene();
    final scene = _scene;
    if (scene == null) return null;
    final m = _assembly ??= AssemblyModel(scene, (
      move: _l.assemblyMove,
      turn: _l.assemblyTurned,
      copy: _l.assemblyCopy,
      fit: _l.assemblyFit,
      removeFit: _l.assemblyRemoveFit,
      fixed: _l.assemblyFixed,
    ));
    if (mode != null) m.mode = mode;
    setState(() {});
    if (fromPlan) {
      // Into the room the panel leaves.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scene == scene) scene.fit(null, true);
      });
    }
    return m;
  }

  void _closeAssembly() {
    final m = _assembly;
    if (m == null) return;
    setState(() => _assembly = null);
    m.dispose();
    _focusCanvas();
  }

  final _styleMenu = MenuController();

  /// VSCURRENT: the list of styles, for model space or for viewports.
  Future<void> _chooseStyle() async {
    final c = _controller;
    if (c == null) return;
    if (c.space is CadModelSpace) {
      // Once the command has ended, which hides the bar while it runs.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_needsPlan(c)) _styleMenu.open();
      });
      WidgetsBinding.instance.scheduleFrame();
      return;
    }
    if (c.viewportsToStyle.isEmpty) return c.note(_l.styleNeedsViewport);
    final style = await askChoice(
      context,
      title: _l.visualStyle,
      choices: [for (final s in viewStyles) (viewStyleName(_l, s), s)],
    );
    if (style != null && mounted && c == _controller) _setStyle(style);
  }

  /// Shows model space, or viewports of the sheet, in [style].
  void _setStyle(CadViewStyle style) {
    final c = _controller;
    if (c == null) return;
    if (c.space is CadModelSpace) return _changeView((s) => s.style = style);
    if (c.viewportsToStyle.isEmpty) return c.note(_l.styleNeedsViewport);
    c.setViewportStyle(style, label: _l.visualStyle);
    _focusCanvas();
  }

  /// [_changeView] of model space, from a sheet too.
  void _seeModel(void Function(CadSceneController scene) change) {
    final c = _controller;
    if (c == null) return;
    if (c.space is! CadModelSpace) c.space = const CadModelSpace();
    _changeView(change);
  }

  /// Shows the model from [view]: in the viewport being worked in, or else
  /// with [change] of the view of the whole model.
  void _lookFrom(
    OrbitCamera view,
    void Function(CadSceneController scene) change,
  ) {
    final c = _controller;
    if (c?.activeViewport != null) return c!.turnViewportTo(view);
    _seeModel(change);
  }

  void _backIfPlan() {
    final scene = _scene;
    // These work on the turned view, from the top too.
    if (scene == null || !scene.isPlan || _assembly != null) return;
    if (_editing?.isOpen ?? false) return;
    if (_solidEditing?.isOpen ?? false) return;
    if (_sketching?.sketch != null) return;
    // The plan can't show one.
    if (scene.showsScan || scene.cut != null) return;
    if (scene.style == CadViewStyle.wireframe || !scene.hasParts) _closeScene();
  }

  void _turned() {
    _scene?.snapToTop();
    _backIfPlan();
  }

  /// Back to the plan, which shows what was in the middle.
  void _closeScene() {
    final scene = _scene;
    if (scene == null) return;
    if (!_leaveSketch()) return;
    _closeAssembly();
    _editing?.close();
    _solidEditing?.close();
    scene.drawing
      ..removeListener(_leaveScene)
      ..lens = null;
    setState(() => _tab!.scene = null);
    if (scene.drawing.space is CadModelSpace) {
      scene.showInPlan();
    } else {
      // For viewports that are to show the same.
      scene.drawing.drawing.modelView = scene.modelView;
    }
    _focusCanvas();
  }

  /// Gives way to the plan for what needs that, but not for a command that
  /// is over at once, such as hiding what is selected.
  void _leaveScene() => scheduleMicrotask(() {
    final c = _controller;
    if (!mounted || c == null || !_needsPlan(c)) return;
    if (_leaveSketch()) {
      _closeScene();
    } else {
      // The sketch says what is wrong with it.
      c.space = const CadModelSpace();
    }
  });

  void _editDimStyles() {
    if (_controller case final c?) editDimStylesDialog(context, c);
  }

  void _editTextStyles() {
    if (_controller case final c?) {
      editTextStylesDialog(context, c, _shared.systemFonts);
    }
  }

  void _editBackgrounds() {
    if (_controller case final c?) backgroundDialog(context, c);
  }

  /// Edits the attributes of the selected block.
  void _editAttributes() {
    final c = _controller;
    if (c == null) return;
    final block = c.selection
        .whereType<CadInsert>()
        .where((e) => e.attributes.isNotEmpty)
        .firstOrNull;
    if (block == null) {
      _say(_l.attributesNeedBlock);
      return;
    }
    editAttributesDialog(context, c, block);
  }

  /// Edits the selected text, as a double-click on it does.
  void _editText() {
    final c = _controller;
    if (c == null) return;
    final text = c.selection
        .where(
          (e) => switch (e) {
            CadText() || CadMText() => true,
            CadInsert(:final attributes) => attributes.isNotEmpty,
            _ => false,
          },
        )
        .firstOrNull;
    if (text == null) {
      _say(_l.editNeedsText);
      return;
    }
    editEntityDialog(context, c, text);
  }

  /// Works on [part] of the drawing, going on with the model there is when
  /// that is the same.
  void _useSheetMetal(PartSource part) {
    if (_part?.source.encode() != part.encode()) {
      _part = SheetMetalModel.from(part);
    }
  }

  void _useSolids(PartSource part) {
    if (_solids?.source.encode() != part.encode()) {
      _solids = SolidModel.from(part);
    }
  }

  void _doubleTap(CadEntity e) {
    final c = _controller!;
    if (e is CadInsert) {
      final link = linkedIn(c.drawing, [e]);
      if (link != null && _linksOf(_tab)?.fileOf(link) != null) {
        c.select([e]);
        return _openLink(link);
      }
    }
    if (partIn(c.drawing, [e]) == null && !_isSheetMetal(c.drawing, e)) {
      editEntityDialog(context, c, e);
    } else {
      c.select([e]);
      _openPart(c, recognize: true);
    }
  }

  /// Whether [e] is another program's solid that can be changed as sheet
  /// metal.
  static bool _isSheetMetal(CadDrawing d, CadEntity e) {
    if (!keepsParts(d)) return false;
    try {
      return recognizePart(d, [e]) != null;
    } on SheetMetalException {
      return false;
    }
  }

  /// The first of the selected references that shows a part.
  static CadInsert? _selectedPart(CadViewController c) =>
      c.selection.whereType<CadInsert>().where((e) {
        final b = c.drawing.block(e.block);
        return b != null && (b.source != null || isForeignSolid(b));
      }).firstOrNull;

  /// Opens the page for the selected part, if there is one, with [tool].
  /// With [recognize] also for another program's solid that is a sheet metal
  /// part. Or for the part that [of] places.
  Future<bool> _openPart(
    CadViewController c, {
    SheetTool? tool,
    bool recognize = false,
    CadInsert? of,
  }) async {
    final chosen = of == null ? c.selection : [of];
    var part = partIn(c.drawing, chosen);
    try {
      if (part == null && recognize) {
        final found = recognizePart(c.drawing, chosen);
        if (found != null) _recognized = found;
        part = found?.part;
        if (found != null && found.squared) {
          notify(context, _l.sheetSquared);
        }
      }
      if (part == null) return false;
      if (part.kind == PartSource.sheetMetalKind) {
        _useSheetMetal(part);
        final picked = of ?? _selectedPart(c);
        c.clearSelection();
        await _showSheetMetal(c, tool, picked);
      } else if (part.kind == PartSource.solidsKind && tool == null) {
        final picked = of ?? _selectedPart(c);
        _useSolids(part);
        await _showSolids(c, null, picked: picked);
      } else {
        return false;
      }
    } catch (e) {
      if (!mounted) return true;
      notify(context, _l.sheetCantMake('$e'), kind: NoticeKind.problem);
    }
    return true;
  }

  /// Works on the part that the last of [path] places, inside of the others,
  /// at its step with the id [step].
  Future<void> _editFromTree(
    CadViewController c,
    List<CadInsert> path,
    int? step, [
    SheetTool? tool,
  ]) async {
    final inside = path.sublist(0, path.length - 1);
    var here = false;
    try {
      final source = partIn(c.drawing, [path.last]);
      if (_compact) {
        // On a page.
      } else if (source?.kind == PartSource.solidsKind) {
        _useSolids(source!);
        here = _solidEditing!.open(_solids!, part: path.last, inside: inside);
      } else {
        here = await _editing!.open(path.last, step: step, inside: inside);
      }
    } catch (_) {
      // Told below.
    }
    if (!mounted || _controller != c) return;
    if (!here) {
      await _openPart(c, of: path.last, recognize: true);
      return;
    }
    // Not one that was waiting already, which would stop.
    if (tool != null && _editing!.tool != tool) _editing!.use(tool);
    _showProperties();
    _focusCanvas();
  }

  /// Opens the sheet metal page on the selected part or outline, or on the
  /// part last worked on when nothing is selected.
  Future<void> _sheetMetal([SheetTool? tool]) async {
    final c = _controller;
    if (c == null) return;
    if (tool == SheetTool.newPart) {
      tool = null;
      // One the drawing has is safe there.
      if (_part case final m? when m.dirty && !keepsParts(c.drawing)) {
        if (!await askDiscard(context, _tab!.file.title)) return;
        if (!mounted || _controller != c) return;
      }
      _part = null;
      if (partIn(c.drawing, c.selection) != null) c.clearSelection();
    } else if (await _openPart(c, tool: tool, recognize: true) || !mounted) {
      return;
    }
    if (c.selection.isEmpty) {
      if (_part == null) {
        // Nothing to start from: draw it.
        return _sketchPart(c, tool: tool);
      }
      // Undo or another edit may have changed it in the drawing.
      if (partWithId(c.drawing, _part!.source.id) case final now?) {
        _useSheetMetal(now);
      } else if (_recognized case final r?
          when r.part.id == _part!.source.id && r.isIn(c.drawing)) {
        _useSheetMetal(r.part);
      }
    } else {
      try {
        final blank = SheetMetalModel.fromDrawing(c.selection, c.drawing.units);
        if (blank == null) return _say(_l.sheetNeedsOutline);
        if (_part?.dirty ?? false) {
          if (!await askDiscard(context, _tab!.file.title)) return;
          if (!mounted || _controller != c) return;
        }
        if (keepsParts(c.drawing)) {
          if (!identical(c.entities, c.drawing.modelSpace)) {
            throw SheetMetalException(
              'Select the outline in Model to replace it with a sheet metal part.',
            );
          }
          final available = c.entities.toSet();
          if (!c.editable ||
              blank.used.any(
                (e) => !available.contains(e) || !c.isSelectable(e),
              )) {
            throw SheetMetalException(
              'Select the outline again on a visible, unlocked layer in an editable drawing.',
            );
          }
          keepPart(
            c,
            blank.model.source,
            label: _l.sheetMetal,
            at: blank.at,
            outline: blank.used,
          );
          blank.model.markSaved(blank.model.history);
          CadDiagnostics.log?.call(
            'SHEETMETAL replaced ${blank.used.length} sketch objects with a part '
            '(${blank.model.part.holes.length} holes)',
          );
        } else {
          // A DGN cannot store the part, so the outline stays in the drawing.
          c.clearSelection();
        }
        _recognized = null;
        _part = blank.model;
      } on SheetMetalException catch (e) {
        CadDiagnostics.log?.call('SHEETMETAL refused: ${e.message}');
        _say(_l.sheetCantMake(e.message));
        return;
      }
    }
    await _showSheetMetal(c, tool);
  }

  /// A new part from an empty sketch, whatever is selected or was worked on
  /// before.
  Future<void> _sketchNewPart() async {
    final c = _controller;
    if (c == null) return;
    if (_part case final m? when m.dirty && !keepsParts(c.drawing)) {
      if (!await askDiscard(context, _tab!.file.title)) return;
      if (!mounted || _controller != c) return;
    }
    await _sketchPart(c);
  }

  /// Traces a flat part from a photo, for a new sheet metal part or as lines
  /// in the drawing.
  Future<void> _tracePhoto() async {
    final c = _controller;
    if (c == null) return;
    final traced = await Navigator.of(context).push(
      MaterialPageRoute<PhotoResult>(builder: (context) => const PhotoPage()),
    );
    if (traced == null || !mounted || _controller != c) return;
    final units = c.drawing.units;
    if (!traced.makePart) {
      final by = unitsPerMm(units);
      final loops = [
        for (final loop in traced.loops)
          [
            for (final v in loop)
              CadPolylineVertex(v.x * by, v.y * by, bulge: v.bulge),
          ],
      ];
      final props = CadEntityProps(layer: c.currentLayer);
      _placeBeside(c, loops.first, [
        for (final loop in loops)
          CadPolyline(props, vertices: loop, closed: true),
      ], label: _l.photoTitle);
      _focusCanvas();
      return;
    }
    if (_part case final m? when m.dirty && !keepsParts(c.drawing)) {
      if (!await askDiscard(context, _tab!.file.title)) return;
      if (!mounted || _controller != c) return;
    }
    await _sketchPart(
      c,
      from: Sketch.fromLoops(traced.loops).scaled(unitsPerMm(units)),
      thickness: traced.thickness,
    );
  }

  /// Traces a drawing on paper from a photo or scan, into this one.
  Future<void> _tracePaper() async {
    final c = _controller;
    if (c == null) return;
    final m = PaperTraceModel();
    try {
      final add = await Navigator.of(context)
          .push(MaterialPageRoute<bool>(builder: (context) => PaperPage(m)));
      if (add != true || !mounted || _controller != c) return;
      final d = c.drawing;
      final by = unitsPerMm(d.units);
      final dashes = d.linetypes.keys
          .where((n) => n.toUpperCase() == 'DASHED')
          .firstOrNull;
      final entities = m.entities(
        by,
        CadEntityProps(layer: c.currentLayer),
        CadEntityProps(
          layer: c.currentLayer,
          linetype: CadLinetypeRef.named(dashes ?? 'DASHED'),
        ),
      );
      final size = m.bounds(by);
      _placeBeside(
        c,
        rectangleLoop(size.minX, size.minY, size.width, size.height),
        entities,
        label: _l.paperTitle,
        define: CadDefinitions(
          linetypes: [if (dashes == null) FlatPattern.dashed(by)],
        ),
      );
      _focusCanvas();
    } finally {
      m.dispose();
    }
  }

  /// Lasercut files are made from the drawing, which can hold many parts. The
  /// other tools open one part.
  Future<void> _sheetTool(SheetTool t) async {
    if (_editing case final editing? when editing.isOpen) {
      if (!_leaveSketch()) return;
      if (t != SheetTool.newPart) return _useHere(editing, t);
      editing.close();
    }
    return t == SheetTool.lasercut ? _lasercut() : _sheetMetal(t);
  }

  /// Draws the sketch of the piece over the 3D view, or on its own page when
  /// that would show it out of shape.
  Future<void> _sketchHere(PartEditing editing) async {
    if (editing.startSketch()) return;
    await editSheetSketch(context, editing.model!);
    _focusCanvas();
  }

  /// Draws the line the part is folded along in the same way.
  Future<void> _profileHere(PartEditing editing) async {
    if (editing.startProfile()) return;
    await editSheetProfile(context, editing.model!);
    _focusCanvas();
  }

  /// Uses [t] on the part being changed in the 3D view.
  Future<void> _useHere(PartEditing editing, SheetTool t) async {
    final m = editing.model!, c = editing.drawing;
    if (editing.use(t)) return;
    final name = PartEditingBar.partName(m.source.name, editing.part!);
    switch (t) {
      case SheetTool.sketch when !m.canSketch():
        return;
      case SheetTool.sketch:
        return _sketchHere(editing);
      case SheetTool.flat:
        _placeFlat(c, m.flat);
      case SheetTool.drawing:
        final options = await askWorkshopDrawing(
          context,
          name: name,
          material: m.source.material,
        );
        if (options == null || !mounted || _controller != c) return;
        final part = m.workshopPart;
        final id = m.source.id;
        editing.close();
        addWorkshopDrawing(context, c, part, options, follow: id);
      case SheetTool.lasercut || SheetTool.export:
        try {
          final saved = t == SheetTool.lasercut
              ? await makeLasercut(
                  context,
                  parts: [m.lasercutPart],
                  drawing: name,
                )
              : await askPartExport(context, m, name: name);
          if (saved != null && mounted) _tell([_l.saved(saved)]);
        } catch (e) {
          if (mounted) setState(() => _error = _l.couldNotSave(name, '$e'));
        }
      default:
    }
    _focusCanvas();
  }

  /// Changes [_part] in the 3D view, once the drawing has it. False when the
  /// view doesn't show it: it can be on a layer that is off, on a sheet or
  /// only inside other blocks.
  /// [picked] tells which of its copies to work on.
  Future<bool> _editHere(
    CadViewController c,
    SheetTool? tool,
    CadInsert? picked,
  ) async {
    final editing = _editing!, m = _part!;
    // The part last worked on is to be found in the model.
    if (picked == null) c.space = const CadModelSpace();
    keepPart(c, m.source, label: _l.sheetMetal, recognized: _recognized);
    m.markSaved(m.history);
    final shown = picked ?? c.selection.whereType<CadInsert>().firstOrNull;
    if (shown == null || !await editing.open(shown)) return false;
    if (!mounted || _controller != c) return true;
    _showProperties();
    if (tool != null) await _sheetTool(tool);
    _focusCanvas();
    return true;
  }

  /// Makes the files for a laser cutter from the selected sheet metal parts,
  /// or from all of them when none is selected.
  Future<void> _lasercut() async {
    final c = _controller;
    if (c == null) return;
    final d = c.drawing;
    final chosen = lasercutParts(d, c.selection);
    final (:parts, :leftOut) = chosen.parts.isEmpty && chosen.leftOut == 0
        ? lasercutParts(d, d.modelSpace)
        : chosen;
    if (parts.isEmpty) {
      _say(
        [
          _l.lasercutNone,
          if (leftOut > 0) _l.lasercutLeftOut(leftOut),
        ].join(' '),
      );
      return;
    }
    final name = baseNameWithoutExtension(_name ?? _l.untitled);
    try {
      final saved = await makeLasercut(
        context,
        parts: parts,
        leftOut: leftOut,
        drawing: name,
      );
      if (saved != null && mounted) _tell([_l.saved(saved)]);
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotSave(name, '$e'));
    }
    _focusCanvas();
  }

  /// Puts the sheet metal part being worked on into the drawing.
  void _keepSheetMetal(CadViewController c) {
    if (_part case final m? when keepsParts(c.drawing)) {
      keepPart(c, m.source, label: _l.sheetMetal, recognized: _recognized);
      m.markSaved(m.history);
    }
  }

  void _keepSolids(CadViewController c) {
    if (_solids case final m? when keepsParts(c.drawing)) {
      if (m.solids.isNotEmpty || partWithId(c.drawing, m.source.id) != null) {
        keepPart(c, m.source, label: _l.solids);
      }
      m.markSaved(m.solids);
    }
  }

  /// What saving on a part's page does: [keep] puts the part into the
  /// drawing, which is then saved. Null when the drawing can't have it.
  Future<String?> Function()? _saveWith(
    CadViewController c,
    void Function(CadViewController) keep,
  ) => !keepsParts(c.drawing)
      ? null
      : () async {
          keep(c);
          setState(() => _error = null);
          await _save();
          return _error;
        };

  Future<void> _showSheetMetal(
    CadViewController c,
    SheetTool? tool, [
    CadInsert? picked,
  ]) async {
    // In a compact window the part has a page of its own.
    if (keepsParts(c.drawing) &&
        !_compact &&
        await _editHere(c, tool, picked)) {
      return;
    }
    if (!mounted || _controller != c) return;
    (WorkshopPart, WorkshopOptions)? sheet;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SheetMetalPage(
          model: _part!,
          name: baseNameWithoutExtension(_name ?? _l.untitled),
          onOpen: (m) => _part = m,
          onPlace: (flat) => _placeFlat(c, flat),
          tool: tool,
          onSave: _saveWith(c, _keepSheetMetal),
          onDraw: (part, options) => sheet = (part, options),
        ),
      ),
    );
    if (!mounted || _controller != c) return;
    _keepSheetMetal(c);
    // After the part is kept, which goes where the drawing was left.
    if (sheet case (final part, final options)?) {
      final kept = partWithId(c.drawing, _part?.source.id);
      addWorkshopDrawing(context, c, part, options, follow: kept?.id);
    }
    setState(() {}); // the unsaved state may have changed
    _focusCanvas();
  }

  /// Makes a new part from a sketch drawn from nothing, or [from] one, and
  /// goes on to change it, with [tool]. [thickness] is in millimetres.
  Future<void> _sketchPart(
    CadViewController c, {
    Sketch? from,
    double thickness = 2,
    SheetTool? tool,
  }) async {
    final units = c.drawing.units;
    final model = SketchModel(
      from ?? Sketch.empty,
      unitsPerMm: unitsPerMm(units),
    )..tool = from == null ? SketchTool.rectangle : SketchTool.select;
    SheetMetalModel? made;
    String? make() {
      try {
        made = SheetMetalModel.fromSketch(
          model.sketch,
          units,
          thickness: thickness,
          parameters: model.parameters,
        );
        return null;
      } on SheetMetalException catch (e) {
        return e.message;
      }
    }

    // As for changing a part.
    if (keepsParts(c.drawing) &&
        !_compact &&
        _sketchPartHere(c, model, make, () => made!, tool)) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SketchPage(
          model: model,
          startHint: _l.sketchHintNew,
          onFinish: (_) => make(),
        ),
      ),
    );
    if (made == null || !mounted || _controller != c) return;
    _part = made;
    await _showSheetMetal(c, tool);
  }

  /// Has [model] drawn in the 3D view beside what there is, where the part
  /// stays. [make] turns it into [made], or says why it can't. False when
  /// that view can't be shown.
  bool _sketchPartHere(
    CadViewController c,
    SketchModel model,
    String? Function() make,
    SheetMetalModel Function() made,
    SheetTool? tool,
  ) {
    _editing!.close();
    c.clearSelection();
    final view = _turnForPart(c);
    if (view == null) return false;
    final (scene, :wasPlan) = view;
    final used = c.displayList.bounds;
    final at = used.isEmpty
        ? CadVec3.zero
        : CadVec3(used.maxX + 100 * model.unitsPerMm, used.minY);
    final started = _sketching!.start(
      model,
      scene: scene,
      place: (x, y) => at + CadVec3(x, y),
      startHint: _l.sketchHintNew,
      onFinish: () {
        final why = make();
        if (why != null) return why;
        final m = _part = made();
        _recognized = null;
        // Now, so that whatever ended the sketch finds it there.
        try {
          keepPart(c, m.source, label: _l.sheetMetal, at: at);
        } catch (e) {
          _part = null;
          return '$e';
        }
        m.markSaved(m.history);
        return null;
      },
      onEnd: (used) => scheduleMicrotask(() async {
        if (!mounted || _controller != c || _sketching!.sketch != null) return;
        // Something else was begun, or closed the view.
        if (c.command != null || _scene != scene) return;
        if (used) {
          await _editHere(c, null, null);
          if (!mounted || _controller != c || !_editing!.isOpen) return;
          if (wasPlan) _editing!.showWhole();
          if (tool != null) await _sheetTool(tool);
        } else if (wasPlan) {
          _closeScene();
        }
      }),
    );
    if (!started && wasPlan) _closeScene();
    if (started) _showProperties();
    return started;
  }

  /// Opens the page of solids, or the one for the selected part. Adds a
  /// solid of [kind] first if given, or starts to combine the selected one.
  /// The outlines selected in the drawing can be extruded and revolved
  /// there.
  Future<void> _openSolids([SolidKind? kind]) async {
    final c = _controller;
    if (c == null) return;
    if (_solidEditing case final editing? when editing.isOpen) {
      if (kind != null) editing.model!.add(kind);
      _focusCanvas();
      return;
    }
    if (kind == null && await _openPart(c) || !mounted) return;
    final picked = _selectedPart(c);
    final sketch = SolidSketch.from(c.selection);
    if (sketch == null && (kind?.hasOutline ?? false)) {
      _say(_l.solidNeedsOutline);
      return;
    }
    if (partIn(c.drawing, c.selection) case final part?
        when part.kind == PartSource.solidsKind) {
      _useSolids(part);
    } else if (partWithId(c.drawing, _solids?.source.id) case final now?) {
      _useSolids(now);
    } else if (keepsParts(c.drawing) && _solids?.dirty == false) {
      // Deleted from the drawing.
      _solids = null;
    }
    final m = _solids ??= SolidModel(units: c.drawing.units);
    void change() {
      switch (kind) {
        case null:
          break;
        case SolidKind.extrusion:
          m.extrude(sketch!);
        case SolidKind.revolution:
          m.revolve(sketch!);
        case SolidKind.union || SolidKind.subtraction || SolidKind.intersection:
          m.pending = kind;
        default:
          m.add(kind);
      }
    }

    await _showSolids(c, sketch, picked: picked, change: change);
  }

  /// Rounds the edges that are picked, or cuts them off. Opens the solids to
  /// pick some when none are being changed.
  Future<void> _blendEdges(SolidKind kind) async {
    final sheet = _editing?.model;
    if (kind == SolidKind.thread && sheet != null && sheet.canThread) {
      sheet.addThread();
      return _focusCanvas();
    }
    final editing = _solidEditing;
    if (editing == null || !editing.isOpen) return _openSolids();
    editing.model!.blend(kind, editing.edges.picked());
    _focusCanvas();
  }

  /// Pulls or pushes a face of a solid: the one that is picked where solids
  /// are changed, which goes on afterwards.
  void _pull() =>
      _onFace((c, held, then) => PressPullCommand(c, face: held, then: then));

  /// Hollows a solid out, likewise.
  void _hollow() =>
      _onFace((c, held, then) => ShellCommand(c, face: held, then: then));

  void _onFace(
    CadCommand Function(
      CadViewController,
      PartFace? held,
      void Function(CadInsert)? then,
    )
    make,
  ) {
    final c = _controller!;
    final editing = _solidEditing;
    final held = editing?.pickedFace;
    editing?.close();
    _editing?.close();
    _turnForPart(c);
    c.startCommand(
      make(c, held, held == null ? null : (part) => _goOnWith([part])),
    );
    _focusCanvas();
  }

  /// Chooses where the light comes from, in a style that shows it.
  void _light() => _inScene((c, scene) {
    if (!scene.style.isLit) scene.style = CadViewStyle.shadedWithEdges;
    return LightCommand(c, lens: scene);
  });

  /// Runs what [make] makes for the 3D view, turning the plan first.
  void _inScene(
    CadCommand Function(CadViewController, CadSceneController) make,
  ) {
    final c = _controller!;
    if (c.space is! CadModelSpace) c.space = const CadModelSpace();
    if (_scene == null) _openScene();
    c.startCommand(make(c, _scene!));
    _focusCanvas();
  }

  /// Goes on with another part, shown by the last of [path], which is inside
  /// of the others. Anything else is left alone.
  Future<void> _goOnWith(List<CadInsert> path) async {
    final c = _controller!;
    final part = path.last, inside = path.sublist(0, path.length - 1);
    try {
      final source = partIn(c.drawing, [part]);
      if (source?.kind == PartSource.solidsKind) {
        _useSolids(source!);
        _solidEditing!.open(_solids!, part: part, inside: inside);
      } else {
        await _editing!.open(part, inside: inside);
      }
    } on SheetMetalException {
      // Some other solid.
    } on SolidException {
      // Damaged: opening it on its own says so.
    } on FormatException {
      // Likewise.
    }
  }

  /// Changes [_solids] in the 3D view, in the reference [picked] or else in
  /// the first that shows them. False when the view can't show them.
  bool _solidsHere(
    CadViewController c,
    SolidSketch? sketch,
    CadInsert? picked,
    VoidCallback? change,
  ) {
    final m = _solids!, id = m.source.id;
    bool shows(CadEntity e) => partIn(c.drawing, [e])?.id == id;
    final part = picked != null && shows(picked)
        ? picked
        : c.drawing.modelSpace.whereType<CadInsert>().where(shows).firstOrNull;
    if (part == null && partWithId(c.drawing, id) != null) return false;
    if (!_solidEditing!.open(m, part: part, sketch: sketch)) return false;
    change?.call();
    _showProperties();
    _focusCanvas();
    return true;
  }

  /// What the menu has while solids are changed in the 3D view.
  List<Widget> _solidMenu(SolidModel m) {
    final editing = _solidEditing!, c = editing.drawing;
    final name = m.source.name.isEmpty
        ? baseNameWithoutExtension(_name ?? _l.untitled)
        : m.source.name;
    return solidFileItems(
      context,
      m,
      onOpen: () async {
        try {
          final next = await pickSolids(context);
          if (next == null || !mounted || _controller != c) return;
          editing.close();
          _solids = next;
          await _showSolids(c, null);
        } on SolidFileException catch (e) {
          if (!mounted) return;
          notify(context, e.message, kind: NoticeKind.problem);
        }
      },
      onExport: (file) async {
        try {
          final saved = await exportSolids(context, m, file, name: name);
          if (saved != null && mounted) _tell([_l.saved(saved)]);
        } catch (e) {
          if (mounted) setState(() => _error = _l.couldNotSave(name, '$e'));
        }
      },
      onDraw: () async {
        final options = await askWorkshopDrawing(
          context,
          name: name,
          material: m.source.material,
        );
        if (options == null || !mounted || _controller != c) return;
        final part = WorkshopPart(
          m.mesh,
          m.units,
          rounds: m.source.rounds,
          threads: m.source.copyWith(frame: Frame3.world).threads,
        );
        final id = m.source.id;
        editing.close();
        addWorkshopDrawing(context, c, part, options, follow: id);
        _focusCanvas();
      },
    );
  }

  /// Changes [_solids], with [change] to start with: in the 3D view, or on a
  /// page of their own where that or the drawing can't have them.
  Future<void> _showSolids(
    CadViewController c,
    SolidSketch? sketch, {
    CadInsert? picked,
    VoidCallback? change,
  }) async {
    if (keepsParts(c.drawing) &&
        !_compact &&
        _solidsHere(c, sketch, picked, change)) {
      return;
    }
    change?.call();
    c.clearSelection();
    (WorkshopPart, WorkshopOptions)? sheet;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SolidsPage(
          model: _solids!,
          name: baseNameWithoutExtension(_name ?? _l.untitled),
          sketch: sketch,
          onOpen: (m) => _solids = m,
          onSave: _saveWith(c, _keepSolids),
          onDraw: (part, options) => sheet = (part, options),
        ),
      ),
    );
    if (!mounted || _controller != c) return;
    _keepSolids(c);
    // After the part is kept, which goes where the drawing was left.
    if (sheet case (final part, final options)?) {
      final kept = partWithId(c.drawing, _solids?.source.id);
      addWorkshopDrawing(context, c, part, options, follow: kept?.id);
    }
    setState(() {}); // the unsaved state may have changed
    _focusCanvas();
  }

  void _placeFlat(CadViewController c, FlatPattern flat) {
    final d = c.drawing;
    final entities = flat.entities();
    final layers = {for (final e in entities) e.props.layer};
    _placeBeside(
      c,
      flat.outline,
      entities,
      label: _l.sheetPlaceFlat,
      define: CadDefinitions(
        layers: [
          for (final l in FlatPattern.layers)
            if (layers.contains(l.name) && d.layer(l.name) == null) l,
        ],
        linetypes: [
          if (!d.linetypes.keys.any((n) => n.toUpperCase() == 'DASHED'))
            FlatPattern.dashed(unitsPerMm(d.units)),
        ],
      ),
    );
  }

  /// Adds [entities], which [outline] goes round, to the right of everything
  /// in the drawing, selected.
  void _placeBeside(
    CadViewController c,
    Loop outline,
    Iterable<CadEntity> entities, {
    required String label,
    CadDefinitions define = const CadDefinitions(),
  }) {
    final used = c.displayList.bounds;
    final size = CadBounds();
    for (final v in flattenLoop(outline)) {
      size.add(v.x, v.y);
    }
    final m = used.isEmpty
        ? CadTransforms.move(-size.minX, -size.minY)
        : CadTransforms.move(
            used.maxX + size.width * 0.1 - size.minX,
            used.minY - size.minY,
          );
    final out = [for (final e in entities) transformEntity(e, m)];
    c.session.change(c.entities, add: out, define: define, label: label);
    c.select(out);
    c.zoomExtents();
  }

  /// Starts an empty drawing (millimetres, layer 0).
  void _newDrawing() {
    final d = CadDrawing(
      units: CadUnits.millimeters,
      layers: {'0': const CadLayer('0')},
    );
    _pageError = null;
    _strip.clearHold();
    _tabs.add(DocumentTab.drawing(_untitled(), _controllerFor(d)));
  }

  /// A name no open drawing has.
  String _untitled() {
    final titles = {for (final t in _tabs.tabs) t.file.title};
    var name = _l.untitled;
    for (var i = 2; titles.contains(name); i++) {
      name = '${_l.untitled} $i';
    }
    return name;
  }

  void _focusCanvas() => _canvasFocus.requestFocus();

  /// The function keys do the same wherever the focus is, and Escape gives up
  /// what is going on in the drawing from anywhere but a text field.
  bool _drawingKey(KeyEvent e) {
    final c = _controller;
    final keys = HardwareKeyboard.instance;
    if (e is! KeyDownEvent ||
        c == null ||
        _sketching?.sketch != null ||
        keys.isControlPressed ||
        keys.isMetaPressed ||
        keys.isAltPressed) {
      return false;
    }
    if (toggleAidByKey(c, e.logicalKey)) return true;
    final line = _tab?.commandLine.currentState;
    if (e.logicalKey == LogicalKeyboardKey.f2) {
      return line?.handleKey(e) ?? false;
    }
    if (e.logicalKey != LogicalKeyboardKey.escape || _inTextField()) {
      return false;
    }
    final used =
        (line?.handleKey(e) ?? false) ||
        _scene != null &&
            (_editing!.handleKey(e) || _solidEditing!.handleKey(e));
    if (!used) c.cancel();
    _focusCanvas();
    return true;
  }

  /// Letters and digits go to the command line from anywhere but a text
  /// field: a list or a button in a panel keeps the focus once it is used.
  KeyEventResult _onPageKey(FocusNode node, KeyEvent e) {
    final keys = HardwareKeyboard.instance;
    // The drawing leaves keys held with Cmd, Ctrl or Alt to the page.
    if (!_inTextField() &&
        (_tab?.commandLine.currentState?.handleErase(e) ?? false)) {
      return KeyEventResult.handled;
    }
    if (_drawingKey(e)) return KeyEventResult.handled;
    if (e is! KeyDownEvent ||
        _controller == null ||
        _canvasFocus.hasPrimaryFocus ||
        keys.isControlPressed ||
        keys.isMetaPressed ||
        keys.isAltPressed ||
        !RegExp(r'^[A-Za-z0-9]$').hasMatch(e.character ?? '') ||
        _inTextField()) {
      return KeyEventResult.ignored;
    }
    _focusCanvas();
    _type(e);
    return KeyEventResult.handled;
  }

  static bool get _desktop =>
      !kIsWeb &&
      const {
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      }.contains(defaultTargetPlatform);

  /// The drawing's name with another [extension].
  String _nameAs(String extension) =>
      '${baseNameWithoutExtension(_name ?? _l.untitled)}.$extension';

  /// Whether the open drawing came from a DGN that can be saved as one.
  bool get _savesDgn {
    final c = _controller;
    return c != null && canEncodeDgn(c.drawing);
  }

  /// Saves over the open file when it is on disk in a format that can be
  /// written, else asks where.
  Future<void> _save() async {
    // What is being drawn is saved too, unless the part can't have it.
    if (!_leaveSketch()) return;
    if (_tab case final tab?) await _saveTab(tab);
  }

  /// True once all of the drawing is in the file.
  Future<bool> _saveTab(DocumentTab tab) async {
    final c = tab.controller;
    if (c == null) return false;
    final path = tab.path;
    final lower = path?.toLowerCase() ?? '';
    final dgn = canEncodeDgn(c.drawing);
    if (path != null &&
        _desktop &&
        (lower.endsWith('.dxf') || lower.endsWith('.dgn') && dgn)) {
      return _writeTo(tab, path);
    }
    return _saveTabAs(tab, dgn ? 'dgn' : 'dxf');
  }

  Future<void> _saveAs() => _saveCopy(_savesDgn ? 'dgn' : 'dxf');

  Future<void> _saveCopy(String extension) async {
    if (_tab case final tab?) await _saveTabAs(tab, extension);
  }

  bool _dwgInUse(String path) => _shared._pages.any(
    (page) => page._tabs.tabs.any(
      (tab) => [
        tab.file.dwgSource,
        tab.path,
      ].any((source) => source != null && _sameFile(path, source)),
    ),
  );

  /// A DWG is always a copy. Its name never becomes the target of Save.
  Future<void> _saveDwg() async {
    final tab = _tab, c = tab?.controller;
    if (tab == null || c == null || !_leaveSketch()) return;
    final file = tab.file;
    bool current() => mounted && _tabs.contains(tab) && tab.controller == c;
    final stem = baseNameWithoutExtension(file.title);
    var name = file.dwgSource == null ? '$stem.dwg' : '$stem-2.dwg';
    try {
      await c.viewsDrawn;
      if (!mounted || !current()) return;
      final revision = c.session.revision;
      final view = _modelViewForSave(tab);
      var save = encodeDwg(c.drawing, modelView: view);
      final unchecked = <String>{};
      final references = _desktop ? ownXrefs(c.drawing) : const <CadBlock>[];
      final losses = dwgLosses(context, c.drawing, save, tab.partDirty);
      if (losses.isNotEmpty || !file.dwgWarned) {
        final accepted = await confirmDwgCopy(context, [
          if (!file.dwgWarned) _l.dwgCheckFile,
          ...losses,
        ]);
        if (!current() || !accepted) return;
        file.dwgWarned = true;
      }
      String? path;
      if (_desktop) {
        var suffix = 2;
        while (true) {
          final loc = await getSaveLocation(
            suggestedName: name,
            acceptedTypeGroups: [
              const XTypeGroup(label: 'DWG', extensions: ['dwg']),
            ],
          );
          if (loc == null || !mounted || !current()) return;
          path = loc.path.toLowerCase().endsWith('.dwg')
              ? loc.path
              : '${loc.path}.dwg';
          if (!_dwgInUse(path)) break;
          final retry = await chooseAnotherDwgName(context, baseName(path));
          if (!retry || !current()) return;
          do {
            name = '$stem-${suffix++}.dwg';
          } while (baseName(path) == name);
        }
        name = baseName(path);
        if (references.isNotEmpty) {
          // The chooser can stay open while another view edits the file.
          // Never export new edits under an earlier loss confirmation.
          if (revision != c.session.revision) {
            if (tab == _tab) await _saveDwg();
            return;
          }
          final links = _linksOf(tab);
          if (links == null) {
            unchecked.addAll(references.map((b) => b.name));
          } else {
            final copy = links.pathsForCopy(path);
            unchecked.addAll(copy.unchecked);
            if (copy.paths.isNotEmpty) {
              final moved = encodeDwg(
                c.drawing,
                modelView: view,
                xrefPaths: copy.paths,
              );
              if (mapEquals(save.unsaved, moved.unsaved) &&
                  mapEquals(save.simplified, moved.simplified)) {
                save = moved;
              } else {
                // A longer path may exceed the R2000 string limit.
                unchecked.addAll(copy.paths.keys);
              }
            }
          }
        }
        await _shared.saver.write(path, save.bytes);
        widget.recents.add(path);
      } else if (!await _handOver(save.bytes, name, 'image/vnd.dwg')) {
        return;
      }
      if (!current()) return;
      if (losses.isEmpty && unchecked.isEmpty) {
        c.session.markSaved(revision);
        setState(() {});
        _shared.changed();
      }
      _tell([
        _l.saved(name),
        if (unchecked.isNotEmpty) _l.dwgCheckLinks(unchecked.join(', ')),
      ], path: path);
    } catch (e) {
      if (current()) setState(() => tab.error = _l.couldNotSave(name, '$e'));
    }
  }

  /// Saves a copy as DXF (AutoCAD 2000) or, for a drawing that came from
  /// one, DGN, choosing where: a save dialog on desktop, a download on the
  /// web, the share sheet on phones. [suggested] is the file name to offer.
  /// True once all of the drawing is in the file.
  Future<bool> _saveTabAs(
    DocumentTab tab,
    String extension, [
    String? suggested,
  ]) async {
    final c = tab.controller;
    if (c == null) return false;
    final dgn = extension == 'dgn';
    final name =
        suggested ?? '${baseNameWithoutExtension(tab.file.title)}.$extension';
    try {
      if (!_desktop) {
        await c.viewsDrawn;
        final revision = c.session.revision;
        final save = dgn ? _encodeDgn(c) : null;
        final bytes = save?.bytes ?? _encodeDxf(tab);
        if (await _handOver(bytes, name, 'image/vnd.$extension')) {
          return _saved(
            tab,
            revision,
            name,
            null,
            dgn: save,
            lostImages: dgn ? const [] : await _saveNewImages(tab, null),
          );
        }
        return false;
      }
      final loc = await getSaveLocation(
        suggestedName: name,
        acceptedTypeGroups: [
          XTypeGroup(
            label: dgn ? _l.dgnFileType : _l.dxfFileType,
            extensions: [extension],
          ),
        ],
      );
      if (loc == null) return false;
      var path = loc.path;
      if (!path.toLowerCase().endsWith('.$extension')) {
        path = '$path.$extension';
      }
      return await _writeTo(tab, path);
    } catch (e) {
      if (mounted) setState(() => tab.error = _l.couldNotSave(name, '$e'));
      return false;
    }
  }

  /// Keeps how model space is looked at now, for it to open that way again.
  CadModelView? _modelViewForSave(DocumentTab tab) {
    final c = tab.controller!;
    final size = c.viewportSize;
    if (c.space is CadModelSpace && c.scale > 0 && !size.isEmpty) {
      return tab.scene?.modelView ??
          CadModelView(
            center: CadVec3(c.center.dx, c.center.dy),
            height: size.height / c.scale,
            aspect: size.width / size.height,
          );
    }
    return c.drawing.modelView;
  }

  Uint8List _encodeDxf(DocumentTab tab) {
    final drawing = tab.controller!.drawing;
    drawing.modelView = _modelViewForSave(tab);
    return encodeDxf(drawing);
  }

  static DgnSave _encodeDgn(CadViewController c) =>
      encodeDgn(c.drawing, modified: DateTime.now());

  /// Downloads a file (web) or opens the share sheet with it (phones).
  /// False when that was dismissed.
  Future<bool> _handOver(Uint8List bytes, String name, String mimeType) async {
    final file = XFile.fromData(bytes, mimeType: mimeType, name: name);
    if (kIsWeb || _shared.download != null) {
      await (_shared.download?.call(file, name) ?? file.saveTo(name));
      return true;
    }
    final box = context.findRenderObject() as RenderBox?;
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [name],
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
    return result.status == ShareResultStatus.success;
  }

  /// Asks for sheets and paper, then where to, and writes a PDF.
  Future<void> _exportPdf() async {
    final c = _controller;
    if (c == null || _makingPdf) return;
    final choices = await askPdfChoices(context, c);
    if (choices == null || !mounted) return;
    var name = _nameAs('pdf');
    try {
      String? path;
      if (_desktop) {
        final loc = await getSaveLocation(
          suggestedName: name,
          acceptedTypeGroups: [
            XTypeGroup(label: _l.pdfFileType, extensions: const ['pdf']),
          ],
        );
        if (loc == null || !mounted) return;
        path = loc.path;
        if (!path.toLowerCase().endsWith('.pdf')) path = '$path.pdf';
        name = baseName(path);
      }
      final pdf = await _makePdf(c, choices);
      if (pdf == null) return;
      if (path != null) {
        await _shared.saver.write(path, pdf.bytes);
      } else if (!await _handOver(pdf.bytes, name, 'application/pdf')) {
        return;
      }
      if (mounted) _tell([_l.saved(name), ..._leftOut(pdf)], path: path);
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotSave(name, '$e'));
    }
  }

  /// Asks for sheets and paper, then shows a preview to print from.
  Future<void> _print() async {
    final tab = _tab;
    if (tab?.pdf != null) return _printPdf(tab!);
    final c = _controller;
    if (c == null || _makingPdf) return;
    final choices = await askPdfChoices(context, c, printing: true);
    if (choices == null || !mounted) return;
    try {
      final space = c.space;
      final pdf = await _makePdf(c, choices);
      if (pdf == null || !mounted) return;
      final notes = _leftOut(pdf);
      // Stays until it is dismissed, so it is there after the preview.
      if (notes.isNotEmpty) setState(() => _error = notes.join('\n'));
      final page = choices.spaces.indexOf(space);
      await printPdfWithPreview(
        context,
        document: PdfDocument.open(pdf.bytes),
        title: _nameAs('pdf'),
        currentPage: page < 0 ? 0 : page,
      );
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotPrint('$e'));
    }
  }

  /// Null when the page went away meanwhile.
  Future<CadPdfResult?> _makePdf(
    CadViewController c,
    PdfChoices choices,
  ) async {
    setState(() => _makingPdf = true);
    try {
      await c.viewsDrawn;
      // The progress shows before the drawing is copied to the other thread.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return null;
      final language = Localizations.localeOf(context).toLanguageTag();
      final own = await _shared.fonts.folder();
      return await makePdf(
        c,
        choices,
        title: _nameAs('pdf'),
        language: language,
        fontFolders: kIsWeb ? null : [?own, ...fontFolders()],
      );
    } finally {
      if (mounted) setState(() => _makingPdf = false);
    }
  }

  /// What the reader of [pdf] won't see as it is in the drawing.
  List<String> _leftOut(CadPdfResult pdf) => [
    if (pdf.pages.any((p) => p.cutOff)) _l.pdfCutOff,
    if (pdf.missingCharacters.isNotEmpty)
      _l.pdfMissingCharacters(pdf.missingCharacters.take(20).join(' ')),
    if (pdf.missingImages.any((f) => f.isNotEmpty))
      _l.pdfMissingImages(
        pdf.missingImages.where((f) => f.isNotEmpty).take(5).join(', '),
      ),
  ];

  /// Tells that something is done, and in further [lines] what to know about
  /// it, which stays until it is dismissed. [path] is the file it made.
  void _tell(List<String> lines, {String? path}) => notify(
    context,
    lines.join('\n'),
    kind: lines.length > 1 ? NoticeKind.problem : NoticeKind.done,
    action: path == null || !_desktop
        ? null
        : (_l.showInFolder, () => _showInFolder(path)),
  );

  Future<void> _showInFolder(String path) async {
    if (!await showInFolder(path) && mounted) {
      notify(context, _l.couldNotShowInFolder, kind: NoticeKind.problem);
    }
  }

  /// What a command needs or found: on the command line, or in a notice
  /// where that can't be seen.
  void _say(String text) {
    final tab = _tab, c = _controller;
    if (tab == null || c == null) return notify(context, text);
    if (_compact) return c.note(text);
    final panels = _panelsOf(tab);
    if (_dock.isShown('command', {for (final p in panels) p.id})) {
      c.note(text);
    } else {
      notify(context, text);
    }
  }

  /// Writes the drawing in the format of [path]'s extension. True once all of
  /// it is there.
  Future<bool> _writeTo(DocumentTab tab, String path) async {
    final c = tab.controller;
    if (c == null) return false;
    final name = baseName(path);
    final dgn = path.toLowerCase().endsWith('.dgn');
    try {
      await c.viewsDrawn;
      if (!dgn && _desktop) tab.file.links?.moveTo(path);
      final revision = c.session.revision;
      final save = dgn ? _encodeDgn(c) : null;
      final original = dgn ? tab.file.dgnPath : tab.file.lossyPath;
      final replacing = original != null && _sameFile(path, original);
      final losses = save == null ? _dxfLosses(c.drawing) : _dgnLosses(save);
      final warning = losses.join('\n');
      if (replacing && !(dgn && tab.file.dgnWarned == warning)) {
        final choice = await _confirmOverwrite(name, [
          ...losses,
          if (dgn && tab.file.dgnWarned == null) _l.dgnCheckFile,
        ]);
        if (!mounted || !_tabs.contains(tab)) return false;
        switch (choice) {
          case _OverwriteChoice.cancel:
            return false;
          case _OverwriteChoice.copy:
            final extension = dgn ? 'dgn' : 'dxf';
            final stem = name.substring(0, name.lastIndexOf('.'));
            return await _saveTabAs(tab, extension, '$stem-2.$extension');
          case _OverwriteChoice.overwrite:
        }
      }
      await _shared.saver.write(path, save?.bytes ?? _encodeDxf(tab));
      if (replacing) {
        if (dgn) {
          tab.file.dgnWarned = warning;
        } else {
          tab.file.lossyPath = null;
        }
      }
      final whole = _saved(
        tab,
        revision,
        name,
        path,
        dgn: save,
        lostImages: dgn ? const [] : await _saveNewImages(tab, path),
      );
      widget.recents.add(path);
      return whole;
    } catch (e) {
      if (mounted) setState(() => tab.error = _l.couldNotSave(name, '$e'));
      return false;
    }
  }

  /// [tab]'s drawing was written as it stood at [revision]. Since then it may
  /// have been edited, or closed. It still counts as
  /// changed when [dgn] couldn't hold all of the changes. True when nothing was
  /// left out of the file.
  bool _saved(
    DocumentTab tab,
    int revision,
    String name,
    String? path, {
    DgnSave? dgn,
    List<String> lostImages = const [],
  }) {
    if (!mounted) return false;
    final drawing = tab.controller?.drawing;
    final scans = drawing == null
        ? const <String>[]
        : scansNotBeside(drawing, path);
    if (_tabs.contains(tab)) {
      if (dgn == null || dgn.unsaved.isEmpty) {
        tab.controller!.session.markSaved(revision);
      }
      setState(() {
        tab.file
          ..title = name
          ..path = path ?? tab.path;
      });
      _remember();
      _shared.changed();
    }
    _tell([
      _l.saved(name),
      if (dgn != null) ..._dgnLosses(dgn),
      if (lostImages.isNotEmpty)
        _l.picturesNotSaved(lostImages.take(5).join(', ')),
      if (scans.isNotEmpty) _l.scanKeepBeside(scans.take(5).join(', ')),
    ], path: path);
    return lostImages.isEmpty && (dgn == null || dgn.unsaved.isEmpty);
  }

  void _undo() {
    if (_sketching?.sketch case final sketch?) return sketch.model.undo();
    final c = _controller;
    if (c != null && c.undo()) _focusCanvas();
  }

  void _redo() {
    if (_sketching?.sketch case final sketch?) return sketch.model.redo();
    final c = _controller;
    if (c != null && c.redo()) _focusCanvas();
  }

  void _copy() {
    final c = _controller;
    if (c == null || c.selection.isEmpty) return;
    _shared.clipboard.value = CadClipboard(c.drawing, c.selection);
  }

  void _cut() {
    final clip = _controller?.cut(label: _l.cut);
    if (clip != null) _shared.clipboard.value = clip;
  }

  void _copyBase() {
    _controller?.runCommand('COPYBASE');
    _focusCanvas();
  }

  void _find() {
    _controller?.openFind();
  }

  /// Has what was copied follow the pointer, to be placed by a click. [at]
  /// is where on the drawing the pointer is, when it was over a menu.
  void _paste({Offset? at}) {
    final c = _controller;
    if (c == null || !c.editable || _shared.clipboard.value == null) return;
    c.runCommand('PASTECLIP');
    if (at != null) c.hover(at);
    _focusCanvas();
  }

  /// Offers a snap for the next point only.
  void _snapMenu(Offset global) {
    final c = _controller;
    if (c == null) return;
    _drawingMenu.currentState?.open(
      global,
      snapMenuItems(context, c, onDone: _focusCanvas),
    );
  }

  /// Opens the menu for the command that is running.
  void _commandMenu(Offset global) {
    final c = _controller;
    if (c == null) return;
    _drawingMenu.currentState?.open(
      global,
      commandMenuItems(
        context,
        c,
        onZoomExtents: () => _zoomExtents(c),
        onDone: _focusCanvas,
      ),
    );
  }

  /// Opens the menu for the selection or the drawing, in the plan or the
  /// turned view.
  void _contextMenu(Offset global) {
    final c = _controller, scene = _scene;
    if (c == null) return;
    final canvas = _canvasFocus.context?.findRenderObject() as RenderBox?;
    // What is pasted shows where the menu was opened until the pointer moves.
    final at = canvas?.globalToLocal(global);
    if (_editing case final editing? when editing.isOpen && at != null) {
      editing.pickForMenu(at);
      _drawingMenu.currentState?.open(global, [
        ...sheetContextItems(
          context,
          editing.model!,
          edge: editing.edge,
          onTool: _sheetTool,
        ),
        const CadMenuDivider(),
        CadMenuItem(_l.sketchFinish, () {
          editing.close();
          _focusCanvas();
        }),
      ]);
      return;
    }
    if (_solidEditing case final editing? when editing.isOpen && at != null) {
      editing.pickForMenu(at);
      _drawingMenu.currentState?.open(global, [
        ...solidContextItems(context, editing.model!, editing.edges),
        const CadMenuDivider(),
        CadMenuItem(_l.sketchFinish, () {
          editing.close();
          _focusCanvas();
        }),
      ]);
      return;
    }
    _drawingMenu.currentState?.open(
      global,
      DrawingMenu(
        context: context,
        controller: c,
        scene: scene,
        canPaste: _shared.clipboard.value != null,
        onCut: _cut,
        onCopy: _copy,
        onCopyBase: _copyBase,
        onPaste: () => _paste(at: at),
        onZoomExtents: () => _zoomExtents(c),
        onChangeView: _changeView,
        onPlan: _closeScene,
        onInfo: _info,
        onProperties: _showProperties,
        onDone: _focusCanvas,
      ).items(),
    );
  }

  void _showProperties() => _openPanel('properties');

  /// The panels for [tab], shared by the desktop docks and the phone drawer.
  List<DockPanel> _panelsOf(DocumentTab tab) {
    final c = tab.controller;
    if (c == null) return const [];
    return [
      DockPanel(
        id: 'properties',
        title: _l.propertiesTab,
        keepWhen: (c, _editing, _solidEditing),
        builder: (_) => PartEditingPanel(
          key: ObjectKey(c),
          editing: _editing!,
          onSketch: () => _sketchHere(_editing!),
          onProfile: () => _profileHere(_editing!),
          properties: SolidEditingPanel(
            editing: _solidEditing!,
            onPull: () => c.runCommand('PRESSPULL'),
            onShell: () => c.runCommand('SHELL'),
            otherwise: PropertiesPanel(
              controller: c,
              fonts: _shared.systemFonts,
            ),
          ),
        ),
      ),
      DockPanel(
        id: 'layers',
        title: _l.layersTab,
        keepWhen: c,
        builder: (_) => CadLayerList(key: ObjectKey(c), controller: c),
      ),
      if (c.space is CadLayoutSpace)
        DockPanel(
          id: 'viewports',
          title: _l.ribbonViewports,
          keepWhen: c,
          builder: (_) => ViewportPanel(key: ObjectKey(c), controller: c),
        ),
      DockPanel(
        id: 'blocks',
        title: _l.infoBlocks,
        keepWhen: c,
        builder: (_) => BlockPanel(key: ObjectKey(c), controller: c),
      ),
      if (_linksOf(tab) case final links?)
        DockPanel(
          id: 'links',
          title: _l.linksTitle,
          keepWhen: (c, links),
          builder: (_) => LinkPanel(
            key: ObjectKey(c),
            controller: c,
            links: links,
            onAttach: _attachLinks,
            onReload: _reloadLinks,
            onFind: _findLink,
            onOpen: _openLink,
          ),
        ),
      if ((_compact || _roomForParts) && HistoryTree.hasParts(c))
        DockPanel(
          id: 'history',
          title: _l.history3d,
          keepWhen: (c, _editing, _solidEditing),
          builder: (_) => HistoryTree(
            key: ObjectKey(c),
            controller: c,
            editing: _editing,
            solids: _solidEditing,
            onEdit: (path, step, [tool]) {
              if (_compact) _scaffold.currentState?.closeEndDrawer();
              _editFromTree(c, path, step, tool);
            },
            onOpenLink: _openLink,
          ),
        ),
      if (tab.assembly case final assembly?)
        DockPanel(
          id: 'assembly',
          title: _l.assembly,
          keepWhen: assembly,
          onClose: _closeAssembly,
          builder: (_) => AssemblyPanel(model: assembly),
        ),
      DockPanel(
        id: 'devtools',
        title: _l.devTools,
        keepWhen: tab,
        builder: (_) => DevToolsPanel(tab: tab),
      ),
      DockPanel(
        id: 'command',
        title: _l.commandLinePanel,
        keepWhen: (c, tab.commandLine),
        builder: (_) => CommandLine(
          key: tab.commandLine,
          controller: c,
          onDone: _focusCanvas,
          onHistory: _toggleHistory,
        ),
      ),
    ];
  }

  /// F12, wherever the focus is.
  bool _devToolsKey(KeyEvent e) {
    if (e is! KeyDownEvent ||
        e.logicalKey != LogicalKeyboardKey.f12 ||
        !isFront ||
        !(ModalRoute.isCurrentOf(context) ?? true)) {
      return false;
    }
    _toggleDevTools();
    return true;
  }

  void _toggleDevTools() {
    final tab = _tab;
    final docked = tab?.controller != null && !_compact;
    final shown = docked
        ? _dock.isShown('devtools', {for (final p in _panelsOf(tab!)) p.id})
        : _dock.isOpen('devtools');
    shown ? _dock.close('devtools') : _dock.show('devtools');
  }

  /// The developer tools where there are no docks for them: beside the start
  /// page or a PDF, or below anything on a small screen.
  Widget _withDevTools(Widget page, {required bool docked}) =>
      ListenableBuilder(
        listenable: _dock,
        child: page,
        builder: (context, page) {
          final open = !docked && _dock.isOpen('devtools');
          final theme = Theme.of(context);
          return Flex(
            direction: _compact ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(key: const ValueKey('beside'), child: page!),
              if (open)
                SizedBox(
                  width: _compact ? null : 320,
                  height: _compact
                      ? MediaQuery.sizeOf(context).height * 0.45
                      : null,
                  child: Material(
                    color: theme.colorScheme.surfaceContainerLow,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 8,
                                ),
                                child: Text(
                                  _l.devTools,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: _l.close,
                              icon: const Icon(Icons.close),
                              onPressed: () => _dock.close('devtools'),
                            ),
                          ],
                        ),
                        Expanded(child: DevToolsPanel(tab: _tab)),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      );

  /// F2: room for more of the history, or as little as at first again.
  void _toggleHistory() {
    final g = _dock.groupOf('command');
    final side = g == null ? null : _dock.sideOf(g);
    if (side == null || side.vertical) return;
    final strip = _dock.strip(side);
    strip.size = strip.size == null ? 220 : null;
    _dock.changed();
  }

  /// What is typed goes to the command line, which opens for it when it is
  /// closed or behind another panel.
  bool _type(KeyEvent e) {
    final tab = _tab;
    if (tab == null) return false;
    final line = tab.commandLine.currentState;
    if (line != null) return line.handleKey(e);
    if (e.logicalKey != LogicalKeyboardKey.f2 &&
        (e.character ?? '').trim().isEmpty) {
      return false;
    }
    final code = e.character?.codeUnitAt(0) ?? 0x21;
    if (code < 0x20 || code == 0x7f) return false;
    _dock.show('command');
    if (e.logicalKey == LogicalKeyboardKey.f2) return true;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => tab.commandLine.currentState?.handleKey(e),
    );
    return true;
  }

  Future<void> _pick() async {
    final extensions = [
      ...['dwg', 'dxf', 'dgn', 'pdf'],
      ...solidFileExtensions,
      ...scanExtensions,
    ];
    final group = XTypeGroup(
      label: _l.drawingsFileType,
      extensions: [
        ...extensions,
        // GTK matches the case too, and CAD files are often PLAN.DWG.
        if (defaultTargetPlatform == TargetPlatform.linux)
          for (final e in extensions) e.toUpperCase(),
      ],
      uniformTypeIdentifiers: const ['public.data'],
    );
    final List<XFile> files;
    try {
      files = await openFiles(acceptedTypeGroups: [group]);
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotOpenPicker('$e'));
      return;
    }
    if (mounted) _addFiles([for (final f in files) _pickedTab(f)]);
  }

  DocumentTab _pickedTab(XFile f) => kIsWeb
      ? DocumentTab.file(f.name, read: f.readAsBytes)
      : DocumentTab.file(
          f.name,
          path: f.path,
          read: () async {
            await _finishSave(f.path);
            return f.readAsBytes();
          },
        );

  DocumentTab _fileTab(String path, {bool fromLastRun = false}) =>
      DocumentTab.file(
        baseName(path),
        path: path,
        fromLastRun: fromLastRun,
        read: () async {
          if (fromLastRun) await widget.recents.restore(path);
          await _finishSave(path);
          return File(path).readAsBytes();
        },
      );

  /// Opens each of [files] in a tab, or shows the one it is open in already,
  /// and ends at the last. The others are read when they are first shown.
  void _addFiles(List<DocumentTab> files) {
    if (files.isEmpty) return;
    final opener = _tab;
    final held = _adding;
    _adding = true;
    _pageError = null;
    _strip.clearHold();
    for (final tab in files) {
      final open = tab.path == null
          ? null
          : _tabs.tabs.where((t) => _sameFile(t.path ?? '', tab.path!));
      if (open?.firstOrNull case final there?) {
        there.importInto = tab.importInto ?? there.importInto;
        _tabs.focusOpened(there);
      } else {
        if (tab.path case final path?) widget.recents.keep(path);
        _tabs.add(tab..opener = opener);
      }
    }
    _adding = held;
    if (!held) _tabsChanged();
  }

  /// Before [path] is read: completes a save of it that was cut short.
  Future<void> _finishSave(String path) async {
    if (_desktop) await _shared.saver.finishInterrupted(path);
  }

  void _openPath(String path) => openPaths([path]);

  @override
  void openPaths(List<String> paths) {
    // It may be behind others, or in the Dock.
    if (!isFront) widget.window?.activate();
    // The app was started with a file, which the system tells it of only now.
    if (_welcome case final tab? when tab.isPlaceholder) _tabs.remove([tab]);
    _welcome = null;
    _addFiles([for (final p in paths) _fileTab(p)]);
  }

  void _openSample() => _addFiles([sampleTab()]);

  /// Reads the file of [tab], which is on screen for the first time.
  Future<void> _read(DocumentTab tab) async {
    final name = tab.title, path = tab.path;
    if (_openIn(path) case final file?) {
      _show(tab, file);
      return;
    }
    setState(() {
      tab
        ..reading = true
        ..failed = false
        ..error = null;
    });
    final clock = Stopwatch()..start();
    final log = DevTools.instance;
    final Uint8List bytes;
    try {
      bytes = await tab.read!();
    } catch (e, stack) {
      log.addError(e, stack, 'reading $name');
      if (tab.fromLastRun && e is! PathNotFoundException) {
        // Showing it again tries again, now or on the next launch.
        if (!mounted || !_tabs.contains(tab)) return;
        setState(() {
          tab
            ..reading = false
            ..failed = true
            ..error = _l.couldNotRead(name, '$e');
        });
        return;
      }
      if (path != null) widget.recents.remove(path);
      if (mounted) _notOpened(tab, _l.couldNotReadMoved(name));
      return;
    }
    final bool solid;
    try {
      solid = isSolidFile(bytes);
      if (isPdf(bytes)) {
        final document = PdfDocument.open(bytes);
        if (document.pageCount == 0) throw const FormatException('no pages');
        if (!mounted || !_tabs.contains(tab)) return;
        tab.pdf = OpenPdf(document, bytes);
      } else {
        final CadDrawing drawing;
        if (solid) {
          drawing = await openSolidFile(bytes, name: _stemOf(name));
        } else if (scanFormatOf(name) != null) {
          if (!mounted) return;
          final scan = await askScan(context, name, bytes);
          if (!mounted || !_tabs.contains(tab)) return;
          if (scan == null) return _notOpened(tab);
          drawing = scanDrawing(name, scan.$1, scan.$2);
        } else {
          drawing = await openCadDrawing(
            bytes,
            loadReference: await _shared.fonts.loader(
              path == null || kIsWeb ? null : siblingReader(path),
            ),
            xrefs: path == null || !_desktop
                ? null
                : LinkedFiles(path, DrawingLinks.allowed(_preferences)),
          );
        }
        if (!mounted || !_tabs.contains(tab)) return;
        // Another window may have been quicker.
        if (_openIn(path) case final file?) {
          _show(tab, file);
          return;
        }
        final errors = drawing.diagnostics
            .where((d) => d.level == CadDiagnosticLevel.error)
            .length;
        tab.fill(_controllerFor(drawing));
        unawaited(_shared.systemFonts.prepare(outlineFontsOf(drawing)));
        _shared.files.add(tab.file);
        _openAsSaved(tab);
        unawaited(_startLinks(tab));
        if (errors > 0) tab.error = _l.partsUnreadable(errors);
      }
    } on CosPasswordException {
      if (mounted) _notOpened(tab, _l.pdfNeedsPassword(name));
      return;
    } on CadOpenException catch (e) {
      if (mounted) {
        _notOpened(
          tab,
          _l.openFailed(name, e.notCad ? _l.notADrawing : e.message),
        );
      }
      return;
    } catch (e, stack) {
      log.addError(e, stack, 'opening $name');
      if (mounted) _notOpened(tab, _l.couldNotRead(name, '$e'));
      return;
    }
    log.add(
      'Opened $name, ${(bytes.length / 1024).ceil()} KB, '
      'in ${clock.elapsedMilliseconds} ms',
    );
    tab
      ..read = null
      ..reading = false
      ..opener = null;
    if (path != null) widget.recents.add(path);
    if (tab == _tab) {
      if (tab.controller case final c?) {
        _lastDrawing = tab;
        if (solid) _sayLeftOut(c.drawing);
        // The plan only has the box around a scan, and shows little of a part.
        // It has to be laid out first, for the view in space to know how
        // much fits.
        if (solid || c.drawing.blocks.values.any((b) => b.scan != null)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && tab == _tab) _openScene();
          });
        }
      }
      _aids.controller = tab.controller;
      _watchPanels();
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusTab());
    }
    setState(() {});
  }

  /// The drawing at [path], if a tab of any window has it.
  OpenFile? _openIn(String? path) {
    if (path == null) return null;
    _shared.files.removeWhere((f) => f.views.isEmpty);
    return _shared.files
        .where((f) => _sameFile(f.path ?? '', path))
        .where((f) => f.views.any((t) => t.controller != null))
        .firstOrNull;
  }

  /// Shows in [tab], instead of reading its file, what others have of it.
  void _show(DocumentTab tab, OpenFile file) {
    final other = file.views.firstWhere((t) => t.controller != null);
    tab
      ..share(other, _viewOf(other.controller!))
      ..read = null
      ..reading = false
      ..opener = null;
    _shared.changed();
    if (tab == _tab) {
      _lastDrawing = tab;
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusTab());
    }
    setState(() {});
  }

  /// Another view of the drawing of [c]: of its first sheet if that shows the
  /// model, and of the model otherwise.
  CadViewController _viewOf(CadViewController c) {
    final next = _controllerFor(c.drawing, c.session);
    final sheet = next.spaces.whereType<CadLayoutSpace>().firstOrNull;
    return next
      ..modelColor = c.modelColor
      ..sheetColor = c.sheetColor
      ..currentLayer = c.currentLayer
      ..space = c.space is CadModelSpace && sheet != null
          ? sheet
          : const CadModelSpace();
  }

  /// NEWVIEW: another view of [tab]'s drawing, in a window of its own where
  /// there can be several.
  void _newView([DocumentTab? tab]) {
    tab ??= _tab;
    final c = tab?.controller;
    if (tab == null || c == null) return;
    final view = DocumentTab.view(tab, _viewOf(c));
    if (widget.window case final window?) {
      window.windows.open(view);
    } else {
      _tabs.insert(_tabs.indexOf(tab) + 1, view);
    }
    _shared.changed();
  }

  /// Takes away the tab of a file that couldn't be opened and says [why] where
  /// it was opened from.
  void _notOpened(DocumentTab tab, [String? why]) {
    if (!_tabs.contains(tab)) return;
    final opener = tab.opener;
    final shown = tab == _tab;
    _adding = true;
    _tabs.remove([tab]);
    if (shown && opener != null && _tabs.contains(opener)) {
      _tabs.activate(_tabs.indexOf(opener));
    }
    _adding = false;
    _error = why;
    _tabsChanged();
  }

  /// Asks what to import from the PDF on screen, and does.
  Future<void> _importShownPdf() async {
    final tab = _tab;
    final pdf = tab?.pdf;
    if (tab == null || pdf == null || tab.loading != null) return;
    final target = _importTarget;
    final choices = await askPdfImport(
      context,
      document: pdf.document,
      page: pdf.viewer.currentPage,
      openDrawing: target?.title,
      intoOpen: target != null && target == tab.importInto,
    );
    if (choices == null || !mounted) return;
    await _importPdf(tab, choices.intoOpen ? target : null, choices);
  }

  Future<void> _printPdf(DocumentTab tab) async {
    final pdf = tab.pdf!;
    try {
      await printPdfWithPreview(
        context,
        document: pdf.document,
        title: tab.title,
        currentPage: pdf.viewer.currentPage,
      );
    } catch (e) {
      if (mounted) setState(() => tab.error = _l.couldNotPrint('$e'));
    }
  }

  /// Adds what [choices] ask for of the PDF in [tab] to the drawing in
  /// [into], right of all it has, or to a new one.
  Future<void> _importPdf(
    DocumentTab tab,
    DocumentTab? into,
    PdfImportChoices choices,
  ) async {
    final name = tab.title, bytes = tab.pdf!.bytes;
    final open = into?.controller;
    final units = open?.drawing.units ?? CadUnits.millimeters;
    final stem = baseNameWithoutExtension(name);
    final plain = stem.replaceAll(
      RegExp(r'[^\p{L}\p{N}_-]+', unicode: true),
      '_',
    );
    var prefix = plain;
    bool taken(String p) =>
        open?.drawing.images.keys.any(
          (k) => k.startsWith('${p.toLowerCase()}-'),
        ) ??
        false;
    for (var i = 2; taken(prefix); i++) {
      prefix = '$plain($i)';
    }
    setState(() {
      tab
        ..loading = name
        ..error = null;
    });
    final CadDrawing read;
    try {
      await WidgetsBinding.instance.endOfFrame;
      read = await readPdf(bytes, choices, units: units, prefix: prefix);
    } catch (e) {
      if (mounted) setState(() => tab.error = _l.couldNotRead(name, '$e'));
      return;
    } finally {
      if (mounted) setState(() => tab.loading = null);
    }
    if (!mounted || (into != null && !_tabs.contains(into))) return;
    final failed = read.diagnostics
        .where((d) => d.level == CadDiagnosticLevel.error)
        .length;
    final error = failed > 0 ? _l.partsUnreadable(failed) : null;
    final entities = read.modelSpace;
    if (entities.isEmpty) {
      setState(() => tab.error = error);
      notify(context, _l.importPdfNothing(name));
      return;
    }
    final DocumentTab target;
    if (into == null) {
      final d = CadDrawing(units: units, layers: {'0': const CadLayer('0')});
      target = DocumentTab.drawing(stem, _controllerFor(d));
      _strip.clearHold();
      _tabs.add(target);
    } else {
      target = into;
      _tabs.activate(_tabs.indexOf(into));
    }
    target.error = error;
    final c = target.controller!;
    final used = c.displayList.bounds;
    c.addImages(read.images);
    target.file.newImages.addAll(read.images.keys);
    c.paste(
      CadClipboard(read, entities),
      open == null || used.isEmpty
          ? CadTransforms.move(0, 0)
          : CadTransforms.move(used.maxX + used.width * 0.1, used.minY),
      label: _l.importPdfTitle,
    );
    // Added ones stay selected, to move them where they belong.
    if (open == null) c.clearSelection();
    c.zoomExtents();
    _tell([
      _l.importPdfDone(entities.length, name),
      if (entities.every((e) => e is CadImage)) _l.importPdfOnlyPictures,
      if (read.omitted.isNotEmpty) _l.importPdfLeftOut(_list(read.omitted)),
    ]);
  }

  /// Picks a PDF to import from into the open drawing.
  Future<void> _pickPdf() async {
    final into = _controller == null ? null : _tab;
    final XFile? file;
    final name = _l.pdfFileType;
    try {
      file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: name,
            extensions: const ['pdf', 'PDF'],
            uniformTypeIdentifiers: const ['com.adobe.pdf'],
          ),
        ],
      );
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotOpenPicker('$e'));
      return;
    }
    if (file == null || !mounted) return;
    _addFiles([_pickedTab(file)..importInto = into]);
  }

  static String _stemOf(String name) {
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  /// Tells what of a 3D file isn't in [read].
  void _sayLeftOut(CadDrawing read) {
    for (final d in read.diagnostics) {
      if (d.level == CadDiagnosticLevel.warning) _say(d.message);
    }
  }

  /// Adds the parts in STEP, IGES and SAT files to the open drawing.
  Future<void> _addSolidFile() async {
    final c = _controller;
    if (c == null) return;
    final List<XFile> files;
    try {
      files = await openFiles(
        acceptedTypeGroups: [
          XTypeGroup(
            label: _l.stepFileType,
            extensions: [
              ...solidFileExtensions,
              if (defaultTargetPlatform == TargetPlatform.linux)
                for (final e in solidFileExtensions) e.toUpperCase(),
            ],
            uniformTypeIdentifiers: const ['public.data'],
          ),
        ],
      );
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotOpenPicker('$e'));
      return;
    }
    for (final file in files) {
      final name = file.name;
      final CadDrawing read;
      try {
        final bytes = await file.readAsBytes();
        read = await openSolidFile(
          bytes,
          name: _stemOf(name),
          units: c.drawing.units,
        );
      } catch (e) {
        if (mounted) setState(() => _error = _l.couldNotRead(name, '$e'));
        return;
      }
      if (!mounted || _controller != c) return;
      _sayLeftOut(read);
      if (read.modelSpace.isEmpty) {
        notify(context, _l.importPdfNothing(name), kind: NoticeKind.problem);
        continue;
      }
      if (c.command != null) c.cancel();
      c.space = const CadModelSpace();
      final used = c.displayList.bounds;
      final added = CadDisplayListBuilder(read).buildModel().bounds;
      c.paste(
        CadClipboard(read, read.modelSpace),
        // Beside what is there. The first stays where its file has it.
        used.isEmpty
            ? CadTransforms.move(0, 0)
            : CadTransforms.move(
                used.maxX + used.width * 0.1 - added.minX,
                used.minY - added.minY,
              ),
        label: _l.stepAdd,
      );
      _say(_l.importPdfDone(read.modelSpace.length, name));
    }
    if (files.isEmpty) return;
    // They stay selected, to move them where they belong.
    if (_scene == null) {
      _openScene();
    } else {
      c.zoomExtents();
    }
    _focusCanvas();
  }

  // ---- Other drawings shown in this one

  DrawingLinks? _watchedLinks;

  /// The files that the drawing in [tab] references; null when it can't have
  /// any.
  DrawingLinks? _linksOf(DocumentTab? tab) {
    final c = tab?.controller;
    if (tab == null || c == null || !c.editable || !keepsParts(c.drawing)) {
      return null;
    }
    final file = tab.file;
    return file.links ??= DrawingLinks(
      c.session,
      view: () => file.views.map((t) => t.controller).nonNulls.first,
      pathOf: () => file.path,
      preferences: _preferences,
      recents: widget.recents,
      find: () => _shared.fonts.loader(
        file.path == null || kIsWeb ? null : siblingReader(file.path!),
      ),
    );
  }

  /// Looks again for what the drawing of [tab], just opened, references and
  /// didn't find, and says what is missing.
  Future<void> _startLinks(DocumentTab tab) async {
    final links = _linksOf(tab);
    if (links == null || links.all.isEmpty) return;
    await links.start();
    if (!mounted || tab != _tab) return;
    final missing = [
      for (final b in links.all)
        if (links.stateOf(b) != LinkState.loaded) b.name,
    ];
    if (missing.isEmpty) return;
    notify(
      context,
      _l.linksNotFound(missing.join(', ')),
      kind: NoticeKind.problem,
      action: (_l.linksShow, () => _openPanel('links')),
    );
  }

  /// The files of the references called [names] were written. Those saved in
  /// a tab here are shown as they are now, and for others it is offered.
  void _linksChanged(List<String> names) {
    final links = _linksOf(_tab);
    if (!mounted || links == null) return;
    final open = [for (final f in _shared.files) ?f.path];
    bool ours(CadBlock b) => switch (links.fileOf(b)) {
      final file? => open.any((path) => _sameFile(path, file)),
      null => false,
    };
    final now = [
      for (final b in links.all)
        if (names.contains(b.name) && ours(b)) b.name,
    ];
    if (now.isNotEmpty) _reloadLinks(now);
    final other = [
      for (final n in names)
        if (!now.contains(n)) n,
    ];
    if (other.isEmpty) return;
    notify(
      context,
      _l.linksChanged(other.join(', ')),
      action: (cadL10n(context).keywordReload, () => _reloadLinks(other)),
    );
  }

  Future<void> _reloadLinks(List<String> names) async {
    final tab = _tab, links = _linksOf(tab);
    if (links == null) return;
    final failed = await links.reload(names);
    if (!mounted || tab != _tab) return;
    if (failed.isEmpty) {
      _say(_l.linksReloaded(names.join(', ')));
    } else {
      notify(
        context,
        _l.linksNotFound(failed.join(', ')),
        kind: NoticeKind.problem,
      );
    }
  }

  /// Asks for drawings to show in this one.
  Future<List<XFile>> _pickLinks({required bool several}) async {
    final group = XTypeGroup(
      label: _l.drawingsFileType,
      extensions: [
        'dwg',
        'dxf',
        // GTK matches the case too.
        if (defaultTargetPlatform == TargetPlatform.linux) ...['DWG', 'DXF'],
      ],
      uniformTypeIdentifiers: const ['public.data'],
    );
    try {
      return several
          ? await openFiles(acceptedTypeGroups: [group])
          : [
              ?await openFile(acceptedTypeGroups: [group]),
            ];
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotOpenPicker('$e'));
      return const [];
    }
  }

  /// Takes [file] in for [links]. Gives its path, where files keep one. False
  /// when it is the drawing itself.
  Future<(bool, String?)> _takeLink(DrawingLinks links, XFile file) async {
    if (!_desktop) {
      links.pick(file.name, bytes: await file.readAsBytes());
      return (true, null);
    }
    final own = links.pathOf();
    if (own != null && _sameFile(own, file.path)) {
      if (mounted) notify(context, _l.linkSelf, kind: NoticeKind.problem);
      return (false, null);
    }
    links.pick(file.name, path: file.path);
    return (true, file.path);
  }

  void _linkFailed(String name, Object why) {
    if (!mounted) return;
    setState(
      () => _error = _l.couldNotRead(
        name,
        why is CadOpenException && why.notCad ? _l.notADrawing : '$why',
      ),
    );
  }

  /// XATTACH: shows other drawings in this one, each where a click puts it.
  Future<void> _attachLinks() async {
    final c = _controller, links = _linksOf(_tab);
    if (c == null || links == null) return;
    final read = <(CadBlock, XrefContents)>[];
    for (final file in await _pickLinks(several: true)) {
      try {
        final (taken, path) = await _takeLink(links, file);
        if (!taken) continue;
        read.add(
          await links.open(
            file.name,
            path,
            taken: {for (final (b, _) in read) b.name},
          ),
        );
      } catch (e) {
        _linkFailed(file.name, e);
      }
    }
    if (read.isEmpty || !mounted || _controller != c) return;
    c.startCommand(XrefAttachCommand(c, read));
    _focusCanvas();
  }

  /// Picks another file for [link], or the one it means in another place.
  Future<void> _findLink(CadBlock link) async {
    final links = _linksOf(_tab);
    if (links == null) return;
    for (final file in await _pickLinks(several: false)) {
      try {
        final (taken, path) = await _takeLink(links, file);
        if (taken) await links.relink(link.name, file.name, path);
      } catch (e) {
        _linkFailed(file.name, e);
      }
    }
  }

  /// Opens the file that [link] shows, to change it.
  void _openLink(CadBlock link) {
    final links = _linksOf(_tab);
    final file = links?.fileOf(link);
    if (file == null) return;
    if (links!.bytesOf(file) case final bytes?) {
      _addFiles([
        DocumentTab.file(baseName(link.xrefPath), read: () async => bytes),
      ]);
    } else {
      _openPath(file);
    }
  }

  /// Adds a 3D scan to the open drawing.
  Future<void> _addScan() async {
    final c = _controller;
    if (c == null) return;
    final XFile? file;
    try {
      file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: _l.scanFileType,
            extensions: [
              ...scanExtensions,
              if (defaultTargetPlatform == TargetPlatform.linux)
                for (final e in scanExtensions) e.toUpperCase(),
            ],
            uniformTypeIdentifiers: const ['public.data'],
          ),
        ],
      );
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotOpenPicker('$e'));
      return;
    }
    if (file == null) return;
    final name = file.name;
    final (CadScan, CadScanSetup)? read;
    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      read = await askScan(context, name, bytes);
    } on CadOpenException catch (e) {
      if (mounted) setState(() => _error = _l.openFailed(name, e.message));
      return;
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotRead(name, '$e'));
      return;
    }
    if (read == null || !mounted || _controller != c) return;
    if (c.command != null) c.cancel();
    c.space = const CadModelSpace();
    final (insert, define) = scanInsert(
      c.drawing,
      name,
      read.$1,
      read.$2,
      used: c.displayList.bounds,
    );
    c.session.change(
      c.entities,
      add: [insert],
      define: define,
      label: _l.scanAdd,
    );
    // To move it where it belongs.
    c.select([insert]);
    if (_scene == null) {
      _openScene();
    } else {
      c.zoomExtents();
    }
    _focusCanvas();
  }

  /// Writes the pictures imported from PDFs beside a DXF at [path], which
  /// only names them. Returns the names of those that couldn't be.
  Future<List<String>> _saveNewImages(DocumentTab tab, String? path) async {
    if (tab.file.newImages.isEmpty) return const [];
    final failed = <String>[];
    final d = tab.controller!.drawing;
    for (final image in [
      ...d.modelSpace,
      for (final b in d.blocks.values) ...b.entities,
    ].whereType<CadImage>()) {
      final file = image.path, key = file.toLowerCase();
      final bytes = d.images[key];
      if (bytes == null || !tab.file.newImages.contains(key)) continue;
      if (failed.contains(file)) continue;
      if (path == null) {
        failed.add(file);
        continue;
      }
      try {
        final beside = File('${File(path).parent.path}/$file');
        if (!beside.existsSync()) await beside.writeAsBytes(bytes);
      } on FileSystemException {
        failed.add(file); // The macOS sandbox allows only the file chosen.
      }
    }
    return failed;
  }

  /// Lets the user pick fonts, for this drawing and later ones.
  Future<void> _addFonts() async {
    final List<XFile> picked;
    try {
      picked = await openFiles(
        acceptedTypeGroups: [
          XTypeGroup(
            label: 'SHX, TTF, OTF',
            extensions: [
              for (final e in ['shx', 'ttf', 'otf', 'ttc']) ...[
                e,
                e.toUpperCase(),
              ],
            ],
            uniformTypeIdentifiers: const ['public.data'],
          ),
        ],
      );
    } catch (e) {
      if (mounted) setState(() => _error = _l.couldNotOpenPicker('$e'));
      return;
    }
    if (picked.isEmpty) return;
    final files = <String, Uint8List>{};
    for (final f in picked) {
      try {
        files[f.name] = await f.readAsBytes();
      } catch (_) {
        // Moved, or no access: the others may do.
      }
    }
    final count = await _shared.fonts.add(files);
    final find = await _shared.fonts.loader();
    if (!mounted) return;
    for (final t in _tabs.tabs) {
      t.controller?.addFonts(find);
    }
    if (count > 0) {
      unawaited(
        _shared.systemFonts.reload().then(
          (_) => _shared.systemFonts.prepare({
            for (final t in _tabs.tabs)
              if (t.controller case final c?) ...outlineFontsOf(c.drawing),
          }),
        ),
      );
    }
    notify(
      context,
      count == 0 ? _l.noShxFonts : _l.shxFontsAdded(count),
      kind: count == 0 ? NoticeKind.info : NoticeKind.done,
    );
  }

  void _toggleLayers(bool compact) {
    if (compact) {
      _openPanel('layers');
      return;
    }
    final any = _sidePanels.any((id) => _dock.isShown(id, _sidePanels));
    _sidePanels.forEach(any ? _dock.close : _dock.show);
  }

  /// What the button for panels shows and hides together, the first in front.
  static const _sidePanels = {'layers', 'properties'};

  String _drawerPanel = 'layers';
  CadCommand? _drawerCommand;

  /// A narrow window uses the same panels without changing the saved docks.
  void _openPanel(String id) {
    if (!_compact) return _dock.show(id);
    final c = _controller;
    if (c == null) return;
    if (id == 'viewports' && c.layout == null) {
      return _say(_l.viewportsOnLayout);
    }
    if (id == 'history' && !HistoryTree.hasParts(c)) {
      return _say(_l.historyNone);
    }
    _focusCanvas();
    _drawerCommand = c.command;
    setState(() => _drawerPanel = id);
    _scaffold.currentState?.openEndDrawer();
  }

  Widget _drawer(DocumentTab tab) {
    final panels = [
      for (final panel in _panelsOf(tab))
        if (!const {'command', 'assembly', 'devtools'}.contains(panel.id))
          panel,
    ];
    final panel = panels.firstWhere(
      (p) => p.id == _drawerPanel,
      orElse: () => panels.first,
    );
    return Drawer(
      width: 340,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: MenuAnchor(
                      menuChildren: [
                        for (final p in panels)
                          MenuItemButton(
                            onPressed: () =>
                                setState(() => _drawerPanel = p.id),
                            trailingIcon: panel == p
                                ? const Icon(Icons.check)
                                : null,
                            child: Text(p.title),
                          ),
                      ],
                      builder: (context, menu, _) => TextButton.icon(
                        icon: const Icon(Icons.arrow_drop_down),
                        label: Text(
                          panel.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () =>
                            menu.isOpen ? menu.close() : menu.open(),
                      ),
                    ),
                  ),
                  CloseButton(
                    onPressed: () => _scaffold.currentState?.closeEndDrawer(),
                  ),
                ],
              ),
              const Divider(height: 1),
              Expanded(child: Builder(builder: panel.builder)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseTool(CadViewController c) async {
    _focusCanvas();
    final name = await showCommandSheet(
      context,
      c,
      _ribbonActions(c),
      aids: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: _draftingAids(context, c),
      ),
    );
    if (!mounted || _controller != c || name == null) return;
    final action = _ribbonActions(c)[name];
    if (action == null) {
      c.runCommand(name);
    } else if (action.enabled) {
      action.run();
    }
  }

  /// Whether the tree of parts was asked for in a narrow window, where it
  /// would leave little of the drawing beside the other panels.
  bool _partsAsked = false;
  bool get _roomForParts =>
      _partsAsked || MediaQuery.sizeOf(context).width >= 1000;

  void _toggleParts() {
    if (_compact) return _openPanel('history');
    if (_roomForParts) return _panelAction('history').run();
    setState(() => _partsAsked = true);
    _dock.show('history');
  }

  ToolAction _panelAction(String id) {
    if (_compact) {
      return ToolAction(
        id == 'command'
            ? () => _tab?.commandLine.currentState?.focus.requestFocus()
            : () => _openPanel(id),
      );
    }
    return ToolAction(
      () => _dock.isOpen(id) ? _dock.close(id) : _dock.show(id),
      on: _dock.isOpen(id),
    );
  }

  /// Brings its panel to the front when it is behind another.
  ToolAction _frontAction(String id, {bool enabled = true}) {
    if (_compact) {
      return ToolAction(
        id == 'devtools' ? _toggleDevTools : () => _openPanel(id),
        enabled: enabled,
      );
    }
    final tab = _tab;
    final shown =
        tab != null &&
        _dock.isShown(id, {for (final p in _panelsOf(tab)) p.id});
    return ToolAction(
      () => shown ? _dock.close(id) : _dock.show(id),
      on: shown,
      enabled: enabled,
    );
  }

  /// Over the drawing, or over the page when there is none.
  Widget _notices() => ListenableBuilder(
    listenable: Listenable.merge([
      _editing,
      _preferences.changesOf(_viewBarKey),
    ]),
    builder: (context, _) {
      final c = _controller;
      final bar = _compact ? null : _preferences.get<String>(_viewBarKey);
      return NoticeLayer(
        problem: _error,
        onDismiss: () => setState(() => _error = null),
        action: c != null && problemCount(c.drawing) > 0
            ? (_l.info, _info)
            : null,
        // Clear of what else can be at the bottom.
        lift: _editing?.isOpen ?? false
            ? 48
            : c != null && (bar == 'bottomEnd' || bar == 'bottomCenter')
            ? 36
            : 0,
      );
    },
  );

  static const _viewBarKey = 'viewBar';

  bool get _compact {
    final size = MediaQuery.sizeOf(context);
    return size.width < _compactWidth ||
        (!CadDensity.of(context).dense && size.height < 500);
  }

  void _info() {
    final c = _controller;
    if (c != null) showDrawingInfo(context, _name ?? _l.drawing, c);
  }

  @override
  Widget build(BuildContext context) {
    final tab = _tab;
    final c = tab?.controller;
    final loading =
        tab?.loading ??
        (tab != null && tab.isPlaceholder && !tab.failed ? tab.title : null);
    final compact = _compact;
    final ribbon = _hasRibbon;
    final keyboard =
        compact && c != null && MediaQuery.viewInsetsOf(context).bottom > 0;
    final theme = Theme.of(context);
    final l = appL10n(context);
    // Prompts and history follow the UI language (CadView does the same;
    // set here too so siblings built first, like the command line, see it).
    c?.strings = cadL10n(context);

    Widget body = Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // PDFs stay built while another tab shows, so that they
                  // are where they were left.
                  for (final t in _tabs.tabs)
                    if (t.pdf case final pdf?)
                      Offstage(
                        key: ObjectKey(t),
                        offstage: t != tab,
                        child: TickerMode(
                          enabled: t == tab,
                          child: ExcludeFocus(
                            excluding: t != tab,
                            child: RepaintBoundary(
                              key: pdf.canvas,
                              child: PdfReader(
                                bytes: pdf.bytes,
                                documentId: t.path,
                                controller: pdf.viewer,
                                // What is typed in a form couldn't be saved
                                // here.
                                features: const PdfReaderFeatures(
                                  fillForms: false,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  if (tab?.pdf == null)
                    KeyedSubtree(
                      key: const ValueKey('drawing'),
                      // To pick a file that couldn't be read once more.
                      child: tab == null || tab.failed
                          ? StartView(
                              onOpen: _pick,
                              onNew: _newDrawing,
                              onSample: _openSample,
                              onOpenRecent: _openPath,
                              recents: widget.recents,
                            )
                          : c == null
                          ? const SizedBox.expand()
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: _around(
                                          tab: tab,
                                          view: RepaintBoundary(
                                            key: _canvas,
                                            child: Stack(
                                              key: ObjectKey(tab),
                                              children: [
                                                if (_scene case final scene?)
                                                  Positioned.fill(
                                                    child: CadSceneView(
                                                      controller: scene,
                                                      autofocus: false,
                                                      keyInterceptor: (e) =>
                                                          _type(e) ||
                                                          _editing!.handleKey(
                                                            e,
                                                          ) ||
                                                          _solidEditing!
                                                              .handleKey(e),
                                                      onReady: () =>
                                                          _sceneShown(scene),
                                                      onTurned: _turned,
                                                      onContextMenu:
                                                          _contextMenu,
                                                    ),
                                                  ),
                                                // On top, clear once the turned view
                                                // has a picture: it takes the pointer
                                                // for both.
                                                Positioned.fill(
                                                  child: ListenableBuilder(
                                                    listenable:
                                                        Listenable.merge([
                                                          _scene?.settings,
                                                        ]),
                                                    builder: (context, child) =>
                                                        IgnorePointer(
                                                          ignoring:
                                                              _scene?.tool !=
                                                              null,
                                                          child: child,
                                                        ),
                                                    child: CadOrbitArea(
                                                      drawing: c,
                                                      turn: _turnPlan,
                                                      onTurned: _turned,
                                                      child: CadView(
                                                        controller: c,
                                                        turnable: true,
                                                        onTurned: _turned,
                                                        focusNode: _canvasFocus,
                                                        keyInterceptor: _type,
                                                        onContextMenu:
                                                            _contextMenu,
                                                        onCommandMenu:
                                                            _commandMenu,
                                                        onSnapMenu: _snapMenu,
                                                        onEntityDoubleTap:
                                                            _doubleTap,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                Positioned.fill(
                                                  child: CadWhenChanged(
                                                    listenable:
                                                        Listenable.merge([
                                                          c.changes,
                                                          _sketching,
                                                        ]),
                                                    value: () =>
                                                        (_needsPlan(c) ||
                                                        _sketching?.sketch !=
                                                            null ||
                                                        c.tool ==
                                                            CadTool.measure ||
                                                        c.tool ==
                                                            CadTool
                                                                .zoomWindow ||
                                                        compact &&
                                                            c.command != null),
                                                    builder: (context, away) =>
                                                        away
                                                        ? const SizedBox.shrink()
                                                        : CornerBar(
                                                            preferenceKey:
                                                                _viewBarKey,
                                                            movable: !compact,
                                                            child: ViewBar(
                                                              scene: _scene,
                                                              onChange:
                                                                  _changeView,
                                                              onPlan:
                                                                  _closeScene,
                                                              styleMenu:
                                                                  _styleMenu,
                                                              onClose:
                                                                  _focusCanvas,
                                                              onAssembly: () =>
                                                                  _assembly ==
                                                                      null
                                                                  ? _openAssembly()
                                                                  : _closeAssembly(),
                                                            ),
                                                          ),
                                                  ),
                                                ),
                                                Positioned(
                                                  left: 6,
                                                  bottom: 6,
                                                  child: CadWhenChanged(
                                                    listenable:
                                                        Listenable.merge([
                                                          c.changes,
                                                          _sketching,
                                                        ]),
                                                    value: () => (
                                                      _needsPlan(c) ||
                                                          _sketching?.sketch !=
                                                              null ||
                                                          // Out of the way of measuring the plan.
                                                          _scene == null &&
                                                              c.tool ==
                                                                  CadTool
                                                                      .measure ||
                                                          compact &&
                                                              c.command != null,
                                                      c.darkBackground,
                                                    ),
                                                    builder: (context, now) =>
                                                        now.$1
                                                        ? const SizedBox.shrink()
                                                        : RepaintBoundary(
                                                            child: ViewCompass(
                                                              scene: _scene,
                                                              darkBackground:
                                                                  now.$2,
                                                              onLook: (view) =>
                                                                  _changeView(
                                                                    (s) => s
                                                                        .turnTo(
                                                                          view,
                                                                        ),
                                                                  ),
                                                              onReset:
                                                                  _resetView,
                                                              nameOf: (view) =>
                                                                  viewName(
                                                                    _l,
                                                                    view,
                                                                  ),
                                                              resetName:
                                                                  _l.backToPlan,
                                                            ),
                                                          ),
                                                  ),
                                                ),
                                                Positioned(
                                                  top: 12,
                                                  left: 12,
                                                  right: 12,
                                                  child: Column(
                                                    children: [
                                                      _FindBar(
                                                        controller: c,
                                                        onClosed: _focusCanvas,
                                                      ),
                                                      ListenableBuilder(
                                                        listenable:
                                                            Listenable.merge([
                                                              _dock,
                                                              _panelSignal,
                                                            ]),
                                                        builder: (context, _) {
                                                          final p = compact
                                                              ? null
                                                              : _panelsOf(tab);
                                                          return _ToolHint(
                                                            controller: c,
                                                            compact: compact,
                                                            showCommand:
                                                                p != null &&
                                                                !_dock.isShown(
                                                                  'command',
                                                                  {
                                                                    for (final x
                                                                        in p)
                                                                      x.id,
                                                                  },
                                                                ),
                                                          );
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Positioned(
                                                  left: 12,
                                                  right: 12,
                                                  bottom:
                                                      _editing == null &&
                                                          _solidEditing == null
                                                      ? 12
                                                      : 64,
                                                  child: Center(
                                                    child: Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      spacing: 6,
                                                      children: [
                                                        if (_scene
                                                            case final scene?)
                                                          CutBar(
                                                            scene: scene,
                                                            onClosed:
                                                                _focusCanvas,
                                                          ),
                                                        ScanLegend(
                                                          controller: c,
                                                          onClosed:
                                                              _focusCanvas,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                if (_sketching
                                                    case final sketching?)
                                                  Positioned.fill(
                                                    child: PartSketchView(
                                                      sketching: sketching,
                                                    ),
                                                  ),
                                                if (_solidEditing
                                                    case final editing?)
                                                  Positioned(
                                                    left: 12,
                                                    right: 12,
                                                    bottom: 12,
                                                    child: Center(
                                                      child: SolidEditingBar(
                                                        editing: editing,
                                                        menu: _solidMenu,
                                                        onDone: _focusCanvas,
                                                      ),
                                                    ),
                                                  ),
                                                if (_editing
                                                    case final editing?)
                                                  Positioned(
                                                    left: 12,
                                                    right: 12,
                                                    bottom: 12,
                                                    child: Center(
                                                      child: PartEditingBar(
                                                        editing: editing,
                                                        solids: _solidEditing,
                                                        onDone: _focusCanvas,
                                                      ),
                                                    ),
                                                  ),
                                                Positioned.fill(
                                                  child: _notices(),
                                                ),
                                                // Only where its menu is measured from.
                                                Positioned.fill(
                                                  child: CadContextMenu(
                                                    key: _drawingMenu,
                                                    child:
                                                        const SizedBox.expand(),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                ],
              ),
            ),
            if (c != null && !compact) _StatusBar(controller: c),
          ],
        ),
        if (c == null) Positioned.fill(child: _notices()),
        if (loading != null || _makingPdf)
          Positioned.fill(
            child: ColoredBox(
              color: theme.colorScheme.surface.withValues(alpha: 0.7),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      loading != null ? l.opening(loading) : l.preparingPdf,
                      textAlign: TextAlign.center,
                    ),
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
                  l.dropToOpen,
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
      ],
    );

    // Always in the column, so that open PDFs keep their state when the
    // ribbon comes and goes.
    body = Column(
      children: [
        if (c != null && ribbon)
          RepaintBoundary(
            child: Ribbon(
              controller: c,
              actions: () => _ribbonActions(c),
              beforeRun: _focusCanvas,
              listen: Listenable.merge([
                _scene?.settings,
                _dock,
                _shared.clipboard,
              ]),
              start: [
                const SizedBox(width: 4),
                _fileMenu(c),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: tipWithShortcut(l.save, LogicalKeyboardKey.keyS),
                  icon: CadIcon(tools['_save']!.glyph),
                  onPressed: _save,
                ),
                _UndoRedo(
                  controller: c,
                  sketching: _sketching!,
                  onUndo: _undo,
                  onRedo: _redo,
                ),
                const SizedBox(width: 8),
              ],
              end: _wideActions(tab!, c),
            ),
          ),
        Expanded(
          key: const ValueKey('page'),
          child: _withDevTools(body, docked: c != null && !compact),
        ),
      ],
    );

    if (!compact || kIsWeb || _desktop) {
      body = FileDropTarget(
        window: widget.window,
        onEntered: () => setState(() => _dragging = true),
        onExited: () => setState(() => _dragging = false),
        onDropped: (files) {
          setState(() => _dragging = false);
          _addFiles([for (final f in files) _pickedTab(f)]);
        },
        child: body,
      );
    }

    final page = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyO, meta: true): _pick,
        const SingleActivator(LogicalKeyboardKey.keyO, control: true): _pick,
        const SingleActivator(LogicalKeyboardKey.keyP, meta: true): _print,
        const SingleActivator(LogicalKeyboardKey.keyP, control: true): _print,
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
        if (_openWindow case final open?) ...{
          const SingleActivator(
            LogicalKeyboardKey.keyN,
            meta: true,
            shift: true,
          ): open,
          const SingleActivator(
            LogicalKeyboardKey.keyN,
            control: true,
            shift: true,
          ): open,
        },
        const SingleActivator(LogicalKeyboardKey.keyW, meta: true): _closeTab,
        const SingleActivator(LogicalKeyboardKey.keyW, control: true):
            _closeTab,
        const SingleActivator(LogicalKeyboardKey.tab, control: true): () =>
            _stepTab(1),
        const SingleActivator(
          LogicalKeyboardKey.tab,
          control: true,
          shift: true,
        ): () =>
            _stepTab(-1),
        const SingleActivator(LogicalKeyboardKey.pageDown, control: true): () =>
            _stepTab(1),
        const SingleActivator(LogicalKeyboardKey.pageUp, control: true): () =>
            _stepTab(-1),
        const _DrawingKey(LogicalKeyboardKey.keyZ, meta: true): _undo,
        const _DrawingKey(LogicalKeyboardKey.keyZ, control: true): _undo,
        const _DrawingKey(LogicalKeyboardKey.keyZ, meta: true, shift: true):
            _redo,
        const _DrawingKey(LogicalKeyboardKey.keyZ, control: true, shift: true):
            _redo,
        const _DrawingKey(LogicalKeyboardKey.keyY, meta: true): _redo,
        const _DrawingKey(LogicalKeyboardKey.keyY, control: true): _redo,
        const _DrawingKey(LogicalKeyboardKey.keyA, meta: true): () =>
            _controller?.selectAll(),
        const _DrawingKey(LogicalKeyboardKey.keyA, control: true): () =>
            _controller?.selectAll(),
        const _DrawingKey(LogicalKeyboardKey.keyC, meta: true): _copy,
        const _DrawingKey(LogicalKeyboardKey.keyC, control: true): _copy,
        const _DrawingKey(LogicalKeyboardKey.keyC, meta: true, shift: true):
            _copyBase,
        const _DrawingKey(LogicalKeyboardKey.keyC, control: true, shift: true):
            _copyBase,
        const _DrawingKey(LogicalKeyboardKey.keyX, meta: true): _cut,
        const _DrawingKey(LogicalKeyboardKey.keyX, control: true): _cut,
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true): _find,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): _find,
        const _DrawingKey(LogicalKeyboardKey.keyV, meta: true): _paste,
        const _DrawingKey(LogicalKeyboardKey.keyV, control: true): _paste,
        // Safari's and Finder's keys for the tab before and after.
        for (final (key, by) in const [
          (LogicalKeyboardKey.bracketLeft, -1),
          (LogicalKeyboardKey.braceLeft, -1),
          (LogicalKeyboardKey.bracketRight, 1),
          (LogicalKeyboardKey.braceRight, 1),
        ])
          SingleActivator(key, meta: true, shift: true): () => _stepTab(by),
        if (c != null)
          ...onShortcut(
            LogicalKeyboardKey.digit1,
            _panelAction('properties').run,
          ),
        // A browser zooms the page with these.
        if (c != null && !kIsWeb) ...{
          for (final key in const [
            LogicalKeyboardKey.equal,
            LogicalKeyboardKey.add,
            LogicalKeyboardKey.numpadAdd,
          ])
            for (final shift in const [false, true])
              ...onShortcut(key, () => _zoom(c, 1.25), shift: shift),
          for (final key in const [
            LogicalKeyboardKey.minus,
            LogicalKeyboardKey.numpadSubtract,
          ])
            ...onShortcut(key, () => _zoom(c, 0.8)),
          for (final key in const [
            LogicalKeyboardKey.digit0,
            LogicalKeyboardKey.numpad0,
          ])
            ...onShortcut(key, () => _zoomExtents(c)),
        },
      },
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onPageKey,
        child: Scaffold(
          key: _scaffold,
          appBar: keyboard && MediaQuery.sizeOf(context).height < 500
              ? null
              : _withTabs(
                  compact: compact,
                  ribbon
                      ? null
                      : AppBar(
                          primary: compact || tab == null,
                          titleSpacing: compact && tab != null ? 0 : null,
                          leading: !compact || tab == null
                              ? null
                              : DocumentTabsButton(
                                  count: _tabs.length,
                                  labels: tabLabels(context),
                                  onPressed: () => _showTabs(compact: true),
                                ),
                          title: _Title(name: _name, controller: c),
                          actions: [
                            if (c != null && c.editable)
                              _UndoRedo(
                                controller: c,
                                sketching: _sketching!,
                                onUndo: _undo,
                                onRedo: _redo,
                              ),
                            if (tab?.pdf != null)
                              ..._pdfActions(tab!, compact: compact),
                            if (c != null && !compact) ..._wideActions(tab!, c),
                            if (c != null && compact) ..._compactActions(c),
                            _fileMenu(c),
                            const SizedBox(width: 8),
                          ],
                        ),
                ),
          endDrawer: c != null && compact
              ? ListenableBuilder(
                  listenable: _panelSignal,
                  builder: (_, _) => _drawer(tab!),
                )
              : null,
          onEndDrawerChanged: (open) {
            if (!open) _drawerCommand = null;
          },
          bottomNavigationBar: c != null && compact && !keyboard
              ? _CompactToolbar(
                  controller: c,
                  onZoomExtents: () => _zoomExtents(c),
                  onTools: () => _chooseTool(c),
                  onLayers: () => _openPanel('layers'),
                  onProperties: _showProperties,
                )
              : null,
          body: Focus(focusNode: _pageFocus, autofocus: true, child: body),
        ),
      ),
    );
    return CadWhenChanged<bool>(
      listenable: Listenable.merge([c?.changes]),
      value: () => kIsWeb || !_unsaved,
      builder: (context, canPop) => PopScope<Object?>(
        // On the web, back leaves the page and [guardUnload] asks.
        canPop: canPop,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _backBlocked();
        },
        child: page,
      ),
    );
  }

  Widget _fileMenu(CadViewController? c) => _FileMenu(
    named: _hasRibbon,
    onNew: _newDrawing,
    onNewWindow: _openWindow,
    onOpen: _pick,
    onImportPdf: _pickPdf,
    onSave: c == null ? null : _save,
    onSaveDgn: _savesDgn ? _saveAs : null,
    onSaveDwg: c == null ? null : _saveDwg,
    onSaveDxf: c == null ? null : () => _saveCopy('dxf'),
    onExportPdf: c == null ? null : _exportPdf,
    onPrint: c == null && _tab?.pdf == null ? null : _print,
    onFind: c == null ? null : _find,
    onAddFonts: _addFonts,
    onAgents: AgentAccess.isSupported
        ? () => showAgentDialog(context, _shared.agents)
        : null,
    onDevTools: _toggleDevTools,
    language: widget.language,
  );

  /// Whether the drawing on screen has the ribbon. The file menu, undo and
  /// the like are beside its tabs then, and there is no bar for them.
  bool get _hasRibbon => !_compact && (_controller?.editable ?? false);

  /// The document tabs above [bar], along the top of a wide window. No bar
  /// where the ribbon has what would be in it.
  PreferredSizeWidget _withTabs(AppBar? bar, {required bool compact}) {
    if (bar != null && (compact || _tabs.isEmpty)) return bar;
    final theme = Theme.of(context);
    final height = _strip.metrics.height;
    // What the theme makes of the bar, which it can't say itself.
    final barHeight = bar == null ? 0 : CadDensity.of(context).topBar;
    return PreferredSize(
      preferredSize: Size.fromHeight(height + barHeight),
      child: Column(
        children: [
          Material(
            color: theme.colorScheme.surfaceContainerLow,
            child: SafeArea(
              bottom: false,
              child: Theme(
                // The tabs take their text from here.
                data: theme.copyWith(
                  textTheme: theme.textTheme.copyWith(
                    bodyMedium: theme.textTheme.bodySmall,
                  ),
                  iconButtonTheme: IconButtonThemeData(
                    style: IconButton.styleFrom(
                      iconSize: 16,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ),
                child: ListenableBuilder(
                  listenable: widget.window?.windows ?? _strip,
                  builder: (context, _) => DocumentTabStrip<DocumentTab>(
                    key: _row,
                    insertionIndex: switch (widget.window?.windows.target) {
                      final t? when t.window == widget.window => t.slot,
                      _ => null,
                    },
                    tabs: _tabs.tabs,
                    activeIndex: _tabs.activeIndex,
                    controller: _strip,
                    labels: tabLabels(context),
                    hidePdfExtension: false,
                    titleOf: (t) => t.title,
                    isDirtyOf: (t) => t.isDirty,
                    listenableOf: (t) => t.controller,
                    onActivate: _tabs.activate,
                    onClose: (i) => _closeTabs([_tabs[i]]),
                    onReorder: _tabs.reorder,
                    onContextMenu: (i, at) => _tabMenu(_tabs[i], at),
                    onAdd: _pick,
                    onShowAll: () => _showTabs(compact: false),
                    tabBuilder: (context, i, t, chrome) => HoverTab(
                      tab: t,
                      active: t == _tab,
                      onClose: () => _closeTabs([t]),
                      onDrag: widget.window == null
                          ? null
                          : (at, {required down}) =>
                                _dragTab(t, at, down: down),
                      child: DocumentTabDragStartListener(
                        index: i,
                        child: chrome,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (bar != null) Expanded(child: bar),
        ],
      ),
    );
  }

  List<Widget> _pdfActions(DocumentTab tab, {required bool compact}) => [
    IconButton(
      tooltip: _l.print,
      icon: const Icon(Icons.print_outlined),
      onPressed: () => _printPdf(tab),
    ),
    if (compact)
      IconButton.filled(
        tooltip: _l.importPdf,
        icon: const Icon(Icons.architecture),
        onPressed: _importShownPdf,
      )
    else
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: FilledButton.icon(
          icon: const Icon(Icons.architecture),
          label: Text(_l.importPdfAsDrawing),
          onPressed: _importShownPdf,
        ),
      ),
  ];

  /// A phone keeps the command line and any assembly controls below the
  /// drawing. The other panels live in the drawer.
  Widget _around({required DocumentTab tab, required Widget view}) {
    if (_compact) {
      return SafeArea(
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, box) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AssemblyBeside(
                  model: _assembly,
                  onClose: _closeAssembly,
                  view: view,
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight * 0.8),
                child: CommandLine(
                  key: tab.commandLine,
                  controller: tab.controller!,
                  compact: true,
                  onDone: _focusCanvas,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final dense = CadDensity.of(context).dense;
    // A line of history over the one to type in.
    final text = MediaQuery.textScalerOf(context);
    final barHeight = dense
        ? 33 + text.scale(11) * 1.3
        : 42 + text.scale(12) * 1.4;
    return ListenableBuilder(
      listenable: _panelSignal,
      child: view,
      builder: (context, child) => DockArea(
        layout: _dock,
        panels: _panelsOf(tab),
        barHeight: barHeight,
        child: child!,
      ),
    );
  }

  Widget _threeDButton() => MenuAnchor(
    menuChildren: [
      MenuItemButton(
        leadingIcon: const Icon(Icons.threed_rotation, size: 18),
        onPressed: _scene == null ? _openScene : _closeScene,
        child: Text(
          _scene == null ? '${_l.view3d} (3DORBIT)' : '${_l.backToPlan} (PLAN)',
        ),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.view_in_ar, size: 18),
        onPressed: _openSolids,
        child: Text('${_l.solids} (3D)'),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.layers_outlined, size: 18),
        onPressed: _sheetMetal,
        child: Text('${_l.sheetMetal} (SM)'),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.content_cut, size: 18),
        onPressed: _lasercut,
        child: Text('${_l.lasercutMenu} (LC)'),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.photo_outlined, size: 18),
        onPressed: _tracePhoto,
        child: Text('${_l.photoTitle} (PT)'),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.document_scanner_outlined, size: 18),
        onPressed: _tracePaper,
        child: Text('${_l.paperTitle} (PTD)'),
      ),
    ],
    builder: (context, menu, _) => IconButton(
      tooltip: '3D',
      icon: const Icon(Icons.view_in_ar),
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );

  /// Of what is on screen, the plan or the 3D view.
  void _zoom(CadViewController c, double factor) {
    if (_sketching?.sketch?.view.currentState case final sketch?) {
      sketch.zoom(factor);
    } else if (_scene case final scene?) {
      scene.camera = scene.camera.zoom(factor);
    } else {
      c.zoomBy(factor);
    }
  }

  void _zoomExtents(CadViewController c) =>
      switch (_sketching?.sketch?.view.currentState) {
        final sketch? => sketch.fit(),
        // Until it has its first picture the drawing doesn't know of it.
        null when _scene != null && c.lens == null => _scene!.fit(),
        null => c.zoomExtents(),
      };

  /// The ribbon's buttons that aren't commands: the window does them, and a
  /// running command goes on.
  Map<String, ToolAction> _ribbonActions(CadViewController c) {
    final scene = _scene;
    // Turning the plan has to wait for these.
    final free =
        c.command == null &&
        !c.finding &&
        c.tool != CadTool.measure &&
        c.tool != CadTool.zoomWindow;
    final inModel = c.space is CadModelSpace;
    ToolAction tool(CadTool t) => ToolAction(
      () => c.tool = c.tool == t ? c.defaultTool : t,
      on: c.tool == t && (t != CadTool.select || c.command == null),
    );
    ToolAction from(OrbitCamera view) => ToolAction(
      () => _lookFrom(view, (s) => s.fit(view)),
      on: inModel
          ? (scene == null
                ? view == CadSceneController.top
                : scene.looksFrom(view))
          : c.viewportLooksFrom(view),
      enabled: free,
    );
    ToolAction style(CadViewStyle v) => ToolAction(
      () => _setStyle(v),
      on: inModel && (scene?.style ?? CadViewStyle.wireframe) == v,
      enabled: free && (inModel || c.viewportsToStyle.isNotEmpty),
    );
    final has = c.selection.isNotEmpty;
    return {
      '_select': tool(CadTool.select),
      '_pan': tool(CadTool.pan),
      '_zoomWindow': tool(CadTool.zoomWindow),
      '_measure': tool(CadTool.measure),
      '_zoomIn': ToolAction(() => _zoom(c, 1.25)),
      '_zoomOut': ToolAction(() => _zoom(c, 0.8)),
      '_zoomExtents': ToolAction(() => _zoomExtents(c)),
      '_zoomSelection': ToolAction(
        () => c.runCommand('ZO'),
        enabled: has || c.editable && c.command == null,
      ),
      '_find': ToolAction(_find, on: c.finding),
      '_info': ToolAction(_info),
      '_selectAll': ToolAction(c.selectAll),
      '_cut': ToolAction(_cut, enabled: has),
      '_copy': ToolAction(_copy, enabled: has),
      '_paste': ToolAction(_paste, enabled: _shared.clipboard.value != null),
      'PASTEORIG': ToolAction(
        () => c.runCommand('PASTEORIG'),
        enabled: _shared.clipboard.value != null,
      ),
      'UNISOLATEOBJECTS': ToolAction(
        () => c.runCommand('UNISOLATEOBJECTS'),
        enabled: c.hiddenCount > 0,
      ),
      '_fonts': ToolAction(_addFonts),
      '_newLayout': ToolAction(c.newLayout),
      '_new': ToolAction(_newDrawing),
      '_open': ToolAction(_pick),
      '_sample': ToolAction(_openSample),
      '_save': ToolAction(_save),
      '_saveDwg': ToolAction(_saveDwg),
      '_saveDxf': ToolAction(() => _saveCopy('dxf')),
      '_lineweights': ToolAction(
        () => c.showLineweights = !c.showLineweights,
        on: c.showLineweights,
        enabled: c.displayList.unitsPerMm != null,
      ),
      '_dark': ToolAction(
        () => c.darkBackground = !c.darkBackground,
        on: c.darkBackground,
      ),
      '_panel': ToolAction(
        () => _toggleLayers(_compact),
        on:
            !_compact &&
            _sidePanels.any((id) => _dock.isShown(id, _sidePanels)),
      ),
      '_properties': _panelAction('properties'),
      '_layers': _panelAction('layers'),
      '3DHISTORY': ToolAction(
        _toggleParts,
        on:
            !_compact &&
            _roomForParts &&
            HistoryTree.hasParts(c) &&
            _dock.isOpen('history'),
        enabled: HistoryTree.hasParts(c),
      ),
      'VIEWPORTS': _frontAction(
        'viewports',
        enabled: _controller?.space is CadLayoutSpace,
      ),
      'BLOCKS': _frontAction('blocks'),
      'DEVTOOLS': _frontAction('devtools'),
      'XREF': _frontAction('links', enabled: keepsParts(c.drawing)),
      'XATTACH': ToolAction(
        _attachLinks,
        enabled: c.editable && keepsParts(c.drawing),
      ),
      '_commandLine': _panelAction('command'),
      '_resetPanels': ToolAction(_dock.reset),
      '3DORBIT': ToolAction(_openScene, on: scene != null),
      'PLAN': ToolAction(_closeScene, enabled: scene != null),
      'TOP': from(CadSceneController.top),
      'BOTTOM': from(CadSceneController.bottom),
      'FRONT': from(CadSceneController.front),
      'BACK': from(CadSceneController.back),
      'LEFT': from(CadSceneController.left),
      'RIGHT': from(CadSceneController.right),
      'SWISO': from(CadSceneController.southWest),
      'SEISO': from(CadSceneController.southEast),
      'NEISO': from(CadSceneController.northEast),
      'NWISO': from(CadSceneController.northWest),
      for (final MapEntry(:key, :value) in viewStyleCommands.entries)
        key: style(value),
      'PERSPECTIVE': ToolAction(
        () => _seeModel((s) => s.perspective = !s.perspective),
        on: scene?.perspective ?? false,
        enabled: free,
      ),
    };
  }

  List<Widget> _wideActions(DocumentTab tab, CadViewController c) => [
    if (!c.editable) ...[
      _ToolSelector(controller: c),
      const SizedBox(width: 8),
      IconButton(
        tooltip: _l.zoomExtentsHome,
        icon: const Icon(Icons.fit_screen),
        onPressed: () => _zoomExtents(c),
      ),
      _DisplayMenu(controller: c),
    ],
    _InfoButton(controller: c, onPressed: _info),
    ListenableBuilder(
      listenable: _panelSignal,
      builder: (context, _) =>
          DockMenuButton(layout: _dock, panels: _panelsOf(tab)),
    ),
  ];

  List<Widget> _compactActions(CadViewController c) => [
    if (c.editable) _threeDButton(),
    _InfoButton(controller: c, onPressed: _info),
    _DisplayMenu(controller: c),
  ];
}

/// Tells dock widgets when a drawing gains or loses a contextual panel
/// (3D history or layout viewports) without rebuilding the whole page.
class _PanelSignal extends ChangeNotifier {
  void fire() => notifyListeners();
}

/// A shortcut for the drawing that text fields have too (Cut, Undo...).
/// While one has focus the key is left to it: Ctrl+X in the Properties
/// palette cuts the text there, not the selected objects.
class _DrawingKey extends SingleActivator {
  const _DrawingKey(super.trigger, {super.meta, super.control, super.shift});

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) =>
      super.accepts(event, state) && !_inTextField();
}

/// Whether what has the focus is a text field.
bool _inTextField() =>
    FocusManager.instance.primaryFocus?.context
        ?.findAncestorStateOfType<EditableTextState>() !=
    null;

class _Title extends StatelessWidget {
  const _Title({required this.name, required this.controller});
  final String? name;
  final CadViewController? controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final l = appL10n(context);
    if (c == null) {
      return Text(name ?? l.appTitle, overflow: TextOverflow.ellipsis);
    }
    final theme = Theme.of(context);
    return CadWhenChanged(
      listenable: c.changes,
      value: () => (c.session.dirty, c.drawing.format, c.drawing.version),
      builder: (context, _) {
        final title = Text(
          '${name ?? l.drawing}${c.session.dirty ? ' •' : ''}',
          overflow: TextOverflow.ellipsis,
        );
        final format = Text(
          c.drawing.format == CadFormat.unknown
              ? l.newDrawing
              : describeDrawing(c.drawing, cadL10n(context)),
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        );
        // One line where the bar is low.
        final sizes = CadDensity.of(context);
        return sizes.dense
            ? Row(
                children: [
                  Flexible(child: title),
                  SizedBox(width: sizes.padding),
                  Flexible(child: format),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [title, format],
              );
      },
    );
  }
}

/// Undo and redo, labelled with what they'd change.
class _UndoRedo extends StatelessWidget {
  const _UndoRedo({
    required this.controller,
    required this.sketching,
    required this.onUndo,
    required this.onRedo,
  });
  final CadViewController controller;

  /// A sketch that is open has its own.
  final PartSketching sketching;
  final VoidCallback onUndo, onRedo;

  @override
  Widget build(BuildContext context) => CadWhenChanged(
    listenable: Listenable.merge([controller.changes, sketching]),
    value: () {
      final s = controller.session;
      return (
        sketching.sketch?.model,
        controller.canUndo,
        s.canRedo,
        controller.undoLabel,
        s.redoLabel,
      );
    },
    builder: (context, _) {
      final s = controller.session;
      return switch (sketching.sketch?.model) {
        final m? => ListenableBuilder(
          listenable: m,
          builder: (context, _) => _buttons(context, m.canUndo, m.canRedo),
        ),
        null => _buttons(
          context,
          controller.canUndo,
          s.canRedo,
          undoLabel: controller.undoLabel ?? '',
          redoLabel: s.redoLabel ?? '',
        ),
      };
    },
  );

  static Widget _icon(CadGlyph glyph, bool enabled) =>
      Opacity(opacity: enabled ? 1 : 0.38, child: CadIcon(glyph));

  Widget _buttons(
    BuildContext context,
    bool canUndo,
    bool canRedo, {
    String? undoLabel,
    String? redoLabel,
  }) {
    final l = appL10n(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: tipWithShortcut(
            canUndo && undoLabel != null ? l.undoNamed(undoLabel) : l.undo,
            LogicalKeyboardKey.keyZ,
          ),
          icon: _icon(CadGlyph.undo, canUndo),
          onPressed: canUndo ? onUndo : null,
        ),
        IconButton(
          tooltip: tipWithShortcut(
            canRedo && redoLabel != null ? l.redoNamed(redoLabel) : l.redo,
            LogicalKeyboardKey.keyZ,
            shift: true,
          ),
          icon: _icon(CadGlyph.redo, canRedo),
          onPressed: canRedo ? onRedo : null,
        ),
      ],
    );
  }
}

/// New, open, save (where available) and find.
class _FileMenu extends StatelessWidget {
  const _FileMenu({
    this.named = false,
    required this.onNew,
    required this.onOpen,
    required this.onImportPdf,
    required this.onAddFonts,
    this.onNewWindow,
    this.onSave,
    this.onSaveDgn,
    this.onSaveDxf,
    this.onSaveDwg,
    this.onExportPdf,
    this.onPrint,
    this.onFind,
    this.onAgents,
    required this.onDevTools,
    this.language,
  });

  /// Shows its name, as the first tab of a ribbon does.
  final bool named;
  final VoidCallback onNew, onOpen, onImportPdf, onAddFonts, onDevTools;
  final VoidCallback? onSave, onExportPdf, onPrint, onFind;

  /// Null where agents can't connect.
  final VoidCallback? onAgents;

  /// Null where the app has one window.
  final VoidCallback? onNewWindow;

  /// Null for a drawing that didn't come from a DGN.
  final VoidCallback? onSaveDgn;
  final VoidCallback? onSaveDxf;
  final VoidCallback? onSaveDwg;
  final AppLanguage? language;

  @override
  Widget build(BuildContext context) {
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    final l = appL10n(context);
    final lang = language;
    // For the drawing's own format.
    final saveAs = SingleActivator(
      LogicalKeyboardKey.keyS,
      meta: mac,
      control: !mac,
      shift: true,
    );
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
          child: Text(l.newDrawing),
        ),
        if (onNewWindow != null)
          MenuItemButton(
            leadingIcon: const Icon(Icons.open_in_new, size: 18),
            shortcut: SingleActivator(
              LogicalKeyboardKey.keyN,
              meta: mac,
              control: !mac,
              shift: true,
            ),
            onPressed: onNewWindow,
            child: Text(l.newWindow),
          ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.folder_open, size: 18),
          shortcut: SingleActivator(
            LogicalKeyboardKey.keyO,
            meta: mac,
            control: !mac,
          ),
          onPressed: onOpen,
          child: Text(l.openFile),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
          onPressed: onImportPdf,
          child: Text(l.importPdf),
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
          child: Text(l.save),
        ),
        if (onSaveDgn != null)
          MenuItemButton(
            leadingIcon: const Icon(Icons.save_as_outlined, size: 18),
            shortcut: saveAs,
            onPressed: onSaveDgn,
            child: Text(l.saveAsDgn),
          ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.save_as_outlined, size: 18),
          shortcut: onSaveDgn == null ? saveAs : null,
          onPressed: onSaveDxf,
          child: Text(l.saveAsDxf),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.save_as_outlined, size: 18),
          onPressed: onSaveDwg,
          child: Text(l.saveAsDwg),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
          onPressed: onExportPdf,
          child: Text(l.exportPdf),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.print_outlined, size: 18),
          shortcut: SingleActivator(
            LogicalKeyboardKey.keyP,
            meta: mac,
            control: !mac,
          ),
          onPressed: onPrint,
          child: Text(l.print),
        ),
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: const Icon(Icons.find_in_page_outlined, size: 18),
          shortcut: SingleActivator(
            LogicalKeyboardKey.keyF,
            meta: mac,
            control: !mac,
          ),
          onPressed: onFind,
          child: Text(cadL10n(context).findHint),
        ),
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: const Icon(Icons.text_fields, size: 18),
          onPressed: onAddFonts,
          child: Text(l.addShxFonts),
        ),
        if (onAgents != null)
          MenuItemButton(
            leadingIcon: const Icon(Icons.smart_toy_outlined, size: 18),
            onPressed: onAgents,
            child: Text(l.agents),
          ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.speed, size: 18),
          shortcut: const SingleActivator(LogicalKeyboardKey.f12),
          onPressed: onDevTools,
          child: Text(l.devTools),
        ),
        const _ThemeMenu(),
        if (lang != null) ...[_LanguageMenu(language: lang)],
      ],
      builder: (context, menu, _) {
        void toggle() => menu.isOpen ? menu.close() : menu.open();
        return named
            ? Tooltip(
                message: l.fileMenu,
                child: FilledButton(onPressed: toggle, child: Text(l.fileMenu)),
              )
            : IconButton(
                tooltip: l.fileMenu,
                icon: const Icon(Icons.folder_open),
                onPressed: toggle,
              );
      },
    );
  }
}

/// Light or dark, or as the device is.
class _ThemeMenu extends StatelessWidget {
  const _ThemeMenu();

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final preferences = Preferences.of(context);
    return ListenableBuilder(
      listenable: preferences.changesOf(themeModeKey),
      builder: (context, _) {
        final now =
            preferences.getEnum(themeModeKey, ThemeMode.values) ??
            ThemeMode.system;
        return SubmenuButton(
          leadingIcon: const Icon(Icons.brightness_6_outlined, size: 18),
          menuChildren: [
            for (final mode in ThemeMode.values)
              MenuItemButton(
                leadingIcon: Icon(mode == now ? Icons.check : null, size: 18),
                onPressed: () => preferences.setEnum(themeModeKey, mode),
                child: Text(switch (mode) {
                  ThemeMode.system => l.languageSystem,
                  ThemeMode.light => l.themeLight,
                  ThemeMode.dark => l.themeDark,
                }),
              ),
          ],
          child: Text(l.theme),
        );
      },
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
    return CadWhenChanged(
      listenable: c.changes,
      value: () => (
        Object.hashAll(c.drawing.layouts),
        c.space,
        c.layout,
        c.layout?.page,
        c.editable,
      ),
      builder: (context, _) {
        final spaces = c.spaces;
        if (spaces.length < 2 && !c.editable) return const SizedBox.shrink();
        final layout = c.layout;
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
                child: Text(spaceLabel(s, cadL10n(context))),
              ),
            if (c.editable) ...[
              const Divider(height: 1),
              MenuItemButton(
                leadingIcon: const Icon(Icons.add, size: 18),
                onPressed: c.newLayout,
                child: Text(cadL10n(context).newLayout),
              ),
              if (layout != null) ...layoutMenuItems(context, c, layout),
            ],
          ],
          builder: (context, menu, _) {
            void toggle() => menu.isOpen ? menu.close() : menu.open();
            final icon = Icon(
              c.space is CadModelSpace
                  ? Icons.public
                  : Icons.insert_drive_file_outlined,
            );
            final label = spaceLabel(c.space, cadL10n(context));
            // Beside the tools of a phone there may be room for no more.
            return LayoutBuilder(
              builder: (context, box) => box.maxWidth < 110
                  ? IconButton(tooltip: label, icon: icon, onPressed: toggle)
                  : TextButton.icon(
                      onPressed: toggle,
                      icon: icon,
                      label: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 160),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
            );
          },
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
    final l = appL10n(context);
    return CadWhenChanged(
      listenable: c.changes,
      value: () => (c.tool, c.editable),
      builder: (context, _) => SegmentedButton<CadTool>(
        showSelectedIcon: false,
        style: ButtonStyle(
          visualDensity: compact
              ? const VisualDensity(horizontal: -4, vertical: -2)
              : CadDensity.of(context).dense
              ? null
              : VisualDensity.compact,
          padding: compact
              ? const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 4),
                )
              : null,
        ),
        segments: [
          if (c.editable)
            ButtonSegment(
              value: CadTool.select,
              icon: const Icon(Icons.near_me_outlined, size: 18),
              tooltip: l.toolSelect,
            ),
          ButtonSegment(
            value: CadTool.pan,
            icon: const Icon(Icons.pan_tool_outlined, size: 18),
            tooltip: l.toolPan,
          ),
          // Pinch does this on phones, and the bar has no room for it.
          if (!compact)
            ButtonSegment(
              value: CadTool.zoomWindow,
              icon: const Icon(Icons.crop_free, size: 18),
              tooltip: l.toolZoomWindow,
            ),
          ButtonSegment(
            value: CadTool.measure,
            icon: const Icon(Icons.straighten, size: 18),
            tooltip: l.toolMeasure,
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
    final l = appL10n(context);
    return CadWhenChanged(
      listenable: c.changes,
      value: () => (
        c.showLineweights,
        c.darkBackground,
        c.displayList.unitsPerMm == null,
      ),
      builder: (context, _) => MenuAnchor(
        menuChildren: [
          CheckboxMenuButton(
            value: c.showLineweights,
            onChanged: c.displayList.unitsPerMm == null
                ? null
                : (v) => c.showLineweights = v ?? true,
            child: Text(l.showLineweights),
          ),
          CheckboxMenuButton(
            value: c.darkBackground,
            onChanged: (v) => c.darkBackground = v ?? true,
            child: Text(l.darkBackground),
          ),
          MenuItemButton(
            onPressed: () => backgroundDialog(context, c),
            child: Text(l.backgroundColors),
          ),
        ],
        builder: (context, menu, _) => IconButton(
          tooltip: l.displayMenu,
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
      tooltip: tipWithShortcut(
        n == 0
            ? appL10n(context).drawingInfo
            : appL10n(context).drawingInfoMessages(n),
        LogicalKeyboardKey.keyI,
      ),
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
  const _CompactToolbar({
    required this.controller,
    required this.onZoomExtents,
    required this.onTools,
    required this.onLayers,
    required this.onProperties,
  });
  final CadViewController controller;
  final VoidCallback onZoomExtents, onTools, onLayers, onProperties;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final l = appL10n(context);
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
              tooltip: l.drawAndModify,
              icon: const Icon(Icons.edit_outlined),
              onPressed: onTools,
            ),
          IconButton(
            tooltip: l.zoomExtents,
            icon: const Icon(Icons.fit_screen),
            onPressed: onZoomExtents,
          ),
          CadWhenChanged(
            listenable: c.changes,
            value: () => c.selection.isNotEmpty,
            builder: (context, selected) => IconButton(
              tooltip: selected ? l.propertiesTab : l.layersTab,
              icon: Icon(selected ? Icons.tune : Icons.layers_outlined),
              onPressed: selected ? onProperties : onLayers,
            ),
          ),
        ],
      ),
    );
  }
}

/// The find bar, while finding.
class _FindBar extends StatelessWidget {
  const _FindBar({required this.controller, required this.onClosed});
  final CadViewController controller;
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context) => CadWhenChanged<bool>(
    listenable: controller.changes,
    value: () => controller.finding,
    builder: (context, finding) => finding
        ? Align(
            alignment: AlignmentDirectional.topEnd,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              margin: const EdgeInsets.only(bottom: 8),
              child: CadFindBar(controller: controller, onClosed: onClosed),
            ),
          )
        : const SizedBox.shrink(),
  );
}

/// What the current tool wants next, and the measurement result.
class _ToolHint extends StatelessWidget {
  const _ToolHint({
    required this.controller,
    required this.compact,
    this.showCommand = false,
  });
  final bool compact;
  final CadViewController controller;

  /// Show the prompt over the drawing when the command dock is hidden.
  final bool showCommand;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final theme = Theme.of(context);
    final touch = const {
      TargetPlatform.iOS,
      TargetPlatform.android,
    }.contains(defaultTargetPlatform);
    final l = appL10n(context);
    return CadWhenChanged(
      listenable: c.changes,
      value: () => (
        c.tool,
        c.measurement,
        c.measureFrom,
        c.measuredFrom,
        c.editedBlock,
        c.editedBlock?.attributeDefinitions.isNotEmpty,
        showCommand ? c.command : null,
        showCommand ? c.command?.result : null,
        showCommand ? c.commandPrompt : null,
        showCommand ? Object.hashAll(c.commandOptions) : null,
      ),
      builder: (context, _) {
        final m = c.measurement;
        final cmd = c.command;
        if (showCommand && cmd != null && c.tool != CadTool.zoomWindow) {
          return _CommandPill(controller: c);
        }
        final block = c.editedBlock;
        if (block != null && c.tool == CadTool.select) {
          return _BlockPill(controller: c, block: block);
        }
        final String? text = switch (c.tool) {
          CadTool.pan || CadTool.select => null,
          CadTool.zoomWindow => l.hintDragZoomBox,
          CadTool.measure when m != null =>
            c.lens != null
                ? c.measurementText(m)
                : '${c.formatMeasurement(m.distance)}   '
                      'Δx ${c.formatMeasurement(m.dx)}   '
                      'Δy ${c.formatMeasurement(m.dy)}   '
                      '${c.formatAngle(m.angleDegrees)}',
          CadTool.measure when c.measureFrom != null => [
            if (c.measuredFrom case final spot?) ?c.spotText(spot),
            touch ? l.hintMeasureSecondTap : l.hintMeasureSecondClick,
          ].join('  ·  '),
          CadTool.measure =>
            touch ? l.hintMeasureFirstTap : l.hintMeasureFirstClick,
        };
        if (text == null) return const SizedBox.shrink();
        return Center(
          child: Material(
            elevation: 2,
            color: theme.colorScheme.inverseSurface,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4),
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
                  if (!compact)
                    for (final k in c.commandOptions)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.onInverseSurface,
                          visualDensity: CadDensity.of(context).tight,
                        ),
                        onPressed: () => c.commandInput(k),
                        child: Text(keywordLabel(k, cadL10n(context))),
                      ),
                  IconButton(
                    tooltip: l.doneEsc,
                    iconSize: 18,
                    visualDensity: CadDensity.of(context).tight,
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

/// Says which block is being edited, with the way out.
class _BlockPill extends StatelessWidget {
  const _BlockPill({required this.controller, required this.block});

  final CadViewController controller;
  final CadBlock block;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onInverseSurface;
    final l = appL10n(context);
    Widget button(String label, VoidCallback onPressed) => TextButton(
      style: TextButton.styleFrom(
        foregroundColor: on,
        visualDensity: CadDensity.of(context).tight,
      ),
      onPressed: onPressed,
      child: Text(label),
    );
    return Center(
      child: Material(
        elevation: 2,
        color: theme.colorScheme.inverseSurface,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l.hintEditingBlock(block.name),
                style: theme.textTheme.bodyMedium?.copyWith(color: on),
              ),
              if (block.attributeDefinitions.isNotEmpty)
                button(
                  commandLabel('ATTSYNC', cadL10n(context)),
                  () => controller.runCommand('ATTSYNC'),
                ),
              button(l.closeBlock, controller.closeBlock),
            ],
          ),
        ),
      ),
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
    final l = appL10n(context);
    final sizes = CadDensity.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Container(
      height: sizes.statusBar,
      padding: EdgeInsetsDirectional.only(end: sizes.dense ? 4 : 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  // As much as they need, up to a share of the bar: past
                  // that they scroll, cut off by a line rather than by
                  // the text beside them.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.4),
                    child: CadWhenChanged(
                      listenable: c.changes,
                      value: () => (
                        Object.hashAll(c.drawing.layouts),
                        c.space,
                        c.editedBlock,
                        c.layout,
                        c.layout?.page,
                      ),
                      builder: (context, _) => _SpaceTabs(controller: c),
                    ),
                  ),
                  SizedBox(width: sizes.padding),
                  Expanded(
                    child: CadWhenChanged(
                      listenable: c.changes,
                      value: () => (
                        c.unitLabel,
                        c.visibleLayerCount,
                        c.layers.length,
                        c.selection.length,
                        c.hiddenCount,
                        c.activeViewport,
                        c.drawing.format,
                        c.drawing.version,
                      ),
                      builder: (context, _) {
                        final units = c.unitLabel;
                        return Row(
                          children: [
                            if (c.activeViewport != null)
                              _ViewportBar(controller: c),
                            Flexible(
                              child: Text(
                                '${c.drawing.format == CadFormat.unknown ? '' : '${describeDrawing(c.drawing, cadL10n(context))} · '}'
                                '${units.isEmpty ? '' : '$units · '}'
                                '${l.statusLayers(c.visibleLayerCount, c.layers.length)}'
                                '${c.selection.isEmpty ? '' : '  ·  ${l.statusSelected(c.selection.length)}'}',
                                style: style,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (c.hiddenCount > 0)
                              _Toggle(
                                label: l.statusHidden(c.hiddenCount),
                                tooltip: cadL10n(context).commandShowHidden,
                                on: true,
                                onTap: () => c.runCommand('UNISOLATEOBJECTS'),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            // Coordinates and mode toggles scroll rather than overflow
            // in narrow windows.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.5),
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
                        // Model coordinates read left to right in every
                        // language.
                        return Text(
                          'X ${c.formatCoordinate(at.dx)}   '
                          'Y ${c.formatCoordinate(at.dy)}',
                          style: style,
                          textDirection: TextDirection.ltr,
                        );
                      },
                    ),
                    const SizedBox(width: 12),
                    _draftingAids(context, c),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared between the status bar and the phone's tool sheet.
Widget _draftingAids(BuildContext context, CadViewController c) {
  final l = appL10n(context);
  return Row(
    children: [
      CadWhenChanged(
        listenable: c.changes,
        value: () => c.gridOn,
        builder: (context, on) => _Toggle(
          label: l.statusGrid,
          tooltip: l.statusGridTooltip,
          on: on,
          onTap: c.toggleGrid,
        ),
      ),
      CadWhenChanged(
        listenable: c.changes,
        value: () => c.aids,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Toggle(
              label: l.statusSnap,
              tooltip: l.statusSnapTooltip,
              on: c.gridSnapOn,
              onTap: c.toggleGridSnap,
            ),
            _Toggle(
              label: l.statusPolar,
              tooltip: l.statusMenuTooltip(
                l.statusPolarTooltip(_degrees(context, c.polarStep)),
              ),
              on: c.polarOn,
              onTap: c.togglePolar,
              onMenu: (at) async {
                final pick = await _menuAt<double>(context, at, [
                  for (final a in _polarSteps)
                    CheckedPopupMenuItem(
                      height: CadDensity.of(context).menuRow,
                      value: a,
                      checked: (a - c.polarStep).abs() < 1e-9,
                      child: Text(_degrees(context, a)),
                    ),
                ]);
                if (pick != null) c.setPolarStep(pick);
              },
            ),
            _Toggle(
              label: l.statusOsnap,
              tooltip: l.statusMenuTooltip(l.statusOsnapTooltip),
              on: c.osnapOn,
              onTap: c.toggleOsnap,
              onMenu: (at) async {
                final s = cadL10n(context);
                final m = await _menuAt<CadOsnapMode>(context, at, [
                  for (final m in CadOsnapMode.values)
                    CheckedPopupMenuItem(
                      height: CadDensity.of(context).menuRow,
                      value: m,
                      checked: c.osnapModes.contains(m),
                      child: Text(osnapLabel(m, s)),
                    ),
                ]);
                if (m == null) return;
                c.setOsnapMode(m, !c.osnapModes.contains(m));
              },
            ),
            _Toggle(
              label: l.statusTrack,
              tooltip: l.statusTrackTooltip,
              on: c.trackOn,
              onTap: c.toggleTrack,
            ),
            _Toggle(
              label: l.statusOrtho,
              tooltip: l.statusOrthoTooltip,
              on: c.orthoOn,
              onTap: c.toggleOrtho,
            ),
          ],
        ),
      ),
    ],
  );
}

/// The angles polar tracking can go by, as in AutoCAD.
const _polarSteps = [90.0, 45.0, 30.0, 22.5, 18.0, 15.0, 10.0, 5.0];

String _degrees(BuildContext context, double a) =>
    '${formatDecimal(a, a == a.roundToDouble() ? 0 : 1, cadL10n(context).localeName)}°';

/// A menu with its corner at [global].
Future<T?> _menuAt<T>(
  BuildContext context,
  Offset global,
  List<PopupMenuEntry<T>> items,
) => showMenu<T>(
  context: context,
  position: RelativeRect.fromLTRB(global.dx, global.dy, global.dx, global.dy),
  items: items,
);

/// A status-bar mode toggle (OSNAP, ORTHO).
class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.tooltip,
    required this.on,
    required this.onTap,
    this.onMenu,
  });
  final String label, tooltip;
  final bool on;
  final VoidCallback onTap;

  /// Right-click or long press, for the mode's settings.
  final ValueChanged<Offset>? onMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sizes = CadDensity.of(context);
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: sizes.dense ? 1 : 3),
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: ShapeDecoration(
              color: on ? theme.colorScheme.primaryContainer : null,
              shape: const InsetBorder(),
            ),
            child: InkWell(
              customBorder: const InsetBorder(),
              onTap: onTap,
              onSecondaryTapUp: onMenu == null
                  ? null
                  : (d) => onMenu!(d.globalPosition),
              onLongPress: onMenu == null
                  ? null
                  : () {
                      final box = context.findRenderObject()! as RenderBox;
                      onMenu!(box.localToGlobal(Offset.zero));
                    },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                child: Center(
                  child: Text(
                    label,
                    // Not bold when on, which would move those beside it.
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: on
                          ? theme.colorScheme.onPrimaryContainer
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The running command without a visible dock: prompt, options, a way to type a value,
/// Enter and Cancel.
class _CommandPill extends StatelessWidget {
  const _CommandPill({required this.controller});
  final CadViewController controller;

  Future<void> _typeValue(BuildContext context) async {
    final c = controller;
    final v = await promptText(
      context,
      title: c.commandPrompt ?? '',
      hint: appL10n(context).valueHint,
    );
    if (v != null) c.commandInput(v);
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final cmd = c.command!;
    final theme = Theme.of(context);
    final on = theme.colorScheme.onInverseSurface;
    final l = appL10n(context);
    final strings = cadL10n(context);
    return Center(
      child: Material(
        elevation: 2,
        color: theme.colorScheme.inverseSurface,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Text(
                [?cmd.result, '${cmd.name}: ${c.commandPrompt}'].join('\n'),
                style: theme.textTheme.bodyMedium?.copyWith(color: on),
              ),
              for (final k in c.commandOptions)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: on),
                  onPressed: () => c.commandInput(k),
                  child: Text(keywordLabel(k, strings)),
                ),
              IconButton(
                tooltip: l.typeAValue,
                iconSize: 18,
                color: on,
                icon: const Icon(Icons.keyboard_outlined),
                onPressed: () => _typeValue(context),
              ),
              IconButton(
                tooltip: l.enterKey,
                iconSize: 18,
                color: on,
                icon: const Icon(Icons.keyboard_return),
                onPressed: c.enter,
              ),
              IconButton(
                tooltip: l.cancel,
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
    if (spaces.length < 2 && !c.editable) {
      return Text(
        spaceLabel(c.space, cadL10n(context)),
        style: Theme.of(context).textTheme.labelMedium,
        overflow: TextOverflow.ellipsis,
      );
    }
    final button = CadDensity.of(context).dense ? 20.0 : 24.0;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          // A block being edited is open beside them.
          for (final s in [if (c.editedBlock != null) c.space, ...spaces])
            _KeepInView(
              key: ValueKey(s),
              current: s == c.space,
              child: _SpaceTab(controller: c, space: s),
            ),
          if (c.editable)
            IconButton(
              style: IconButton.styleFrom(
                minimumSize: Size.square(button),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              iconSize: 16,
              icon: const Icon(Icons.add),
              tooltip: cadL10n(context).newLayout,
              onPressed: c.newLayout,
            ),
        ],
      ),
    );
  }
}

/// Scrolls [child] into view when it becomes the [current] one.
class _KeepInView extends StatefulWidget {
  const _KeepInView({super.key, required this.current, required this.child});
  final bool current;
  final Widget child;

  @override
  State<_KeepInView> createState() => _KeepInViewState();
}

class _KeepInViewState extends State<_KeepInView> {
  @override
  void initState() {
    super.initState();
    if (widget.current) _show();
  }

  @override
  void didUpdateWidget(_KeepInView old) {
    super.didUpdateWidget(old);
    if (widget.current && !old.current) _show();
  }

  void _show() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    for (final policy in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      Scrollable.ensureVisible(context, alignmentPolicy: policy);
    }
  });

  @override
  Widget build(BuildContext context) => widget.child;
}

/// One space of the drawing. A layout has a menu, on right-click or a long
/// press, and by the arrow once it is open.
class _SpaceTab extends StatelessWidget {
  static final _tabTwice = SecondClick();

  const _SpaceTab({required this.controller, required this.space});
  final CadViewController controller;
  final CadSpace space;

  @override
  Widget build(BuildContext context) {
    final c = controller, space = this.space;
    final theme = Theme.of(context);
    final current = space == c.space;
    final color = current
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant;
    final sizes = CadDensity.of(context);
    final layout = c.editable && space is CadLayoutSpace ? space.layout : null;
    final side = sizes.dense ? 9.0 : 12.0;
    final arrow = sizes.icon.clamp(14, 18).toDouble();
    return MenuAnchor(
      menuChildren: layout == null ? [] : layoutMenuItems(context, c, layout),
      builder: (context, menu, _) {
        void toggle() => menu.isOpen ? menu.close() : menu.open();
        final open = layout == null ? null : toggle;
        return InkWell(
          onTap: () {
            // As in AutoCAD. The first click has opened it.
            if (_tabTwice((c, space)) && layout != null) {
              renameLayoutDialog(context, c, layout);
            } else {
              c.space = space;
            }
          },
          onSecondaryTap: open,
          onLongPress: open,
          child: Container(
            height: double.infinity,
            padding: EdgeInsetsDirectional.only(
              start: side,
              // Room for the arrow, so that nothing moves when it comes.
              end: layout == null ? side : 2,
            ),
            // A line above the one that is open, whose sheet is above it.
            decoration: BoxDecoration(
              color: current ? theme.colorScheme.surfaceContainerLowest : null,
              border: BorderDirectional(
                top: BorderSide(
                  width: 2,
                  color: current
                      ? theme.colorScheme.primary
                      : Colors.transparent,
                ),
                end: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                Text(
                  spaceLabel(space, cadL10n(context)),
                  style: theme.textTheme.labelMedium?.copyWith(color: color),
                ),
                if (!current && layout != null)
                  SizedBox(width: arrow)
                else if (layout != null)
                  InkWell(
                    onTap: open,
                    child: Tooltip(
                      message: cadL10n(context).layoutMenu,
                      child: Icon(
                        Icons.arrow_drop_down,
                        size: arrow,
                        color: color,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The viewport being worked in: its scale, its lock and the way back to the
/// sheet.
class _ViewportBar extends StatelessWidget {
  const _ViewportBar({required this.controller});
  final CadViewController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final l = appL10n(context);
    final scheme = Theme.of(context).colorScheme;
    final scale = c.activeViewportScale!, locked = c.activeViewportLocked;
    Widget button(IconData icon, String tooltip, VoidCallback onPressed) =>
        IconButton(
          style: IconButton.styleFrom(
            minimumSize: Size.square(CadDensity.of(context).dense ? 18 : 24),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          iconSize: 15,
          color: scheme.onSecondaryContainer,
          icon: Icon(icon),
          tooltip: tooltip,
          onPressed: onPressed,
        );
    return Container(
      margin: const EdgeInsetsDirectional.only(end: 12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MenuAnchor(
            menuChildren: plotScaleItems(
              scale,
              (v) => c.activeViewportScale = v,
            ),
            builder: (context, menu, _) => Tooltip(
              message: l.propScale,
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: locked
                    ? null
                    : () => menu.isOpen ? menu.close() : menu.open(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  child: Text(
                    formatPlotScale(scale),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onSecondaryContainer,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ),
          button(
            locked ? Icons.lock_outline : Icons.lock_open,
            l.propViewLocked,
            () => c.activeViewportLocked = !locked,
          ),
          button(Icons.close, l.viewportLeave, c.leaveViewport),
        ],
      ),
    );
  }
}

/// The File menu's Language submenu: the system default, then every
/// shipped language by its own name. The choice persists and applies at
/// once.
class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({required this.language});
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final locales = [...appSupportedLocales]
      ..sort(
        (a, b) =>
            languageDisplayName(a)
                .toLowerCase()
                .compareTo(languageDisplayName(b).toLowerCase()),
      );
    Widget item(Locale? locale, String label) => MenuItemButton(
      trailingIcon: language.locale == locale
          ? const Icon(Icons.check, size: 18)
          : null,
      onPressed: () => language.locale = locale,
      child: Text(label),
    );
    return SubmenuButton(
      leadingIcon: const Icon(Icons.language, size: 18),
      menuChildren: [
        item(null, l.languageSystem),
        const Divider(height: 1),
        for (final locale in locales) item(locale, languageDisplayName(locale)),
      ],
      child: Text(l.language),
    );
  }
}
