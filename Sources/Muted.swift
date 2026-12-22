import Cocoa

// Scenes the user switched off. The pet never starts them by itself, but everything in
// 🐾 → Do something still works, because there the user asks for it.

protocol Mutable: CaseIterable, Equatable {
  var muteKey: String { get }
  var menuTitle: String { get }
}

extension Mutable {
  var isOn: Bool { !Settings.muted.contains(muteKey) }
}

extension Moment: Mutable {
  var muteKey: String { "moment.\(rawValue)" }
  var menuTitle: String {
    switch self {
    case .smoke: return "Smoke break"
    case .snus: return "Snus"
    case .tossCup: return "Throw the empty cup away"
    case .laserPlay: return "Chase the cursor like a cat"
    case .leanSleep: return "Sleep on the cursor"
    case .hideBox: return "Hide in a box (\(Pet.clicksToBox) clicks)"
    case .dodge: return "Dodge a fast cursor"
    case .angry: return "Get angry when teased"
    case .error: return "Error siren"
    case .headphones: return "Put on headphones with you"
    default: return title
    }
  }
}

extension Activity: Mutable {
  var muteKey: String { "activity.\(rawValue)" }
  var menuTitle: String { rawValue }
}

extension Settings {
  static var muted: Set<String> {
    get { Set(defaults.stringArray(forKey: "muted") ?? []) }
    set { defaults.set(newValue.sorted(), forKey: "muted") }
  }

  /// Scenes that start switched off. Each is switched off only once, also for those who already
  /// have the app, so switching it on again in Settings stays.
  static let offAtFirst = [
    Activity.origami.muteKey, Activity.kite.muteKey, Activity.read.muteKey,
    Activity.hammock.muteKey, Activity.cook.muteKey,
  ]

  static func muteOffAtFirst() {
    let done = Set(defaults.stringArray(forKey: "offAtFirst") ?? [])
    let new = offAtFirst.filter { !done.contains($0) }
    guard !new.isEmpty else { return }
    muted.formUnion(new)
    defaults.set(done.union(new).sorted(), forKey: "offAtFirst")
  }

  static func set<Item: Mutable>(_ items: [Item], on: Bool) {
    let keys = items.map(\.muteKey)
    muted = on ? muted.subtracting(keys) : muted.union(keys)
  }
}

extension Pet {
  /// Ends a scene that was just switched off.
  func dropMuted() {
    if moment?.isOn == false { moment = nil }
    if activity?.isOn == false { stopActivity() }
    queue.removeAll { !$0.isOn }
  }
}
