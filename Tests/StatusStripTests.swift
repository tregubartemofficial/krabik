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

  func testComesOnlyWhenTheCursorRestsOnThePet() {
    let pet = Pet(progress: Progress(store: nil))
    let strip = StatusStrip(pet: pet)
    pet.window.orderFrontRegardless()
    defer {
      pet.window.orderOut(nil)
      strip.panel.orderOut(nil)
    }
    func rest(_ cursor: NSPoint, steps: Int) {
      pet.cursor = cursor
      for _ in 0..<steps { strip.place(isAllowed: true, onHover: true) }
    }
    let away = NSPoint(x: -9999, y: -9999)
    let onPet = NSPoint(x: pet.x + pet.width / 2, y: pet.y + pet.height / 2)
    strip.show([chat("a")])
    rest(away, steps: 60)
    XCTAssertFalse(strip.panel.isVisible)
    rest(onPet, steps: StatusStrip.hoverSteps - 1)
    rest(away, steps: 1)
    XCTAssertFalse(strip.panel.isVisible, "the cursor only passed by")
    rest(onPet, steps: StatusStrip.hoverSteps)
    XCTAssertTrue(strip.panel.isVisible)
    rest(away, steps: StatusStrip.lingerSteps - 1)
    XCTAssertTrue(strip.panel.isVisible, "time to reach the sign")
    rest(NSPoint(x: strip.panel.frame.midX, y: strip.panel.frame.midY), steps: 90)
    XCTAssertTrue(strip.panel.isVisible, "the cursor is on the sign")
    rest(away, steps: StatusStrip.lingerSteps)
    XCTAssertFalse(strip.panel.isVisible)
  }

  func testChatsOfOneProjectAreToldApartAndTheRestIsCounted() {
    let strip = StatusStrip(pet: Pet(progress: Progress(store: nil)))
    strip.show([chat("a"), chat("a"), chat("b")])
    XCTAssertEqual(strip.view.rows.map(\.text), ["a, Chat: coding", "a, Chat: coding", "b: coding"])
    strip.show((0..<6).map { chat("p\($0)") })
    XCTAssertEqual(strip.view.rows.count, StatusStrip.maxRows)
  }
}
