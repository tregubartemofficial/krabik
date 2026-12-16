import Cocoa

struct ClaudeEvent: Codable {
  let event: String
  let project: String
  let session: String
  let time: Double
  var folder: String? = nil
  var app: String? = nil
  var isEditorChat: Bool? = nil
  var transcript: String? = nil
  var request: PermissionInfo? = nil
  var answerID: String? = nil
  var hookProcess: Int32? = nil
  var summary: String? = nil
  var codeAction: CodeAction? = nil

  var isHookWaiting: Bool { hookProcess.map { kill($0, 0) == 0 } ?? false }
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

struct ClaudeSession: Codable {
  enum State: String, Codable { case waiting, working, done }
  var state: State
  var last: ClaudeEvent

  var title: String {
    guard let path = last.transcript, let handle = FileHandle(forReadingAtPath: path)
    else { return "Chat" }
    defer { try? handle.close() }
    let size = (try? handle.seekToEnd()) ?? 0
    try? handle.seek(toOffset: size > 400_000 ? size - 400_000 : 0)
    let data = (try? handle.readToEnd()) ?? Data()
    for line in data.split(separator: 0x0A).reversed() where line.count < 2000 {
      guard let json = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
        let type = json["type"] as? String, type == "ai-title" || type == "custom-title",
        let title = json["customTitle"] as? String ?? json["aiTitle"] as? String
      else { continue }
      return String(title.prefix(60))
    }
    return "Chat"
  }
}

final class ClaudeEvents {
  enum News {
    case finished(ClaudeEvent, isLong: Bool)
    case needsYou(ClaudeEvent)
    case tip(ClaudeEvent, Tip)
    case action(CodeAction)
  }

  static let folder = Store.folder.appendingPathComponent("events", isDirectory: true)
  static let waitingFolder = Store.folder.appendingPathComponent("waiting", isDirectory: true)
  static let aliveFile = Store.folder.appendingPathComponent("alive")
  static let sessionsFile = Store.folder.appendingPathComponent("sessions.json")
  static let longTask: Double = 20
  static let staleAfter: Double = 60
  static let forgetAfter: Double = 12 * 3600
  static let maxWaiting = 100
  static let callFor: Double = 120

  private(set) var sessions: [String: ClaudeSession] = [:]
  private var started: [String: Double] = [:]
  private var lastAsk: [String: Double] = [:]
  private let memory = TipMemory()

  // MARK: In the hook process

  static func runHook(_ input: Data) {
    guard let json = try? JSONSerialization.jsonObject(with: input) as? [String: Any],
      let name = json["hook_event_name"] as? String,
      let session = json["session_id"] as? String, UUID(uuidString: session) != nil
    else { return }
    let marker = waitingFolder.appendingPathComponent(session)
    try? FileManager.default.removeItem(at: marker)
    if name == "PermissionRequest" {
      FileManager.default.createFile(atPath: marker.path, contents: nil)
    }

    let environment = ProcessInfo.processInfo.environment
    let path = environment["CLAUDE_PROJECT_DIR"] ?? json["cwd"] as? String ?? ""
    var event = ClaudeEvent(
      event: name, project: (path as NSString).lastPathComponent, session: session,
      time: Date().timeIntervalSince1970, folder: path, app: environment["__CFBundleIdentifier"],
      isEditorChat: environment["CLAUDE_CODE_ENTRYPOINT"] == "claude-vscode",
      transcript: json["transcript_path"] as? String)
    event.codeAction = codeAction(for: name, json: json)
    if name == "Notification", json["notification_type"] as? String == "idle_prompt" {
      event = event.renamed("Idle")
    }
    if name == "Stop" {
      event.summary = Notifications.summary(of: json["last_assistant_message"] as? String ?? "")
    }
    if name == "PermissionRequest" {
      let request = Permissions.assess(
        tool: json["tool_name"] as? String ?? "", input: json["tool_input"] as? [String: Any] ?? [:],
        project: path)
      event.request = request
      if request.canAllow && event.isEditorChat == true && isPetListening() {
        event.answerID = UUID().uuidString
        event.hookProcess = getpid()
      }
    }
    guard record(event), let id = event.answerID else { return }
    if let output = PermissionAnswer.wait(for: id)?.hookOutput { print(output) }
  }

