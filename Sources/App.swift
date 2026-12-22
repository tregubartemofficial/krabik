import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  static let callConfirmSeconds = 6
  static let workApps = [
    "com.microsoft.VSCode", "com.apple.Terminal", "com.googlecode.iterm2",
    "com.mitchellh.ghostty", "dev.warp.Warp-Stable",
  ]

  let backups: Backups
  let store: Store
  let health: Health
  let pomodoro = Pomodoro()
  let events = ClaudeEvents()
  let gitHub = GitHub()
  let limits = Limits()
  let account = ClaudeAccount()
  let updates = Updates()
  let notifications = Notifications()
  let meetings = Meetings()
  let pet = Pet(progress: Progress(store: Settings.defaults))
  lazy var chat = Chat(pet: pet, store: store, health: health)
  var clock: FrameClock?
  var statusItem: NSStatusItem?
  lazy var statusStrip = StatusStrip(pet: pet)
  var hotKey: HotKey?
  var clipboardKey: HotKey?
  var healthForm: HealthForm?
  var tour: Tour?
  var settingsWindow: SettingsWindow?
  var hookProblem: String?
  var isFirstStart = false
  var hiddenUntil: Date?
  var callSeconds = 0
  var videos = VideoWatcher()
  var isInVideo = false
  var headphones = Headphones()
  var ticks = 0

  var isInCall: Bool { Settings.hideInCalls && callSeconds >= AppDelegate.callConfirmSeconds }
  var isHidden: Bool { hiddenUntil.map { $0 > Date() } ?? false }
  var isQuiet: Bool { isInCall || isInVideo || isHidden }

  override init() {
    let backups = Backups()
    self.backups = backups
    store = Store(file: Store.folder.appendingPathComponent("state.json")) {
      backups.newest()?.memory
    }
    health = Health(file: Store.folder.appendingPathComponent("health.json")) {
      backups.newest()?.health
    }
    super.init()
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    Settings.muteOffAtFirst()
    events.prepare()
    isFirstStart = !Settings.didTour
    notifications.start()
    if Settings.macNotifications && !isFirstStart { notifications.ask(isQuiet: true) }
    chat.isQuiet = { [weak self] in self?.isQuiet ?? false }
    chat.isHidden = { [weak self] in self?.isHidden ?? false }
    chat.limits = { [limits] in limits.summary }
    chat.startPomodoro = { [weak self] in self?.startPomodoro() }
    chat.stopPomodoro = { [weak self] in self?.pomodoro.stop() }
    pet.roaming.read = Desk.windows
    pet.roaming.frame = Desk.frame
    pet.onOpen = { [chat] in chat.open() }
    pet.onDrop = { [weak self] in self?.take($0) ?? false }
    pet.onRunStart = { [chat] in chat.closeBrief() }
    pet.onRunOver = { [weak self] result in
      guard let self, !self.isQuiet, !self.chat.isOpen, !self.chat.isBusy else { return }
      let again = Chat.Choice(title: "Again") { [pet] in
        if pet.cactus == nil { pet.startCactusRun() } else { pet.pressCactusRun() }
      }
      self.chat.ask(
        Chat.News(text: result.text, isPlain: true, isBrief: true, choices: [again, .dismiss]))
    }
    pet.window.orderFrontRegardless()

    let anyInput = CGEventType(rawValue: ~0)!
    pet.isOnScreen = { [pet] in pet.window.occlusionState.contains(.visible) }
    let clock = FrameClock(
      onStep: { [weak self] in
        guard let self else { return false }
        self.pet.isSmooth = FrameMode.isInBetweenAllowed && self.pet.isOnScreen()
        self.pet.tick(
          cursor: NSEvent.mouseLocation,
          idleSeconds: CGEventSource.secondsSinceLastEventType(
            .combinedSessionState, eventType: anyInput))
        self.chat.tick()
        self.statusStrip.place(
          isAllowed: !self.chat.isOpen, onHover: Settings.chatStatus == .hover)
        self.ticks += 1
        if self.ticks % 30 == 0 { self.everySecond() }
        return self.pet.isSmooth && (Settings.frameMode == .smooth || self.pet.needsInBetween)
      },
      onInBetween: { [weak self] in self?.pet.present(1) })
    clock.start()
    self.clock = clock
    registerShortcuts()
    updateListening()

    let menu = NSMenu()
    menu.delegate = self
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.menu = menu
    statusItem = item
    updateStatus()
    backups.saveDaily(store, health)
    reportDamage()
    Tool.adoptShellPath()
    updates.onFound = { [weak self] in self?.announceUpdate($0) }
    updates.start()
    if !Settings.didTour { showTour() }
  }

  private func announceUpdate(_ version: String) {
    let update = Chat.Choice(title: "Update") { [updates] in updates.check() }
    chat.announce(
      Chat.News(
        text: "I learned new tricks! Version \(version) is ready.", mood: .proud, isSticky: true,
        choices: [update, Chat.Choice(title: "Later", isPrimary: false)]))
  }

  private func reportDamage() {
    guard store.wasDamaged || health.wasDamaged else { return }
    let isRestored =
      (!store.wasDamaged || !store.state.isEmpty) && (!health.wasDamaged || !health.state.isEmpty)
    let name = store.wasDamaged ? "memory" : "health data"
    let end =
      isRestored
      ? "I restored it from the last backup." : "I had no backup of it, so I started over."
    chat.announce(
      Chat.News(
        text: "The file with my \(name) was damaged. \(end) The old file is still in "
          + "~/Library/Application Support/Krabik.",
        mood: .confused, isSticky: true, isPlain: true))
  }

  func applicationWillTerminate(_ notification: Notification) { events.setListening(false) }

  func registerShortcuts() {
    hotKey = nil
    clipboardKey = nil
    hotKey = HotKey(Settings.shortcut, number: 1) { [weak self] in self?.chat.toggle() }
    clipboardKey = HotKey(Settings.clipboardShortcut, number: 2) { [weak self] in
      self?.offerClipboard()
    }
  }

  func updateListening() {
    events.setListening(Settings.watchClaude && Settings.answerInBubble)
  }

  func offerClipboard() {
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
    isInVideo =
      Settings.hideInVideos && (pet.screen.map { videos.isWatching(on: $0) } ?? false)
    if headphones.isJustConnected(Headphones.areConnected()) && !isQuiet { pet.joinListening() }
    if let until = hiddenUntil, until <= Date() { hiddenUntil = nil }

    let visible = !isQuiet || chat.isOpen
    if visible != pet.window.isVisible {
      if !visible { pet.endCactusRun() }
      let windows = [
        pet.window, pet.toy?.window, pet.snowball?.window, pet.paperPlane?.toy.window,
      ]
      for window in windows.compactMap({ $0 }) {
        if visible { window.orderFrontRegardless() } else { window.orderOut(nil) }
      }
    }

    for window in NSApp.windows { window.rejoinDesktops() }

    for reminder in store.takeDue(now: Date()) {
      chat.announce(Chat.News(text: "Reminder: \(reminder.text)", isSticky: true))
    }
    checkMeetings(seconds)
    switch pomodoro.advance() {
    case .rest: chat.announce(Chat.News(text: "25 minutes done! Take a 5 minute break."))
    case .focus: 
      chat.announce(Chat.News(text: "Break is over. Back to focus for 25 minutes!"))
    case nil: break
    }
    if seconds % 10 == 0 { checkHealth() }
    if seconds % 30 == 0 { notifications.refresh() }
    if seconds % 600 == 0 { backups.saveDaily(store, health) }
    for news in events.poll() where Settings.watchClaude { react(to: news) }
    if seconds % 5 == 0 { events.dropInterrupted() }
    statusStrip.show(Settings.watchClaude ? Settings.chatStatus.pick(events.list) : [])
    pet.roaming.isClaudeWaiting = Settings.watchClaude && events.isWaiting()
    if seconds % Limits.interval == 8 { checkLimits() }
    if Settings.watchGitHub && seconds % GitHub.interval == 5 { checkGitHub() }
    updateStatus()
  }

  func checkGitHub() {
    gitHub.poll(Settings.repositories) { [weak self] alerts in
      alerts.forEach { self?.react(to: $0) }
    }
  }

  func checkLimits() {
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

  func offerExercise(_ text: String) {
    let done = Chat.Choice(title: "Done!") { [weak self] in
      self?.health.finishBreak()
      self?.pet.loveTicks = 60
    }
    chat.announce(
      Chat.News(
        text: text, mood: .exercising, isSticky: true,
        choices: [done, Chat.Choice(title: "Skip", isPrimary: false)]))
  }

  func drink(_ amount: Int) {
    pet.loveTicks = 60
    guard health.drink(amount), let goal = health.profile?.goal else { return }
    let days = health.streak()
    let streak = days > 1 ? " That's \(days) days in a row!" : ""
    chat.announce(
      Chat.News(text: "You reached \(goal) ml of water today!\(streak)", mood: .proud))
  }

  func showHealthForm() {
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
      if !chat.isOpen && pet.activity == nil && !pet.isStill { pet.jump() }
    case .tip(let event, let tip): showTip(event, tip)
    case .finished(_, isLong: false): break
    case .finished(let event, _):
      let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
      if AppDelegate.workApps.contains(front) {
        if !isQuiet && !chat.isOpen && pet.activity == nil && !pet.isStill { pet.jump() }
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
    pet.roaming.isCalledOff = false
    let intro = "Claude Code is waiting for you in \(event.project)."
    guard let request = event.request else {
      return chat.announce(Chat.News(text: intro, choices: answers(goChoices(event))))
    }
    let text = "\(intro)\n\n\(request.detail)"
    guard let id = event.answerID, request.canAllow else {
      return chat.announce(Chat.News(text: text, isPlain: true, choices: answers(goChoices(event))))
    }
    let choices = [
      Chat.Choice(title: "Allow") { PermissionAnswer.allow.send(to: id) },
      Chat.Choice(title: "Deny", isPrimary: false) { PermissionAnswer.deny.send(to: id) },
      Chat.Choice(title: event.isEditorChat == true ? "Chat" : "Window", isPrimary: false) {
        PermissionAnswer.skip.send(to: id)
        ClaudeWindow.show(event)
      },
    ]
    chat.announce(
      Chat.News(
        text: text, isSticky: true, isPlain: true, isGuarded: true, choices: answers(choices),
        isStale: { [events] in !event.isHookWaiting || events.isAnswered(event) }))
  }

  /// After any answer the pet stops calling and comes out from behind the window.
  private func answers(_ choices: [Chat.Choice]) -> [Chat.Choice] {
    choices.map { choice in
      var choice = choice
      let run = choice.run
      choice.run = { [pet] in
        pet.callOff()
        run()
      }
      return choice
    }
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

  func updateStatus() {
    var title = isQuiet ? "💤" : "🐾"
    if Settings.showLimit, let session = limits.session { title += " \(session.percent)%" }
    if let phase = pomodoro.phase {
      title += " \(phase == .focus ? "🍅" : "☕️")\(pomodoro.minutesLeft())m"
    }
    guard statusItem?.button?.title != title else { return }
    statusItem?.button?.title = title
    statusItem?.button?.setAccessibilityLabel(statusWords)
  }

  /// The same as the title of the menu, for VoiceOver.
  private var statusWords: String {
    var words = [isQuiet ? "Krabik, hidden" : "Krabik"]
    if Settings.showLimit, let session = limits.session {
      words.append("\(session.percent)% of the Claude session limit used")
    }
    if let phase = pomodoro.phase {
      words.append("\(phase == .focus ? "focus" : "break"), \(pomodoro.minutesLeft()) minutes left")
    }
    return words.joined(separator: ", ")
  }

  func startPomodoro() {
    pomodoro.start()
    updateStatus()
  }

  func hide(until date: Date) {
    chat.close()
    hiddenUntil = date
  }
}
