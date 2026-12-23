import Cocoa
import FlutterMacOS

/// What Dart's windows need from AppKit: which one is under the mouse while a
/// tab is dragged, where each is on the screen, and files dropped on them. A
/// window goes by the address of its NSWindow. The Dart side is lib/src/windows.dart and file_drop.dart.
final class Windows: NSObject {
  private var geometry: FlutterMethodChannel?
  private var drops: FlutterMethodChannel?
  private var observers: [NSObjectProtocol] = []
  private let activated = NSHashTable<NSWindow>.weakObjects()

  /// Those that are where Dart wants them, so a move from then on is the
  /// user's.
  private let placed = NSHashTable<NSWindow>.weakObjects()

  deinit {
    observers.forEach(NotificationCenter.default.removeObserver)
  }

  /// Flutter shows a new window before it sets the window's delegate, which
  /// then never hears that the window has the keyboard. This tells it.
  func start() {
    observers.append(NotificationCenter.default.addObserver(
      forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main
    ) { [weak self] notification in
      guard let self = self,
        let window = notification.object as? NSWindow,
        window.contentViewController is FlutterViewController,
        !self.activated.contains(window)
      else { return }
      self.activated.add(window)
      DispatchQueue.main.async { [weak window] in
        guard let window = window, window.isKeyWindow,
          let host = window.contentViewController?.view
        else { return }
        // The view that takes keys is inside the controller's own.
        window.makeFirstResponder(host.subviews.first ?? host)
        window.delegate?.windowDidBecomeKey?(
          Notification(name: NSWindow.didBecomeKeyNotification, object: window))
      }
    })
    for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification] {
      observers.append(NotificationCenter.default.addObserver(
        forName: name, object: nil, queue: .main
      ) { [weak self] notification in
        guard let self = self, let window = notification.object as? NSWindow,
          self.placed.contains(window)
        else { return }
        // Once, after the last of a run of these.
        NSObject.cancelPreviousPerformRequests(
          withTarget: self, selector: #selector(self.tellPlace(_:)), object: window)
        self.perform(#selector(self.tellPlace(_:)), with: window, afterDelay: 0.3)
      })
    }
  }

  @objc private func tellPlace(_ window: NSWindow) {
    guard window.isVisible, !window.styleMask.contains(.fullScreen) else { return }
    geometry?.invokeMethod(
      "placed",
      arguments: ["window": Self.handle(window), "place": window.frameDescriptor])
  }

  /// Puts a new window where it was, or to the right of the one in front if
  /// it is to go [beside] that and there is room, or a little below it.
  private func place(_ handle: Int, _ descriptor: String?, beside: Bool) {
    guard let window = NSApp.windows.first(where: { Self.handle($0) == handle }) else { return }
    if let frame = descriptor.flatMap(Self.frame) {
      window.setFrame(Self.reachable(frame), display: true)
    } else if let front = NSApp.orderedWindows.first(where: {
      $0 !== window && $0.isVisible && $0.contentViewController is FlutterViewController
    }) {
      let frame = front.frame
      let room = (front.screen?.visibleFrame.maxX ?? 0) - frame.maxX
      if beside && room >= 480 {
        window.setFrame(
          NSRect(
            x: frame.maxX, y: frame.minY, width: min(frame.width, room), height: frame.height),
          display: true)
      } else {
        var next = window.frame
        next.origin = NSPoint(x: frame.minX + 24, y: frame.maxY - 24 - next.height)
        window.setFrame(Self.fit(next, in: front.screen), display: true)
      }
    } else {
      window.setFrame(Self.fit(window.frame, in: window.screen), display: true)
    }
    placed.add(window)
    // It may never be moved.
    tellPlace(window)
  }

  /// The frame in what [NSWindow.frameDescriptor] gives: x, y, width and
  /// height, then those of its screen. `setFrame(from:)` isn't used, as it puts
  /// the window at that place of the active screen rather than on its own.
  private static func frame(_ descriptor: String) -> NSRect? {
    let numbers = descriptor.split(separator: " ").compactMap { Double($0) }
    guard numbers.count >= 4, numbers[2] > 0, numbers[3] > 0 else { return nil }
    return NSRect(x: numbers[0], y: numbers[1], width: numbers[2], height: numbers[3])
  }

  /// [frame] itself while the window can be taken by its title bar there, or
  /// else on a screen that is there: its own may be gone.
  private static func reachable(_ frame: NSRect) -> NSRect {
    let bar = NSRect(x: frame.minX, y: frame.maxY - 28, width: frame.width, height: 28)
    let seen = NSScreen.screens.contains { screen in
      let part = screen.visibleFrame.intersection(bar)
      return part.width >= 100 && part.height >= 14
    }
    if seen { return frame }
    func overlap(_ screen: NSScreen) -> CGFloat {
      let part = screen.visibleFrame.intersection(frame)
      return part.width * part.height
    }
    let nearest = NSScreen.screens.max { overlap($0) < overlap($1) }
    return fit(frame, in: nearest.flatMap { overlap($0) > 0 ? $0 : nil })
  }

  /// [frame] moved, and made smaller if it must be, to be all on [screen].
  private static func fit(_ frame: NSRect, in screen: NSScreen?) -> NSRect {
    guard let area = (screen ?? NSScreen.main)?.visibleFrame else { return frame }
    let width = min(frame.width, area.width)
    let height = min(frame.height, area.height)
    return NSRect(
      x: min(max(frame.minX, area.minX), area.maxX - width),
      y: min(max(frame.minY, area.minY), area.maxY - height),
      width: width, height: height)
  }

  func attach(to messenger: FlutterBinaryMessenger) {
    let geometry = FlutterMethodChannel(name: "dartcad/windows", binaryMessenger: messenger)
    geometry.setMethodCallHandler { [weak self] call, result in
      if call.method == "find", let handles = call.arguments as? [NSNumber] {
        result(Self.find(Set(handles.map { $0.intValue })))
      } else if call.method == "place", let args = call.arguments as? [String: Any],
        let handle = (args["window"] as? NSNumber)?.intValue
      {
        self?.place(handle, args["place"] as? String, beside: args["beside"] as? Bool ?? false)
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    self.geometry = geometry

    let drops = FlutterMethodChannel(name: "dartcad/drop", binaryMessenger: messenger)
    drops.setMethodCallHandler { [weak drops] call, result in
      guard call.method == "accept", let handle = (call.arguments as? NSNumber)?.intValue,
        let drops = drops
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      if let window = NSApp.windows.first(where: { Self.handle($0) == handle }),
        let host = window.contentViewController?.view,
        !host.subviews.contains(where: { $0 is DropView })
      {
        // On top, so Flutter's view stays the first.
        host.addSubview(DropView(frame: host.bounds, handle: handle, channel: drops))
      }
      result(nil)
    }
    self.drops = drops
  }

  private static func handle(_ window: NSWindow) -> Int {
    Int(bitPattern: Unmanaged.passUnretained(window).toOpaque())
  }

  /// The frontmost of the windows [handles] under the mouse, and where in it,
  /// from its top left. Nil when another of the app's windows is in front.
  private static func find(_ handles: Set<Int>) -> [String: Any]? {
    let mouse = NSEvent.mouseLocation
    guard
      let window = NSApp.orderedWindows.first(where: {
        $0.isVisible && !$0.isMiniaturized && $0.frame.contains(mouse)
      }),
      handles.contains(handle(window)),
      let view = window.contentViewController?.view
    else { return nil }
    let point = view.convert(window.convertPoint(fromScreen: mouse), from: nil)
    return [
      "window": handle(window),
      "x": Double(point.x),
      "y": Double(view.isFlipped ? point.y : view.bounds.height - point.y),
    ]
  }
}

/// Takes files dragged onto a window. The mouse goes on to the view under it.
private final class DropView: NSView {
  private let handle: Int
  private let channel: FlutterMethodChannel

  init(frame: NSRect, handle: Int, channel: FlutterMethodChannel) {
    self.handle = handle
    self.channel = channel
    super.init(frame: frame)
    autoresizingMask = [.width, .height]
    registerForDraggedTypes([.fileURL])
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  private func send(_ method: String, paths: [String] = []) {
    channel.invokeMethod(method, arguments: ["window": handle, "paths": paths])
  }

  override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    send("entered")
    return .copy
  }

  override func draggingExited(_ sender: NSDraggingInfo?) {
    send("exited")
  }

  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    let urls =
      sender.draggingPasteboard.readObjects(
        forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
    send("exited")
    guard !urls.isEmpty else { return false }
    send("dropped", paths: urls.map { $0.path })
    return true
  }
}
