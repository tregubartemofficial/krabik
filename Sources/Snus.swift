import Foundation

// The pet shows a can of VELO, throws a pouch up, catches it with the mouth and tucks it
// under the lip. All times are in ticks of the scene.

private let canRaised = 16
private let canLowered = 80
private let canHidden = 94
/// The small can is in the left hand, with the lid open from here on.
private let lidOpen = 108
let pouchThrown = 124
let pouchCaught = 156
private let pouchTucked = 196
let mintKick = 204
private let mintOver = 236
private let lidClosed = 244

private let canArt = [
  "......XXXXXX......",
  "...XXXUUUUUUXXX...",
  "..XUUUUUUUUUUUUX..",
  ".XUUXUXUXUZUZUZUX.",
  ".XUUUUUUUUUUUUUUX.",
  "XUXUXUXXXUXUUXXXUX",
  "XUXUXUXUUUXUUXUXUX",
  "XUXUXUXXUUXUUXUXUX",
  "XUXUXUXUUUXUUXUXUX",
  "XUUXUUXXXUXXUXXXUX",
  ".XUUUUUUUUUUUUUUX.",
  ".XUUUUUUQVUUUUUUX.",
  "..XUUUUUVQUUUUUX..",
  "...XXXUUUUUUXXX...",
  "......XXXXXX......",
]
private let smallCanArt = ["XXXXXX", "UUUUUU", "XXXXXX"]
private let openCanArt = ["X.....", "UX....", "UX....", ".XCXCX", ".UUUUU", ".XXXXX"]
private let pouchArt = ["XXX", "XCX"]

func snusScene(_ t: Int) -> Scene {
  var s = Scene()
  switch t {
  case ..<canHidden:
    let isUp = t >= 4 && t < canHidden - 4
    s.leftArm = isUp ? .up : .side
    s.rightArm = isUp ? .up : .side
    s.eyes = t >= canRaised && t < canLowered ? .happy : .open
    s.lookY = -1
  case ..<pouchThrown:
    s.lookX = -1
    s.lookY = 1
    // Swings down before the throw.
    if t >= pouchThrown - 8 { s.legs = .crouch }
  case ..<pouchCaught:
    let u = pouchFlight(t)
    if t < pouchThrown + 8 { s.leftArm = .half }
    s.lookX = u < 0.6 ? -1 : 0
    s.lookY = -1
    s.mouthOpen = u > 0.35
  case ..<pouchTucked:
    // Moves the pouch under the lip with the tongue.
    s.eyes = t < pouchCaught + 8 ? .blink : .closed
    s.shift = t < pouchCaught + 8 ? 0 : (t / 6) % 2
  case ..<mintKick: s.eyes = .closed
  case ..<mintOver:
    s.eyes = .wide
    s.lift = lift(t, from: mintKick, length: 14, height: 4)
    s.rightArm = t < mintKick + 14 ? .up : .side
    s.mouthOpen = t >= mintKick + 10
  default: s.eyes = .shades
  }
  return s
}

private func pouchFlight(_ t: Int) -> Double {
  Double(t - pouchThrown) / Double(pouchCaught - pouchThrown)
}

func drawSnus(_ t: Int, on canvas: inout Canvas, left: Int, top: Int) {
  if t < canHidden {
    // Comes up from behind the head and goes back there.
    let up = min(1, Double(t) / Double(canRaised), Double(canHidden - t) / Double(canHidden - canLowered))
    let hidden = Int((Double(canArt.count) * (1 - up)).rounded())
    canvas.stamp(Array(canArt.dropLast(hidden)), left, top - canArt.count + hidden)
    // A glint runs over the lid.
    let glint = (t - canRaised - 10) / 2
    if hidden == 0 && (0..<24).contains(glint) {
      for (r, line) in canArt.enumerated() {
        let c = glint - r / 2
        if c >= 0 && c < line.count && Array(line)[c] == "U" {
          canvas.set(left + c, top - canArt.count + r, "Z")
        }
      }
    }
    return
  }
  let isOpen = t >= lidOpen && t < lidClosed
  let art = isOpen ? openCanArt : smallCanArt
  let hand = t >= pouchThrown && t < pouchThrown + 8 ? top - 1 : top + 2
  canvas.stamp(art, left - 5, hand + 1 - art.count)

  if t >= pouchThrown && t < pouchCaught {
    let u = pouchFlight(t)
    let col = Double(left - 3) + 10.5 * u
    let row = Double(top - 3) + 8 * u - arc(u) * 13
    canvas.stamp(pouchArt, Int(col.rounded()), Int(row.rounded()))
  } else if t >= pouchCaught {
    // The lip sticks out over the pouch, and a white edge still shows until it is tucked in.
    if t < mintKick + 10 || t >= mintOver {
      canvas.fill((left + 7)...(left + 10), (top + 5)...(top + 5), "S")
      if t < pouchTucked { canvas.fill((left + 8)...(left + 9), (top + 6)...(top + 6), "X") }
    }
  }
}

extension Pet {
  func emitSnus(_ t: Int) {
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    switch t {
    case pouchCaught: fx(sparkleArt, 13, 3, 0.2, -0.2, 14)
    case mintKick:
      for side in [-1, 1] as [CGFloat] {
        fx(sparkleArt, 8 + side * 11, -3, side * 0.2, -0.2, 18)
      }
    // Cold minty breath.
    case (mintKick + 10)..<mintOver where t % 3 == 0:
      fx([["I", "Z", "Q"].randomElement()!], 10, 6, random(0.4...0.9), random(-0.2...0.15), 24)
    default: break
    }
  }
}
