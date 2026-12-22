import XCTest

@testable import Krabik

final class GitHubTests: XCTestCase {
  func testRepositoryFromText() {
    for text in [
      "https://github.com/apple/swift", "https://github.com/apple/swift/",
      "https://github.com/apple/swift.git", "git@github.com:apple/swift.git", "apple/swift",
      "  apple/swift\n",
    ] { XCTAssertEqual(GitHub.repository(from: text), "apple/swift", text) }
    XCTAssertEqual(GitHub.repository(from: "https://github.com/a-b/c.d_e"), "a-b/c.d_e")
  }

  func testNotARepository() {
    for text in [
      "", "swift", "https://gitlab.com/apple/swift", "http://github.com/apple/swift",
      "https://github.com/apple", "https://github.com/apple/swift/pulls", "../swift", "a/..",
      "apple/swift?x=1", "look at apple/swift",
    ] { XCTAssertNil(GitHub.repository(from: text), text) }
  }

  func testOnlyGitHubLinksAreOpened() {
    XCTAssertNotNil(GitHub.link("https://github.com/apple/swift/actions/runs/1"))
    for text in [
      "http://github.com/a", "https://github.com.example.com/a", "file:///etc/hosts",
      "https://github.com@example.com/a",
    ] { XCTAssertNil(GitHub.link(text), text) }
  }

  private func pull(
    _ reviews: [(id: String, state: String, by: String)] = [], mergeable: String = "MERGEABLE",
    isDraft: Bool = false
  ) -> PullRequest {
    PullRequest(
      number: 7, title: "Title", url: "https://github.com/a/b/pull/7", isDraft: isDraft,
      mergeable: mergeable, repository: .init(name: "b"),
      latestOpinionatedReviews: .init(
        nodes: reviews.map { .init(id: $0.id, state: $0.state, author: .init(login: $0.by)) }))
  }

  func testNewsAboutMyPullRequests() {
    let gitHub = GitHub()
    func digest(_ pull: PullRequest) -> [String] {
      gitHub.digest([pull], login: "me").map(\.text)
    }
    XCTAssertEqual(digest(pull([("1", "APPROVED", "ann")])), [], "the first look is silent")
    XCTAssertEqual(
      digest(pull([("1", "APPROVED", "ann"), ("2", "CHANGES_REQUESTED", "bob")])),
      ["bob asks for changes in b #7: Title"])
    XCTAssertEqual(digest(pull([("2", "CHANGES_REQUESTED", "bob")])), [], "each review once")
    XCTAssertEqual(digest(pull([("3", "APPROVED", "bob")])), ["bob approved b #7: Title"])
    XCTAssertEqual(digest(pull([("4", "DISMISSED", "bob")])), [])
  }

  func testAConflictIsToldOnceUntilItIsSolved() {
    let gitHub = GitHub()
    func digest(_ mergeable: String, isDraft: Bool = false) -> [String] {
      gitHub.digest([pull(mergeable: mergeable, isDraft: isDraft)], login: "me").map(\.text)
    }
    XCTAssertEqual(digest("MERGEABLE"), [])
    XCTAssertEqual(digest("UNKNOWN"), [])
    XCTAssertEqual(digest("CONFLICTING"), ["b #7 has a conflict: Title"])
    XCTAssertEqual(digest("UNKNOWN"), [])
    XCTAssertEqual(digest("CONFLICTING"), [], "GitHub only checked again")
    XCTAssertEqual(digest("MERGEABLE"), [])
    XCTAssertEqual(digest("CONFLICTING"), ["b #7 has a conflict: Title"])
    XCTAssertEqual(digest("MERGEABLE"), [])
    XCTAssertEqual(digest("CONFLICTING", isDraft: true), [], "drafts are not ready anyway")
  }

  func testStatusOfAPullRequest() {
    XCTAssertEqual(pull().status.words, "waits for a review")
    XCTAssertEqual(pull([("1", "APPROVED", "a")]).status.words, "approved")
    XCTAssertEqual(
      pull([("1", "APPROVED", "a"), ("2", "CHANGES_REQUESTED", "b")]).status.words,
      "changes requested")
    XCTAssertEqual(
      pull([("1", "APPROVED", "a")], mergeable: "CONFLICTING").status.words, "has a conflict")
  }

  private func run(_ id: Int, _ conclusion: String, branch: String = "main", by actor: String = "bot")
    -> WorkflowRun
  {
    WorkflowRun(
      id: id, run_attempt: 1, name: "CI", head_branch: branch, status: "completed",
      conclusion: conclusion, html_url: "https://github.com/a/b/actions/runs/\(id)",
      actor: .init(login: actor))
  }

  func testAlertsForFailuresAndRecovery() {
    let gitHub = GitHub()
    func digest(_ runs: [WorkflowRun]) -> [String] {
      gitHub.digest(runs, of: "a/b", login: "me").map(\.text)
    }
    XCTAssertEqual(digest([run(1, "success")]), [], "the first look is silent")
    XCTAssertEqual(digest([run(2, "failure"), run(1, "success")]), ["b: CI on main failed."])
    XCTAssertEqual(digest([run(2, "failure")]), [], "each run once")
    XCTAssertEqual(digest([run(3, "failure", branch: "x")]), [], "someone else's branch")
    XCTAssertEqual(digest([run(4, "failure", branch: "x", by: "me")]), ["b: CI on x failed."])
    XCTAssertEqual(digest([run(5, "success")]), ["b: CI on main is green again!"])
  }
}
