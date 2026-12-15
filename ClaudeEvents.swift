import Cocoa

struct ClaudeEvent: Codable {
  let event: String
  let project: String
  let session: String
  let time: Double
  var folder: String? = nil
  var app: String? = nil
  var isEditorChat: Bool? = nil
}

enum ClaudeWindow {
  static let editor = "com.microsoft.VSCode"

  static func chatLink(_ event: ClaudeEvent) -> URL? {
    guard event.app == editor, event.isEditorChat == true, UUID(uuidString: event.session) != nil
    else { return nil }
    return URL(string: "vscode://anthropic.claude-code/open?session=\(event.session)")
  }

  static func bestFolder(for folder: String, openFolders: [String]) -> String {
    openFolders.filter { folder == $0 || folder.hasPrefix($0 + "/") }
      .max { $0.count < $1.count } ?? folder
  }

  private static func openFolders() -> [String] {
    let file = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
      "Library/Application Support/Code/User/globalStorage/storage.json")
    guard let data = try? Data(contentsOf: file),
      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      let state = json["windowsState"] as? [String: Any]
    else { return [] }
    let windows =
      (state["openedWindows"] as? [[String: Any]] ?? [])
      + [state["lastActiveWindow"] as? [String: Any] ?? [:]]
    return windows.compactMap { ($0["folder"] as? String).flatMap(URL.init(string:)) }
      .filter(\.isFileURL).map(\.path)
  }

  static func show(_ event: ClaudeEvent) {
    guard let app = event.app,
      let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app)
    else { return }
    let finish = {
      if let link = chatLink(event) { NSWorkspace.shared.open(link) }
    }
    var isFolder: ObjCBool = false
    let command = appURL.appendingPathComponent("Contents/Resources/app/bin/code")
    guard app == editor, let folder = event.folder, folder.hasPrefix("/"),
      FileManager.default.fileExists(atPath: folder, isDirectory: &isFolder), isFolder.boolValue
    else {
      NSWorkspace.shared.openApplication(at: appURL, configuration: .init())
      return finish()
    }
    let process = Process()
    process.executableURL = command
    process.arguments = [bestFolder(for: folder, openFolders: openFolders())]
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    process.terminationHandler = { _ in
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: finish)
    }
    do { try process.run() } catch { finish() }
  }
}

final class ClaudeEvents {
  enum News {
    case finished(ClaudeEvent)
    case needsYou(ClaudeEvent)
  }

  static let folder = Store.folder.appendingPathComponent("events", isDirectory: true)
  static let longTask: Double = 20
  static let staleAfter: Double = 60
  static let maxWaiting = 100

  private var started: [String: Double] = [:]
  private var lastAsk: [String: Double] = [:]

  static func recordFromHook(_ input: Data, folder: URL = ClaudeEvents.folder) {
    guard let json = try? JSONSerialization.jsonObject(with: input) as? [String: Any],
      let name = json["hook_event_name"] as? String,
      let waiting = try? FileManager.default.contentsOfDirectory(atPath: folder.path),
      waiting.count < maxWaiting
    else { return }
    let environment = ProcessInfo.processInfo.environment
    let path = environment["CLAUDE_PROJECT_DIR"] ?? json["cwd"] as? String ?? ""
    let event = ClaudeEvent(
      event: name, project: (path as NSString).lastPathComponent,
      session: json["session_id"] as? String ?? "", time: Date().timeIntervalSince1970,
      folder: path, app: environment["__CFBundleIdentifier"],
      isEditorChat: environment["CLAUDE_CODE_ENTRYPOINT"] == "claude-vscode")
    let file = folder.appendingPathComponent("\(event.time)-\(getpid()).json")
    try? JSONEncoder().encode(event).write(to: file, options: .atomic)
  }

  func prepare() {
    try? FileManager.default.createDirectory(
      at: ClaudeEvents.folder, withIntermediateDirectories: true)
  }

  func poll(folder: URL = ClaudeEvents.folder) -> [News] {
    let files =
      (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil))
      ?? []
    let events = files.filter { $0.pathExtension == "json" }.compactMap { file -> ClaudeEvent? in
      defer { try? FileManager.default.removeItem(at: file) }
      return (try? Data(contentsOf: file)).flatMap {
        try? JSONDecoder().decode(ClaudeEvent.self, from: $0)
      }
    }
    return events.sorted { $0.time < $1.time }.compactMap(digest)
  }

  private func digest(_ event: ClaudeEvent) -> News? {
    let isFresh = Date().timeIntervalSince1970 - event.time < ClaudeEvents.staleAfter
    switch event.event {
    case "UserPromptSubmit":
      started[event.session] = event.time
      return nil
    case "Stop":
      guard let start = started.removeValue(forKey: event.session) else { return nil }
      return isFresh && event.time - start >= ClaudeEvents.longTask
        ? .finished(event) : nil
    case "PermissionRequest", "Notification":
      defer { lastAsk[event.session] = event.time }
      return isFresh && event.time - (lastAsk[event.session] ?? 0) > 10
        ? .needsYou(event) : nil
    default: return nil
    }
  }
}
