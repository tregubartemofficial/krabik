import Cocoa

/// The window of the first start. Its buttons move the real pet and open the real settings.
final class Tour: NSObject, NSWindowDelegate {
  struct Action {
    let title: String
    let run: () -> Void
  }

  struct Page {
    let title: String
    let text: String
    var scene = Scene()
    /// Read again every second, so the page notices what the user has just set up.
    var status: () -> String? = { nil }
    var actions: [Action] = []
  }

  static let width: CGFloat = 400
  private static let artUnit: CGFloat = 3

  let window: ReaderWindow
  private let pages: [Page]
  private var index = 0
  private var timer: Timer?
  private let art = NSImageView()
  private let heading = NSTextField(labelWithString: "")
  private let body = NSTextField(wrappingLabelWithString: "")
  private let status = NSTextField(wrappingLabelWithString: "")
  private let actions = NSStackView()
  private let count = NSTextField(labelWithString: "")
  private let back = NSButton(title: "Back", target: nil, action: nil)
  private let next = NSButton(title: "Next", target: nil, action: nil)

  init(_ pages: [Page]) {
    self.pages = pages
    window = ReaderWindow(
      contentRect: NSRect(x: 0, y: 0, width: Tour.width + 60, height: 430),
      styleMask: [.titled, .closable], backing: .buffered, defer: false)
    super.init()
    window.title = "Welcome to Krabik"
    window.isReleasedWhenClosed = false
    window.delegate = self

    // Only a decoration.
    art.setAccessibilityElement(false)
    heading.font = .systemFont(ofSize: 20, weight: .bold)
    for label in [body, status] {
      label.preferredMaxLayoutWidth = Tour.width
      label.widthAnchor.constraint(equalToConstant: Tour.width).isActive = true
    }
    status.font = .systemFont(ofSize: 12, weight: .medium)
    status.textColor = .secondaryLabelColor
    count.textColor = .secondaryLabelColor
    actions.spacing = 8
    back.target = self
    back.action = #selector(goBack)
    next.target = self
    next.action = #selector(goNext)
    next.keyEquivalent = "\r"

    let top = NSStackView(views: [art, heading, body, status, actions])
    top.orientation = .vertical
    top.alignment = .leading
    top.spacing = 12
    top.setCustomSpacing(4, after: art)
    let content = NSView()
    for view in [top, count, back, next] {
      view.translatesAutoresizingMaskIntoConstraints = false
      content.addSubview(view)
    }
    NSLayoutConstraint.activate([
      art.widthAnchor.constraint(equalToConstant: CGFloat(canvasCols) * Tour.artUnit),
      art.heightAnchor.constraint(equalToConstant: CGFloat(canvasRows) * Tour.artUnit),
      top.topAnchor.constraint(equalTo: content.topAnchor, constant: 12),
      top.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 30),
      top.trailingAnchor.constraint(lessThanOrEqualTo: content.trailingAnchor, constant: -30),
      top.bottomAnchor.constraint(lessThanOrEqualTo: next.topAnchor, constant: -12),
      count.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 30),
      count.centerYAnchor.constraint(equalTo: next.centerYAnchor),
      next.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -30),
      next.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
      back.trailingAnchor.constraint(equalTo: next.leadingAnchor, constant: -8),
      back.centerYAnchor.constraint(equalTo: next.centerYAnchor),
    ])
    window.contentView = content
    turn(to: 0)
  }

  func turn(to page: Int) {
    index = max(0, min(pages.count - 1, page))
    let page = pages[index]
    art.image = Tour.image(of: page.scene)
    heading.stringValue = page.title
    body.stringValue = page.text
    actions.arrangedSubviews.forEach { $0.removeFromSuperview() }
    for (tag, action) in page.actions.enumerated() {
      let button = NSButton(title: action.title, target: self, action: #selector(act(_:)))
      button.tag = tag
      actions.addArrangedSubview(button)
    }
    actions.isHidden = page.actions.isEmpty
    count.stringValue = "\(index + 1) of \(pages.count)"
    back.isHidden = index == 0
    next.title = index == pages.count - 1 ? "Done" : "Next"
    refresh()
  }

  private func refresh() {
    let text = pages[index].status()
    status.isHidden = text == nil
    if status.stringValue != text ?? "" { status.stringValue = text ?? "" }
  }

  func show() {
    turn(to: 0)
    timer?.invalidate()
    let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.refresh() }
    RunLoop.main.add(timer, forMode: .common)
    self.timer = timer
    window.center()
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }

  func windowWillClose(_ notification: Notification) {
    timer?.invalidate()
    timer = nil
  }

  @objc private func act(_ sender: NSButton) {
    guard pages[index].actions.indices.contains(sender.tag) else { return }
    pages[index].actions[sender.tag].run()
    refresh()
  }

  @objc private func goBack() { turn(to: index - 1) }

  @objc private func goNext() {
    if index == pages.count - 1 { window.close() } else { turn(to: index + 1) }
  }

  private static func image(of scene: Scene) -> NSImage {
    let canvas = render(scene)
    let size = NSSize(width: CGFloat(canvasCols) * artUnit, height: CGFloat(canvasRows) * artUnit)
    return NSImage(size: size, flipped: true) { _ in
      paint(canvas, unit: artUnit)
      return true
    }
  }
}

// MARK: - Pages

extension AppDelegate {
  func showTour() {
    Settings.didTour = true
    // The tour has its own page about health, so the bubble does not ask again.
    _ = health.takeInvitation()
    let tour = Tour(tourPages())
    self.tour?.window.close()
    self.tour = tour
    tour.show()
    pet.wave()
  }

