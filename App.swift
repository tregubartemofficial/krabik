import Cocoa
import ServiceManagement

final class ActionItem: NSMenuItem {
  private let handler: () -> Void

  init(_ title: String, checked: Bool = false, handler: @escaping () -> Void) {
    self.handler = handler
    super.init(title: title, action: #selector(run), keyEquivalent: "")
    target = self
    state = checked ? .on : .off
  }

  required init(coder: NSCoder) { fatalError("not used") }

  @objc private func run() { handler() }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  static let callConfirmSeconds = 6
  static let workApps = [
    "com.microsoft.VSCode", "com.apple.Terminal", "com.googlecode.iterm2",
    "com.mitchellh.ghostty", "dev.warp.Warp-Stable",
  ]

  let store = Store(file: Store.folder.appendingPathComponent("state.json"))
  let pomodoro = Pomodoro()
  let events = ClaudeEvents()
  let pet = Pet(progress: Progress(store: Settings.defaults))
  lazy var chat = Chat(pet: pet, store: store)
  var timer: Timer?
  var statusItem: NSStatusItem?
  var hotKey: HotKey?
  var hiddenUntil: Date?
  var callSeconds = 0
  var ticks = 0

  var isInCall: Bool { Settings.hideInCalls && callSeconds >= AppDelegate.callConfirmSeconds }
  var isQuiet: Bool { isInCall || hiddenUntil.map { $0 > Date() } ?? false }

  func applicationDidFinishLaunching(_ notification: Notification) {
    events.prepare()
    chat.isQuiet = { [weak self] in self?.isQuiet ?? false }
    chat.startPomodoro = { [weak self] in self?.startPomodoro() }
    chat.stopPomodoro = { [weak self] in self?.pomodoro.stop() }
    pet.window.orderFrontRegardless()

    let anyInput = CGEventType(rawValue: ~0)!
    let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
      guard let self else { return }
      self.pet.tick(
        cursor: NSEvent.mouseLocation,
        idleSeconds: CGEventSource.secondsSinceLastEventType(
          .combinedSessionState, eventType: anyInput))
      self.chat.tick()
      self.ticks += 1
      if self.ticks % 30 == 0 { self.everySecond() }
    }
    RunLoop.main.add(timer, forMode: .common)
    self.timer = timer
    registerShortcut()

    let menu = NSMenu()
    menu.delegate = self
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.menu = menu
    statusItem = item
    updateStatus()
  }

  private func registerShortcut() {
    hotKey = nil
    hotKey = HotKey(Settings.shortcut) { [weak self] in self?.chat.toggle() }
  }

  // MARK: Every second

  private func everySecond() {
    let seconds = ticks / 30
    if seconds % 2 == 0 {
      let calling = Settings.hideInCalls && CallWatcher.isInCall()
      callSeconds = calling ? callSeconds + 2 : 0
    }
    if let until = hiddenUntil, until <= Date() { hiddenUntil = nil }

    let visible = !isQuiet || chat.isOpen
    if visible != pet.window.isVisible {
      if visible { pet.window.orderFrontRegardless() } else { pet.window.orderOut(nil) }
    }

    for reminder in store.takeDue(now: Date()) {
      chat.announce("Reminder: \(reminder.text)", mood: .reminding, sticky: true)
    }
    switch pomodoro.advance() {
    case .rest: chat.announce("25 minutes done! Take a 5 minute break.", mood: .reminding)
    case .focus: chat.announce("Break is over. Back to focus for 25 minutes!", mood: .reminding)
    case nil: break
    }
    for news in events.poll() where Settings.watchClaude { react(to: news) }
    updateStatus()
  }

  private func react(to news: ClaudeEvents.News) {
    switch news {
    case .needsYou(let event):
      chat.announce(
        "Claude Code is waiting for you in \(event.project).", mood: .reminding,
        action: goAction(event))
    case .finished(let event):
      let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
      if AppDelegate.workApps.contains(front) {
        if !isQuiet && !chat.isOpen && pet.activity == nil { pet.jump() }
      } else {
        chat.announce(
          "Claude Code finished in \(event.project)!", mood: .happy, action: goAction(event))
      }
    }
  }

