import XCTest

@testable import ClaudePet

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
