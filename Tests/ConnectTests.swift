import XCTest

@testable import Krabik

final class ConnectTests: FolderTestCase {
  func testShellPathIgnoresGreetings() {
    XCTAssertEqual(Tool.shellPath(in: "Hello!\n\nkrabik-path:/a:/b\nbye"), "/a:/b")
    XCTAssertNil(Tool.shellPath(in: "Hello!"))
    XCTAssertNil(Tool.shellPath(in: "krabik-path:"))
  }

  func testSignedIn() {
    XCTAssertEqual(ClaudeAccount.parse(#"{"loggedIn": true, "email": "x"}"#), true)
    XCTAssertEqual(ClaudeAccount.parse(#"{"loggedIn": false}"#), false)
    XCTAssertNil(ClaudeAccount.parse("error: unknown command 'auth'"))
  }

  func testScriptsAreValidShell() throws {
    for connect in [Connect.claude, .gitHub] {
      let script = try file("\(connect).command", connect.script)
      XCTAssertTrue(connect.script.hasPrefix("#!/bin/bash\n"))
      XCTAssertEqual(Tool.run("/bin/bash", ["-n", script.path], seconds: 10)?.isDone, true)
    }
  }

  func testLanguageNames() {
    XCTAssertEqual(Settings.languageName("uk-UA"), "Ukrainian")
    XCTAssertEqual(Settings.languageName("en-US"), "English")
    XCTAssertTrue(Settings.languages.contains("Ukrainian"))
  }
}
