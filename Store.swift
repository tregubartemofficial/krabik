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
}

enum Settings {
  static let defaults = UserDefaults(suiteName: "ClaudePet")!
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
  static var homeLanguage: String { defaults.string(forKey: "homeLanguage") ?? "Ukrainian" }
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
  static var playfulness: Playfulness {
    get { defaults.string(forKey: "playfulness").flatMap(Playfulness.init) ?? .normal }
    set { defaults.set(newValue.rawValue, forKey: "playfulness") }
  }
  static var watchClaude: Bool {
    get { flag("watchClaude") }
    set { defaults.set(newValue, forKey: "watchClaude") }
  }
  static var hideInCalls: Bool {
    get { flag("hideInCalls") }
    set { defaults.set(newValue, forKey: "hideInCalls") }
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
  static let folder = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/ClaudePet", isDirectory: true)
  static let maxFacts = 40
  static let maxReminders = 50

  private struct State: Codable {
    var facts: [String] = []
    var reminders: [Reminder] = []
  }

  private let file: URL?
  private var state = State() { didSet { save() } }

  var facts: [String] { state.facts }
  var reminders: [Reminder] { state.reminders }

  init(file: URL?) {
    self.file = file
    guard let file, let data = try? Data(contentsOf: file) else { return }
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    if let saved = try? decoder.decode(State.self, from: data) {
      state = saved
    } else {
      try? FileManager.default.moveItem(
        at: file,
        to: file.appendingPathExtension("broken-\(Int(Date().timeIntervalSince1970))"))
    }
  }

  private func save() {
    guard let file else { return }
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    do {
      try FileManager.default.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try encoder.encode(state).write(to: file, options: .atomic)
      try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
    } catch { NSLog("Claude Pet could not save its memory: \(error.localizedDescription)") }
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
