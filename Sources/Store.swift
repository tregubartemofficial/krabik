import Carbon.HIToolbox
import Foundation

// MARK: - Settings

struct Shortcut {
  let label: String
  let key: Int
  let modifiers: Int

  static let all = [
    Shortcut(label: "⌥Space", key: kVK_Space, modifiers: optionKey),
    Shortcut(label: "⌃⌥Space", key: kVK_Space, modifiers: controlKey | optionKey),
    Shortcut(label: "⇧⌥Space", key: kVK_Space, modifiers: shiftKey | optionKey),
    Shortcut(label: "⌃⌥P", key: kVK_ANSI_P, modifiers: controlKey | optionKey),
  ]
}

extension Shortcut {
  static let clipboard = [
    Shortcut(label: "⌃⌥C", key: kVK_ANSI_C, modifiers: controlKey | optionKey),
    Shortcut(label: "⌃⌥V", key: kVK_ANSI_V, modifiers: controlKey | optionKey),
    Shortcut(label: "⇧⌥C", key: kVK_ANSI_C, modifiers: shiftKey | optionKey),
  ]
}

enum Playfulness: String, CaseIterable {
  case calm = "Calm"
  case normal = "Normal"
  case wild = "Wild"

  var pause: ClosedRange<Int> {
    switch self {
    case .calm: return 3600...9000
    case .normal: return 600...1500
    case .wild: return 150...450
    }
  }

  /// How much longer the pauses between little habits are.
  var habitPause: Double {
    switch self {
    case .calm: return 4
    case .normal: return 1
    case .wild: return 0.5
    }
  }

  /// Cursor games: how many times longer each one waits to repeat, and the ticks between any two.
  var cursorPause: (each: Int, all: Int) { self == .calm ? (10, 2700) : (1, 0) }
}

enum Settings {
  /// Tests and the smoke check set this, so they never touch the data of the real pet.
  /// Unit tests get a folder of their own even when nobody set one.
  static let testFolder: URL? = {
    if let path = ProcessInfo.processInfo.environment["KRABIK_DATA"] {
      return URL(fileURLWithPath: path, isDirectory: true)
    }
    guard NSClassFromString("XCTestCase") != nil else { return nil }
    let folder = FileManager.default.temporaryDirectory
      .appendingPathComponent("KrabikTests-data-\(getpid())", isDirectory: true)
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
  }()
  /// Test runs at the same time need different names, or they change each other's settings.
  private static let testName =
    "KrabikTest" + (ProcessInfo.processInfo.environment["KRABIK_GROUP"] ?? "")
  static let defaults = UserDefaults(suiteName: testFolder == nil ? "Krabik" : testName)!
  static let sizes: [(name: String, pixel: Int)] = [("Small", 2), ("Medium", 3), ("Large", 4)]

  private static func flag(_ key: String) -> Bool { defaults.object(forKey: key) as? Bool ?? true }

