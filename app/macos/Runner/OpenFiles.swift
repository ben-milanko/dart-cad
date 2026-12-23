import Cocoa
import FlutterMacOS

/// Passes files that the system hands the app (a double click in Finder, a
/// drop on its icon) to Dart, where they open in tabs. The sandbox lets the
/// app read and write such a file, as one picked in a dialog.
///
/// Channel `dartcad/open`: Dart calls `ready` once it can take files, and is
/// then called with `open` and a list of paths, first with those that came
/// before that.
final class OpenFiles {
  static let shared = OpenFiles()

  private var channel: FlutterMethodChannel?
  private var ready = false
  private var waiting: [String] = []

  func attach(to messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "dartcad/open", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "ready" else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(nil)
      self?.ready = true
      self?.pass()
    }
    self.channel = channel
  }

  func open(_ urls: [URL]) {
    waiting += urls.map(\.path)
    pass()
  }

  private func pass() {
    guard ready, let channel = channel, !waiting.isEmpty else { return }
    channel.invokeMethod("open", arguments: waiting)
    waiting = []
  }
}