  private static func record(_ event: ClaudeEvent) -> Bool {
    guard let waiting = try? FileManager.default.contentsOfDirectory(atPath: folder.path),
      waiting.count < maxWaiting
    else { return false }
    let file = folder.appendingPathComponent("\(event.time)-\(getpid()).json")
    return (try? JSONEncoder().encode(event).write(to: file, options: .atomic)) != nil
  }

  /// Turns raw hook data into a small, non-sensitive animation category. Command text and tool input
  /// are inspected in the short-lived hook process and are never written to the event file.
  static func codeAction(for event: String, json: [String: Any]) -> CodeAction? {
    let tool = (json["tool_name"] as? String ?? "").lowercased()
    if tool == "exitplanmode" {
      switch event {
      case "PreToolUse", "PermissionRequest": return .planReady
      case "PostToolUse": return .planApproved
      case "PostToolUseFailure": return .planning
      default: return nil
      }
    }
    if json["permission_mode"] as? String == "plan" {
      switch event {
      case "UserPromptSubmit", "PreToolUse": return .planning
      case "PostToolUse", "PostToolUseFailure": return nil
      default: break
      }
    }
    switch event {
    case "UserPromptSubmit": return .promptStarted
    case "PermissionRequest": return .permission
    case "Notification":
      let kind = json["notification_type"] as? String ?? ""
      return kind == "idle_prompt" ? nil : .permission
    case "Stop": return .done
    default: break
    }

    let input = json["tool_input"] as? [String: Any] ?? [:]
    let command = (input["command"] as? String ?? input["cmd"] as? String ?? "").lowercased()
    let failure = event == "PostToolUseFailure"
    let before = event == "PreToolUse"
    let after = event == "PostToolUse"
    guard failure || before || after else { return nil }

    if tool.contains("read") { return before ? .read : nil }
    if ["grep", "glob", "search", "webfetch", "web_fetch"].contains(where: tool.contains) {
      return before ? .search : nil
    }
    if ["edit", "write", "notebook"].contains(where: tool.contains) {
      return before ? .code : failure ? .failed : nil
    }
    guard tool.contains("bash") || tool.contains("shell") || tool.contains("terminal") else {
      return failure ? .failed : nil
    }

    let words = command.split { !$0.isLetter && !$0.isNumber }.map(String.init)
    let has = { (names: Set<String>) in !names.isDisjoint(with: words) }
    let isTest = has(["test", "tests", "pytest", "rspec", "jest", "vitest", "xctest"])
    let isBuild = has(["build", "compile", "swiftc", "xcodebuild", "make", "cmake"])
    let isDeploy = has(["deploy", "release", "publish", "vercel", "netlify"])
    let isGit = has(["git", "gh"])
    let isMerge = isGit && has(["merge", "rebase", "pull", "cherry", "revert", "stash", "am"])
    if !before && isMerge && reportsConflict(json) { return .conflict }

    if failure {
      if isTest { return .testFailed }
      if isBuild { return .buildFailed }
      return .failed
    }
    if isTest { return before ? .testStarted : after ? .testPassed : nil }
    if isBuild { return before ? .buildStarted : after ? .buildFinished : nil }
    if isDeploy { return before ? .deployStarted : after ? .deployFinished : nil }
    if isGit { return before ? .git : nil }
    return before ? .code : nil
  }

  /// Git itself says so in its output. The word in a command means nothing: it can be a search.
  private static func reportsConflict(_ json: [String: Any]) -> Bool {
    let response = json["tool_response"] as? [String: Any] ?? [:]
    let parts = [json["error"], json["tool_response"], response["stdout"], response["stderr"]]
    return parts.compactMap { $0 as? String }.contains { text in
      text.split(whereSeparator: \.isNewline).contains {
        $0.hasPrefix("CONFLICT (") || $0.hasPrefix("Automatic merge failed")
      }
    }
  }

  private static func isPetListening() -> Bool {
    guard let text = try? String(contentsOf: aliveFile, encoding: .utf8), let id = Int32(text)
    else { return false }
    return kill(id, 0) == 0
  }

  // MARK: In the pet

