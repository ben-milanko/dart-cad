// Flutter's windows are still experimental, and only reached through its
// private libraries. All of that stays in this file.
// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:async';
import 'dart:ui' show AppExitType, ViewFocusEvent, ViewFocusState;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/widgets.dart';

import 'document_tab.dart';
import 'open_session.dart';

/// What a page with tabs does for other windows.
abstract interface class TabWindow {
  /// The place in the row of tabs at [point] of this window, or null when
  /// that is elsewhere.
  int? slotAt(Offset point);

  bool get isEmpty;

  /// Whether [tab] is all there is.
  bool isOnly(DocumentTab tab);

  /// Lets go of [tab], for another window to show. False when it can't: it
  /// is still being opened, has a sketch that can't be finished, or was closed.
  bool release(DocumentTab tab);

  /// Shows a tab another window let go of, at [index] or after the others.
  void receive(DocumentTab tab, [int? index]);

  /// Its window became the active one: the keyboard is for it now.
  void takeFocus();

  /// Asks about unsaved edits. True to close the window.
  Future<bool> mayClose();
}

/// One of the app's windows.
class AppWindow with WindowControllerDelegate {
  AppWindow._(this._windows, this.first, this.session);

  final AppWindows _windows;

  /// The tab it was opened for, for its page to start with.
  final DocumentTab? first;

  /// Its files, to open again next time.
  final SessionWindow session;

  /// What it shows, while that is there.
  TabWindow? page;

  AppWindows get windows => _windows;
  late final WindowController _controller;
  bool _closing = false;

  /// Whether the keyboard is for it.
  bool get isActive => isOpen && _controller.isActivated;

  void _takeFocus() {
    if (!isActive || page == null) return;
    page!.takeFocus();
    FocusManager.instance.applyFocusChangesIfNeeded();
  }

  /// The system's own window, as a number to know it by.
  late final int handle = () {
    // Every platform's controller has this, but not their common interface.
    final dynamic controller = _controller;
    return controller.windowHandle.address as int;
  }();

  /// Brings it to the front.
  void activate() => _controller.activate();

  /// Whether it is still there: its page outlives it for a moment.
  bool get isOpen => _windows._all.contains(this);

  set title(String title) {
    if (isOpen && _controller.title != title) _controller.setTitle(title);
  }

  /// Closes the window, unless its page objects.
  Future<void> close() async {
    if (_closing) return;
    _closing = true;
    if (!(await page?.mayClose() ?? true)) {
      _closing = false;
      return;
    }
    // The last one's files are there again next time, as when quitting.
    if (_windows._all.length > 1) session.forget();
    _windows._closed(this);
    _controller.destroy();
    // Not before: the system handles messages while it takes the window away,
    // and the engine can't end inside that call.
    _windows._exitIfNone();
  }

  @override
  void onWindowCloseRequested(WindowController controller) {
    // The system calls this straight from its window, outside Dart's event
    // loop: futures would stand still until the next event. A timer is one.
    Timer.run(close);
  }

  @override
  void onWindowDestroyed() {
    _windows._closed(this);
    if (!_closing) Timer.run(_windows._exitIfNone);
    super.onWindowDestroyed();
  }
}

/// The app's windows, all run by one engine, so that a tab moves between them
/// as it is: with its undo, its view and its running command.
///
/// So far on macOS only. Elsewhere the app has the one window its runner
/// makes.
class AppWindows extends ChangeNotifier with WidgetsBindingObserver {
  AppWindows._(this._builder, this._session);

