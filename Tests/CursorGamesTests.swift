import XCTest

@testable import ClaudePet

final class CursorGamesTests: XCTestCase {
  private let before = (Settings.playfulness, Settings.muted)
  private var pet: Pet!

  override func setUp() {
    Settings.muted = []
    pet = Pet(progress: Progress(store: nil))
  }
  override func tearDown() { (Settings.playfulness, Settings.muted) = before }

  /// Holds the cursor beside the pet, where it offers its hand.
  private func holdHand() -> Moment? {
    pet.moment = nil
    pet.cursor = NSPoint(x: pet.x + pet.width * 1.5, y: pet.y + pet.height * 0.4)
    for _ in 0..<40 where pet.moment == nil {
      pet.ticks += 1
      pet.watchCursor(moved: 0, hovering: false)
    }
    return pet.moment
  }

  func testComingCloseIsAHighFive() {
    XCTAssertEqual(holdHand(), .highFive)
    for _ in 0..<20 { _ = pet.stepMoment(.highFive) }
    XCTAssertNotNil(pet.momentHit)

    pet.start(.highFive, aim: 1)
    pet.cursor = NSPoint(x: pet.x + pet.width * 4, y: pet.y)
    for _ in 0..<20 { _ = pet.stepMoment(.highFive) }
    XCTAssertNil(pet.momentHit)
  }

  func testCalmWaitsLonger() {
    for (level, wait) in [(Playfulness.normal, 900), (.calm, 9000)] {
      Settings.playfulness = level
      pet.cursorMemory = CursorMemory()
      XCTAssertEqual(holdHand(), .highFive)
      pet.ticks += wait - 100
      XCTAssertNotEqual(holdHand(), .highFive, "\(level)")
      pet.cursorMemory.restUntil = 0
      pet.ticks += 200
      XCTAssertEqual(holdHand(), .highFive, "\(level)")
    }
  }
}
