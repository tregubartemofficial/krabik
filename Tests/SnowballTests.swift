import XCTest

@testable import ClaudePet

final class SnowballTests: XCTestCase {
  private let area = NSRect(x: 0, y: 50, width: 1000, height: 700)

  private func land(from x: CGFloat, vx: CGFloat) -> Snowball {
    let ball = Snowball(at: NSPoint(x: x, y: 130), vx: vx, vy: 6, in: area)
    for _ in 0..<200 where ball.phase == .flying { ball.step() }
    return ball
  }

  func testLandsOnTheGround() {
    let ball = land(from: 300, vx: 10)
    XCTAssertEqual(ball.phase, .onGround)
    XCTAssertEqual(ball.y, area.minY)
    XCTAssertGreaterThan(ball.x, 450)
  }

  func testSticksToTheEdgeOfTheScreen() {
    let right = land(from: 900, vx: 12)
    XCTAssertEqual(right.phase, .onEdge(inward: -1))
    XCTAssertEqual(right.x, area.maxX)
    let left = land(from: 100, vx: -12)
    XCTAssertEqual(left.phase, .onEdge(inward: 1))
    XCTAssertEqual(left.x, area.minX)
  }

  func testSnowStaysInItsWindowAndMeltsAway() {
    for (x, vx) in [(300, 10), (900, 12), (100, -12), (700, 9.2)] as [(CGFloat, CGFloat)] {
      for _ in 0..<30 {
        let ball = land(from: x, vx: vx)
        let start = ball.cells().count
        var last = start
        for _ in 0..<500 where !ball.isGone {
          for cell in ball.cells() {
            XCTAssertLessThanOrEqual(max(abs(cell.x), abs(cell.y)), Snowball.reach)
            guard ball.phase != .flying else { continue }
            XCTAssertGreaterThan(ball.y + CGFloat(cell.y) * pixel, area.minY - pixel)
          }
          last = ball.cells().count
          ball.step()
        }
        XCTAssertTrue(ball.isGone)
        XCTAssertLessThan(last, 8)
      }
    }
  }

  func testThePetThrowsItAndItOutlivesTheScene() {
    let pet = Pet(progress: Progress(store: nil))
    pet.nextActivity = .max
    pet.roaming.nextMove = .max
    func run(_ count: Int) {
      for _ in 0..<count { pet.tick(cursor: NSPoint(x: -9999, y: -9999), idleSeconds: 5) }
    }
    run(2)
    pet.start(.snowball, aim: 1)
    pet.nextMicro = .max
    for _ in 0..<150 where pet.snowball == nil { run(1) }
    XCTAssertEqual(pet.snowball?.phase, .flying)
    pet.stopActivity()
    run(100)
    XCTAssertEqual(pet.snowball?.phase, .onGround)
    run(Snowball.pileTicks)
    XCTAssertNil(pet.snowball)
  }
}
