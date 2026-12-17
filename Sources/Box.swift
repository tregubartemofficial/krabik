import Foundation

// Too many quick clicks: the pet takes a flat cardboard from behind its back, unfolds it
// and covers itself. It sits still, sneaks away from the cursor under the box,
// and folds it up again when it feels safe.

private let takeOut = 14..<32
private let unfold = 38
private let foldStep = 6
/// Half of the width while the box opens.
private let openings = [5, 7, 9, 11]
private let boxRaised = unfold + foldStep * 4 + 2
let boxLanded = boxRaised + 10
private let sneak = (boxLanded + 40)..<(boxLanded + 106)
private let boxOpens = boxLanded + 146
private let boxFolded = boxOpens + foldStep * 4
private let putAway = (boxFolded + 6)..<(boxFolded + 26)
let boxLength = putAway.upperBound + 14
private let shakeLength = 12

private let halfWidth = 11
private let sideHeight = 14
private let flatArt = ["cccccccccc"] + (0..<10).map { $0 == 5 ? "cbbbddbbbc" : "cbbbeebbbc" } + ["dddddddddd"]

private func isSneaking(_ t: Int) -> Bool { sneak.contains(t) }

func boxScene(_ c: MomentCtx) -> Scene {
  var s = Scene()
  let t = c.t
  func tug() {
    s.leftArm = (t / foldStep) % 2 == 0 ? .half : .side
    s.rightArm = s.leftArm
  }
  switch t {
  case ..<takeOut.lowerBound:
    s.eyes = .angry
    s.shift = (t / 2) % 2
  case ..<unfold:
    s.eyes = .angry
    s.rightArm = t < takeOut.lowerBound + 8 ? .hidden : .side
  case ..<boxRaised: tug()
  case ..<boxLanded:
    s.leftArm = .half
    s.rightArm = .half
    s.legs = t > boxLanded - 4 ? .short : .stand
  case ..<boxOpens:
    // Only the feet are seen when it sneaks, and the box draws those.
    s.hidden = true
    if let hit = c.hit, t - hit < shakeLength { s.shift = (t / 2) % 2 == 0 ? 1 : -1 }
  case ..<boxFolded: tug()
  default:
    s.eyes = .happy
    s.rightArm = (putAway.upperBound - 8..<putAway.upperBound).contains(t) ? .hidden : .side
  }
  return s
}

func drawBoxScene(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  let t = scene.t
  func flat(_ reveal: Double) {
    let item = CarriedItem(art: flatArt, col: left + 4, row: groundRow - flatArt.count)
    canvas.carry(item, reveal: reveal, left: left, top: top)
  }
  switch t {
  case ..<takeOut.lowerBound: break
  case ..<unfold: flat(min(1, Double(t - takeOut.lowerBound) / Double(takeOut.count)))
  case ..<boxRaised:
    drawBox(openings[min(3, (t - unfold) / foldStep)], raise: 0, on: &canvas, left: left)
  case ..<boxLanded:
    // Up, and down over the head.
    drawBox(halfWidth, raise: min(4, (t - boxRaised + 1) * 2, (boxLanded - t) * 2), on: &canvas, left: left)
  case ..<boxOpens:
    var raise = 0
    if isSneaking(t) {
      raise = min(3, t - sneak.lowerBound + 1, sneak.upperBound - t) + (t / 5) % 2
      // Small quick steps.
      for (i, col) in [3, 6, 11, 14].enumerated() {
        let up = (t / 4 + i) % 2
        canvas.fill((left + col)...(left + col), (groundRow - 9)...(groundRow - 1 - up), scene.body)
      }
    }
    drawBox(halfWidth, raise: raise, on: &canvas, left: left)
  case ..<boxFolded:
    drawBox(openings[3 - (t - boxOpens) / foldStep], raise: 0, on: &canvas, left: left)
  case ..<putAway.upperBound:
    flat(1 - Double(max(0, t - putAway.lowerBound + 1)) / Double(putAway.count))
  default: break
  }
}

/// Seen from the front and a little from above, like the pet itself.
/// `half` is below `halfWidth` while the box is being unfolded.
private func drawBox(_ half: Int, raise: Int, on canvas: inout Canvas, left: Int) {
  let first = left + 10 - half
  let last = left + 6 + half
  let bottom = groundRow - 1 - raise
  let front = bottom - sideHeight + 1
  let depth = 3
  // The lid and the right side go back at a slant, so the corners stay sharp.
  for k in 1...depth {
    canvas.fill((first + k)...(last + k), (front - k)...(front - k), "a")
    canvas.fill((last + k)...(last + k), (front - k + 1)...(bottom - k), "c")
    canvas.set(last + k, bottom - k, "d")
    canvas.fill((left + 6 + k)...(left + 9 + k), (front - k)...(front - k), "e")
  }
  canvas.fill(first...last, front...bottom, "b")
  canvas.fill(first...last, bottom...bottom, "d")
  canvas.fill(first...first, front...bottom, "c")
  canvas.fill((left + 6)...(left + 9), front...(front + 2), "e")
  canvas.fill((left + 6)...(left + 9), (front + 2)...(front + 2), "f")
  guard half == halfWidth else { return }

  // Scuffs.
  canvas.fill((left + 1)...(left + 2), (bottom - 2)...(bottom - 2), "c")
  canvas.set(left + 3, bottom - 3, "c")
  canvas.fill((left + 14)...(left + 15), (front + 2)...(front + 2), "c")
  canvas.set(left, front + 2, "c")
}

extension Pet {
  func playBox(_ t: Int) {
    momentAim = cursor.x > x + width / 2 ? 1 : -1
    if isSneaking(t) { x -= CGFloat(momentAim) * 1.2 }
  }

  func emitBox(_ t: Int) {
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    if t == boxLanded {
      for _ in 0..<8 { fx(dustArt, random(-4...22), 11, random(-0.7...0.7), -0.2, 14) }
    }
    // Every fold pops open.
    if t >= unfold && t < unfold + foldStep * 4 && (t - unfold) % foldStep == 0 {
      for side in [-1, 1] as [CGFloat] { fx(["LL"], 8 + side * 13, 2, side * 0.4, -0.1, 8) }
    }
    if t == 2 || t == 9 { fx(puffArt, t == 2 ? 0 : 15, 3, t == 2 ? -0.3 : 0.3, -0.2, 16) }
    if let hit = momentHit, t == hit + 1 { fx(bangArt, 8, -14, 0, -0.1, 20) }
  }
}
