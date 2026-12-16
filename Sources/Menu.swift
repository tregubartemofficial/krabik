import Cocoa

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

extension AppDelegate {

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
    switch ClaudeStatus.current {
    case .ready: break
    case .offline: menu.addItem(caption("⚠️ Offline: chat needs the internet"))
    case .notInstalled:
      menu.addItem(
        ActionItem("⚠️ Claude Code is not installed...") { ClaudeStatus.openInstallGuide() })
    }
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
    menu.addItem(submenu("Meetings", meetingItems()))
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
    menu.addItem(ActionItem("Welcome tour...") { [weak self] in self?.showTour() })
    menu.addItem(.separator())
    menu.addItem(ActionItem("Quit Claude Pet") { NSApp.terminate(nil) })
  }

  func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
    let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
    let menu = NSMenu()
    items.forEach(menu.addItem)
    parent.submenu = menu
    return parent
  }

  func caption(_ title: String) -> NSMenuItem {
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

  func addRepository() {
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
      + [.separator(), ActionItem("Forget everything") { [store, backups] in
          store.forgetEverything()
          backups.eraseFacts()
        }]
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
    let frames = FrameMode.allCases.map { mode in
      ActionItem(mode.rawValue, checked: Settings.frameMode == mode) { Settings.frameMode = mode }
    }
    return [
      submenu("Size", sizes), submenu("Chat shortcut", shortcuts),
      submenu("Copied text shortcut", clipboardShortcuts),
      submenu("Playfulness", moods), submenu("Animation", frames),
      submenu("Scenes and games", animationItems()), .separator(),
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
      ActionItem("Meeting reminders", checked: Settings.watchMeetings) {
        Settings.watchMeetings.toggle()
      },
      ActionItem("Hide during calls", checked: Settings.hideInCalls) {
        Settings.hideInCalls.toggle()
      },
      submenu("Sound", soundItems),
      submenu("My data", dataItems()),
      ActionItem("Start at login", checked: LoginItem.isOn) { LoginItem.set(!LoginItem.isOn) },
    ]
  }
}
