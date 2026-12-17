import XCTest

@testable import Krabik

final class LegacyTests: FolderTestCase {
  func testFilesAreCopiedButNeverReplaced() throws {
    let old = folder.appendingPathComponent("old")
    let new = folder.appendingPathComponent("new")
    try FileManager.default.createDirectory(
      at: old.appendingPathComponent("Backups"), withIntermediateDirectories: true)
    for name in ["state.json", "health.json", "Backups/a.json"] { _ = try file("old/\(name)", "old") }
    try FileManager.default.createDirectory(at: new, withIntermediateDirectories: true)
    let health = try file("new/health.json", "new")
    Legacy.copyFiles(from: old, to: new)
    for name in ["state.json", "Backups/a.json"] {
      XCTAssertEqual(try String(contentsOf: new.appendingPathComponent(name), encoding: .utf8), "old")
    }
    XCTAssertEqual(try String(contentsOf: health, encoding: .utf8), "new")
    XCTAssertTrue(FileManager.default.fileExists(atPath: old.appendingPathComponent("state.json").path))
  }

  func testSettingsKeepTheOldLanguage() throws {
    let name = "KrabikLegacyTests"
    let new = try XCTUnwrap(UserDefaults(suiteName: name))
    defer { new.removePersistentDomain(forName: name) }
    new.removePersistentDomain(forName: name)
    Legacy.copySettings([:], to: new)
    XCTAssertNil(new.string(forKey: "homeLanguage"))
    new.set(4, forKey: "size")
    Legacy.copySettings(["size": 3, "playSeconds": 75510], to: new)
    XCTAssertEqual(new.integer(forKey: "size"), 4)
    XCTAssertEqual(new.integer(forKey: "playSeconds"), 75510)
    XCTAssertEqual(new.string(forKey: "homeLanguage"), "Ukrainian")
  }

  func testInstallReplacesTheOldHooks() throws {
    let old = #"{"hooks":{"Stop":[{"hooks":[{"command":"\#(Legacy.mark) --hook"}]},{"hooks":[{"command":"mine"}]}]}}"#
    let settings = try file("settings.json", old)
    try HookSetup.apply(.install, to: settings)
    let text = try String(contentsOf: settings, encoding: .utf8)
    XCTAssertFalse(text.contains("Claude Pet.app"))
    XCTAssertTrue(text.contains("mine"))
    XCTAssertEqual(HookSetup.status(at: settings), .connected)
  }
}
