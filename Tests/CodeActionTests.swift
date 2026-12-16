import XCTest

@testable import ClaudePet

final class CodeActionTests: XCTestCase {
  private func action(_ event: String, _ command: String, _ more: [String: Any] = [:])
    -> CodeAction?
  {
    let json: [String: Any] = ["tool_name": "Bash", "tool_input": ["command": command]]
    return ClaudeEvents.codeAction(for: event, json: json.merging(more) { $1 })
  }

  func testAConflictIsWhatGitReports() {
    let output = "Auto-merging a.txt\nCONFLICT (content): Merge conflict in a.txt\n"
    XCTAssertEqual(
      action("PostToolUseFailure", "git merge dev", ["error": "Exit code 1\n" + output]), .conflict)
    XCTAssertEqual(
      action("PostToolUse", "git pull || true", ["tool_response": ["stdout": output]]), .conflict)
  }

  func testTheWordAloneIsNotAConflict() {
    XCTAssertEqual(action("PreToolUse", "grep -rn conflict Sources"), .code)
    XCTAssertNil(action("PostToolUse", "grep -rn conflict Sources"))
    XCTAssertEqual(action("PreToolUse", "git merge --continue"), .git)
    XCTAssertEqual(action("PostToolUseFailure", "git merge dev", ["error": "Exit code 1"]), .failed)
  }
}
