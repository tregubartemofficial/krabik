import XCTest

@testable import ClaudePet

final class MutedTests: XCTestCase {
  private var before: Set<String> = []
  override func setUp() {
    before = Settings.muted
    Settings.muted = []
  }
  override func tearDown() { Settings.muted = before }

  private func makePet() -> Pet {
    let progress = Progress(store: nil)
    progress.unlockAll()
    return Pet(progress: progress)
  }

  func testSwitchingOffAndOn() {
    Settings.set([Moment.mirror], on: false)
    XCTAssertFalse(Moment.mirror.isOn)
    XCTAssertTrue(Moment.grabCursor.isOn)
    Settings.set([Moment.mirror], on: true)
    XCTAssertTrue(Settings.muted.isEmpty)
  }

  func testOffAtFirstHappensOnlyOnce() {
    let saved = Settings.defaults.stringArray(forKey: "offAtFirst")
    defer { Settings.defaults.set(saved, forKey: "offAtFirst") }
    Settings.defaults.removeObject(forKey: "offAtFirst")
    Settings.muteOffAtFirst()
    XCTAssertFalse(Activity.origami.isOn)
    XCTAssertFalse(Activity.kite.isOn)
    XCTAssertFalse(Activity.read.isOn)
    XCTAssertTrue(Activity.paint.isOn)
    Settings.set([Activity.kite], on: true)
    Settings.muteOffAtFirst()
    XCTAssertTrue(Activity.kite.isOn)
  }

  func testOnlyTheLastSceneLeftStillRepeats() {
    Settings.set(Moment.allCases.filter { $0 != .sneeze }, on: false)
    let pet = makePet()
    for _ in 0..<3 {
      pet.moment = nil
      pet.ticks = pet.nextMicro + 1
      pet.nextRare = .max
      pet.nextVeryRare = .max
      XCTAssertTrue(pet.maybeStartMoment())
      XCTAssertEqual(pet.moment, .sneeze)
    }
  }

  func testNothingStartsWhenAllIsOff() {
    Settings.set(Array(Moment.allCases), on: false)
    Settings.set(Array(Activity.allCases), on: false)
    let pet = makePet()
    pet.ticks = 10_000_000
    for _ in 0..<4 { XCTAssertFalse(pet.maybeStartMoment()) }
    pet.startRandomActivity()
    XCTAssertNil(pet.activity)
    XCTAssertGreaterThan(pet.nextActivity, pet.ticks)
    for action in [CodeAction.failed, .read, .testStarted, .planReady, .planApproved, .done] {
      pet.react(to: action)
      XCTAssertNil(pet.moment, "\(action)")
    }
    for _ in 0..<Pet.clicksToBox { pet.noteClick() }
    XCTAssertNil(pet.moment)
  }

  func testTheCupIsThrownAwayOnceAtTheEnd() {
    let pet = makePet()
    func finish() {
      pet.start(Moment.mirror)
      pet.style.accessory = .cup
      pet.endMoment()
    }
    finish()
    XCTAssertEqual(pet.moment, .tossCup)
    while pet.moment != nil { _ = pet.stepMoment(.tossCup) }
    XCTAssertEqual(pet.style.accessory, .none)
    Settings.set([Moment.tossCup], on: false)
    finish()
    XCTAssertNil(pet.moment)
  }

  func testCursorGamesCanBeOff() {
    let pet = makePet()
    func linger() -> Moment? {
      pet.moment = nil
      pet.cursorMemory = CursorMemory()
      pet.ticks += 1
      pet.teasing = 0
      // Below the hand zone, so only the grab can answer.
      pet.cursor = NSPoint(x: pet.x + pet.width * 1.3, y: pet.y - pet.height * 0.3)
      for _ in 0..<60 where pet.moment == nil { pet.watchCursor(moved: 5, hovering: false) }
      return pet.moment
    }
    for _ in 0..<10 { XCTAssertEqual(linger(), .grabCursor) }
    Settings.set([Moment.grabCursor], on: false)
    XCTAssertNil(linger())
  }

  func testARunningSceneStopsWhenSwitchedOff() {
    let pet = makePet()
    pet.start(Moment.mirror)
    Settings.set([Moment.mirror], on: false)
    pet.dropMuted()
    XCTAssertNil(pet.moment)
    pet.start(Activity.campfire)
    XCTAssertEqual(pet.activity, .campfire)
    Settings.set([Activity.campfire], on: false)
    pet.dropMuted()
    XCTAssertNil(pet.activity)
  }
}
