import Foundation

struct Limit: Equatable {
  let name: String
  let percent: Int
  let resets: String?

  var isSession: Bool { name.lowercased().contains("session") }
  var bar: String {
    let filled = min(10, max(0, Int((Double(percent) / 10).rounded())))
    return String(repeating: "▓", count: filled) + String(repeating: "░", count: 10 - filled)
  }
  var line: String {
    "\(bar) \(percent)%  \(name)" + (resets.map { ", resets \($0)" } ?? "")
  }
}

final class Limits {
  static let interval = 300
  static let warnings = [80, 95]
  static let freshBelow = 50

  private(set) var all: [Limit] = []
  private(set) var problem: String?
  private var warned: [String: Int] = [:]
  private var isBusy = false

  var session: Limit? { all.first(where: \.isSession) }
  var summary: String? {
    all.isEmpty
      ? nil
      : all.map { "\($0.name) \($0.percent)% used" + ($0.resets.map { ", resets \($0)" } ?? "") }
        .joined(separator: "; ")
  }

  static func parse(_ text: String) -> [Limit] {
    let pattern = try! NSRegularExpression(
      pattern: #"^Current (.+?): (\d+)% used(?:.*?resets (.+?)(?: \([^)]*\))?)?\s*$"#,
      options: .anchorsMatchLines)
    let source = text as NSString
    return pattern.matches(in: text, range: NSRange(location: 0, length: source.length)).map {
      let resets = $0.range(at: 3)
      let name = source.substring(with: $0.range(at: 1))
      return Limit(
        name: name.prefix(1).uppercased() + name.dropFirst(),
        percent: Int(source.substring(with: $0.range(at: 2))) ?? 0,
        resets: resets.location == NSNotFound ? nil : source.substring(with: resets))
    }
  }

  static func energy(_ percent: Int?) -> Energy {
    guard let percent else { return .full }
    return percent >= warnings[1] ? .empty : percent >= warnings[0] ? .low : .full
  }

  static func isRecharged(from old: Int?, to new: Int?) -> Bool {
    guard let old, let new else { return false }
    return old >= warnings[0] && new < freshBelow
  }

  func digest(_ limits: [Limit]) -> [String] {
    limits.compactMap { limit in
      let reached = Limits.warnings.last { limit.percent >= $0 }
      defer { warned[limit.name] = reached }
      guard let reached, reached > warned[limit.name] ?? 0 else { return nil }
      let resets = limit.resets.map { " It resets \($0)." } ?? ""
      return "Claude limit: \(limit.percent)% of the \(limit.name.lowercased()) is used.\(resets)"
    }
  }

  func poll(done: @escaping ([String]) -> Void) {
    guard !isBusy else { return }
    guard let claude = Brain.findClaude() else {
      problem = "Claude Code is not installed"
      return
    }
    isBusy = true
    DispatchQueue.global().async {
      let process = Process()
      let output = Pipe()
      process.executableURL = URL(fileURLWithPath: claude)
      process.arguments = [
        "-p", "/usage", "--tools", "", "--setting-sources", "", "--strict-mcp-config",
        "--no-session-persistence",
      ]
      process.currentDirectoryURL = FileManager.default.temporaryDirectory
      process.standardInput = FileHandle.nullDevice
      process.standardOutput = output
      process.standardError = FileHandle.nullDevice
      var text = ""
      if (try? process.run()) != nil {
        let watchdog = DispatchWorkItem { process.terminate() }
        DispatchQueue.global().asyncAfter(deadline: .now() + 30, execute: watchdog)
        text = String(
          decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        watchdog.cancel()
      }
      let limits = Limits.parse(text)
      DispatchQueue.main.async {
        self.isBusy = false
        self.problem = limits.isEmpty ? "Can't read the limits right now" : nil
        guard !limits.isEmpty else { return done([]) }
        self.all = limits
        done(self.digest(limits))
      }
    }
  }
}
