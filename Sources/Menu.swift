import Cocoa

final class ActionItem: NSMenuItem {
  private let handler: () -> Void

  /// `spoken` is for VoiceOver, when the title has signs instead of words.
  init(
    _ title: String, checked: Bool = false, spoken: String? = nil, handler: @escaping () -> Void
  ) {
    self.handler = handler
    super.init(title: title, action: #selector(run), keyEquivalent: "")
    target = self
    state = checked ? .on : .off
    if let spoken { setAccessibilityLabel(spoken) }
  }

  required init(coder: NSCoder) { fatalError("not used") }

  @objc private func run() { handler() }
}

extension Pet {
  /// For the 🐾 menu and for a right click on the pet.
  func toyItems() -> [NSMenuItem] {
    var items: [NSMenuItem] = ToyKind.allCases.map { kind in
      ActionItem(kind.rawValue, checked: toy?.kind == kind) { [weak self] in self?.bring(kind) }
    }
    if toy != nil {
      items += [.separator(), ActionItem("Put away") { [weak self] in self?.putToyAway() }]
    }
    return items
  }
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
        ActionItem("⚠️ Connect Claude Code...") { Connect.claude.start() })
    }
    if chat.isBusy { menu.addItem(ActionItem("Stop thinking") { [chat] in chat.stop() }) }
    menu.addItem(submenu("Do something", activityItems()))
    menu.addItem(submenu("Throw a toy", pet.toyItems()))
    menu.addItem(.separator())
    let sessions = events.list
    let counts = [(ClaudeSession.State.waiting, "waiting"), (.working, "working")].compactMap {
      state, word in
      let count = sessions.filter { $0.state == state }.count
      return count > 0 ? "\(count) \(word)" : nil
    }.joined(separator: ", ")
    menu.addItem(submenu(counts.isEmpty ? "Claude Code" : "Claude Code (\(counts))", sessionItems()))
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
    menu.addItem(submenu("Quick settings", quickItems()))
    menu.addItem(ActionItem("Settings...") { [weak self] in self?.showSettings() })
    if let version = updates.found {
      menu.addItem(ActionItem("✨ Update to \(version)...") { [updates] in updates.check() })
    } else {
      menu.addItem(ActionItem("Check for updates...") { [updates] in updates.check() })
    }
    menu.addItem(ActionItem("Welcome tour...") { [weak self] in self?.showTour() })
    menu.addItem(.separator())
    menu.addItem(ActionItem("Quit Krabik") { NSApp.terminate(nil) })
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
    let unlocked = Activity.allCases.filter(pet.progress.isUnlocked)
    let locked = Activity.allCases.filter { !unlocked.contains($0) }
    var items: [NSMenuItem] = ActivityGroup.allCases.compactMap { group in
      let own = unlocked.filter { $0.group == group }
      guard !own.isEmpty else { return nil }
      return submenu(
        group.rawValue,
        own.map { activity in ActionItem(activity.rawValue) { [pet] in pet.start(activity) } })
    }
    items.append(
      submenu("Moves", Pet.moves.map { move in ActionItem(move) { [pet] in pet.perform(move) } }))
    if let next = locked.map(pet.progress.minutesLeft).min() {
      items += [
        .separator(), caption("🔒 \(locked.count) more, the next in \(next) min"),
        ActionItem("Unlock everything now") { [pet] in pet.progress.unlockAll() },
      ]
    }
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
    let signs: [ClaudeSession.State: String] = [
      .waiting: "❗", .working: "⏳", .quiet: "💤", .done: "✅",
    ]
    let now = Date().timeIntervalSince1970
    return sessions.map { session in
      let title = session.title
      let status = session.status(at: now)
      return ActionItem(
        "\(signs[session.state]!) \(session.last.project): \(title) (\(status))",
        spoken: "\(session.last.project), \(title), \(status)"
      ) {
        ClaudeWindow.show(session.last)
      }
    }
  }

  private func gitHubItems() -> [NSMenuItem] {
    func linkItem(_ title: String, _ address: String, spoken: String? = nil) -> NSMenuItem {
      guard let url = GitHub.link(address) else { return caption(title) }
      return ActionItem(title, spoken: spoken) { NSWorkspace.shared.open(url) }
    }
    var items = gitHub.problem.map { [caption($0)] } ?? []
    if gitHub.login == nil {
      items.append(ActionItem("Connect GitHub...") { Connect.gitHub.start() })
    }
    items += gitHub.reviews.map {
      linkItem("👀 \($0.repository) #\($0.number): \($0.title.prefix(50))", $0.html_url,
        spoken: "Review requested: \($0.repository), \($0.title)")
    }
    items += gitHub.pulls.prefix(15).map { pull in
      let name = "\(pull.repository.name) #\(pull.number): \(pull.title.prefix(50))"
      return linkItem(
        "\(pull.status.sign) \(name) (\(pull.status.words))", pull.url,
        spoken: "Your pull request \(name), \(pull.status.words)")
    }
    if !(gitHub.reviews.isEmpty && gitHub.pulls.isEmpty) { items.append(.separator()) }
    for repository in Settings.repositories {
      let name = repository.components(separatedBy: "/").last ?? repository
      for run in gitHub.latest[repository] ?? [] {
        let sign =
          run.status != "completed"
          ? "⏳" : run.isFailure ? "❌" : run.conclusion == "success" ? "✅" : "➖"
        let result = run.status != "completed" ? "running" : run.conclusion ?? "finished"
        items.append(
          linkItem(
            "\(sign) \(name): \(run.line)", run.html_url, spoken: "\(name), \(run.line), \(result)"))
      }
    }
    if items.last?.isSeparatorItem == false { items.append(.separator()) }
    let watched = Settings.repositories.map { repository in
      ActionItem(repository, checked: true) {
        Settings.repositories.removeAll { $0 == repository }
      }
    }
    let choose = ActionItem("Choose...") { [weak self] in self?.chooseRepositories() }
    let add = ActionItem("Add from copied link") { [weak self] in self?.addRepository() }
    items.append(submenu("Watched repositories", watched + [.separator(), choose, add]))
    return items
  }

  /// A menu at the cursor with the repositories the user worked on last.
  func chooseRepositories() {
    gitHub.recent { [weak self] names in
      guard let self else { return }
      let menu = NSMenu()
      let watched = Settings.repositories
      menu.addItem(
        self.caption(names.isEmpty ? "No repositories. Is GitHub connected?" : "Watch CI of:"))
      for name in names {
        menu.addItem(
          ActionItem(name, checked: watched.contains(name)) { [weak self] in
            if watched.contains(name) {
              Settings.repositories.removeAll { $0 == name }
            } else {
              _ = Settings.watch(name)
            }
            self?.checkGitHub()
          })
      }
      NSApp.activate(ignoringOtherApps: true)
      menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }
  }

  func addRepository() {
    guard case .text(let text) = Clipboard.read(), let name = Settings.watch(text) else {
      return chat.ask(Chat.News(text: "Copy a GitHub repository link first.", mood: .confused))
    }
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
      + [.separator(), ActionItem("Forget everything") { [weak self] in self?.forgetFacts() }]
  }

  /// What people switch on the go. Everything else is in the Settings window.
  private func quickItems() -> [NSMenuItem] {
    let moods = Playfulness.allCases.map { level in
      ActionItem(level.rawValue, checked: Settings.playfulness == level) { [weak self] in
        self?.setPlayfulness(level)
      }
    }
    return [
      ActionItem("Sound", checked: Settings.sounds) { Settings.sounds.toggle() },
      submenu("Playfulness", moods),
      ActionItem("Use windows", checked: Settings.usesWindows) { Settings.usesWindows.toggle() },
      .separator(),
      ActionItem("React to Claude Code", checked: Settings.watchClaude) { [weak self] in
        self?.setWatchClaude(!Settings.watchClaude)
      },
      ActionItem("Mac notifications", checked: Settings.macNotifications) { [weak self] in
        self?.setMacNotifications(!Settings.macNotifications)
      },
      ActionItem("Meeting reminders", checked: Settings.watchMeetings) {
        Settings.watchMeetings.toggle()
      },
      ActionItem("Hide during calls", checked: Settings.hideInCalls) {
        Settings.hideInCalls.toggle()
      },
      ActionItem("Hide during full screen videos", checked: Settings.hideInVideos) {
        Settings.hideInVideos.toggle()
      },
    ]
  }
}
