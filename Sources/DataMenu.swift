import Cocoa
import UniformTypeIdentifiers

// 🐾 → Settings → My data: export, import and backups.

extension AppDelegate {
  func dataItems() -> [NSMenuItem] {
    let copies = backups.list.map { entry in
      ActionItem(entry.date.formatted(date: .abbreviated, time: .shortened)) { [weak self] in
        self?.replaceData(from: entry.url, question: "Restore this backup?")
      }
    }
    return [
      ActionItem("Export...") { [weak self] in self?.exportData() },
      ActionItem("Import...") { [weak self] in self?.importData() },
      .separator(),
      submenu("Restore backup", copies.isEmpty ? [caption("No backups yet")] : copies),
      ActionItem("Back up now") { [weak self] in self?.backUpNow() },
    ]
  }

  private func backUpNow() {
    let isDone = backups.save(store, health)
    say(isDone ? "Backup saved!" : "I could not save a backup.", isGood: isDone)
  }

  private func exportData() {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [.json]
    panel.nameFieldStringValue = "Claude Pet.json"
    panel.message = "The file holds your memory, reminders and health data as plain text."
    NSApp.activate(ignoringOtherApps: true)
    guard panel.runModal() == .OK, let url = panel.url else { return }
    let archive = Archive(created: Date(), memory: store.state, health: health.state)
    do {
      try Archive.write(archive, to: url)
      say("Exported \(archive.summary).", isGood: true)
    } catch { say("I could not export: \(error.localizedDescription)", isGood: false) }
  }

  private func importData() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.json]
    NSApp.activate(ignoringOtherApps: true)
    guard panel.runModal() == .OK, let url = panel.url else { return }
    replaceData(from: url, question: "Import this file?")
  }

  private func replaceData(from url: URL, question: String) {
    let archive: Archive
    switch Archive.read(url) {
    case .success(let found): archive = found
    case .failure(let problem): return say(problem.message, isGood: false)
    }
    let alert = NSAlert()
    alert.messageText = question
    alert.informativeText =
      "From \(archive.created.formatted(date: .abbreviated, time: .shortened)): "
      + "\(archive.summary).\n\nIt replaces what I know now. The current data is kept as a "
      + "backup. Reminders whose time has passed are skipped."
    alert.addButton(withTitle: "Replace")
    alert.addButton(withTitle: "Cancel")
    NSApp.activate(ignoringOtherApps: true)
    guard alert.runModal() == .alertFirstButtonReturn else { return }
    if backups.restore(archive, to: store, health) {
      say("Done! I remember everything again.", isGood: true)
    } else {
      say("I could not back up the current data, so I changed nothing.", isGood: false)
    }
  }

  private func say(_ text: String, isGood: Bool) {
    chat.announce(Chat.News(text: text, mood: isGood ? .happy : .confused))
  }
}
