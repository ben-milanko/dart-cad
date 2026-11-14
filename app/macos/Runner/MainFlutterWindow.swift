import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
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

    super.awakeFromNib()
  }
}