  static var size: Int {
    get { defaults.object(forKey: "size") as? Int ?? 3 }
    set { defaults.set(newValue, forKey: "size") }
  }
  static var shortcut: Shortcut {
    get {
      let label = defaults.string(forKey: "shortcut")
      return Shortcut.all.first { $0.label == label } ?? Shortcut.all[0]
    }
    set { defaults.set(newValue.label, forKey: "shortcut") }
  }
  static var clipboardShortcut: Shortcut {
    get {
      let label = defaults.string(forKey: "clipboardShortcut")
      return Shortcut.clipboard.first { $0.label == label } ?? Shortcut.clipboard[0]
    }
    set { defaults.set(newValue.label, forKey: "clipboardShortcut") }
  }
  /// The English name, because it goes into the prompts. At first the language of the Mac.
  static var homeLanguage: String {
    get { defaults.string(forKey: "homeLanguage") ?? languageName(Locale.preferredLanguages.first) }
    set { defaults.set(newValue, forKey: "homeLanguage") }
  }
  static func languageName(_ code: String?) -> String {
    let language = Locale(identifier: code ?? "en").language.languageCode?.identifier ?? "en"
    return Locale(identifier: "en").localizedString(forLanguageCode: language) ?? "English"
  }
  static let languages = [
    "ar", "cs", "da", "de", "en", "es", "fi", "fr", "hi", "id", "it", "ja", "ko", "nb", "nl", "pl",
    "pt", "ro", "sv", "tr", "uk", "vi", "zh",
  ].map(languageName).sorted()
  static var repositories: [String] {
    get { defaults.stringArray(forKey: "repositories") ?? [] }
    set { defaults.set(newValue, forKey: "repositories") }
  }
  static var answerInBubble: Bool {
    get { flag("answerInBubble") }
    set { defaults.set(newValue, forKey: "answerInBubble") }
  }
  static let soundNames = [
    "Pop", "Glass", "Tink", "Ping", "Purr", "Bottle", "Blow", "Submarine", "Hero", "Funk",
  ]
  static var soundName: String {
    get {
      let name = defaults.string(forKey: "soundName") ?? ""
      return soundNames.contains(name) ? name : soundNames[0]
    }
    set { defaults.set(newValue, forKey: "soundName") }
  }
  static var macNotifications: Bool {
    get { flag("macNotifications") }
    set { defaults.set(newValue, forKey: "macNotifications") }
  }
  static var showLimit: Bool {
    get { flag("showLimit") }
    set { defaults.set(newValue, forKey: "showLimit") }
  }
  static var chatTips: Bool {
    get { flag("chatTips") }
    set { defaults.set(newValue, forKey: "chatTips") }
  }
  static var watchGitHub: Bool {
    get { flag("watchGitHub") }
    set { defaults.set(newValue, forKey: "watchGitHub") }
  }
  static var watchMeetings: Bool {
    get { flag("watchMeetings") }
    set { defaults.set(newValue, forKey: "watchMeetings") }
  }
  static var playfulness: Playfulness {
    get { defaults.string(forKey: "playfulness").flatMap(Playfulness.init) ?? .normal }
    set { defaults.set(newValue.rawValue, forKey: "playfulness") }
  }
  static var frameMode: FrameMode {
    get { defaults.string(forKey: "frameMode").flatMap(FrameMode.init) ?? .auto }
    set { defaults.set(newValue.rawValue, forKey: "frameMode") }
  }
  static var motion: Motion {
    get { defaults.string(forKey: "motion").flatMap(Motion.init) ?? .system }
    set { defaults.set(newValue.rawValue, forKey: "motion") }
  }
  static var chatStatus: ChatStatus {
    get { defaults.string(forKey: "chatStatus").flatMap(ChatStatus.init) ?? .several }
    set { defaults.set(newValue.rawValue, forKey: "chatStatus") }
  }
  /// Unlike the other switches it starts as false: the tour opens once.
  static var didTour: Bool {
    get { defaults.bool(forKey: "didTour") }
    set { defaults.set(newValue, forKey: "didTour") }
  }
  /// The best score of the hidden game.
  static var runRecord: Int {
    get { defaults.integer(forKey: "runRecord") }
    set { defaults.set(newValue, forKey: "runRecord") }
  }
  /// Off until the user wants it: on a dark screen the flakes look like random dots.
  static var snow: Bool {
    get { defaults.bool(forKey: "snow") }
    set { defaults.set(newValue, forKey: "snow") }
  }
  static var usesWindows: Bool {
    get { flag("usesWindows") }
    set { defaults.set(newValue, forKey: "usesWindows") }
  }
  static var watchClaude: Bool {
    get { flag("watchClaude") }
    set { defaults.set(newValue, forKey: "watchClaude") }
  }
  static var hideInCalls: Bool {
    get { flag("hideInCalls") }
    set { defaults.set(newValue, forKey: "hideInCalls") }
  }
  static var hideInVideos: Bool {
    get { flag("hideInVideos") }
    set { defaults.set(newValue, forKey: "hideInVideos") }
  }
  static var sounds: Bool {
    get { flag("sounds") }
    set { defaults.set(newValue, forKey: "sounds") }
  }
}

// MARK: - Memory and reminders

