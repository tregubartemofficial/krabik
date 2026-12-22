import XCTest

@testable import Krabik

final class StatusStripTests: PetTestCase {
  private func chat(_ project: String) -> ClaudeSession {
    let event = ClaudeEvent(
      event: "PreToolUse", project: project, session: UUID().uuidString,
      time: Date().timeIntervalSince1970)
    return ClaudeSession(state: .working, last: event, action: .code)
  }

  func testStandsAboveThePetAndGivesWay() {
    let pet = Pet(progress: Progress(store: nil))
    let strip = StatusStrip(pet: pet)
    pet.window.orderFrontRegardless()
    defer {
      pet.window.orderOut(nil)
      strip.panel.orderOut(nil)
    }
    strip.place(isAllowed: true)
    XCTAssertFalse(strip.panel.isVisible, "nothing to show")
    strip.show([chat("a"), chat("b")])
    strip.place(isAllowed: true)
    XCTAssertTrue(strip.panel.isVisible)
    XCTAssertGreaterThanOrEqual(strip.panel.frame.minY, pet.y + pet.height)
    pet.x = pet.area.maxX - pet.width
    strip.place(isAllowed: true)
    XCTAssertLessThanOrEqual(strip.panel.frame.maxX, pet.area.maxX, "stays on the screen")
    let tip = strip.panel.frame.minX + strip.bubble.tailX
    XCTAssertTrue((pet.x...pet.x + pet.width).contains(tip), "the tail points at the pet")
    strip.place(isAllowed: false)
    XCTAssertFalse(strip.panel.isVisible, "the bubble is open")
  }

  func testChatsOfOneProjectAreToldApartAndTheRestIsCounted() {
    let strip = StatusStrip(pet: Pet(progress: Progress(store: nil)))
    strip.show([chat("a"), chat("a"), chat("b")])
    XCTAssertEqual(strip.view.rows.map(\.text), ["a, Chat: coding", "a, Chat: coding", "b: coding"])
    strip.show((0..<6).map { chat("p\($0)") })
    XCTAssertEqual(strip.view.rows.count, StatusStrip.maxRows)
  }
}
