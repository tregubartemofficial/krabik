import XCTest

@testable import ClaudePet

final class PaperPlaneTests: XCTestCase {
  private let area = NSRect(x: 0, y: 50, width: 1000, height: 700)

  func testGlidesLandsAndFadesAway() {
    for (x, vx) in [(200, 8), (950, 10), (50, -10)] as [(CGFloat, CGFloat)] {
      var plane = PaperPlane(at: NSPoint(x: x, y: 110), vx: vx, vy: 5)
      var flight = 0
      while plane.landedTicks == 0 && flight < 1000 {
        plane.step(in: area)
        flight += 1
        XCTAssertTrue(plane.toy.x >= area.minX && plane.toy.x <= area.maxX)
      }
      XCTAssertGreaterThan(flight, 40)
      XCTAssertLessThan(flight, 300)
      XCTAssertEqual(plane.toy.y, area.minY)
      XCTAssertEqual(plane.opacity, 1)
      for _ in 0..<(PaperPlane.restTicks + 10) { plane.step(in: area) }
      XCTAssertLessThan(plane.opacity, 1)
      XCTAssertFalse(plane.isGone)
      for _ in 0..<PaperPlane.fadeTicks { plane.step(in: area) }
      XCTAssertTrue(plane.isGone)
    }
  }

  func testThePetThrowsToTheAimedSideAndDoesNotFetch() {
    for side in [1, -1] {
      let pet = Pet(progress: Progress(store: nil))
      pet.nextActivity = .max
      pet.roaming.nextMove = .max
      func run(_ count: Int) {
        for _ in 0..<count { pet.tick(cursor: NSPoint(x: -9999, y: -9999), idleSeconds: 5) }
      }
      run(2)
      pet.start(.paperPlane, aim: side)
      pet.nextMicro = .max
      for _ in 0..<120 where pet.paperPlane == nil { run(1) }
      XCTAssertEqual(pet.paperPlane.map { $0.toy.vx > 0 }, side > 0)
      pet.stopActivity()
      run(10)
      XCTAssertNotNil(pet.paperPlane)
      XCTAssertNil(pet.game)
      XCTAssertNil(pet.toy)
      run(600)
      XCTAssertNil(pet.paperPlane)
    }
  }
}
