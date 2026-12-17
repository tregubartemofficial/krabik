import Foundation
import JavaScriptCore

/// The Claude Code hooks of the pet in `~/.claude/settings.json`.
enum HookSetup {
  enum Status: Equatable { case connected, incomplete, missing, unreadable }
  enum Action: String { case install, remove }
  enum Problem: Error { case unreadable }

  static let mark = "Krabik.app/Contents/MacOS/Krabik"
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

  /// install.sh puts the app in ~/Applications, the .dmg in /Applications. The hook looks in both
  /// each time, and does nothing when the app is gone.
  static let command =
    "P=\"$HOME/Applications/\(mark)\"; [ -x \"$P\" ] || P=\"/Applications/\(mark)\"; "
    + "[ -x \"$P\" ] && \"$P\" --hook || true"

  static func isInstalled(_ app: URL) -> Bool {
    app.lastPathComponent == "Krabik.app"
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
  static var canInstall: Bool { isInstalled(Bundle.main.bundleURL) }

  /// Changes only the hooks of the pet. Returns the backup of the old file, if there was one to make.
  @discardableResult
  static func apply(_ action: Action, to file: URL = settings, now: Date = Date()) throws -> URL? {
    // Dotfiles are often links: write to the file itself and keep the link.
    let file = file.resolvingSymlinksInPath()
    let files = FileManager.default
    let exists = files.fileExists(atPath: file.path)
    let old = exists ? try String(contentsOf: file, encoding: .utf8) : "{}"
    guard let new = edit(old, action) else { throw Problem.unreadable }
    guard !new.isEmpty else { return nil }
    try files.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    var backup: URL?
    var attributes: [FileAttributeKey: Any] = [.posixPermissions: 0o600]
    if exists {
      let copy = URL(
        fileURLWithPath: "\(file.path).krabik-\(Int(now.timeIntervalSince1970)).bak")
      if !files.fileExists(atPath: copy.path) { try files.copyItem(at: file, to: copy) }
      backup = copy
      let mode = try files.attributesOfItem(atPath: file.path)[.posixPermissions]
      attributes[.posixPermissions] = mode ?? 0o600
    }
    try Data((new + "\n").utf8).write(to: file, options: .atomic)
    try files.setAttributes(attributes, ofItemAtPath: file.path)
    return backup
  }

  /// The new text, "" when nothing changes, nil when the file is not the JSON we expect.
  /// JavaScript keeps the order of the keys, which `JSONSerialization` would shuffle.
  private static func edit(_ text: String, _ action: Action) -> String? {
    guard let context = JSContext() else { return nil }
    let arguments: [Any] = [text, action == .install, command, [mark, Legacy.mark], events]
    let result = context.evaluateScript(script)?.call(withArguments: arguments)
    guard context.exception == nil, let result, result.isString else { return nil }
    return result.toString()
  }

  private static let script = """
    (function (text, isInstall, command, marks, events) {
      const isObject = (x) => x !== null && typeof x === "object" && !Array.isArray(x);
      const settings = JSON.parse(text);
      if (!isObject(settings)) throw new Error("not an object");
      const before = JSON.stringify(settings);
      const hooks = settings.hooks === undefined ? {} : settings.hooks;
      if (!isObject(hooks)) throw new Error("hooks is not an object");
      const matchers = {
        PreToolUse: "*", PostToolUse: "*", PostToolUseFailure: "*", PermissionRequest: "*",
        Notification: "permission_prompt|elicitation_dialog|idle_prompt",
      };
      for (const event of events) {
        const groups = [];
        for (const group of hooks[event] || []) {
          const all = group.hooks || [];
          const own = all.filter((hook) => !marks.some((mark) => (hook.command || "").includes(mark)));
          if (own.length || !all.length) groups.push(group.hooks ? { ...group, hooks: own } : group);
        }
        if (isInstall) {
          // The answer to a permission request comes from the bubble, so Claude waits for that one.
          const waits = event === "PermissionRequest";
          const hook = { type: "command", command, timeout: waits ? 110 : 5 };
          if (!waits) hook.async = true;
          const matcher = matchers[event] ? { matcher: matchers[event] } : {};
          groups.push({ ...matcher, hooks: [hook] });
        }
        if (groups.length) hooks[event] = groups;
        else delete hooks[event];
      }
      if (Object.keys(hooks).length) settings.hooks = hooks;
      else delete settings.hooks;
      return JSON.stringify(settings) === before ? "" : JSON.stringify(settings, null, 2);
    })
    """
}
