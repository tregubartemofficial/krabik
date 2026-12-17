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

  /// Plays the grab with the cursor where `place` puts it, and returns the beats in order.
  private func beats(_ place: (Int) -> NSPoint) -> [Beat] {
    pet.cursor = place(0)
    pet.start(.grabCursor, aim: 1)
    pet.style.accessory = .none
    var seen: [Beat] = []
    for t in 0..<(Moment.grabCursor.duration + 10) where pet.moment == .grabCursor {
      pet.lastCursor = pet.cursor
      pet.cursor = place(t)
      let beat = Beat(rawValue: pet.stepMoment(.grabCursor).variant)!
      if seen.last != beat { seen.append(beat) }
    }
    XCTAssertNil(pet.moment)
    return seen
  }

  func testTheCursorIsCaughtAndGetsAway() {
    let home = NSPoint(x: pet.x, y: pet.y)
    XCTAssertEqual(
      beats { _ in NSPoint(x: home.x + 110, y: home.y + 20) },
      [.notice, .aim, .dash, .hold, .tumble, .glare, .turnAway])
  }

  func testTheCaughtCursorPullsThePetAlong() {
    let home = NSPoint(x: pet.x, y: pet.y)
    var held: [CGFloat] = []
    _ = beats { t in
      if self.pet.momentHit != nil && self.pet.momentFreed == nil { held.append(self.pet.x) }
      return NSPoint(x: home.x + 110 + CGFloat(max(0, t - 60)) * 2, y: home.y + 20)
    }
    XCTAssertGreaterThan((held.last ?? 0) - (held.first ?? 0), 60)
  }

  func testAQuickJerkFreesTheCursorAtOnce() {
    let home = NSPoint(x: pet.x, y: pet.y)
    var length = 0
    let seen = beats { t in
      if let hit = self.pet.momentHit, self.pet.momentFreed == nil { length = t - hit }
      return NSPoint(x: home.x + (self.pet.momentHit == nil ? 110 : 500), y: home.y + 20)
    }
    XCTAssertTrue(seen.contains(.tumble))
    XCTAssertLessThan(length, 5)
  }

  func testACursorOutOfReachIsAMiss() {
    let home = NSPoint(x: pet.x, y: pet.y)
    XCTAssertEqual(
      beats { _ in NSPoint(x: home.x + 110, y: home.y + 600) },
      [.notice, .aim, .dash, .flop, .glare, .turnAway])
  }

  func testAJumpStartsWithASquatAndEndsFlat() {
    pet.nextActivity = .max
    pet.nextMicro = .max
    pet.roaming.nextMove = .max
    let far = NSPoint(x: -9999, y: -9999)
    for _ in 0..<40 { pet.tick(cursor: far, idleSeconds: 5) }
    pet.jump()
    var stretches: [Int] = []
    for _ in 0..<50 {
      pet.tick(cursor: far, idleSeconds: 5)
      if stretches.last != pet.currentScene.stretch { stretches.append(pet.currentScene.stretch) }
    }
    XCTAssertEqual(stretches, [-1, -2, 2, 1, 0, 1, -2, -1, 0])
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
