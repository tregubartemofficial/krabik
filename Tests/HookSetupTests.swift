import XCTest

@testable import ClaudePet

final class HookSetupTests: FolderTestCase {
  private func runScript(_ action: String, on settings: URL) throws {
    let script = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
      .deletingLastPathComponent().appendingPathComponent("hooks.py")
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
    process.arguments = [script.path, action]
    process.environment = ["CLAUDE_SETTINGS": settings.path]
    process.standardOutput = FileHandle.nullDevice
    try process.run()
    process.waitUntilExit()
    XCTAssertEqual(process.terminationStatus, 0)
  }

  func testStatusFollowsTheScript() throws {
    let settings = try file("settings.json")
    XCTAssertEqual(HookSetup.status(at: settings), .missing)
    try Data(#"{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"mine"}]}]}}"#.utf8)
      .write(to: settings)
    XCTAssertEqual(HookSetup.status(at: settings), .missing)
    try runScript("install", on: settings)
    XCTAssertEqual(HookSetup.status(at: settings), .connected)
    try runScript("remove", on: settings)
    XCTAssertEqual(HookSetup.status(at: settings), .missing)
    XCTAssertTrue(try String(contentsOf: settings, encoding: .utf8).contains("mine"))
  }

  func testOnlyAnApplicationsFolderCounts() {
    for folder in HookSetup.appFolders {
      XCTAssertTrue(HookSetup.isInstalled(URL(fileURLWithPath: "\(folder)/Claude Pet.app")))
    }
    for path in ["/Volumes/Claude Pet/Claude Pet.app", "/Applications/Claude Pet 2.app"] {
      XCTAssertFalse(HookSetup.isInstalled(URL(fileURLWithPath: path)))
    }
  }

  func testIncompleteAndUnreadable() throws {
    let some = #"{"hooks":{"Stop":[{"hooks":[{"command":"x/\#(HookSetup.mark) --hook"}]}]}}"#
    XCTAssertEqual(HookSetup.status(at: try file("some.json", some)), .incomplete)
    XCTAssertEqual(HookSetup.status(at: try file("bad.json", "{oops")), .unreadable)
  }
}
