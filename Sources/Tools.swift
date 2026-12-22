import Cocoa
import UserNotifications

@main
enum Main {
  @MainActor static let delegate = AppDelegate()

  @MainActor static func main() {
    let arguments = Array(CommandLine.arguments.dropFirst())
    if arguments.first == "--hook" {
      ClaudeEvents.runHook(FileHandle.standardInput.readDataToEndOfFile())
      return
    }
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    if let command = arguments.first, command.hasPrefix("--") {
      runTool(command, arguments.count > 1 ? arguments[1] : "")
      return
    }
    Legacy.takeOver()
    app.delegate = delegate
    app.run()
  }

  @MainActor private static func runTool(_ command: String, _ value: String) {
    switch command {
    case "--preview": writePreview(to: value)
    case "--preview-moments": writeMomentPreview(to: value)
    case "--preview-activities": writeActivityPreview(to: value)
    case "--catalog": writeCatalog(to: value)
    case "--preview-scene": writeScenePreview(to: value)
    case "--preview-scarf": writeScarfPreview(to: value)
    case "--preview-change": writeChangePreview(to: value)
    case "--preview-chat": writeChatPreview(to: value)
    case "--preview-windows": writeWindowPreview(to: value)
    case "--preview-toys": writeToyPreview(to: value)
    case "--preview-run": writeRunPreview(to: value)
    case "--preview-status": writeStatusPreview(to: value)
    case "--icon": writeIcon(to: value)
    case "--preview-form": writeFormPreview(to: value)
    case "--preview-reader": writeReaderPreview(to: value)
    case "--preview-tour": writeTourPreview(to: value)
    case "--preview-settings": writeSettingsPreview(to: value)
    case "--check-picture": exit(isPicture(at: value) ? 0 : 1)
    case "--login":
      if ["on", "off"].contains(value) { LoginItem.set(value == "on") }
      print("Start at login: \(LoginItem.isOn ? "on" : "off")")
    case "--hooks":
      guard let action = HookSetup.Action(rawValue: value) else {
        print("Usage: --hooks install|remove")
        exit(2)
      }
      do {
        let backup = try HookSetup.apply(action)
        print("Claude Code hooks: \(action) done", backup.map { "Backup: \($0.path)" } ?? "")
      } catch {
        print("Can't change \(HookSetup.settings.path): \(error)")
        exit(1)
      }
    case "--disk-image": writeDiskImageBackground(to: value)
    case "--calls":
      print("camera: \(CallWatcher.isCameraRunning()), microphone: \(CallWatcher.microphoneApps())")
    case "--ask": ask(value)
    case "--energy": EnergyMeter.run(seconds: Double(value) ?? 20)
    case "--notifications":
      UNUserNotificationCenter.current().getNotificationSettings { settings in
        let names = ["not asked yet", "denied", "allowed", "provisional"]
        let status = settings.authorizationStatus.rawValue
        print("Mac notifications:", names.indices.contains(status) ? names[status] : "\(status)")
        exit(0)
      }
      RunLoop.main.run()
    case "--limits":
      let limits = Limits()
      limits.poll { warnings in
        print((limits.all.map(\.line) + warnings + [limits.problem ?? "ok"]).joined(separator: "\n"))
        exit(0)
      }
      RunLoop.main.run()
    case "--context":
      let percent = Transcript.contextPercent(value)
      print("context:", percent.map { "\($0)%" } ?? "unknown")
      let text = Transcript.conversation(value, title: "Test")
      print("conversation:", text?.count ?? 0, "characters")
      guard ProcessInfo.processInfo.environment["SUMMARY"] != nil, let text else { exit(0) }
      Brain().handoff(text) { result in
        switch result {
        case .success(let reply): print(reply.text)
        case .failure(let error): print(error.message)
        }
        exit(0)
      }
      RunLoop.main.run()
    case "--transform": transform(value)
    case "--look": look(value)
    case "--github": checkGitHub(value)
    default: print("Unknown option \(command)")
    }
  }

  @MainActor private static func transform(_ text: String) {
    let name = ProcessInfo.processInfo.environment["ACTION"] ?? ""
    Brain().transform(text, ClipboardAction(rawValue: name) ?? .translate) { result in
      switch result {
      case .success(let reply): print(reply.text)
      case .failure(let error): print(error.message)
      }
      exit(0)
    }
    RunLoop.main.run()
  }

  /// The same as dropping a file or a picture on the pet and pressing the button.
  @MainActor private static func look(_ path: String) {
    let board = NSPasteboard(name: NSPasteboard.Name("KrabikLook"))
    board.clearContents()
    board.writeObjects([URL(fileURLWithPath: path) as NSURL])
    let done: (Result<Reply, ChatError>) -> Void = { result in
      switch result {
      case .success(let reply): print(reply.text)
      case .failure(let error): print(error.message)
      }
      exit(0)
    }
    switch Dropped.read(board) {
    case .file(let file):
      guard let report = FileReader.report(file) else { return print("private key inside") }
      Brain().look(report, system: FileReader.system, done: done)
    case .image(let source, _):
      Brain().look(
        "Describe this picture.", image: Picture.jpeg(source), system: Picture.system, done: done)
    case .text(let text), .problem(let text): return print(text)
    }
    RunLoop.main.run()
  }

  @MainActor private static func checkGitHub(_ repository: String) {
    let gitHub = GitHub()
    gitHub.poll([repository]) { _ in
      for run in gitHub.latest[repository] ?? [] { print(run.line, run.conclusion ?? run.status) }
      for pull in gitHub.pulls {
        print("\(pull.repository.name) #\(pull.number): \(pull.status.words)")
      }
      print("reviews:", gitHub.reviews.count, "problem:", gitHub.problem ?? "none")
      exit(0)
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
      print(gitHub.problem ?? "timed out")
      exit(1)
    }
    RunLoop.main.run()
  }

  @MainActor private static func ask(_ message: String) {
    let store = Store(file: ProcessInfo.processInfo.environment["STATE"].map(URL.init(fileURLWithPath:)))
    let health = Health(file: nil)
    if ProcessInfo.processInfo.environment["HEALTH"] != nil { health.setProfile(HealthProfile()) }
    let context = Context(
      actions: Pet(progress: Progress(store: nil)).actionNames, facts: store.facts,
      reminders: store.reminders, notes: Notes.list(), health: health.chatSummary)
    Brain().ask(message, context: context, progress: { print($0) }, partial: { text, _ in print("| \(text)") }) {
      result in
      switch result {
      case .success(let reply):
        print("mood: \(reply.mood), action: \(reply.action ?? "none")\n\(reply.text)")
        if let note = reply.note { print("note: \(Notes.safeName(note.name)).md\n\(note.body)") }
        print("changes:", reply.apply(to: store, health: health))
        print("facts: \(store.facts)\nreminders: \(store.reminders)")
      case .failure(let error): print(error.message)
      }
      exit(0)
    }
    RunLoop.main.run()
  }
}
