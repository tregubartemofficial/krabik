import XCTest

@testable import ClaudePet

final class SnusTests: XCTestCase {
  private func shot(_ t: Int) -> Canvas {
    render(momentScene(.snus, MomentCtx(t: t, dir: 1, aim: 1, aimUp: false, hit: nil)))
  }

  func testThePouchFliesOnlyBetweenTheHandAndTheMouth() {
    // The mouth waits open for the pouch, and closes over it.
    XCTAssertTrue(snusScene(pouchCaught - 1).mouthOpen)
    XCTAssertFalse(snusScene(pouchCaught).mouthOpen)
    var highest = canvasRows
    for t in pouchThrown..<pouchCaught {
      let row = shot(t).cells.firstIndex { $0.contains("X") }
      XCTAssertNotNil(row)
      highest = min(highest, row ?? highest)
    }
    XCTAssertGreaterThan(highest, 0)
    XCTAssertLessThan(highest, groundRow - 15)
  }

  func testTheMenuStartsItAndItEnds() {
    let pet = Pet(progress: Progress(store: nil))
    pet.nextActivity = .max
    pet.roaming.nextMove = .max
    XCTAssertTrue(pet.actionNames.contains("Snus"))
    pet.perform("Snus")
    pet.nextMicro = .max
    XCTAssertEqual(pet.moment, .snus)
    XCTAssertEqual(pet.style.accessory, .none)
    for _ in 0..<(Moment.snus.duration + 60) {
      pet.tick(cursor: NSPoint(x: -9999, y: -9999), idleSeconds: 5)
    }
    XCTAssertNil(pet.moment)
  }
}
