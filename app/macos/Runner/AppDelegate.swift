import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  /// Files opened from Finder, at launch or later.
  override func application(_ application: NSApplication, open urls: [URL]) {
    let files = urls.filter(\.isFileURL)
    let others = urls.filter { !$0.isFileURL }
    if !others.isEmpty { super.application(application, open: others) }
    guard !files.isEmpty else { return }
    OpenFiles.shared.open(files)
    // What opens would not be seen in a window in the Dock.
    if !application.windows.contains(where: \.isVisible) {
      application.windows.first(where: \.isMiniaturized)?.deminiaturize(nil)
    }
  }
}
