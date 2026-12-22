import XCTest

@testable import Krabik

final class MotionTests: PetTestCase {
  override func setUp() { Settings.motion = .reduced }
  override func tearDown() { Settings.motion = .system }

  func testFollowsMacOSUnlessToldOtherwise() {
    XCTAssertTrue(Motion.system.isReduced(system: true))
    XCTAssertFalse(Motion.system.isReduced(system: false))
    XCTAssertFalse(Motion.full.isReduced(system: true))
    XCTAssertTrue(Motion.reduced.isReduced(system: false))
    XCTAssertFalse(FrameMode.isInBetweenAllowed)
  }

  func testThePetStaysInPlaceAndStartsNothing() {
    let pet = Pet(progress: Progress(store: nil))
    pet.isOnScreen = { true }
    pet.nextActivity = 0
    pet.nextMicro = 0
    let x = pet.x
    let far = NSPoint(x: -9999, y: -9999)
    for _ in 0..<3000 {
      pet.tick(cursor: far, idleSeconds: 5)
      XCTAssertNil(pet.moment)
      XCTAssertNil(pet.activity)
    }
    pet.react(to: .testStarted)
    XCTAssertNil(pet.moment)
    XCTAssertEqual(pet.x, x)
  }

  func testItStillDoesWhatTheUserAsksFor() {
    let pet = Pet(progress: Progress(store: nil))
    pet.perform("Dance")
    XCTAssertGreaterThan(pet.danceTicks, 0)
    pet.start(.coffee)
    pet.tick(cursor: .zero, idleSeconds: 0)
    XCTAssertEqual(pet.activity, .coffee)
    XCTAssertEqual(pet.view.accessibilityValue() as? String, pet.doing)
  }
}
