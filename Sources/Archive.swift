import Foundation

// One file with everything the pet knows: the same format for daily backups, export and import.

/// A saved file that says which format it has. Files from before versions have no number.
protocol VersionedState: Codable {
  static var currentVersion: Int { get }
  var version: Int? { get set }
}

/// Reads and writes one state file. A damaged file is kept aside, never overwritten.
struct StateFile<State: VersionedState> {
  let url: URL

  enum Loaded {
    case missing
    case ok(State)
    case damaged
  }

  func load(now: Date = Date()) -> Loaded {
    guard FileManager.default.fileExists(atPath: url.path) else { return .missing }
    if let data = try? Data(contentsOf: url),
      let saved = try? Archive.decoder.decode(State.self, from: data)
    {
      // Saving would drop what a newer app added, so its file stays next to ours.
      if let version = saved.version, version > State.currentVersion {
        setAside("newer-v\(version)", now, copy: true)
      }
      return .ok(saved)
    }
    setAside("broken", now, copy: false)
    return .damaged
  }

  private func setAside(_ reason: String, _ now: Date, copy: Bool) {
    let target = url.appendingPathExtension("\(reason)-\(Int(now.timeIntervalSince1970))")
    if copy {
      try? FileManager.default.copyItem(at: url, to: target)
    } else {
      try? FileManager.default.moveItem(at: url, to: target)
    }
  }

  func save(_ state: State) {
    var state = state
    state.version = State.currentVersion
    do { try Archive.write(state, to: url) } catch {
      NSLog("Krabik could not save \(url.lastPathComponent): \(error.localizedDescription)")
    }
  }
}

struct Archive: Codable {
  static let format = "krabik"
  static let currentVersion = 1
  static let maxBytes = 5_000_000

  enum Problem: Error, Equatable {
    case notAnArchive, tooNew, unreadable

    var message: String {
      switch self {
      case .notAnArchive: return "This is not a Krabik export, or it is damaged."
      case .tooNew: return "This file was made by a newer Krabik. Update the app first."
      case .unreadable: return "I can't read this file."
      }
    }
  }

  private struct Header: Decodable {
    let format: String
    let version: Int
  }

  var format = Archive.format
  var version = Archive.currentVersion
  let created: Date
  var memory: Store.State
  var health: Health.State

  static var decoder: JSONDecoder {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return decoder
  }

  /// Only the user can read the files: they hold personal data.
  static func write<T: Encodable>(_ value: T, to url: URL) throws {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try encoder.encode(value)
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: url, options: .atomic)
    try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
  }

  static func read(_ url: URL) -> Result<Archive, Problem> {
    let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
    guard size <= maxBytes, let data = try? Data(contentsOf: url) else {
      return .failure(.unreadable)
    }
    return parse(data)
  }

  static func parse(_ data: Data) -> Result<Archive, Problem> {
    guard let header = try? decoder.decode(Header.self, from: data),
      [format, Legacy.archiveFormat].contains(header.format)
    else { return .failure(.notAnArchive) }
    guard header.version <= currentVersion else { return .failure(.tooNew) }
    guard let archive = try? decoder.decode(Archive.self, from: data) else {
      return .failure(.notAnArchive)
    }
    guard (archive.memory.version ?? 0) <= Store.State.currentVersion,
      (archive.health.version ?? 0) <= Health.State.currentVersion
    else { return .failure(.tooNew) }
    return .success(archive)
  }

  var summary: String {
    let memory = "\(memory.facts.count) facts, \(memory.reminders.count) reminders"
    return health.profile == nil && health.days.isEmpty
      ? memory : "\(memory), \(health.days.count) days of health data"
  }
}

/// Daily copies of the memory and the health data.
final class Backups {
  static let kept = 10

  struct Entry: Equatable {
    let url: URL
    let date: Date
  }

  let folder: URL

  init(folder: URL = Store.folder.appendingPathComponent("Backups", isDirectory: true)) {
    self.folder = folder
  }

  private static func formatter(_ format: String) -> DateFormatter {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = format
    return formatter
  }

  /// Newest first. The time comes from the file name, so copying the folder keeps the order.
  var list: [Entry] {
    let files =
      (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil))
      ?? []
    let formatter = Backups.formatter("yyyy-MM-dd-HHmmss")
    return files.filter { $0.pathExtension == "json" }.compactMap { url in
      formatter.date(from: url.deletingPathExtension().lastPathComponent).map {
        Entry(url: url, date: $0)
      }
    }.sorted { $0.date > $1.date }
  }

  @discardableResult
  func save(_ store: Store, _ health: Health, now: Date = Date()) -> Bool {
    guard !store.state.isEmpty || !health.state.isEmpty else { return true }
    let name = Backups.formatter("yyyy-MM-dd-HHmmss").string(from: now)
    let archive = Archive(created: now, memory: store.state, health: health.state)
    do {
      try Archive.write(archive, to: folder.appendingPathComponent("\(name).json"))
    } catch {
      NSLog("Krabik could not save a backup: \(error.localizedDescription)")
      return false
    }
    for old in list.dropFirst(Backups.kept) { try? FileManager.default.removeItem(at: old.url) }
    return true
  }

  func saveDaily(_ store: Store, _ health: Health, now: Date = Date()) {
    if let last = list.first, Calendar.current.isDate(last.date, inSameDayAs: now) { return }
    save(store, health, now: now)
  }

  /// The newest copy that can still be read.
  func newest() -> Archive? {
    for entry in list {
      if case .success(let archive) = Archive.read(entry.url) { return archive }
    }
    return nil
  }

  /// "Forget everything" must not leave the facts in the copies.
  func eraseFacts() {
    for entry in list {
      guard case .success(var archive) = Archive.read(entry.url) else { continue }
      archive.memory.facts = []
      try? Archive.write(archive, to: entry.url)
    }
  }

  /// Replaces the current data. What was there before becomes one more backup; without it
  /// nothing is replaced.
  func restore(_ archive: Archive, to store: Store, _ health: Health, now: Date = Date()) -> Bool {
    guard save(store, health, now: now) else { return false }
    store.replace(with: archive.memory, now: now)
    health.replace(with: archive.health)
    return true
  }
}
