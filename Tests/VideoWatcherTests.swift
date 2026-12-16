import XCTest

@testable import ClaudePet

final class VideoWatcherTests: XCTestCase {
  private let screen = NSRect(x: 0, y: 0, width: 1728, height: 1117)
  private var watcher = VideoWatcher()

  private func watches(_ frames: NSRect..., playing: Set<pid_t> = [7]) -> Bool {
    let windows = frames.enumerated().map {
      VideoWatcher.Window(id: $0.offset + 1, owner: 7, frame: $0.element)
    }
    return watcher.isWatching(windows: windows, screen: screen, top: 32, players: { playing })
  }

  func testVideoOnTheFullScreen() {
    XCTAssertTrue(watches(screen))
    XCTAssertTrue(watches(NSRect(x: 0, y: 0, width: 1728, height: 1084)), "below the notch")
  }

  func testVideoInANormalWindow() {
    XCTAssertFalse(watches(NSRect(x: 0, y: 82, width: 1728, height: 1002)), "above the Dock")
    XCTAssertFalse(watches(NSRect(x: 200, y: 200, width: 800, height: 600), screen))
  }

  func testFullScreenWithoutAVideo() {
    XCTAssertFalse(watches(screen, playing: []))
    XCTAssertFalse(watches(screen, playing: [8]), "another app plays it")
  }

  func testSmallPanelInFrontDoesNotMatter() {
    XCTAssertTrue(watches(NSRect(x: 0, y: 1076, width: 1728, height: 41), screen))
  }

  func testVideoOnAnotherScreen() {
    XCTAssertFalse(watches(screen.offsetBy(dx: 1728, dy: 0)))
  }

  func testPauseKeepsThePetAwayUntilTheFullScreenEnds() {
    XCTAssertTrue(watches(screen))
    XCTAssertTrue(watches(screen, playing: []))
    XCTAssertFalse(watches(NSRect(x: 100, y: 100, width: 900, height: 700), playing: []))
    XCTAssertFalse(watches(screen, playing: []))
  }
}
