import Foundation

struct ClaudeEvent: Codable {
  let event: String
  let project: String
  let session: String
  let time: Double
}

final class ClaudeEvents {
  enum News {
    case finished(project: String)
    case needsYou(project: String)
  }

  static let folder = Store.folder.appendingPathComponent("events", isDirectory: true)
  static let longTask: Double = 20
  static let staleAfter: Double = 60
  static let maxWaiting = 100

  private var started: [String: Double] = [:]
  private var lastAsk: [String: Double] = [:]

  static func recordFromHook(_ input: Data, folder: URL = ClaudeEvents.folder) {
    guard let json = try? JSONSerialization.jsonObject(with: input) as? [String: Any],
      let name = json["hook_event_name"] as? String,
      let waiting = try? FileManager.default.contentsOfDirectory(atPath: folder.path),
      waiting.count < maxWaiting
    else { return }
    let path = json["cwd"] as? String ?? ""
    let event = ClaudeEvent(
      event: name, project: (path as NSString).lastPathComponent,
      session: json["session_id"] as? String ?? "", time: Date().timeIntervalSince1970)
    let file = folder.appendingPathComponent("\(event.time)-\(getpid()).json")
    try? JSONEncoder().encode(event).write(to: file, options: .atomic)
  }

  func prepare() {
    try? FileManager.default.createDirectory(
      at: ClaudeEvents.folder, withIntermediateDirectories: true)
  }

  func poll(folder: URL = ClaudeEvents.folder) -> [News] {
    let files =
      (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil))
      ?? []
    let events = files.filter { $0.pathExtension == "json" }.compactMap { file -> ClaudeEvent? in
      defer { try? FileManager.default.removeItem(at: file) }
      return (try? Data(contentsOf: file)).flatMap {
        try? JSONDecoder().decode(ClaudeEvent.self, from: $0)
      }
    }
    return events.sorted { $0.time < $1.time }.compactMap(digest)
  }

  private func digest(_ event: ClaudeEvent) -> News? {
    let isFresh = Date().timeIntervalSince1970 - event.time < ClaudeEvents.staleAfter
    switch event.event {
    case "UserPromptSubmit":
      started[event.session] = event.time
      return nil
    case "Stop":
      guard let start = started.removeValue(forKey: event.session) else { return nil }
      return isFresh && event.time - start >= ClaudeEvents.longTask
        ? .finished(project: event.project) : nil
    case "PermissionRequest", "Notification":
      defer { lastAsk[event.session] = event.time }
      return isFresh && event.time - (lastAsk[event.session] ?? 0) > 10
        ? .needsYou(project: event.project) : nil
    default: return nil
    }
  }
}
