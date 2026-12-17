import XCTest

@testable import ClaudePet

private struct Seeded: RandomNumberGenerator {
  var state: UInt64
  mutating func next() -> UInt64 {
    state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return state ^ (state >> 29)
  }
}

final class CactusRunTests: XCTestCase {
  private var oldRecord = 0

  override func setUp() {
    oldRecord = Settings.runRecord
    Settings.runRecord = 0
  }

  override func tearDown() { Settings.runRecord = oldRecord }

  // MARK: Rules

  func testEveryTrackCanBePlayed() {
    for seed in 1...60 as ClosedRange<UInt64> {
      var random = Seeded(state: seed)
      var run = CactusRun(length: CactusTrack.length)
      var kinds = Set<String>()
      for _ in 0..<(30 * 120) {
        // The middle of the jump is over the middle of the obstacle.
        let next = run.obstacles.first { $0.x + CGFloat($0.width) > 5 }
        if let next, next.kind != .highBird, !run.isInAir,
          (next.x + CGFloat(next.width) / 2 - 9) / run.speed <= CactusRun.airTicks / 2
        {
          run.press()
        }
        run.step(using: &random)
        run.obstacles.forEach { kinds.insert("\($0.kind)") }
        guard run.phase == .running else { break }
      }
      XCTAssertEqual(run.phase, .running, "seed \(seed), score \(run.score)")
      XCTAssertEqual(kinds.count, Obstacle.Kind.allCases.count)
      XCTAssertEqual(run.speed, CactusRun.maxSpeed)
    }
  }

  func testWithoutJumpingItEndsAtTheFirstCactus() {
    var random = Seeded(state: 3)
    var run = CactusRun(length: CactusTrack.length)
    for _ in 0..<300 { run.step(using: &random) }
    XCTAssertEqual(run.phase, .over)
    XCTAssertTrue(run.isFinished)
    XCTAssertEqual(run.obstacles.first?.x ?? 0, 9, accuracy: 5)
  }

  func testJumpLength() {
    var random = Seeded(state: 1)
    var run = CactusRun(length: CactusTrack.length)
    run.press()
    var ticks = 0
    repeat {
      run.step(using: &random)
      ticks += 1
    } while run.isInAir && ticks < 99
    XCTAssertEqual(CGFloat(ticks), CactusRun.airTicks, accuracy: 1)
  }

  func testPressJustBeforeLandingJumpsAgain() {
    for (early, jumps) in [(3, 2), (12, 1)] {
      var random = Seeded(state: 1)
      var run = CactusRun(length: CactusTrack.length)
      run.press()
      for _ in 0..<(23 - early) { run.step(using: &random) }
      run.press()
      for _ in 0..<15 { run.step(using: &random) }
      XCTAssertEqual(run.jumps, jumps)
    }
  }

  func testHighBirdHitsOnlyAJumpingPet() {
    var random = Seeded(state: 1)
    var run = CactusRun(length: CactusTrack.length)
    let bird = Obstacle(kind: .highBird, x: 6)
    XCTAssertFalse(run.isHit(bird))
    run.press()
    for _ in 0..<11 { run.step(using: &random) }
    XCTAssertTrue(run.isHit(bird))
  }

  // MARK: The pet

  private func makePet() -> Pet {
    let pet = Pet(progress: Progress(store: nil))
    pet.nextActivity = .max
    pet.nextMicro = .max
    pet.roaming.nextMove = .max
    return pet
  }

  private func run(_ pet: Pet, _ count: Int) {
    for _ in 0..<count { pet.tick(cursor: NSPoint(x: -9999, y: -9999), idleSeconds: 5) }
  }

  private func click(_ pet: Pet, _ count: Int) {
    pet.grab(at: NSPoint(x: pet.x, y: pet.y))
    pet.click(count: count)
  }

  private func crash(_ pet: Pet) {
    pet.cactus?.run?.obstacles = [Obstacle(kind: .tall, x: 9)]
    run(pet, 1)
    XCTAssertEqual(pet.cactus?.run?.phase, .over)
  }

  func testDoubleClickWhileTheHeartsFlyStartsTheGame() {
    let pet = makePet()
    run(pet, 2)
    click(pet, 1)
    click(pet, 2)
    XCTAssertNil(pet.cactus)
    XCTAssertGreaterThan(pet.danceTicks, 0)

    let loved = makePet()
    run(loved, 2)
    loved.loveTicks = 50
    click(loved, 1)
    run(loved, 7)
    click(loved, 2)
    XCTAssertEqual(loved.danceTicks, 0)
    run(loved, 40)
    XCTAssertNotNil(loved.cactus?.track)
    XCTAssertEqual(loved.y, loved.area.minY)
  }

