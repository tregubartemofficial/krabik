import XCTest

@testable import ClaudePet

final class SettingsTests: XCTestCase {
  private var before: [String] = []
  override func setUp() {
    before = Settings.repositories
    Settings.repositories = []
  }
  override func tearDown() { Settings.repositories = before }

  func testWatchingARepository() {
    XCTAssertEqual(Settings.watch("https://github.com/apple/swift"), "apple/swift")
    XCTAssertEqual(Settings.watch(" apple/swift "), "apple/swift")
    XCTAssertEqual(Settings.repositories, ["apple/swift"])
  }

  func testWrongTextIsNotWatched() {
    XCTAssertNil(Settings.watch("https://example.com/apple/swift"))
    XCTAssertNil(Settings.watch(""))
    XCTAssertTrue(Settings.repositories.isEmpty)
  }
}