struct Reminder: Codable, Equatable {
  let id: Int
  let due: Date
  let text: String
}

final class Store {
  static let folder =
    Settings.testFolder
    ?? FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/Krabik", isDirectory: true)
  static let maxFacts = 40
  static let maxReminders = 50

  struct State: VersionedState {
    static let currentVersion = 1
    var version: Int?
    var facts: [String] = []
    var reminders: [Reminder] = []

    var isEmpty: Bool { facts.isEmpty && reminders.isEmpty }
  }

  private let file: StateFile<State>?
  private(set) var state = State() { didSet { file?.save(state) } }
  /// The file was damaged at the start, so the data comes from a backup or is empty.
  let wasDamaged: Bool

  var facts: [String] { state.facts }
  var reminders: [Reminder] { state.reminders }

  init(file url: URL?, backup: () -> State? = { nil }) {
    file = url.map(StateFile.init)
    switch file?.load() {
    case .ok(let saved):
      state = saved
      wasDamaged = false
    case .damaged:
      wasDamaged = true
      if let saved = backup() { replace(with: saved, now: Date()) }
    case .missing, nil: wasDamaged = false
    }
  }

  /// Takes data from a backup or an import: it may be old or edited by hand.
  func replace(with other: State, now: Date) {
    var next = State()
    for fact in other.facts.suffix(Store.maxFacts) where !fact.isEmpty {
      next.facts.append(String(fact.prefix(200)))
    }
    let pending = other.reminders.filter { $0.due > now }.sorted { $0.due < $1.due }
    next.reminders = pending.prefix(Store.maxReminders).enumerated().map { index, reminder in
      Reminder(id: index + 1, due: reminder.due, text: String(reminder.text.prefix(300)))
    }
    state = next
  }

  func remember(_ fact: String) {
    let fact = String(fact.prefix(200))
    guard !fact.isEmpty, !state.facts.contains(fact) else { return }
    state.facts = Array((state.facts + [fact]).suffix(Store.maxFacts))
  }

  func forget(_ fact: String) {
    state.facts.removeAll { $0.caseInsensitiveCompare(fact) == .orderedSame }
  }

  func forgetEverything() { state.facts = [] }

  func addReminder(due: Date, text: String) -> Bool {
    guard state.reminders.count < Store.maxReminders else { return false }
    let id = (state.reminders.map(\.id).max() ?? 0) + 1
    state.reminders.append(Reminder(id: id, due: due, text: String(text.prefix(300))))
    state.reminders.sort { $0.due < $1.due }
    return true
  }

  func removeReminder(_ id: Int) { state.reminders.removeAll { $0.id == id } }

  func takeDue(now: Date) -> [Reminder] {
    let due = state.reminders.filter { $0.due <= now }
    if !due.isEmpty { state.reminders.removeAll { $0.due <= now } }
    return due
  }

  static func dueDate(_ raw: String, now: Date) -> Date? {
    if raw.hasPrefix("+") {
      guard let minutes = Double(raw.dropFirst()), minutes > 0, minutes <= 60 * 24 * 366
      else { return nil }
      return now.addingTimeInterval(minutes * 60)
    }
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
    guard let date = formatter.date(from: raw), date > now else { return nil }
    return date
  }
}

// MARK: - Pomodoro

final class Pomodoro {
  enum Phase { case focus, rest }
  static let minutes: [Phase: Double] = [.focus: 25, .rest: 5]

  private(set) var phase: Phase?
  private var endsAt = Date.distantFuture

  func start(now: Date = Date()) { enter(.focus, now) }
  func stop() { phase = nil }

  private func enter(_ next: Phase, _ now: Date) {
    phase = next
    endsAt = now.addingTimeInterval(Pomodoro.minutes[next]! * 60)
  }

  func minutesLeft(now: Date = Date()) -> Int { max(0, Int(ceil(endsAt.timeIntervalSince(now) / 60))) }

  func advance(now: Date = Date()) -> Phase? {
    guard let phase, now >= endsAt else { return nil }
    let next: Phase = phase == .focus ? .rest : .focus
    enter(next, now)
    return next
  }
}