  private func goAction(_ event: ClaudeEvent) -> Chat.Choice? {
    guard event.app != nil else { return nil }
    let title = ClaudeWindow.chatLink(event) == nil ? "Go to window" : "Go to chat"
    return Chat.Choice(title: title) { ClaudeWindow.show(event) }
  }

  private func updateStatus() {
    var title = isQuiet ? "💤" : "🐾"
    if let phase = pomodoro.phase {
      title += " \(phase == .focus ? "🍅" : "☕️")\(pomodoro.minutesLeft())m"
    }
    if statusItem?.button?.title != title { statusItem?.button?.title = title }
  }

  private func startPomodoro() {
    pomodoro.start()
    updateStatus()
  }

  private func hide(until date: Date) {
    chat.close()
    hiddenUntil = date
  }

  // MARK: Menu

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    let label = Settings.shortcut.label
    menu.addItem(
      ActionItem(hotKey == nil ? "Chat (\(label) is taken)" : "Chat  \(label)") { [chat] in
        if !chat.isOpen { chat.toggle() }
      })
    if chat.isBusy { menu.addItem(ActionItem("Stop thinking") { [chat] in chat.stop() }) }
    menu.addItem(submenu("Do something", activityItems()))
    menu.addItem(.separator())

    if let phase = pomodoro.phase {
      let name = phase == .focus ? "focus" : "break"
      menu.addItem(
        ActionItem("Stop pomodoro (\(name), \(pomodoro.minutesLeft()) min left)") {
          [pomodoro] in pomodoro.stop()
        })
    } else {
      menu.addItem(ActionItem("Start pomodoro 25/5") { [weak self] in self?.startPomodoro() })
    }
    menu.addItem(submenu("Reminders (\(store.reminders.count))", reminderItems()))
    menu.addItem(submenu("Memory (\(store.facts.count))", memoryItems()))
    menu.addItem(ActionItem("Open notes folder") { Notes.openFolder() })
    menu.addItem(ActionItem("Forget conversation") { [chat] in chat.forget() })
    menu.addItem(.separator())

    if hiddenUntil != nil {
      menu.addItem(ActionItem("Show the pet") { [weak self] in self?.hiddenUntil = nil })
    } else {
      menu.addItem(
        submenu(
          "Do not disturb",
          [
            ActionItem("For 1 hour") { [weak self] in
              self?.hide(until: Date().addingTimeInterval(3600))
            },
            ActionItem("Until I turn it off") { [weak self] in self?.hide(until: .distantFuture) },
          ]))
    }
    menu.addItem(submenu("Settings", settingsItems()))
    menu.addItem(.separator())
    menu.addItem(ActionItem("Quit Claude Pet") { NSApp.terminate(nil) })
  }

  private func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
    let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
    let menu = NSMenu()
    items.forEach(menu.addItem)
    parent.submenu = menu
    return parent
  }

  private func caption(_ title: String) -> NSMenuItem {
    NSMenuItem(title: title, action: nil, keyEquivalent: "")
  }

  private func activityItems() -> [NSMenuItem] {
    var items: [NSMenuItem] = Activity.allCases.map { activity in
      if pet.progress.isUnlocked(activity) {
        return ActionItem(activity.rawValue) { [pet] in pet.start(activity) }
      }
      return caption("🔒 \(activity.rawValue) (in \(pet.progress.minutesLeft(activity)) min)")
    }
    if !Activity.allCases.allSatisfy(pet.progress.isUnlocked) {
      items.append(ActionItem("Unlock everything now") { [pet] in pet.progress.unlockAll() })
    }
    items.append(.separator())
    items += Pet.moves.map { move in ActionItem(move) { [pet] in pet.perform(move) } }
    return items
  }

  private func reminderItems() -> [NSMenuItem] {
    guard !store.reminders.isEmpty else { return [caption("Ask in chat: remind me in 20 min...")] }
    return [caption("Click to cancel")]
      + store.reminders.map { reminder in
        let time = reminder.due.formatted(date: .abbreviated, time: .shortened)
        return ActionItem("\(time): \(reminder.text.prefix(50))") { [store] in
          store.removeReminder(reminder.id)
        }
      }
  }

  private func memoryItems() -> [NSMenuItem] {
    guard !store.facts.isEmpty else { return [caption("Nothing yet. Tell me about yourself!")] }
    return [caption("Click to forget")]
      + store.facts.map { fact in
        ActionItem(String(fact.prefix(70))) { [store] in store.forget(fact) }
      }
      + [.separator(), ActionItem("Forget everything") { [store] in store.forgetEverything() }]
  }

  private func settingsItems() -> [NSMenuItem] {
    let sizes = Settings.sizes.map { size in
      ActionItem(size.name, checked: Settings.size == size.pixel) { [pet] in
        Settings.size = size.pixel
        pet.resize()
      }
    }
    let shortcuts = Shortcut.all.map { shortcut in
      ActionItem(shortcut.label, checked: Settings.shortcut.label == shortcut.label) {
        [weak self] in
        Settings.shortcut = shortcut
        self?.registerShortcut()
      }
    }
    let moods = Playfulness.allCases.map { level in
      ActionItem(level.rawValue, checked: Settings.playfulness == level) { [pet] in
        Settings.playfulness = level
        pet.scheduleActivity()
      }
    }
    return [
      submenu("Size", sizes), submenu("Chat shortcut", shortcuts),
      submenu("Playfulness", moods), .separator(),
      ActionItem("React to Claude Code", checked: Settings.watchClaude) {
        Settings.watchClaude.toggle()
      },
      ActionItem("Hide during calls", checked: Settings.hideInCalls) {
        Settings.hideInCalls.toggle()
      },
      ActionItem("Sounds", checked: Settings.sounds) { Settings.sounds.toggle() },
      ActionItem("Start at login", checked: LoginItem.isOn) { LoginItem.set(!LoginItem.isOn) },
    ]
  }
}

