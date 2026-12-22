import Cocoa
import SwiftUI

enum SettingsTab: String, CaseIterable {
  case general = "General"
  case scenes = "Scenes"
  case claude = "Claude"
  case gitHub = "GitHub"
  case health = "Health"
  case privacy = "Privacy"

  var symbol: String {
    switch self {
    case .general: return "gearshape"
    case .scenes: return "theatermasks"
    case .claude: return "sparkles"
    case .gitHub: return "arrow.triangle.branch"
    case .health: return "drop"
    case .privacy: return "hand.raised"
    }
  }
}

// MARK: - Window

final class SettingsWindow: NSObject, NSWindowDelegate {
  let window: ReaderWindow
  private let model: SettingsModel
  private let tabs = NSTabViewController()

  init(_ app: AppDelegate) {
    model = SettingsModel(app)
    window = ReaderWindow(
      contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
    super.init()
    tabs.tabStyle = .toolbar
    for tab in SettingsTab.allCases {
      let page = NSHostingController(rootView: SettingsPage(tab: tab, model: model))
      page.title = tab.rawValue
      let item = NSTabViewItem(viewController: page)
      item.label = tab.rawValue
      item.image = NSImage(systemSymbolName: tab.symbol, accessibilityDescription: tab.rawValue)
      tabs.addTabViewItem(item)
    }
    window.contentViewController = tabs
    window.toolbarStyle = .preference
    window.isReleasedWhenClosed = false
    window.delegate = self
    // The menu changes settings too, so an open window follows them.
    NotificationCenter.default.addObserver(
      self, selector: #selector(settingsChanged), name: UserDefaults.didChangeNotification,
      object: nil)
  }

  func select(_ tab: SettingsTab) {
    tabs.selectedTabViewItemIndex = SettingsTab.allCases.firstIndex(of: tab)!
  }

  func show() {
    model.refresh()
    if !window.isVisible { window.center() }
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }

  /// Memory, backups and permissions may have changed while another window was in front.
  func windowDidBecomeKey(_ notification: Notification) { model.refresh() }

  @objc private func settingsChanged() {
    DispatchQueue.main.async { [weak self] in
      guard let self, self.window.isVisible else { return }
      self.model.refresh()
    }
  }
}

/// The settings live in `Settings`, the store and the health data. The model only tells the
/// pages when to read them again.
final class SettingsModel: ObservableObject {
  let app: AppDelegate

  init(_ app: AppDelegate) { self.app = app }

  func refresh() { objectWillChange.send() }

  func bind<Value>(_ get: @autoclosure @escaping () -> Value, _ set: @escaping (Value) -> Void)
    -> Binding<Value>
  {
    Binding(
      get: get,
      set: { [weak self] value in
        set(value)
        self?.refresh()
      })
  }
}

// MARK: - Changes that need more than a saved value

extension Settings {
  /// Starts watching a repository given by its name or link. Returns its name.
  static func watch(_ text: String) -> String? {
    guard let name = GitHub.repository(from: text) else { return nil }
    if !repositories.contains(name) { repositories.append(name) }
    return name
  }
}

extension AppDelegate {
  func showSettings(_ tab: SettingsTab? = nil) {
    let settings = settingsWindow ?? SettingsWindow(self)
    settingsWindow = settings
    if let tab { settings.select(tab) }
    settings.show()
  }

  func setPlayfulness(_ level: Playfulness) {
    Settings.playfulness = level
    pet.scheduleActivity()
  }

  func setWatchClaude(_ on: Bool) {
    Settings.watchClaude = on
    updateListening()
  }

  func setMacNotifications(_ on: Bool) {
    Settings.macNotifications = on
    if on { notifications.ask() }
  }

  func forgetFacts() {
    store.forgetEverything()
    backups.eraseFacts()
  }
}

// MARK: - Pages

struct SettingsPage: View {
  let tab: SettingsTab
  @ObservedObject var model: SettingsModel

  var body: some View {
    Form {
      switch tab {
      case .general: GeneralPage(model: model)
      case .scenes: ScenesPage(model: model)
      case .claude: ClaudePage(model: model)
      case .gitHub: GitHubPage(model: model)
      case .health: HealthPage(model: model)
      case .privacy: PrivacyPage(model: model)
      }
    }
    .formStyle(.grouped)
    .frame(width: 500, height: 500)
  }
}

/// A switch with an optional explanation under its name.
private struct Switch: View {
  let title: String
  var note: String?
  let isOn: Binding<Bool>

  init(_ title: String, _ note: String? = nil, isOn: Binding<Bool>) {
    self.title = title
    self.note = note
    self.isOn = isOn
  }

