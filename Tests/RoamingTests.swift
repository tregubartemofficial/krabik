import XCTest

@testable import ClaudePet

final class LedgeTests: XCTestCase {
  private let area = NSRect(x: 0, y: 80, width: 1600, height: 900)
  private let pet = NSSize(width: 54, height: 45)

  private func ledges(_ windows: DeskWindow...) -> [Ledge] {
    Desk.ledges(of: windows, areas: [area], pet: pet)
  }

  func testFreeWindowHasALedgeWithoutItsButtons() {
    let found = ledges(DeskWindow(id: 1, frame: NSRect(x: 100, y: 200, width: 600, height: 400)))
    XCTAssertEqual(found.first?.y, 600)
    XCTAssertEqual(found.first?.minX, 180)
    XCTAssertEqual(found.first?.maxX, 686)
  }

  func testNoLedgeWithoutRoomAbove() {
    XCTAssertTrue(ledges(DeskWindow(id: 1, frame: area)).isEmpty)
    XCTAssertTrue(
      ledges(DeskWindow(id: 1, frame: NSRect(x: 0, y: 200, width: 600, height: 740))).isEmpty)
  }

  func testSmallWindowIsIgnored() {
    XCTAssertTrue(
      ledges(DeskWindow(id: 1, frame: NSRect(x: 100, y: 200, width: 200, height: 100))).isEmpty)
  }

  func testOnlyTheVisiblePartOfTheEdgeCounts() {
    let front = DeskWindow(id: 1, frame: NSRect(x: 300, y: 300, width: 900, height: 500))
    let back = DeskWindow(id: 2, frame: NSRect(x: 0, y: 200, width: 900, height: 400))
    let found = ledges(front, back).first { $0.id == 2 }
    XCTAssertEqual(found?.minX, 80)
    XCTAssertEqual(found?.maxX, 300)
    let covering = DeskWindow(id: 3, frame: NSRect(x: 0, y: 300, width: 1000, height: 500))
    XCTAssertNil(ledges(covering, back).first { $0.id == 2 })
  }
}

final class RoamingTests: XCTestCase {
  private let far = NSPoint(x: -9999, y: -9999)
  private let area = (NSScreen.main ?? NSScreen.screens[0]).visibleFrame
  private var desk: FakeDesk!
  private var pet: Pet!

  override func setUp() {
    Settings.usesWindows = true
    let left = NSRect(x: area.minX + 150, y: area.minY + 180, width: 400, height: 250)
    let right = NSRect(x: area.maxX - 550, y: area.minY + 120, width: 400, height: 250)
    desk = FakeDesk([
      DeskWindow(id: 1, frame: left, isActive: true), DeskWindow(id: 2, frame: right),
    ])
    pet = Pet(progress: Progress(store: nil))
    pet.isOnScreen = { true }
    desk.connect(pet)
    pet.nextActivity = .max
    pet.nextMicro = .max
    run(2)
  }

  private func run(_ count: Int) {
    for _ in 0..<count { pet.tick(cursor: far, idleSeconds: 5) }
  }

  /// Runs until the condition is true, for 20 seconds at most.
  private func wait(_ text: String, _ condition: () -> Bool) {
    for _ in 0..<600 where !condition() { run(1) }
    XCTAssertTrue(condition(), text)
  }

  private func sit() {
    pet.leap(to: pet.roaming.ledges.first { $0.id == 1 }!)
    wait("lands") { pet.roaming.perch?.id == 1 }
    run(20)
  }

  func testLeapsUpAndFollowsTheWindow() {
    sit()
    XCTAssertEqual(pet.y, desk.windows[0].frame.maxY)
    let x = pet.x
    desk.windows[0].frame.origin.x += 70
    desk.windows[0].frame.origin.y -= 40
    run(7)
    XCTAssertEqual(pet.y, desk.windows[0].frame.maxY)
    XCTAssertEqual(pet.x, x + 70, accuracy: 10)
  }

  func testFallsWhenTheWindowCloses() {
    sit()
    desk.windows = []
    wait("reaches the Dock") { pet.y == area.minY && pet.vy == 0 }
    XCTAssertNil(pet.roaming.perch)
  }

  func testLeapToAWindowThatCloses() {
    pet.leap(to: pet.roaming.ledges[0])
    run(12)
    desk.windows = []
    wait("reaches the Dock") { pet.y == area.minY && pet.roaming.leap == nil }
  }

  func testGoesToTheNewActiveWindow() {
    sit()
    desk.windows[0].isActive = false
    desk.windows[1].isActive = true
    wait("changes the window") { pet.roaming.perch?.id == 2 }
  }

  func testDroppedOnAnEdgeItStays() {
    pet.grab(at: NSPoint(x: pet.x, y: pet.y))
    let top = desk.windows[0].frame
    pet.drag(to: NSPoint(x: top.midX, y: top.maxY + 60))
    run(3)
    pet.dragging = false
    pet.vx = 0
    pet.vy = 0
    wait("lands on the window") { pet.roaming.perch?.id == 1 }
  }

