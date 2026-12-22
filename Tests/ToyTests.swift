import XCTest

@testable import Krabik

final class ToyTests: PetTestCase {
  private let area = PetTestCase.display.visible
  private var cursor = NSPoint.zero
  private var pet: Pet!

  override func setUp() {
    cursor = NSPoint(x: area.minX + 300, y: area.minY + 200)
    pet = Pet(progress: Progress(store: nil))
    pet.isOnScreen = { true }
    pet.nextActivity = .max
    pet.nextMicro = .max
    pet.roaming.nextMove = .max
    run(2)
  }

  private func run(_ count: Int) {
    for _ in 0..<count { pet.tick(cursor: cursor, idleSeconds: 5) }
  }

  private func wait(_ text: String, _ condition: () -> Bool) {
    for _ in 0..<1500 where !condition() { run(1) }
    XCTAssertTrue(condition(), text)
  }

  private func toss(_ vx: CGFloat, _ vy: CGFloat) -> Toy {
    let toy = pet.toy!
    toy.grab(at: NSPoint(x: toy.x, y: toy.y))
    toy.vx = vx
    toy.vy = vy
    toy.release()
    return toy
  }

  func testEveryToyComesToRestInsideTheScreen() {
    for kind in ToyKind.allCases {
      let toy = Toy(kind, at: NSPoint(x: area.midX, y: area.midY))
      toy.vx = 32
      toy.vy = 32
      for _ in 0..<1500 {
        toy.step(in: area)
        XCTAssertTrue(toy.x >= area.minX && toy.x <= area.maxX && toy.y >= area.minY)
      }
      XCTAssertEqual(toy.y, area.minY, "\(kind)")
      XCTAssertEqual(toy.vx, 0, "\(kind)")
    }
  }

  func testHandSpeedBecomesThrowSpeed() {
    let toy = Toy(.ball, at: NSPoint(x: area.midX, y: area.midY))
    toy.grab(at: NSPoint(x: toy.x, y: toy.y))
    for i in 1...6 {
      toy.drag(to: NSPoint(x: area.midX + CGFloat(i) * 20, y: area.midY))
      toy.step(in: area)
    }
    toy.release()
    XCTAssertGreaterThan(toy.vx, 15)
  }

  func testFetchesEveryToy() {
    for kind in ToyKind.allCases {
      pet.bring(kind)
      run(40)
      let toy = toss(12, 10)
      XCTAssertNotNil(pet.game)
      wait("catches \(kind)") { toy.isCarried }
      wait("gives back \(kind)") { pet.game == nil && !toy.isCarried }
      XCTAssertLessThan(abs(toy.x - cursor.x), 160, "\(kind)")
    }
  }

  func testPutDownToyIsLeftAlone() {
    pet.bring(.ball)
    run(60)
    _ = toss(0, 0)
    XCTAssertNil(pet.game)
  }

  func testTakingTheToyFromThePet() {
    pet.bring(.plane)
    run(40)
    let toy = toss(8, 8)
    wait("catches") { toy.isCarried }
    toy.grab(at: NSPoint(x: toy.x, y: toy.y))
    XCTAssertFalse(toy.isCarried)
    XCTAssertNil(pet.game)
  }

  func testNewsEndTheGame() {
    pet.bring(.plane)
    run(40)
    let toy = toss(8, 8)
    wait("catches") { toy.isCarried }
    pet.halt()
    pet.setMood(.reminding)
    run(120)
    XCTAssertNil(pet.game)
    XCTAssertEqual(toy.y, area.minY)
  }

  func testAToyThrownToTheMonitorAboveLandsThere() {
    let above = NSRect(x: -295, y: PetTestCase.display.frame.maxY, width: 2560, height: 1440)
    Display.fixed = [PetTestCase.display, Display(frame: above, visible: above)]
    pet.bring(.ball)
    let toy = pet.toy!
    toy.x = above.midX
    toy.y = above.minY + 200
    toy.vx = 0
    toy.vy = 0
    run(300)
    XCTAssertEqual(toy.y, above.minY)
    XCTAssertEqual(pet.y, area.minY, "the pet stays on its own monitor")
  }

  func testForgottenToyGoesAway() {
    pet.bring(.yarn)
    run(Toy.forgottenTicks + 5)
    XCTAssertNil(pet.toy)
  }

  func testTurnedArt() {
    XCTAssertEqual(Toy.turned(["AB", "CD"], 1), ["CA", "DB"])
    XCTAssertEqual(Toy.turned(["AB", "CD"], 4), ["AB", "CD"])
    XCTAssertEqual(Toy.turned(["ABC"], 1), ["CBA"])
  }
}
