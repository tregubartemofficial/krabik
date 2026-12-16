import Cocoa

struct WorkflowRun: Decodable {
  struct Actor: Decodable { let login: String }
  let id: Int
  let run_attempt: Int
  let name: String?
  let head_branch: String?
  let status: String
  let conclusion: String?
  let html_url: String
  let actor: Actor?

  var key: String { "\(id)-\(run_attempt)" }
  var line: String { "\(name ?? "CI") on \(head_branch ?? "?")" }
  var isFailure: Bool { ["failure", "timed_out", "startup_failure"].contains(conclusion ?? "") }
}

struct ReviewRequest: Decodable {
  let number: Int
  let title: String
  let html_url: String
  let repository_url: String

  var repository: String { repository_url.components(separatedBy: "/").last ?? "" }
}

struct GitHubAlert {
  let text: String
  let link: URL?
  let isGood: Bool
}

final class GitHub {
  static let interval = 90
  static let mainBranches: Set<String> = ["dev", "stage", "staging", "prod", "main", "master"]

  private struct Runs: Decodable { let workflow_runs: [WorkflowRun] }
  private struct Reviews: Decodable { let items: [ReviewRequest] }
  private struct User: Decodable { let login: String }

  private(set) var latest: [String: [WorkflowRun]] = [:]
  private(set) var reviews: [ReviewRequest] = []
  private(set) var problem: String?

  private let queue = DispatchQueue(label: "claude-pet.github")
  private(set) var login: String?
  private var seenRuns: [String: Set<String>] = [:]
  private var broken: Set<String> = []
  private var seenReviews: Set<String>?
  private var isBusy = false

  static func link(_ address: String) -> URL? {
    guard let url = URL(string: address), url.scheme == "https", url.host == "github.com"
    else { return nil }
    return url
  }

  static func repository(from text: String) -> String? {
    let pattern = #"^(?:https://github\.com/|git@github\.com:)?([\w.-]+/[\w.-]+?)(?:\.git)?/?$"#
    let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let expression = try? NSRegularExpression(pattern: pattern),
      let match = expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
      let range = Range(match.range(at: 1), in: text), !text.contains("..")
    else { return nil }
    return String(text[range])
  }

  static var tool: String? {
    ["/opt/homebrew/bin/gh", "/usr/local/bin/gh"]
      .first(where: FileManager.default.isExecutableFile(atPath:))
  }

  /// One line for the tour.
  var status: String {
    if GitHub.tool == nil { return "⚠️ gh is not installed. Run: brew install gh, then gh auth login" }
    if !Settings.watchGitHub { return "Turned off in Settings" }
    if let problem { return "⚠️ \(problem)" }
    guard let login else { return "Checking..." }
    let count = Settings.repositories.count
    return "✅ Signed in as \(login). Repositories watched: \(count)"
  }

  // MARK: Alerts

  func digest(_ runs: [WorkflowRun], of repository: String, login: String) -> [GitHubAlert] {
    let finished = runs.filter { $0.status == "completed" }
    defer { seenRuns[repository, default: []].formUnion(finished.map(\.key)) }
    let name = repository.components(separatedBy: "/").last ?? repository
    let isFirstLook = seenRuns[repository] == nil
    if isFirstLook {
      for run in GitHub.newestPerLine(finished) where run.isFailure {
        broken.insert("\(repository) \(run.line)")
      }
      return []
    }
    return finished.reversed().compactMap { run in
      let isMine = run.actor?.login == login
      let isMain = GitHub.mainBranches.contains(run.head_branch ?? "")
      guard seenRuns[repository]?.contains(run.key) != true, isMine || isMain else { return nil }
      let line = "\(repository) \(run.line)"
      if run.isFailure {
        broken.insert(line)
        return GitHubAlert(
          text: "\(name): \(run.line) failed.", link: GitHub.link(run.html_url), isGood: false)
      }
      guard run.conclusion == "success", broken.remove(line) != nil else { return nil }
      return GitHubAlert(
        text: "\(name): \(run.line) is green again!", link: GitHub.link(run.html_url), isGood: true)
    }
  }

  func digest(_ requests: [ReviewRequest]) -> [GitHubAlert] {
    defer { seenReviews = Set(requests.map(\.html_url)) }
    guard let seen = seenReviews else { return [] }
    return requests.filter { !seen.contains($0.html_url) }.map {
      GitHubAlert(
        text: "Review requested in \($0.repository): \($0.title)", link: GitHub.link($0.html_url),
        isGood: false)
    }
  }

  static func newestPerLine(_ runs: [WorkflowRun]) -> [WorkflowRun] {
    var lines: Set<String> = []
    return runs.filter { lines.insert($0.line).inserted }
  }

  // MARK: Polling

  func poll(_ repositories: [String], done: @escaping ([GitHubAlert]) -> Void) {
    guard !isBusy else { return }
    isBusy = true
    queue.async {
      let login = self.login ?? self.get(User.self, "user")?.login
      let runs = repositories.map { repository in
        (repository, self.get(Runs.self, "repos/\(repository)/actions/runs?per_page=50"))
      }
      let reviews = self.get(
        Reviews.self,
        "search/issues?per_page=30&q=is:open+is:pr+review-requested:@me+archived:false")
      DispatchQueue.main.async {
        self.isBusy = false
        self.login = login
        let missing = runs.filter { $0.1 == nil }.map(\.0)
        self.problem =
          login == nil
          ? "Can't reach GitHub. Is gh installed and signed in?"
          : missing.isEmpty ? nil : "Can't read \(missing.joined(separator: ", "))"
        guard let login else { return }
        var alerts: [GitHubAlert] = []
        for case (let repository, let answer?) in runs {
          alerts += self.digest(answer.workflow_runs, of: repository, login: login)
          self.latest[repository] = GitHub.newestPerLine(
            answer.workflow_runs.filter { GitHub.mainBranches.contains($0.head_branch ?? "") })
        }
        self.latest = self.latest.filter { repositories.contains($0.key) }
        if let reviews {
          alerts += self.digest(reviews.items)
          self.reviews = reviews.items
        }
        done(alerts)
      }
    }
  }

  private func get<T: Decodable>(_ type: T.Type, _ path: String) -> T? {
    guard let gh = GitHub.tool else { return nil }
    let process = Process()
    let output = Pipe()
    process.executableURL = URL(fileURLWithPath: gh)
    process.arguments = ["api", path]
    process.currentDirectoryURL = FileManager.default.temporaryDirectory
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice
    guard (try? process.run()) != nil else { return nil }
    let watchdog = DispatchWorkItem { process.terminate() }
    DispatchQueue.global().asyncAfter(deadline: .now() + 20, execute: watchdog)
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    watchdog.cancel()
    guard process.terminationStatus == 0 else { return nil }
    return try? JSONDecoder().decode(type, from: data)
  }
}