  func prepare() {
    for folder in [ClaudeEvents.folder, ClaudeEvents.waitingFolder, PermissionAnswer.folder] {
      try? FileManager.default.createDirectory(
        at: folder, withIntermediateDirectories: true,
        attributes: [.posixPermissions: 0o700])
    }
    if let data = try? Data(contentsOf: ClaudeEvents.sessionsFile),
      let saved = try? JSONDecoder().decode([String: ClaudeSession].self, from: data)
    {
      sessions = saved
    }
  }

  func setListening(_ on: Bool) {
    if on {
      try? Data(String(getpid()).utf8).write(to: ClaudeEvents.aliveFile, options: .atomic)
    } else {
      try? FileManager.default.removeItem(at: ClaudeEvents.aliveFile)
    }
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
    guard !events.isEmpty else { return [] }
    let news = events.sorted { $0.time < $1.time }.flatMap { event -> [News] in
      let before = memory.lastSeen(event.session)
      track(event)
      let result = digest(event, lastSeen: before)
      if folder == ClaudeEvents.folder && event.event != "SessionEnd" {
        memory.touch(event.session, at: event.time)
      }
      return result
    }
    if folder == ClaudeEvents.folder {
      try? JSONEncoder().encode(sessions).write(to: ClaudeEvents.sessionsFile, options: .atomic)
    }
    return news
  }

  var list: [ClaudeSession] {
    let now = Date().timeIntervalSince1970
    let order: [ClaudeSession.State] = [.waiting, .working, .done]
    return sessions.values.filter { now - $0.last.time < ClaudeEvents.forgetAfter }.sorted {
      let left = order.firstIndex(of: $0.state)!
      let right = order.firstIndex(of: $1.state)!
      return left == right ? $0.last.time > $1.last.time : left < right
    }
  }

  /// Whether a chat has been waiting for the user, but not for so long that it was seen already.
  func isWaiting(now: Double = Date().timeIntervalSince1970) -> Bool {
    sessions.values.contains {
      $0.state == .waiting && now - $0.last.time < ClaudeEvents.callFor
    }
  }

  private func track(_ event: ClaudeEvent) {
    var last = event
    last.request = nil
    last.answerID = nil
    last.hookProcess = nil
    last.summary = nil
    let state: ClaudeSession.State
    switch event.event {
    case "SessionEnd":
      sessions[event.session] = nil
      return
    case "UserPromptSubmit", "PreToolUse", "PostToolUse", "PostToolUseFailure": state = .working
    case "PermissionRequest", "Notification": state = .waiting
    default: state = .done
    }
    sessions[event.session] = ClaudeSession(state: state, last: last)
    let now = Date().timeIntervalSince1970
    sessions = sessions.filter { now - $0.value.last.time < ClaudeEvents.forgetAfter }
  }

  private func digest(_ event: ClaudeEvent, lastSeen: Double?) -> [News] {
    let isFresh = Date().timeIntervalSince1970 - event.time < ClaudeEvents.staleAfter
    let action = isFresh ? event.codeAction.map { [News.action($0)] } ?? [] : []
    switch event.event {
    case "UserPromptSubmit":
      started[event.session] = event.time
      guard isFresh, let lastSeen, let path = event.transcript else { return action }
      let days = Int((event.time - lastSeen) / 86400)
      guard days >= Tip.staleAfterDays,
        let percent = Transcript.contextPercent(path), percent >= Tip.staleMinimumPercent
      else { return action }
      return action + [.tip(event, .staleChat(days: days))]
    case "Stop":
      let start = started.removeValue(forKey: event.session) ?? event.time
      guard isFresh else { return [] }
      var result: [News] = [.finished(event, isLong: event.time - start >= ClaudeEvents.longTask)]
      if let path = event.transcript, let percent = Transcript.contextPercent(path),
        let tip = memory.contextTip(event.session, percent: percent)
      {
        result.append(.tip(event, tip))
      }
      return action + result
    case "PermissionRequest", "Notification":
      defer { lastAsk[event.session] = event.time }
      let isRepeat =
        event.event == "Notification" && event.time - (lastAsk[event.session] ?? 0) < 15
      return action + (isFresh && !isRepeat ? [.needsYou(event)] : [])
    default: return action
    }
  }
}

extension ClaudeEvent {
  fileprivate func renamed(_ name: String) -> ClaudeEvent {
    ClaudeEvent(
      event: name, project: project, session: session, time: time, folder: folder, app: app,
      isEditorChat: isEditorChat, transcript: transcript, codeAction: codeAction)
  }
}