  var body: some View {
    Toggle(isOn: isOn) {
      Text(title)
      if let note { Text(note) }
    }
  }
}

private struct GeneralPage: View {
  @ObservedObject var model: SettingsModel
  private var app: AppDelegate { model.app }

  var body: some View {
    Section("Look") {
      Picker(
        "Size",
        selection: model.bind(Settings.size) {
          Settings.size = $0
          app.pet.resize()
        }
      ) {
        ForEach(Settings.sizes, id: \.pixel) { Text($0.name).tag($0.pixel) }
      }
      Picker("Animation", selection: model.bind(Settings.frameMode) { Settings.frameMode = $0 }) {
        ForEach(FrameMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
      }
      Picker(selection: model.bind(Settings.motion) { Settings.motion = $0 }) {
        ForEach(Motion.allCases, id: \.self) { Text($0.rawValue).tag($0) }
      } label: {
        Text("Motion")
        Text("Reduced: the pet stays in place and starts nothing by itself.")
      }
      Switch(
        "Start at login", isOn: model.bind(LoginItem.isOn) { LoginItem.set($0) })
    }
    Section("Updates") {
      Switch(
        "Install updates by itself", "Otherwise the pet tells you and waits for your click.",
        isOn: model.bind(app.updates.isAutomatic) { app.updates.isAutomatic = $0 }
      )
      .disabled(!app.updates.isOn)
      LabeledContent("Version \(Updates.version)") {
        Button("Check now") { app.updates.check() }
      }
    }
    Section("Language") {
      Picker(
        "Answers and translations",
        selection: model.bind(Settings.homeLanguage) { Settings.homeLanguage = $0 }
      ) {
        let current = Settings.homeLanguage
        ForEach(
          Settings.languages.contains(current) ? Settings.languages : [current] + Settings.languages,
          id: \.self
        ) { Text($0).tag($0) }
      }
    }
    Section("Shortcuts") {
      shortcut("Open chat", Shortcut.all, Settings.shortcut, isFree: app.hotKey != nil) {
        Settings.shortcut = $0
      }
      shortcut(
        "Copied text", Shortcut.clipboard, Settings.clipboardShortcut,
        isFree: app.clipboardKey != nil
      ) { Settings.clipboardShortcut = $0 }
    }
    Section("Sound") {
      Switch("Play sounds", isOn: model.bind(Settings.sounds) { Settings.sounds = $0 })
      Picker(
        "Sound",
        selection: model.bind(Settings.soundName) {
          Settings.soundName = $0
          NSSound(named: $0)?.play()
        }
      ) {
        ForEach(Settings.soundNames, id: \.self) { Text($0).tag($0) }
      }
      .disabled(!Settings.sounds)
    }
    Section("News and meetings") {
      Switch(
        "Mac notifications", "When Claude Code finishes, instead of the speech bubble.",
        isOn: model.bind(Settings.macNotifications) { app.setMacNotifications($0) })
      Switch(
        "Meeting reminders", "10 minutes before, and at the start with a link to join.",
        isOn: model.bind(Settings.watchMeetings) { Settings.watchMeetings = $0 })
      if Settings.watchMeetings && !app.meetings.isAllowed {
        LabeledContent("No access to your calendar yet") {
          Button("Allow...") { app.meetings.askNow() }
        }
      }
      Switch(
        "Hide during calls", "When the camera is on or an app uses the microphone.",
        isOn: model.bind(Settings.hideInCalls) { Settings.hideInCalls = $0 })
      Switch(
        "Hide during full screen videos", "Comes back when you leave the full screen.",
        isOn: model.bind(Settings.hideInVideos) { Settings.hideInVideos = $0 })
    }
  }

  private func shortcut(
    _ title: String, _ all: [Shortcut], _ current: Shortcut, isFree: Bool,
    set: @escaping (Shortcut) -> Void
  ) -> some View {
    Picker(
      selection: model.bind(current.label) { label in
        guard let shortcut = all.first(where: { $0.label == label }) else { return }
        set(shortcut)
        app.registerShortcuts()
      }
    ) {
      ForEach(all, id: \.label) { Text($0.label).tag($0.label) }
    } label: {
      Text(title)
      if !isFree { Text("⚠️ Another app uses this shortcut") }
    }
  }
}

private struct ScenesPage: View {
  @ObservedObject var model: SettingsModel

