import XCTest

@testable import ClaudePet

final class ScarfTests: XCTestCase {
  private func dressed(isFree: Bool) -> Scarf {
    var scarf = Scarf()
    for _ in 0..<Scarf.done { scarf.step(wanted: true, isFree: isFree, canStart: true) }
    return scarf
  }

  private func picture(_ scarf: Scarf) -> Canvas {
    var scene = Scene()
    scene.scarf = scarf
    return render(scene)
  }

  func testItEndsAsTheWornScarf() {
    for isFree in [true, false] {
      let scarf = dressed(isFree: isFree)
      XCTAssertEqual(scarf.at, Scarf.done)
      XCTAssertEqual(picture(scarf), render(Scene(accessory: .scarf)))
    }
  }

  func testItComesOffCompletely() {
    for isFree in [true, false] {
      var scarf = dressed(isFree: isFree)
      for _ in 0..<Scarf.done { scarf.step(wanted: false, isFree: isFree, canStart: true) }
      XCTAssertEqual(scarf.at, 0)
      XCTAssertEqual(picture(scarf), render(Scene()))
    }
  }

  func testItWaitsForAGoodMoment() {
    var scarf = Scarf()
    scarf.step(wanted: true, isFree: false, canStart: false)
    XCTAssertEqual(scarf.at, 0)
  }

  func testBusyHandsDoNotLeaveItAboveTheHead() {
    var scarf = Scarf()
    for _ in 0..<(Scarf.raised + 3) { scarf.step(wanted: true, isFree: true, canStart: true) }
    scarf.step(wanted: true, isFree: false, canStart: false)
    XCTAssertGreaterThan(scarf.at, Scarf.lowered)
    for _ in 0..<Scarf.done { scarf.step(wanted: true, isFree: false, canStart: false) }
    XCTAssertEqual(scarf.at, Scarf.done)
  }

  func testThePetStaysDressedBetweenScenes() {
    let pet = Pet(progress: Progress(store: nil))
    pet.scarf = dressed(isFree: true)
    pet.start(Activity.coffee)
    pet.style = Style(accessory: .scarf)
    for _ in 0..<40 {
      pet.tick(cursor: NSPoint(x: -9999, y: -9999), idleSeconds: 5)
      XCTAssertEqual(pet.view.scene.scarf.at, Scarf.done)
      XCTAssertEqual(pet.view.scene.accessory, .none)
    }
  }
}