enum LoginItem {
  static var isOn: Bool { SMAppService.mainApp.status == .enabled }

  static func set(_ on: Bool) {
    do {
      if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    } catch { NSLog("Claude Pet login item: \(error.localizedDescription)") }
  }
}

// MARK: - Entry point

@main
enum Main {
  @MainActor static let delegate = AppDelegate()

  @MainActor static func main() {
    let arguments = Array(CommandLine.arguments.dropFirst())
    if arguments.first == "--hook" {
      ClaudeEvents.recordFromHook(FileHandle.standardInput.readDataToEndOfFile())
      return
    }
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    if let command = arguments.first, command.hasPrefix("--") {
      runTool(command, arguments.count > 1 ? arguments[1] : "")
      return
    }
    app.delegate = delegate
    app.run()
  }

  @MainActor private static func runTool(_ command: String, _ value: String) {
    switch command {
    case "--preview": writePreview(to: value)
    case "--preview-chat": writeChatPreview(to: value)
    case "--icon": writeIcon(to: value)
    case "--login":
      LoginItem.set(value != "off")
      print("Start at login: \(LoginItem.isOn ? "on" : "off")")
    case "--calls":
      print("camera: \(CallWatcher.isCameraRunning()), microphone: \(CallWatcher.microphoneApps())")
    case "--ask": ask(value)
    default: print("Unknown option \(command)")
    }
  }

  @MainActor private static func ask(_ message: String) {
    let store = Store(file: ProcessInfo.processInfo.environment["STATE"].map(URL.init(fileURLWithPath:)))
    let context = Context(
      actions: Pet(progress: Progress(store: nil)).actionNames, facts: store.facts,
      reminders: store.reminders, notes: Notes.list())
    Brain().ask(message, context: context, progress: { print($0) }) { result in
      switch result {
      case .success(let reply):
        print("mood: \(reply.mood), action: \(reply.action ?? "none")\n\(reply.text)")
        if let note = reply.note { print("note: \(Notes.safeName(note.name)).md\n\(note.body)") }
        print("changes:", reply.apply(to: store))
        print("facts: \(store.facts)\nreminders: \(store.reminders)")
      case .failure(let error): print(error.message)
      }
      exit(0)
    }
    RunLoop.main.run()
  }
}
