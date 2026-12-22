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

/// An open pull request of the user.
struct PullRequest: Decodable {
  struct Repository: Decodable { let name: String }
  struct Author: Decodable { let login: String }
  struct Review: Decodable {
    let id: String
    let state: String
    let author: Author?
  }
  struct Reviews: Decodable { let nodes: [Review] }

  let number: Int
  let title: String
  let url: String
  let isDraft: Bool
  let mergeable: String
  let repository: Repository
  /// The last word of each reviewer: approved, changes requested or dismissed.
  let latestOpinionatedReviews: Reviews?

  var reviews: [Review] { latestOpinionatedReviews?.nodes ?? [] }
  var hasConflict: Bool { mergeable == "CONFLICTING" }
  var needsChanges: Bool { reviews.contains { $0.state == "CHANGES_REQUESTED" } }
  var isApproved: Bool { !needsChanges && reviews.contains { $0.state == "APPROVED" } }

  /// For the menu, the most urgent first.
  var status: (sign: String, words: String) {
    if hasConflict { return ("⚠️", "has a conflict") }
    if needsChanges { return ("✏️", "changes requested") }
    if isApproved { return ("✅", "approved") }
    return isDraft ? ("📝", "draft") : ("⏳", "waits for a review")
  }

  static let query = """
    { viewer { pullRequests(first: 50, states: OPEN, orderBy: {field: UPDATED_AT, direction: DESC}) {
      nodes { number title url isDraft mergeable repository { name }
        latestOpinionatedReviews(first: 20) { nodes { id state author { login } } } } } } }
    """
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
  private struct Repository: Decodable { let full_name: String }
  private struct Mine: Decodable {
    struct Answer: Decodable { let viewer: Viewer }
    struct Viewer: Decodable { let pullRequests: List }
    struct List: Decodable { let nodes: [PullRequest] }
    let data: Answer
  }
  private struct User: Decodable { let login: String }

  private(set) var latest: [String: [WorkflowRun]] = [:]
  private(set) var reviews: [ReviewRequest] = []
  private(set) var pulls: [PullRequest] = []
  private(set) var problem: String?

  private let queue = DispatchQueue(label: "krabik.github")
  private(set) var login: String?
  private var seenRuns: [String: Set<String>] = [:]
  private var broken: Set<String> = []
  private var seenReviews: Set<String>?
  /// The reviews of the user's own pull requests, and which of those have a conflict.
  private var seenOpinions: Set<String>?
  private var conflicts: Set<String> = []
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
    Tool.find("gh")
  }

  /// One line for the tour.
  var status: String {
    if GitHub.tool == nil { return "Not connected yet" }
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

  /// News about the user's own pull requests.
  func digest(_ pulls: [PullRequest], login: String) -> [GitHubAlert] {
    let isFirstLook = seenOpinions == nil
    var alerts: [GitHubAlert] = []
    for pull in pulls {
      let name = "\(pull.repository.name) #\(pull.number)"
      func add(_ text: String, isGood: Bool) {
        guard !isFirstLook else { return }
        alerts.append(
          GitHubAlert(text: "\(text): \(pull.title)", link: GitHub.link(pull.url), isGood: isGood))
      }
      for review in pull.reviews where seenOpinions?.contains(review.id) != true {
        seenOpinions = (seenOpinions ?? []).union([review.id])
        guard review.author?.login != login else { continue }
        let who = review.author?.login ?? "Someone"
        if review.state == "APPROVED" { add("\(who) approved \(name)", isGood: true) }
        if review.state == "CHANGES_REQUESTED" {
          add("\(who) asks for changes in \(name)", isGood: false)
        }
      }
      // GitHub needs a moment to find out. "UNKNOWN" is not news.
      if pull.hasConflict {
        if conflicts.insert(pull.url).inserted && !pull.isDraft {
          add("\(name) has a conflict", isGood: false)
        }
      } else if pull.mergeable == "MERGEABLE" {
        conflicts.remove(pull.url)
      }
    }
    seenOpinions = seenOpinions ?? []
    return alerts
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
      let mine = self.get(Mine.self, "graphql", ["-f", "query=\(PullRequest.query)"])
      DispatchQueue.main.async {
        self.isBusy = false
        self.login = login
        let missing = runs.filter { $0.1 == nil }.map(\.0)
        self.problem =
          login == nil
          ? GitHub.tool == nil ? "GitHub is not connected" : "Can't reach GitHub, or you are not signed in"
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
        if let pulls = mine?.data.viewer.pullRequests.nodes {
          alerts += self.digest(pulls, login: login)
          self.pulls = pulls
        }
        done(alerts)
      }
    }
  }

  /// The repositories the user worked on last, to choose from.
  func recent(done: @escaping ([String]) -> Void) {
    queue.async {
      let all = self.get(
        [Repository].self,
        "user/repos?sort=pushed&per_page=25&affiliation=owner,collaborator,organization_member")
      DispatchQueue.main.async { done((all ?? []).map(\.full_name)) }
    }
  }

  private func get<T: Decodable>(_ type: T.Type, _ path: String, _ options: [String] = []) -> T? {
    guard let gh = GitHub.tool else { return nil }
    guard let output = Tool.run(gh, ["api", path] + options, seconds: 20), output.isDone else { return nil }
    return try? JSONDecoder().decode(type, from: Data(output.text.utf8))
  }
}