  var body: some View {
    Section {
      Picker(
        "Playfulness",
        selection: model.bind(Settings.playfulness) { model.app.setPlayfulness($0) }
      ) {
        ForEach(Playfulness.allCases, id: \.self) { Text($0.rawValue).tag($0) }
      }
      .pickerStyle(.segmented)
    } footer: {
      Text("How often the pet starts an activity by itself.")
    }
    Section {
      Switch(
        "Use the windows of other apps",
        "Sits on their edges, leaps between them, hides behind them, and peeks out from the side "
          + "when Claude waits. Only positions are read, so macOS asks for no permission.",
        isOn: model.bind(Settings.usesWindows) { Settings.usesWindows = $0 })
      Switch(
        "Falling snow", "In winter, around some of the scenes.",
        isOn: model.bind(Settings.snow) { Settings.snow = $0 })
    }
    Section {
      SceneGroup(title: "Activities", items: Array(Activity.allCases), model: model)
      ForEach(MomentGroup.allCases, id: \.self) { group in
        SceneGroup(
          title: group.rawValue, items: Moment.allCases.filter { $0.group == group }, model: model)
      }
    } header: {
      Text("Scenes and games")
    } footer: {
      Text("The pet never starts a scene that is off. 🐾 → Do something still can.")
    }
  }
}

private struct SceneGroup<Item: Mutable>: View {
  let title: String
  let items: [Item]
  @ObservedObject var model: SettingsModel
  @State private var isOpen = false

  var body: some View {
    let count = items.filter(\.isOn).count
    DisclosureGroup(isExpanded: $isOpen) {
      ForEach(items, id: \.muteKey) { item in
        Toggle(item.menuTitle, isOn: switching([item], isOn: item.isOn))
      }
    } label: {
      // A group that is partly on shows as on: the switch then turns the rest off.
      Toggle(isOn: switching(items, isOn: count > 0)) {
        Text(title)
        Text(count == items.count ? "All on" : count == 0 ? "Off" : "\(count) of \(items.count) on")
      }
    }
  }

  private func switching(_ changed: [Item], isOn: Bool) -> Binding<Bool> {
    model.bind(isOn) { on in
      Settings.set(changed, on: on)
      model.app.pet.dropMuted()
    }
  }
}

private struct ClaudePage: View {
  @ObservedObject var model: SettingsModel
  private var app: AppDelegate { model.app }

  var body: some View {
    Section("Connection") {
      LabeledContent {
        Button("Connect...") { Connect.claude.start() }
      } label: {
        Text("Claude account")
        Text(
          ClaudeStatus.current == .notInstalled
            ? "Installs Claude Code and signs you in." : "Claude Code is installed.")
      }
      LabeledContent {
        let isConnected = HookSetup.status() == .connected
        Button(isConnected ? "Disconnect" : "Connect") {
          if isConnected { app.changeHooks(.remove) } else { app.connectHooks() }
          model.refresh()
        }
      } label: {
        Text("News from Claude Code")
        Text(app.hookProblem.map { "⚠️ \($0)" } ?? "Hooks in ~/.claude/settings.json, with a backup.")
      }
    }
    Section("Claude Code") {
      Switch(
        "React to Claude Code", "Tells you when a task is finished or Claude waits for you.",
        isOn: model.bind(Settings.watchClaude) { app.setWatchClaude($0) })
      Switch(
        "Allow and Deny in the bubble", "Answer simple requests without opening the chat.",
        isOn: model.bind(Settings.answerInBubble) {
          Settings.answerInBubble = $0
          app.updateListening()
        }
      )
      .disabled(!Settings.watchClaude)
      Picker(selection: model.bind(Settings.chatStatus) { Settings.chatStatus = $0 }) {
        ForEach(ChatStatus.allCases, id: \.self) { Text($0.rawValue).tag($0) }
      } label: {
        Text("Show chats above the pet")
        Text("What each chat does and for how long. Click one to open it.")
      }
      .disabled(!Settings.watchClaude)
      Switch(
        "Tips about chats", "When a chat is nearly full or its context is out of date.",
        isOn: model.bind(Settings.chatTips) { Settings.chatTips = $0 }
      )
      .disabled(!Settings.watchClaude)
    }
    Section("Limits") {
      Switch(
        "Session limit in the menu bar", "How much of the 5-hour limit is used, next to 🐾.",
        isOn: model.bind(Settings.showLimit) {
          Settings.showLimit = $0
          app.updateStatus()
        })
    }
  }
}

private struct GitHubPage: View {
  @ObservedObject var model: SettingsModel
  @State private var text = ""
  @State private var isWrong = false

