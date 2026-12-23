import Cocoa
import FlutterMacOS

/// Lets the sandboxed app open files again after a restart, with
/// security-scoped bookmarks, and shows files in Finder. The Dart side is
/// lib/src/file_access.dart and show_in_folder.dart.
final class FileAccess {
  private var channel: FlutterMethodChannel?

  /// Off the main thread, because a file on a server or in the cloud can take
  /// a while to answer.
  private let queue = DispatchQueue(
    label: "dartcad.file-access", qos: .userInitiated, attributes: .concurrent)

  func attach(to messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "dartcad/file_access", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self, let text = call.arguments as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      switch call.method {
      case "bookmark":
        self.answer(result) { try Self.bookmark(URL(fileURLWithPath: text)) }
      case "restore":
        self.answer(result) { try Self.restore(text) }
      case "show":
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: text)])
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
  }

  private func answer(_ result: @escaping FlutterResult, _ work: @escaping () throws -> Any?) {
    queue.async {
      let value: Any?
      do {
        value = try work()
      } catch {
        value = FlutterError(
          code: "file_access", message: error.localizedDescription, details: nil)
      }
      DispatchQueue.main.async { result(value) }
    }
  }

  private static func bookmark(_ url: URL) throws -> String {
    try url.bookmarkData(
      options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil
    ).base64EncodedString()
  }

  /// The file's path now, and a new bookmark if this one is out of date. The
  /// file stays within reach until the app quits: it may be saved at any time.
  private static func restore(_ text: String) throws -> [String: String]? {
    guard let data = Data(base64Encoded: text) else { return nil }
    var stale = false
    let url = try URL(
      resolvingBookmarkData: data,
      options: [.withSecurityScope, .withoutUI, .withoutMounting],
      relativeTo: nil,
      bookmarkDataIsStale: &stale)
    _ = url.startAccessingSecurityScopedResource()
    var found = ["path": url.path]
    if stale, let fresh = try? bookmark(url) { found["bookmark"] = fresh }
    return found
  }
}
