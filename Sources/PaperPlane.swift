import Cocoa

// The paper plane that the pet folds and throws by itself. It flies like the toy plane, in its own
// window, lands on the ground, lies there for a while and fades away. Nobody has to fetch it.

/// When the plane is folded, and when it leaves the hand, in ticks of the scene.
let planeFolded = 50
let planeThrown = 72

struct PaperPlane {
  static let restTicks = 120
  static let fadeTicks = 30

  let toy: Toy
  private(set) var landedTicks = 0

  init(at point: NSPoint, vx: CGFloat, vy: CGFloat) {
    toy = Toy(.plane, at: point)
    toy.vx = vx
    toy.vy = vy
    // It is a part of the scene, so clicks go through it.
    toy.window.ignoresMouseEvents = true
  }

  var isGone: Bool { landedTicks >= PaperPlane.restTicks + PaperPlane.fadeTicks }
  var opacity: CGFloat {
    min(1, 1 - CGFloat(landedTicks - PaperPlane.restTicks) / CGFloat(PaperPlane.fadeTicks))
  }

  mutating func step(in area: NSRect) {
    toy.step(in: area)
    if toy.y <= area.minY && toy.vx == 0 && toy.vy == 0 { landedTicks += 1 }
    if opacity < 1 { toy.window.alphaValue = max(0, opacity) }
  }
}

extension Pet {
  /// Where the held plane is drawn, from the top left corner of the body.
  static func planeHand(_ side: Int) -> (col: Int, row: Int) { (side > 0 ? 14 : -8, -8) }

  func throwPaperPlane() {
    paperPlane?.toy.window.orderOut(nil)
    let side = momentAim >= 0 ? 1 : -1
    let hand = Pet.planeHand(side)
    let art = ToyKind.plane.art
    // The middle of the bottom edge of the drawn plane, so that it leaves the hand without a jump.
    let start = NSPoint(
      x: x + (CGFloat(hand.col) + CGFloat(art[0].count) / 2) * pixel,
      y: y + CGFloat(mascotRows - hand.row - art.count) * pixel)
    let plane = PaperPlane(
      at: start, vx: CGFloat(side) * .random(in: 7...10), vy: .random(in: 4...6))
    paperPlane = plane
    if window.isVisible { plane.toy.window.orderFrontRegardless() }
  }

  func stepPaperPlane() {
    guard var plane = paperPlane else { return }
    plane.step(in: toyArea(plane.toy))
    if plane.isGone { plane.toy.window.orderOut(nil) }
    paperPlane = plane.isGone ? nil : plane
  }
}