  func testOnlyRubbingIsAStroke() {
    let pet = makePet()
    run(pet, 2)
    let middle = NSPoint(x: pet.x + pet.width / 2, y: pet.y + pet.height / 2)
    pet.walking = false
    pet.nextChange = .max
    pet.tick(cursor: middle, idleSeconds: 0)
    pet.tick(cursor: middle, idleSeconds: 0)
    XCTAssertEqual(pet.loveTicks, 0)
    for i in 0..<30 where pet.loveTicks == 0 {
      pet.tick(cursor: NSPoint(x: middle.x + (i % 2 == 0 ? 12 : -12), y: middle.y), idleSeconds: 0)
    }
    XCTAssertGreaterThan(pet.loveTicks, 0)
  }

  func testQuickClicksJumpAndDoNothingElse() {
    let pet = makePet()
    pet.startCactusRun()
    run(pet, 3)
    for i in 1...12 {
      click(pet, i)
      run(pet, 2)
    }
    XCTAssertNotNil(pet.cactus)
    XCTAssertNil(pet.moment)
    XCTAssertFalse(pet.dragging)
    XCTAssertGreaterThan(pet.cactus?.run?.jumps ?? 0, 0)
  }

  func testCrashSavesTheRecordAndAPressPlaysAgain() {
    let pet = makePet()
    var results: [RunResult] = []
    var starts = 0
    pet.onRunOver = { results.append($0) }
    pet.onRunStart = { starts += 1 }
    pet.startCactusRun()
    run(pet, 3)
    pet.pressCactusRun()
    run(pet, 40)
    crash(pet)
    XCTAssertEqual(results.count, 1)
    XCTAssertTrue(results[0].isNew)
    XCTAssertEqual(Settings.runRecord, results[0].score)
    // The bubble with the score gives the pet a mood. It does not end the game.
    pet.beginTalk()
    run(pet, 5)
    XCTAssertNotNil(pet.cactus)
    pet.endTalk()
    pet.pressCactusRun()
    XCTAssertEqual(starts, 1)
    XCTAssertEqual(pet.cactus?.run?.phase, .running)
    crash(pet)
    XCTAssertEqual(results.count, 1, "a run without a jump has no score")
    run(pet, CactusRun.overTicks + 1)
    XCTAssertNil(pet.cactus)
  }

  func testNewsAndTheHandEndTheGameAndKeepTheRecord() {
    let news: (Pet) -> Void = { $0.setMood(.reminding) }
    let hand: (Pet) -> Void = {
      $0.grab(at: .zero)
      $0.drag(to: NSPoint(x: 10, y: 0))
      XCTAssertNotNil($0.cactus, "a shaking hand is still a press")
      $0.drag(to: NSPoint(x: 90, y: 0))
    }
    for interrupt in [news, hand] {
      Settings.runRecord = 0
      let pet = makePet()
      pet.startCactusRun()
      run(pet, 3)
      pet.pressCactusRun()
      run(pet, 30)
      let track = pet.cactus?.track
      interrupt(pet)
      run(pet, 1)
      XCTAssertNil(pet.cactus)
      XCTAssertEqual(track?.window.isVisible, false)
      XCTAssertGreaterThan(Settings.runRecord, 0)
    }
  }

  func testClaudeCodeScenesWaitForTheEnd() {
    let pet = makePet()
    pet.startCactusRun()
    run(pet, 3)
    pet.react(to: .testStarted)
    pet.jump()
    run(pet, 3)
    XCTAssertNotNil(pet.cactus)
    XCTAssertNil(pet.moment)
  }

  func testAPressCannotRaiseTheTrackOverThePet() throws {
    let pet = makePet()
    pet.startCactusRun()
    run(pet, 3)
    let track = try XCTUnwrap(pet.cactus?.track)
    XCTAssertLessThan(track.window.level.rawValue, pet.window.level.rawValue)
    XCTAssertGreaterThan(track.window.level.rawValue, NSWindow.Level.normal.rawValue)
  }

  func testTheTrackIsOnTheScreenAndGoesToTheWiderSide() {
    for isLeft in [true, false] {
      let pet = makePet()
      pet.x = isLeft ? pet.area.minX : pet.area.maxX - pet.width
      pet.startCactusRun()
      run(pet, 3)
      XCTAssertEqual(pet.cactus?.side, isLeft ? 1 : -1)
      let frame = pet.cactus?.track?.window.frame ?? .zero
      XCTAssertGreaterThan(frame.width, 250)
      XCTAssertTrue(isLeft ? frame.maxX <= pet.area.maxX : frame.minX >= pet.area.minX)
    }
  }
}
