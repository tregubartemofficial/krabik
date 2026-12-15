import XCTest

@testable import ClaudePet

final class FrameClockTests: XCTestCase {
  func testModes() {
    XCTAssertTrue(FrameMode.auto.allowsInBetween(lowPower: false, isHot: false))
    XCTAssertFalse(FrameMode.auto.allowsInBetween(lowPower: true, isHot: false))
    XCTAssertFalse(FrameMode.auto.allowsInBetween(lowPower: false, isHot: true))
    XCTAssertTrue(FrameMode.smooth.allowsInBetween(lowPower: true, isHot: true))
    XCTAssertFalse(FrameMode.saving.allowsInBetween(lowPower: false, isHot: false))
  }

  func testDrawsInBetweenOnlyWhileMovingAndSlowsDownAfterAPause() {
    var isMoving = false
    var log = ""
    let clock = FrameClock(
      onStep: {
        log += "S"
        return isMoving
      }, onInBetween: { log += "-" })

    for _ in 0..<3 { clock.fire() }
    XCTAssertEqual(log, "SSS")
    XCTAssertFalse(clock.isFast)

    isMoving = true
    log = ""
    for _ in 0..<4 { clock.fire() }
    XCTAssertEqual(log, "S-S-")
    XCTAssertTrue(clock.isFast)

    isMoving = false
    log = ""
    var fires = 0
    while clock.isFast {
      clock.fire()
      fires += 1
    }
    XCTAssertEqual(log, String(repeating: "S", count: FrameClock.calmSteps))
    XCTAssertEqual(fires, FrameClock.calmSteps * 2 - 1, "steps stay 30 a second in the pause")
  }
}
