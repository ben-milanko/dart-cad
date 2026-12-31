import Cocoa
import FlutterMacOS

/// Runs one Flutter engine without a window. Dart makes the windows
/// (lib/src/windows.dart), so a drawing can move from one to another as it is.
@main
class AppDelegate: FlutterAppDelegate {
  private var engine: FlutterEngine?
  private let files = FileAccess()
  private let windows = Windows()

  override func applicationWillFinishLaunching(_ notification: Notification) {
    // The app has tabs of its own.
    NSWindow.allowsAutomaticWindowTabbing = false
    super.applicationWillFinishLaunching(notification)
  }

  override func applicationDidFinishLaunching(_ notification: Notification) {
    let engine = FlutterEngine(name: "dartcad", project: nil)
    self.engine = engine
    windows.start()
    guard engine.run(withEntrypoint: nil) else {
      NSLog("DartCAD: Flutter didn't start")
      return
    }
    // The engine would shut down when the app ends. Quitting can come from
    // inside a call of Dart's, which can't be stopped there: that aborts. The
    // process ends anyway.
    NotificationCenter.default.removeObserver(
      engine, name: NSApplication.willTerminateNotification, object: nil)
    RegisterGeneratedPlugins(registry: engine)
    CrashNotes.shared.attach(engine.binaryMessenger)
    files.attach(to: engine.binaryMessenger)
    windows.attach(to: engine.binaryMessenger)
    OpenFiles.shared.attach(to: engine.binaryMessenger)
  }

  /// There is no window until Dart has made one, and Dart ends the app after
  /// the last.
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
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
  }
}