  var body: some View {
    Section {
      Switch(
        "Watch GitHub", "Broken and repaired CI, requests for your review, and news about your pull requests.",
        isOn: model.bind(Settings.watchGitHub) { Settings.watchGitHub = $0 })
      if Settings.watchGitHub, let problem = model.app.gitHub.problem { Text("⚠️ \(problem)") }
      LabeledContent(model.app.gitHub.login.map { "Signed in as \($0)" } ?? "Not signed in") {
        if model.app.gitHub.login == nil {
          Button("Connect...") { Connect.gitHub.start() }
        } else {
          Button("Choose repositories...") { model.app.chooseRepositories() }
        }
      }
    }
    Section {
      ForEach(Settings.repositories, id: \.self) { name in
        LabeledContent(name) {
          Button("Remove") {
            Settings.repositories.removeAll { $0 == name }
            model.refresh()
          }
          .accessibilityLabel("Remove \(name)")
        }
      }
      HStack {
        TextField("Repository", text: $text, prompt: Text("owner/name or a link"))
          .labelsHidden()
          .onSubmit(add)
        Button("Add", action: add)
          .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
      }
    } header: {
      Text("Watched repositories")
    } footer: {
      if isWrong { Text("This is not a GitHub repository.").foregroundStyle(.red) }
    }
  }

  private func add() {
    guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
    isWrong = Settings.watch(text) == nil
    if !isWrong { text = "" }
    model.refresh()
  }
}

private struct HealthPage: View {
  @ObservedObject var model: SettingsModel
  private var health: Health { model.app.health }

  var body: some View {
    if let profile = health.profile {
      Section("Reminders") {
        Switch(
          "Remind me to drink", "At most once an hour, when you are behind schedule.",
          isOn: reminder(\.remindsWater, profile))
        Switch(
          "Remind me to move", "After \(profile.breakEvery) minutes at the Mac.",
          isOn: reminder(\.remindsBreaks, profile))
      }
    }
    Section {
      LabeledContent {
        Button(health.profile == nil ? "Set up..." : "My data...") { model.app.showHealthForm() }
      } label: {
        Text("Your data")
        Text(
          health.profile.map { "Goal: \($0.goal) ml of water a day" }
            ?? "Weight, activity and your day, to count the water goal.")
      }
    } footer: {
      Text(
        "It stays on this Mac. A chat message includes only today's water, goal, glass size and "
          + "breaks.")
    }
  }

  private func reminder(_ key: WritableKeyPath<HealthProfile, Bool>, _ profile: HealthProfile)
    -> Binding<Bool>
  {
    model.bind(profile[keyPath: key]) { [health] on in
      guard var next = health.profile else { return }
      next[keyPath: key] = on
      health.setProfile(next)
    }
  }
}

private struct PrivacyPage: View {
  @ObservedObject var model: SettingsModel
  @State private var isAsking = false
  private var app: AppDelegate { model.app }

  var body: some View {
    Section {
      if app.store.facts.isEmpty {
        Text("Nothing yet. Tell me about yourself in the chat!").foregroundStyle(.secondary)
      }
      ForEach(app.store.facts, id: \.self) { fact in
        LabeledContent(fact) {
          Button("Forget") {
            app.store.forget(fact)
            model.refresh()
          }
          .accessibilityLabel("Forget: \(fact)")
        }
      }
      if !app.store.facts.isEmpty {
        Button("Forget everything...", role: .destructive) { isAsking = true }
          .confirmationDialog("Forget everything I know about you?", isPresented: $isAsking) {
            Button("Forget everything", role: .destructive) {
              app.forgetFacts()
              model.refresh()
            }
          } message: {
            Text("The facts are erased from the backups too.")
          }
      }
    } header: {
      Text("What I remember")
    } footer: {
      Text("Stored on this Mac and sent to Claude with your chat messages.")
    }
    Section {
      LabeledContent("Memory, reminders and health") {
        Button("Export...") { app.exportData() }
        Button("Import...") { run { app.importData() } }
      }
      LabeledContent {
        Button("Back up now") { run { app.backUpNow() } }
        Menu("Restore") {
          ForEach(app.backups.list, id: \.url) { entry in
            Button(entry.date.formatted(date: .abbreviated, time: .shortened)) {
              run { app.replaceData(from: entry.url, question: "Restore this backup?") }
            }
          }
        }
        .fixedSize()
        .disabled(app.backups.list.isEmpty)
      } label: {
        Text("Backups")
        Text(
          app.backups.list.first.map {
            "Last: \($0.date.formatted(date: .abbreviated, time: .shortened))"
          } ?? "No backups yet")
      }
    } header: {
      Text("Your data")
    } footer: {
      Text("A backup is made once a day. The last \(Backups.kept) are kept.")
    }
  }

  private func run(_ action: () -> Void) {
    action()
    model.refresh()
  }
}
