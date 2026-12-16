import Foundation

/// The Claude Code hooks of the pet, as they are in `~/.claude/settings.json`.
/// `hooks.py` writes them; this only reads the file and starts the script.
enum HookSetup {
  enum Status: Equatable { case connected, incomplete, missing, unreadable }

  static let mark = "Claude Pet.app/Contents/MacOS/ClaudePet"
  static let events = [
    "UserPromptSubmit", "PreToolUse", "PostToolUse", "PostToolUseFailure", "Stop", "SessionEnd",
    "Notification", "PermissionRequest",
  ]
  static let settings = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent(".claude/settings.json")
  /// The places where the hooks look for the app.
  static let appFolders = [
    FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications").path,
    "/Applications",
  ]

  static func isInstalled(_ app: URL) -> Bool {
    app.lastPathComponent == "Claude Pet.app"
      && appFolders.contains(app.deletingLastPathComponent().path)
  }

  static func status(at file: URL = settings) -> Status {
    guard FileManager.default.fileExists(atPath: file.path) else { return .missing }
    guard let data = try? Data(contentsOf: file),
      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { return .unreadable }
    let hooks = json["hooks"] as? [String: Any] ?? [:]
    let found = events.filter { event in
      let groups = hooks[event] as? [[String: Any]] ?? []
      return groups.contains { group in
        (group["hooks"] as? [[String: Any]] ?? []).contains {
          ($0["command"] as? String)?.contains(mark) == true
        }
      }
    }
    return found.count == events.count ? .connected : found.isEmpty ? .missing : .incomplete
  }

  /// The hooks start the installed app, so from a disk image or a build folder they would do nothing.
  static var canInstall: Bool {
    Bundle.main.url(forResource: "hooks", withExtension: "py") != nil
      && isInstalled(Bundle.main.bundleURL)
  }

  static func install(done: @escaping (Bool) -> Void) {
    guard canInstall, let script = Bundle.main.url(forResource: "hooks", withExtension: "py")
    else { return done(false) }
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
    process.arguments = [script.path, "install"]
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    process.terminationHandler = { process in
      let isDone = process.terminationStatus == 0
      DispatchQueue.main.async { done(isDone) }
    }
    do { try process.run() } catch { done(false) }
  }
}
