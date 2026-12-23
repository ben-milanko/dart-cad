import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow, NSWindowDelegate {
  private let files = FileAccess()

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    // Drawings need room: open at 1280x820, centred on the main screen.
    let size = NSSize(width: 1280, height: 820)
    let visible = (NSScreen.main ?? self.screen)?.visibleFrame
      ?? NSRect(origin: .zero, size: size)
    let origin = NSPoint(
      x: visible.midX - min(size.width, visible.width) / 2,
      y: visible.midY - min(size.height, visible.height) / 2)
    self.setFrame(
      NSRect(origin: origin, size: NSSize(
        width: min(size.width, visible.width),
        height: min(size.height, visible.height))),
      display: true)
    self.minSize = NSSize(width: 480, height: 400)

    RegisterGeneratedPlugins(registry: flutterViewController)
    files.attach(to: flutterViewController.engine.binaryMessenger)
    OpenFiles.shared.attach(to: flutterViewController.engine.binaryMessenger)
    self.delegate = self

    super.awakeFromNib()
  }

  // Closing the window quits the app. Quit first, while the window is still
  // there to ask about unsaved edits; it stays open if that is cancelled.
  func windowShouldClose(_ sender: NSWindow) -> Bool {
    NSApp.terminate(nil)
    return false
  }
}
