import XCTest

@testable import Krabik

final class HookSetupTests: FolderTestCase {
  func testInstallAndRemoveKeepOtherHooks() throws {
    let settings = try file("settings.json")
    XCTAssertEqual(HookSetup.status(at: settings), .missing)
    try Data(#"{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"mine"}]}]}}"#.utf8)
      .write(to: settings)
    XCTAssertEqual(HookSetup.status(at: settings), .missing)
    try HookSetup.apply(.install, to: settings)
    XCTAssertEqual(HookSetup.status(at: settings), .connected)
    try HookSetup.apply(.remove, to: settings)
    XCTAssertEqual(HookSetup.status(at: settings), .missing)
    XCTAssertTrue(try String(contentsOf: settings, encoding: .utf8).contains("mine"))
  }

  func testNewFileAndNoChange() throws {
    let settings = folder.appendingPathComponent("new/settings.json")
    XCTAssertNil(try HookSetup.apply(.remove, to: settings))
    XCTAssertFalse(FileManager.default.fileExists(atPath: settings.path))
    XCTAssertNil(try HookSetup.apply(.install, to: settings))
    XCTAssertEqual(HookSetup.status(at: settings), .connected)
    let first = try String(contentsOf: settings, encoding: .utf8)
    XCTAssertNil(try HookSetup.apply(.install, to: settings))
    XCTAssertEqual(try String(contentsOf: settings, encoding: .utf8), first)
  }

  func testKeepsOrderModeAndBackup() throws {
    let old = "{\n  \"zebra\": \"a/b ї\",\n  \"apple\": [\n    1\n  ]\n}\n"
    let settings = try file("settings.json", old)
    try FileManager.default.setAttributes([.posixPermissions: 0o640], ofItemAtPath: settings.path)
    let backup = try XCTUnwrap(HookSetup.apply(.install, to: settings))
    XCTAssertEqual(try String(contentsOf: backup, encoding: .utf8), old)
    try HookSetup.apply(.remove, to: settings, now: .distantFuture)
    XCTAssertEqual(try String(contentsOf: settings, encoding: .utf8), old)
    let mode = try FileManager.default.attributesOfItem(atPath: settings.path)[.posixPermissions]
    XCTAssertEqual(mode as? Int, 0o640)
  }

  func testLinkStaysALink() throws {
    let target = try file("dotfile.json", "{}")
    let link = folder.appendingPathComponent("settings.json")
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)
    try HookSetup.apply(.install, to: link)
    XCTAssertNoThrow(try FileManager.default.destinationOfSymbolicLink(atPath: link.path))
    XCTAssertEqual(HookSetup.status(at: target), .connected)
  }

  func testDamagedFileIsNotTouched() throws {
    for text in ["{oops", "[]", #"{"hooks":[]}"#] {
      let settings = try file("bad.json", text)
      XCTAssertThrowsError(try HookSetup.apply(.install, to: settings))
      XCTAssertEqual(try String(contentsOf: settings, encoding: .utf8), text)
    }
  }

  func testOnlyAnApplicationsFolderCounts() {
    for folder in HookSetup.appFolders {
      XCTAssertTrue(HookSetup.isInstalled(URL(fileURLWithPath: "\(folder)/Krabik.app")))
    }
    for path in ["/Volumes/Krabik/Krabik.app", "/Applications/Krabik 2.app"] {
      XCTAssertFalse(HookSetup.isInstalled(URL(fileURLWithPath: path)))
    }
  }

  func testIncompleteAndUnreadable() throws {
    let some = #"{"hooks":{"Stop":[{"hooks":[{"command":"x/\#(HookSetup.mark) --hook"}]}]}}"#
    XCTAssertEqual(HookSetup.status(at: try file("some.json", some)), .incomplete)
    XCTAssertEqual(HookSetup.status(at: try file("bad.json", "{oops")), .unreadable)
  }
}
