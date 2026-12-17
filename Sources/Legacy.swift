import Foundation

/// Krabik was called Claude Pet before 2.1. The first start takes over its data and hooks.
enum Legacy {
  static let mark = "Claude Pet.app/Contents/MacOS/ClaudePet"
  static let archiveFormat = "claude-pet"
  private static let name = "ClaudePet"
  private static let files = ["state.json", "health.json", "chat-tips.json", "sessions.json", "Backups"]

  static func takeOver() {
    guard Settings.testFolder == nil, !Settings.defaults.bool(forKey: "tookOver") else { return }
    Settings.defaults.set(true, forKey: "tookOver")
    let old = Store.folder.deletingLastPathComponent().appendingPathComponent(name)
    copySettings(UserDefaults.standard.persistentDomain(forName: name) ?? [:], to: Settings.defaults)
    copyFiles(from: old, to: Store.folder)
    guard HookSetup.canInstall, let text = try? String(contentsOf: HookSetup.settings, encoding: .utf8),
      text.contains(mark)
    else { return }
    do { try HookSetup.apply(.install) } catch { NSLog("Krabik hooks: \(error)") }
  }

  static func copySettings(_ old: [String: Any], to new: UserDefaults) {
    guard !old.isEmpty else { return }
    for (key, value) in old where new.object(forKey: key) == nil { new.set(value, forKey: key) }
    // The old app answered in Ukrainian unless told otherwise.
    if old["homeLanguage"] == nil { new.set("Ukrainian", forKey: "homeLanguage") }
  }

  /// Copies, so the old data stays as it is. Never replaces anything.
  static func copyFiles(from old: URL, to new: URL) {
    let manager = FileManager.default
    guard manager.fileExists(atPath: old.path) else { return }
    try? manager.createDirectory(at: new, withIntermediateDirectories: true)
    for file in files {
      let target = new.appendingPathComponent(file)
      guard !manager.fileExists(atPath: target.path) else { continue }
      try? manager.copyItem(at: old.appendingPathComponent(file), to: target)
    }
  }
}
