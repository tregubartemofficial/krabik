import Cocoa
import ServiceManagement
import UserNotifications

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
  let health = Health(file: Store.folder.appendingPathComponent("health.json"))
  let pomodoro = Pomodoro()
  let events = ClaudeEvents()
  let gitHub = GitHub()
  let limits = Limits()
  let notifications = Notifications()
  let pet = Pet(progress: Progress(store: Settings.defaults))
  lazy var chat = Chat(pet: pet, store: store, health: health)
  var timer: Timer?
  var statusItem: NSStatusItem?
  var hotKey: HotKey?
  var clipboardKey: HotKey?
  var healthForm: HealthForm?
  var hiddenUntil: Date?
  var callSeconds = 0
  var ticks = 0

  var isInCall: Bool { Settings.hideInCalls && callSeconds >= AppDelegate.callConfirmSeconds }
  var isQuiet: Bool { isInCall || hiddenUntil.map { $0 > Date() } ?? false }

  func applicationDidFinishLaunching(_ notification: Notification) {
    events.prepare()
    if Settings.macNotifications { notifications.start() }
    chat.isQuiet = { [weak self] in self?.isQuiet ?? false }
    chat.limits = { [limits] in limits.summary }
    chat.startPomodoro = { [weak self] in self?.startPomodoro() }
    chat.stopPomodoro = { [weak self] in self?.pomodoro.stop() }
    pet.window.orderFrontRegardless()

    let anyInput = CGEventType(rawValue: ~0)!
    pet.isSmooth = true
    var isHalfStep = false
    let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
      guard let self else { return }
      isHalfStep.toggle()
      if !isHalfStep { return self.pet.present(1) }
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
    registerShortcuts()
    updateListening()

    let menu = NSMenu()
    menu.delegate = self
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.menu = menu
    statusItem = item
    updateStatus()
  }

  func applicationWillTerminate(_ notification: Notification) { events.setListening(false) }

  private func registerShortcuts() {
    hotKey = nil
    clipboardKey = nil
    hotKey = HotKey(Settings.shortcut, number: 1) { [weak self] in self?.chat.toggle() }
    clipboardKey = HotKey(Settings.clipboardShortcut, number: 2) { [weak self] in
      self?.offerClipboard()
    }
  }

  private func updateListening() {
    events.setListening(Settings.watchClaude && Settings.answerInBubble)
  }

  private func offerClipboard() {
    switch Clipboard.read() {
    case .problem(let text): chat.ask(Chat.News(text: text, mood: .confused))
    case .text(let text):
      let start = text.count > 160 ? text.prefix(160) + "..." : text[...]
      let choices = ClipboardAction.allCases.map { action in
        Chat.Choice(title: action.rawValue, isPrimary: action == .translate, keepsOpen: true) {
          [chat] in chat.transform(text, action)
        }
      }
      chat.ask(Chat.News(text: String(start), isPlain: true, choices: choices))
    }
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
      chat.announce(Chat.News(text: "Reminder: \(reminder.text)", isSticky: true))
    }
    switch pomodoro.advance() {
    case .rest: chat.announce(Chat.News(text: "25 minutes done! Take a 5 minute break."))
    case .focus: 
      chat.announce(Chat.News(text: "Break is over. Back to focus for 25 minutes!"))
    case nil: break
    }
    if seconds % 10 == 0 { checkHealth() }
    if seconds % 30 == 0 { notifications.refresh() }
    for news in events.poll() where Settings.watchClaude { react(to: news) }
    if seconds % Limits.interval == 8 { checkLimits() }
    if Settings.watchGitHub && seconds % GitHub.interval == 5 {
      gitHub.poll(Settings.repositories) { [weak self] alerts in
        alerts.forEach { self?.react(to: $0) }
      }
    }
    updateStatus()
  }

  private func checkLimits() {
    let before = limits.session?.percent
    limits.poll { [weak self] warnings in
      guard let self else { return }
      let now = self.limits.session?.percent
      self.pet.energy = Limits.energy(now)
      for text in warnings {
        let mood: Mood = self.pet.energy == .empty ? .exhausted : .tired
        self.chat.announce(Chat.News(text: text, mood: mood))
      }
      if Limits.isRecharged(from: before, to: now) {
        self.chat.announce(
          Chat.News(text: "Your Claude session limit is fresh again!", mood: .recharged))
      }
      self.updateStatus()
    }
  }

  private func checkHealth() {
    let idle = CGEventSource.secondsSinceLastEventType(
      .combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
    guard !isQuiet, !chat.isOpen else { return }
    if ticks > 30 * 20 && idle < 60 && health.takeInvitation() {
      let setUp = Chat.Choice(title: "Set up") { [weak self] in self?.showHealthForm() }
      chat.announce(
        Chat.News(
          text: "I can remind you to drink water and move. Tell me a little about yourself?",
          mood: .drinking, isSticky: true,
          choices: [setUp, Chat.Choice(title: "Not now", isPrimary: false)]))
      return
    }
    let exercise = health.breakReminder(
      seconds: 10, idle: idle, isFocused: pomodoro.phase == .focus)
    if let exercise { return offerExercise(exercise) }
    if idle < 120, let text = health.waterReminder(), let glass = health.profile?.glass {
      let drink = Chat.Choice(title: "+\(glass) ml") { [weak self] in self?.drink(glass) }
      chat.announce(
        Chat.News(
          text: text, mood: .drinking,
          choices: [drink, Chat.Choice(title: "Later", isPrimary: false)]))
    }
  }

  private func offerExercise(_ text: String) {
    let done = Chat.Choice(title: "Done!") { [weak self] in
      self?.health.finishBreak()
      self?.pet.loveTicks = 60
    }
    chat.announce(
      Chat.News(
        text: text, mood: .exercising, isSticky: true,
        choices: [done, Chat.Choice(title: "Skip", isPrimary: false)]))
  }

  private func drink(_ amount: Int) {
    pet.loveTicks = 60
    guard health.drink(amount), let goal = health.profile?.goal else { return }
    let days = health.streak()
    let streak = days > 1 ? " That's \(days) days in a row!" : ""
    chat.announce(
      Chat.News(text: "You reached \(goal) ml of water today!\(streak)", mood: .proud))
  }

  private func showHealthForm() {
    healthForm = HealthForm(health.profile ?? HealthProfile()) { [health] in health.setProfile($0) }
    healthForm?.show()
  }

  private func react(to news: ClaudeEvents.News) {
    switch news {
    case .action(let action): pet.react(to: action)
    case .needsYou(let event): askPermission(event)
    case .finished(let event, _) where Settings.macNotifications && notifications.isAllowed:
      guard !isQuiet else { return }
      notifications.send(event)
      if !chat.isOpen && pet.activity == nil { pet.jump() }
    case .tip(let event, let tip): showTip(event, tip)
    case .finished(_, isLong: false): break
    case .finished(let event, _):
      let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
      if AppDelegate.workApps.contains(front) {
        if !isQuiet && !chat.isOpen && pet.activity == nil { pet.jump() }
      } else {
        chat.announce(
          Chat.News(
            text: "Claude Code finished in \(event.project)!", mood: .happy,
            choices: goChoices(event)))
      }
    }
  }

  private func showTip(_ event: ClaudeEvent, _ tip: Tip) {
    guard Settings.chatTips, !isQuiet else { return }
    var choices: [Chat.Choice] = []
    if let path = event.transcript {
      choices.append(
        Chat.Choice(title: "Write a summary", keepsOpen: true) { [chat] in
          let title = ClaudeSession(state: .done, last: event).title
          if let text = Transcript.conversation(path, title: title) {
            chat.summarize(text)
          } else {
            chat.ask(Chat.News(text: "I can't read this chat.", mood: .confused))
          }
        })
    }
    choices.append(contentsOf: goChoices(event))
    chat.announce(
      Chat.News(
        text: tip.text(project: event.project), isPlain: true, choices: choices))
  }

  private func askPermission(_ event: ClaudeEvent) {
    let intro = "Claude Code is waiting for you in \(event.project)."
    guard let request = event.request else {
      return chat.announce(Chat.News(text: intro, choices: goChoices(event)))
    }
    let text = "\(intro)\n\n\(request.detail)"
    guard let id = event.answerID, request.canAllow else {
      return chat.announce(Chat.News(text: text, isPlain: true, choices: goChoices(event)))
    }
    let choices = [
      Chat.Choice(title: "Allow") { PermissionAnswer.allow.send(to: id) },
      Chat.Choice(title: "Deny", isPrimary: false) { PermissionAnswer.deny.send(to: id) },
      Chat.Choice(title: "Chat", isPrimary: false) {
        PermissionAnswer.skip.send(to: id)
        ClaudeWindow.show(event)
      },
    ]
    chat.announce(
      Chat.News(
        text: text, isSticky: true, isPlain: true, isGuarded: true, choices: choices,
        isStale: { !event.isHookWaiting }))
  }

  private func react(to alert: GitHubAlert) {
    let open = alert.link.map { link in
      Chat.Choice(title: "Open") { NSWorkspace.shared.open(link) }
    }
    chat.announce(
      Chat.News(
        text: alert.text, mood: alert.isGood ? .happy : .reminding, isPlain: true,
        choices: [open, .dismiss].compactMap { $0 }))
  }

  private func goChoices(_ event: ClaudeEvent) -> [Chat.Choice] {
    guard event.app != nil else { return [.dismiss] }
    let title = ClaudeWindow.chatLink(event) == nil ? "Go to window" : "Go to chat"
    return [Chat.Choice(title: title) { ClaudeWindow.show(event) }, .dismiss]
  }

  private func updateStatus() {
    var title = isQuiet ? "💤" : "🐾"
    if Settings.showLimit, let session = limits.session { title += " \(session.percent)%" }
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
    let clipboard = Settings.clipboardShortcut.label
    menu.addItem(
      ActionItem(
        clipboardKey == nil ? "Copied text (\(clipboard) is taken)" : "Copied text  \(clipboard)"
      ) { [weak self] in self?.offerClipboard() })
    if chat.isBusy { menu.addItem(ActionItem("Stop thinking") { [chat] in chat.stop() }) }
    menu.addItem(submenu("Do something", activityItems()))
    menu.addItem(.separator())
    let waiting = events.list.filter { $0.state == .waiting }.count
    menu.addItem(
      submenu(
        waiting > 0 ? "Claude Code (\(waiting) waiting)" : "Claude Code", sessionItems()))
    let percents = limits.all.prefix(2).map { "\($0.percent)%" }.joined(separator: ", ")
    menu.addItem(
      submenu(percents.isEmpty ? "Claude limits" : "Claude limits (\(percents))", limitItems()))
    let reviews = gitHub.reviews.count
    menu.addItem(
      submenu(reviews > 0 ? "GitHub (\(reviews) to review)" : "GitHub", gitHubItems()))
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
    let water = health.profile.map { " (💧 \(health.today().water) of \($0.goal) ml)" } ?? ""
    menu.addItem(submenu("Health\(water)", healthItems()))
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

  private func limitItems() -> [NSMenuItem] {
    var items = limits.all.map { caption($0.line) }
    if let problem = limits.problem { items.append(caption(problem)) }
    if items.isEmpty { items.append(caption("Checking...")) }
    return items + [
      .separator(),
      ActionItem("Refresh") { [weak self] in self?.checkLimits() },
      ActionItem("Open usage page") {
        NSWorkspace.shared.open(URL(string: "https://claude.ai/settings/usage")!)
      },
    ]
  }

  private func healthItems() -> [NSMenuItem] {
    let form = ActionItem(health.profile == nil ? "Set up..." : "My data...") { [weak self] in
      self?.showHealthForm()
    }
    guard let profile = health.profile else { return [form] }
    let day = health.today()
    var items: [NSMenuItem] = [
      ActionItem("Drink \(profile.glass) ml") { [weak self] in self?.drink(profile.glass) }
    ]
    if let last = day.drinks.last {
      items.append(ActionItem("Undo last \(last) ml") { [health] in health.undoDrink() })
    }
    items += [
      ActionItem("Exercise now") { [weak self] in
        guard let self else { return }
        self.offerExercise("Let's do \(self.health.exerciseText())!")
      },
      .separator(), caption("Exercise breaks today: \(day.breaks)"),
      caption("Water goal streak: \(health.streak()) days"), .separator(), form,
    ]
    return items
  }

  private func sessionItems() -> [NSMenuItem] {
    let sessions = events.list.prefix(15)
    guard !sessions.isEmpty else { return [caption("Chats appear here after their next message")] }
    let signs: [ClaudeSession.State: String] = [.waiting: "❗", .working: "⏳", .done: "✅"]
    return sessions.map { session in
      ActionItem("\(signs[session.state]!) \(session.last.project): \(session.title)") {
        ClaudeWindow.show(session.last)
      }
    }
  }

  private func gitHubItems() -> [NSMenuItem] {
    func linkItem(_ title: String, _ address: String) -> NSMenuItem {
      guard let url = GitHub.link(address) else { return caption(title) }
      return ActionItem(title) { NSWorkspace.shared.open(url) }
    }
    var items = gitHub.problem.map { [caption($0)] } ?? []
    items += gitHub.reviews.map {
      linkItem("👀 \($0.repository) #\($0.number): \($0.title.prefix(50))", $0.html_url)
    }
    if !gitHub.reviews.isEmpty { items.append(.separator()) }
    for repository in Settings.repositories {
      let name = repository.components(separatedBy: "/").last ?? repository
      for run in gitHub.latest[repository] ?? [] {
        let sign =
          run.status != "completed"
          ? "⏳" : run.isFailure ? "❌" : run.conclusion == "success" ? "✅" : "➖"
        items.append(linkItem("\(sign) \(name): \(run.line)", run.html_url))
      }
    }
    if items.last?.isSeparatorItem == false { items.append(.separator()) }
    let watched = Settings.repositories.map { repository in
      ActionItem(repository, checked: true) {
        Settings.repositories.removeAll { $0 == repository }
      }
    }
    let add = ActionItem("Add from copied link") { [weak self] in self?.addRepository() }
    items.append(submenu("Watched repositories", watched + [.separator(), add]))
    return items
  }

  private func addRepository() {
    guard case .text(let text) = Clipboard.read(), let name = GitHub.repository(from: text) else {
      return chat.ask(Chat.News(text: "Copy a GitHub repository link first.", mood: .confused))
    }
    if !Settings.repositories.contains(name) { Settings.repositories.append(name) }
    chat.ask(Chat.News(text: "Now I watch \(name).", mood: .happy))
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
        self?.registerShortcuts()
      }
    }
    let clipboardShortcuts = Shortcut.clipboard.map { shortcut in
      ActionItem(
        shortcut.label, checked: Settings.clipboardShortcut.label == shortcut.label
      ) { [weak self] in
        Settings.clipboardShortcut = shortcut
        self?.registerShortcuts()
      }
    }
    let soundItems: [NSMenuItem] =
      [ActionItem("Off", checked: !Settings.sounds) { Settings.sounds = false }, .separator()]
      + Settings.soundNames.map { name in
        ActionItem(name, checked: Settings.sounds && Settings.soundName == name) {
          Settings.sounds = true
          Settings.soundName = name
          NSSound(named: name)?.play()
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
      submenu("Copied text shortcut", clipboardShortcuts),
      submenu("Playfulness", moods), .separator(),
      ActionItem("React to Claude Code", checked: Settings.watchClaude) { [weak self] in
        Settings.watchClaude.toggle()
        self?.updateListening()
      },
      ActionItem("Allow and Deny in the bubble", checked: Settings.answerInBubble) { [weak self] in
        Settings.answerInBubble.toggle()
        self?.updateListening()
      },
      ActionItem("Mac notifications", checked: Settings.macNotifications) { [weak self] in
        Settings.macNotifications.toggle()
        if Settings.macNotifications { self?.notifications.start() }
      },
      ActionItem("Session limit in the menu bar", checked: Settings.showLimit) { [weak self] in
        Settings.showLimit.toggle()
        self?.updateStatus()
      },
      ActionItem("Tips about chats", checked: Settings.chatTips) { Settings.chatTips.toggle() },
      ActionItem("Watch GitHub", checked: Settings.watchGitHub) { Settings.watchGitHub.toggle() },
      ActionItem("Hide during calls", checked: Settings.hideInCalls) {
        Settings.hideInCalls.toggle()
      },
      submenu("Sound", soundItems),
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
      ClaudeEvents.runHook(FileHandle.standardInput.readDataToEndOfFile())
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
    case "--preview-moments": writeMomentPreview(to: value)
    case "--preview-activities": writeActivityPreview(to: value)
    case "--preview-change": writeChangePreview(to: value)
    case "--preview-chat": writeChatPreview(to: value)
    case "--icon": writeIcon(to: value)
    case "--preview-form": writeFormPreview(to: value)
    case "--login":
      LoginItem.set(value != "off")
      print("Start at login: \(LoginItem.isOn ? "on" : "off")")
    case "--calls":
      print("camera: \(CallWatcher.isCameraRunning()), microphone: \(CallWatcher.microphoneApps())")
    case "--ask": ask(value)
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

  @MainActor private static func checkGitHub(_ repository: String) {
    let gitHub = GitHub()
    gitHub.poll([repository]) { _ in
      for run in gitHub.latest[repository] ?? [] { print(run.line, run.conclusion ?? run.status) }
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
    Brain().ask(message, context: context, progress: { print($0) }) { result in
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