  /// Must be called before Flutter's binding is made, which looks at this
  /// once. The runner must then not make a window of its own.
  static void enable() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS) {
      isWindowingEnabled = true;
    }
  }

  static bool get enabled => isWindowingEnabled;

  /// Runs the app with the windows of [session], each showing what [builder]
  /// gives.
  static void run(
    OpenSession session,
    Widget Function(AppWindow window) builder,
  ) {
    final windows = AppWindows._(builder, session);
    _channel.setMethodCallHandler(windows._placed);
    WidgetsBinding.instance.addObserver(windows);
    final last = session.windows.toList();
    if (last.isEmpty) last.add(session.add());
    for (final s in last) {
      windows._open(null, s);
    }
    runWidget(
      ListenableBuilder(
        listenable: windows,
        builder: (context, _) => ViewCollection(
          views: [
            for (final w in windows._all)
              Window(
                key: ObjectKey(w),
                controller: w._controller,
                child: windows._builder(w),
              ),
          ],
        ),
      ),
    );
  }

  static const _size = Size(1280, 820);
  static const _channel = MethodChannel('dartcad/windows');

  final Widget Function(AppWindow window) _builder;
  final OpenSession _session;
  final _all = <AppWindow>[];

  /// The keyboard went to another window. The system says so from outside
  /// Dart's event loop, where a change of focus waits for the next event: the
  /// first key would still go to the window that was left. A timer is one.
  @override
  void didChangeViewFocus(ViewFocusEvent event) {
    if (event.state == ViewFocusState.focused) Timer.run(_takeFocus);
  }

  void _takeFocus() {
    FocusManager.instance.applyFocusChangesIfNeeded();
    void take() => _all.toList().forEach((w) => w._takeFocus());
    take();
    // A page that is new, or a tab that has just come, is there after this.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => take())
      ..scheduleFrame();
  }

  /// Where a tab being dragged would go.
  ({AppWindow window, int slot})? get target => _target;
  ({AppWindow window, int slot})? _target;
  DocumentTab? _dragged;
  bool _looking = false, _moved = false;

  Future<({AppWindow window, int slot})?> _find() async {
    final found = await _channel.invokeMapMethod<String, num>('find', [
      for (final w in _all) w.handle,
    ]);
    if (found == null) return null;
    final window = _all.where((w) => w.handle == found['window']).firstOrNull;
    final slot = window?.page?.slotAt(
      Offset(found['x']!.toDouble(), found['y']!.toDouble()),
    );
    return slot == null ? null : (window: window!, slot: slot);
  }

  void _aim(({AppWindow window, int slot})? target) {
    if (_target == target) return;
    _target = target;
    notifyListeners();
  }

  /// [tab] is being dragged outside the tabs of [from].
  Future<void> drag(AppWindow from, DocumentTab tab) async {
    _dragged = tab;
    _moved = true;
    if (_looking) return;
    _looking = true;
    try {
      while (_moved) {
        _moved = false;
        final target = await _find();
        _aim(_dragged == null || target?.window == from ? null : target);
      }
    } on Exception {
      // Only the mark for where it would go is missing.
    } finally {
      _looking = false;
    }
  }

  /// The drag has ended, or gone back to where it came from.
  void dragEnded() {
    _dragged = null;
    _aim(null);
  }

  /// [tab] of [from] was dropped outside its tabs: it goes to the window
  /// whose tabs are there, or else to one of its own.
  Future<void> drop(AppWindow from, DocumentTab tab) async {
    dragEnded();
    final ({AppWindow window, int slot})? target;
    try {
      target = await _find();
    } on Exception {
      return;
    }
    if (target == null) {
      if (_all.contains(from) && !from.page!.isOnly(tab)) move(from, tab);
    } else if (target.window != from) {
      move(from, tab, target.window, target.slot);
    }
  }

  /// Moves [tab] of [from] to [to], or to a window of its own.
  void move(AppWindow from, DocumentTab tab, [AppWindow? to, int? slot]) {
    final page = from.page;
    if (page == null || !page.release(tab)) return;
    // Once what showed it is gone.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (to?.page case final page? when _all.contains(to)) {
        page.receive(tab, slot);
        to!._controller.activate();
      } else {
        try {
          _open(tab, _session.add());
        } catch (_) {
          page.receive(tab);
          return;
        }
      }
      if (page.isEmpty) from.close();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Opens a window with [tab], or with nothing in it.
  void open([DocumentTab? tab]) => _open(tab, _session.add());

  /// The user moved a window or changed its size.
  Future<void> _placed(MethodCall call) async {
    if (call.method != 'placed') return;
    final {'window': Object? handle, 'place': Object? place} =
        call.arguments as Map<Object?, Object?>;
    final window = _all.where((w) => w.handle == handle).firstOrNull;
    window?.session.place = place as String?;
  }

  AppWindow _open(DocumentTab? tab, SessionWindow session) {
    final window = AppWindow._(this, tab, session);
    window._controller = WindowController(
      size: _size,
      constraints: const BoxConstraints(minWidth: 480, minHeight: 400),
      title: 'DartCAD',
      delegate: window,
    );
    _all.add(window);
    notifyListeners();
    // Where it was, or near the one in front: a second view next to it.
    _channel
        .invokeMethod<void>('place', {
          'window': window.handle,
          'place': session.place,
          'beside': (tab?.file.views.length ?? 0) > 1,
        })
        .catchError((_) {});
    window._controller.activate();
    return window;
  }

  void _closed(AppWindow window) {
    if (!_all.remove(window)) return;
    notifyListeners();
  }

  /// No window of the runner's own is left to end the app with.
  void _exitIfNone() {
    if (_all.isEmpty) {
      ServicesBinding.instance.exitApplication(AppExitType.required);
    }
  }
}