  func tourPages() -> [Tour.Page] {
    [
      Tour.Page(
        title: "Hi! I live above your Dock",
        text: "Click me to jump, double-click to dance. Rub me with the cursor and I get happy. "
          + "Drag me and let go: from high up I open a parachute, and a fast throw starts the "
          + "jetpack.\n\nThe 🐾 in the menu bar has everything else.",
        scene: Scene(rightArm: .up, eyes: .happy),
        actions: ["Wave", "Dance", "Jetpack"].map { move in
          Tour.Action(title: move) { [pet] in pet.perform(move) }
        }),
      Tour.Page(
        title: "Talk to me",
        text: "Press \(Settings.shortcut.label) in any app. I can answer, search the web, save "
          + "notes and remind you of things: try “remind me in 20 minutes to call”.\n\n"
          + "Chat runs through Claude Code and counts towards your Claude plan limits. Long answers "
          + "open in their own window.",
        scene: moodScene(.happy, t: 20, speaking: true),
        status: { [account] in
          account.refresh()
          switch ClaudeStatus.current {
          case .ready where account.isSignedIn == false: return "⚠️ One step left: sign in to Claude"
          case .ready: return account.isSignedIn == true ? "✅ Connected" : "Claude Code is installed"
          case .offline: return "⚠️ No internet connection. Chat works again when it is back"
          case .notInstalled: return "Not connected yet. Connect installs Claude Code and signs you in"
          }
        },
        actions: [
          Tour.Action(title: "Connect Claude") { Connect.claude.start() },
          Tour.Action(title: "Open chat") { [chat] in if !chat.isOpen { chat.toggle() } },
        ]),
      Tour.Page(
        title: "I watch Claude Code for you",
        text: "I tell you when a task is finished or when Claude waits for you, and I act out what "
          + "it does: reading, testing, planning. Some simple requests you can allow right from my "
          + "bubble.\n\nConnect adds hooks to ~/.claude/settings.json and keeps a backup of that "
          + "file. What they report stays on this Mac.",
        scene: activityScene(.laptop, t: 120, dir: 1, seed: 1),
        status: { [weak self] in
          if let problem = self?.hookProblem { return "⚠️ \(problem)" }
          switch HookSetup.status() {
          case .connected where !Settings.watchClaude: return "Connected, but turned off in Settings"
          case .connected: return "✅ Connected. Chats that are already open may need a restart"
          case .incomplete: return "⚠️ Some hooks are missing. Connect again to fix it"
          case .missing: return "Not connected yet"
          case .unreadable: return "⚠️ I can't read ~/.claude/settings.json"
          }
        },
        actions: [Tour.Action(title: "Connect") { [weak self] in self?.connectHooks() }]),
      Tour.Page(
        title: "I keep an eye on GitHub",
        text: "I tell you when CI breaks or is green again, and when someone asks for your review. "
          + "You sign in in the browser, through GitHub's own tool, gh. I never see your password.\n\n"
          + "Connect first, then choose the repositories to watch.",
        scene: momentScene(
          .testsPass, MomentCtx(t: 40, dir: 1, aim: 1, aimUp: false, hit: nil)),
        status: { [weak self] in
          guard let self else { return nil }
          if Settings.watchGitHub, self.gitHub.login == nil, GitHub.tool != nil { self.checkGitHub() }
          return self.gitHub.status
        },
        actions: [
          Tour.Action(title: "Connect GitHub") { Connect.gitHub.start() },
          Tour.Action(title: "Choose repositories") { [weak self] in self?.chooseRepositories() },
        ]),
      Tour.Page(
        title: "Two small permissions",
        text: "Notifications: I tell you when Claude Code is finished, even when you don't look at "
          + "me.\n\nCalendar: I remind you of a meeting 10 minutes before and give you the link to "
          + "join. I only read it, and it stays on this Mac.\n\nPress a button and macOS asks you. "
          + "You can also skip this.",
        scene: moodScene(.reminding, t: 20, speaking: false),
        status: { [notifications, meetings] in
          notifications.refresh()
          let news = notifications.isAllowed ? "✅ allowed" : notifications.isDenied ? "off" : "not yet"
          return "Notifications: \(news)   Calendar: \(meetings.isAllowed ? "✅ allowed" : "not yet")"
        },
        actions: [
          Tour.Action(title: "Allow notifications") { [weak self] in
            Settings.macNotifications = true
            self?.notifications.ask()
          },
          Tour.Action(title: "Allow calendar") { [weak self] in
            Settings.watchMeetings = true
            self?.meetings.askNow()
          },
        ]),
      Tour.Page(
        title: "I look after you too",
        text: "Tell me a little about your day and I will remind you to drink water and to move. "
          + "I stay quiet in calls and while you are away.\n\nYour data stays on this Mac. With a "
          + "chat message I send only today's water, goal, glass size and breaks.",
        scene: moodScene(.drinking, t: 30, speaking: false),
        status: { [health] in
          health.profile.map { "✅ Set up: \($0.goal) ml of water a day" } ?? "Not set up yet"
        },
        actions: [Tour.Action(title: "Set up...") { [weak self] in self?.showHealthForm() }]),
    ]
  }

  func connectHooks() {
    guard HookSetup.canInstall else {
      hookProblem = "Move Krabik to the Applications folder and open it from there first"
      return
    }
    changeHooks(.install)
    guard hookProblem == nil else { return }
    Settings.watchClaude = true
    updateListening()
  }

  func changeHooks(_ action: HookSetup.Action) {
    do {
      try HookSetup.apply(action)
      hookProblem = nil
    } catch { hookProblem = "I can't change ~/.claude/settings.json. Is it valid JSON?" }
  }
}
