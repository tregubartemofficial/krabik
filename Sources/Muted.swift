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
    case .net: return "Catch the cursor with a net"
    case .laserPlay: return "Chase the cursor like a cat"
    case .leanSleep: return "Sleep on the cursor"
    case .hideBox: return "Hide in a box (5 clicks)"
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