  func testClimbingDownPassesOtherWindows() {
    sit()
    pet.climbDown()
    wait("reaches the Dock") { pet.y == area.minY && pet.vy == 0 }
  }

  func testHidesAndComesBack() {
    sit()
    pet.hideBehind()
    wait("is hidden") { pet.cover == .infinite }
    wait("is back") { pet.roaming.perch?.id == 1 }
    XCTAssertNil(pet.cover)
  }

  /// Puts another window in front of all the others.
  private func cover(_ frame: NSRect) {
    desk.windows.insert(DeskWindow(id: 3, frame: frame), at: 0)
    pet.roaming.nextScan = 0
    run(1)
  }

  func testNeverPeeksFromACoveredSide() {
    sit()
    let back = desk.windows[0].frame
    cover(NSRect(x: back.maxX - 60, y: back.minY - 50, width: 300, height: back.height + 40))
    for _ in 0..<10 {
      pet.hideBehind()
      XCTAssertFalse(pet.roaming.hide!.steps.contains { $0.side == .right })
      pet.detach()
      sit()
    }
  }

  func testPeeksFromTheTopWhenBothSidesAreCovered() {
    sit()
    let back = desk.windows[0].frame
    cover(NSRect(x: back.minX - 100, y: back.minY - 50, width: 600, height: back.height + 40))
    XCTAssertEqual(pet.roaming.perch?.id, 1)
    pet.hideBehind(calling: true)
    XCTAssertEqual(pet.roaming.hide?.steps.last?.side, .top)
  }

  func testPeeksFromTheFreePartOfASide() {
    sit()
    let back = desk.windows[0].frame
    let front = NSRect(x: back.minX - 100, y: back.midY, width: 600, height: back.height / 2 - 10)
    cover(front)
    pet.roaming.isClaudeWaiting = true
    wait("is in place") { pet.isSettled }
    XCTAssertNotNil(pet.roaming.hide)
    XCTAssertNotEqual(pet.roaming.hide?.side, .top)
    XCTAssertLessThanOrEqual(pet.y + pet.height, front.minY)
  }

  func testLeavesWhenAnotherWindowCoversTheHidingPlace() {
    sit()
    pet.hideBehind()
    wait("looks out at a side") { pet.roaming.hide.map { $0.side != .top && $0.out > 5 } ?? false }
    cover(desk.windows[0].frame.insetBy(dx: -120, dy: -100))
    XCTAssertNil(pet.roaming.hide)
    XCTAssertNil(pet.cover)
    wait("reaches the Dock") { pet.y == area.minY && pet.vy == 0 }
  }

  func testCallsTheUserUntilAnswered() {
    sit()
    pet.roaming.isClaudeWaiting = true
    XCTAssertFalse(pet.isSettled)
    wait("is in place") { pet.isSettled }
    XCTAssertEqual(pet.roaming.hide?.isCalling, true)
    XCTAssertNotEqual(pet.roaming.hide?.side, .top)
    run(300)
    XCTAssertTrue(pet.isSettled)
    pet.callOff()
    wait("is back") { pet.roaming.perch?.id == 1 }
    run(60)
    XCTAssertNil(pet.roaming.hide, "does not call again about the same question")
  }

  func testCallsFromTheScreenEdgeWhenTheWindowIsMaximized() {
    desk.windows = [DeskWindow(id: 1, frame: area, isActive: true)]
    run(20)
    pet.roaming.isClaudeWaiting = true
    wait("is in place") { pet.isSettled }
    XCTAssertNotNil(pet.roaming.hide)
    XCTAssertNil(pet.roaming.hide?.window)
    pet.roaming.isClaudeWaiting = false
    wait("walks back") { pet.roaming.hide == nil }
    run(2)
    XCTAssertEqual(pet.y, area.minY)
    XCTAssertTrue(pet.x >= area.minX && pet.x + pet.width <= area.maxX)
  }

  func testSwitchedOffItComesDownAndNeverCalls() {
    sit()
    Settings.usesWindows = false
    defer { Settings.usesWindows = true }
    pet.roaming.isClaudeWaiting = true
    wait("reaches the Dock") { pet.y == area.minY && pet.vy == 0 }
    XCTAssertTrue(pet.isSettled)
    XCTAssertNil(pet.roaming.hide)
  }

  func testGrabbingEndsHiding() {
    sit()
    pet.hideBehind()
    run(80)
    pet.grab(at: NSPoint(x: pet.x, y: pet.y))
    pet.drag(to: NSPoint(x: pet.x + 20, y: pet.y))
    XCTAssertNil(pet.roaming.hide)
    XCTAssertNil(pet.cover)
  }
}
