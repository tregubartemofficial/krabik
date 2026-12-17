import Foundation

// MARK: - Reading a file: a big book with pages that turn, and something found in it

private let pageTicks = 24
private let turnTicks = 12
private let found = 96

func readFileScene(_ t: Int) -> Scene {
  var s = Scene()
  s.leftArm = .hidden
  s.rightArm = .hidden
  // Looks over the edge of the book.
  s.lift = 2
  if t < found {
    // The eyes run along the line, and follow the page.
    s.lookX = t % pageTicks < turnTicks ? (t % pageTicks < 6 ? 1 : -1) : (t / 4) % 3 - 1
  } else {
    s.eyes = t < found + 14 ? .wide : .happy
    s.lift = 2 + lift(t, from: found, length: 12, height: 3)
    s.rightArm = .up
  }
  return s
}

func drawReadFile(_ scene: Scene, on canvas: inout Canvas, left: Int) {
  let t = scene.t
  let left = left - scene.shift
  let top = groundRow - 8
  canvas.fill((left - 6)...(left + 23), top...(groundRow - 1), "R")
  canvas.fill((left - 5)...(left + 22), (top - 1)...(groundRow - 2), "C")
  canvas.fill((left + 8)...(left + 9), (top - 1)...(groundRow - 1), "M")
  let page = t / pageTicks
  for side in 0..<2 {
    for row in 0..<3 {
      let length = 5 + scramble(page + side, row) % 5
      let start = side == 0 ? left - 3 : left + 12
      let isFound = t >= found && side == 1 && row == 1
      if isFound { canvas.fill((start - 1)...(start + 9), (top + 1)...(top + 3), "Y") }
      canvas.fill(start...(start + (isFound ? 8 : length)), (top + row * 2)...(top + row * 2), isFound ? "R" : "G")
    }
  }
  // A page goes over in a high arc.
  if t < found && t % pageTicks < turnTicks {
    let u = Double(t % pageTicks) / Double(turnTicks - 1)
    let tip = Double(left) + 8.5 + cos(u * .pi) * 13
    let rise = sin(u * .pi) * 6
    for k in 0...26 {
      let part = Double(k) / 26
      let col = Int((Double(left) + 8.5 + (tip - Double(left) - 8.5) * part).rounded())
      let lifted = Int((rise * part).rounded())
      canvas.fill(col...col, (top - 1 - lifted)...(groundRow - 3 - lifted), "X")
      if k % 4 == 2 { canvas.set(col, top + 2 - lifted, "L") }
    }
    canvas.fill(Int(tip.rounded())...Int(tip.rounded()), (top - 1 - Int(rise))...(groundRow - 3 - Int(rise)), "L")
  }
  if t >= found { canvas.stamp(bangArt, left + 8, groundRow - 22) }
}

// MARK: - Researching: a tall page and a big magnifier that goes over it

private let searchCycle = 120
private let searchFound = 84

func researchScene(_ scene: Scene, _ t: Int) -> Scene {
  var s = scene
  let k = t % searchCycle
  s.turn = 2
  s.lookX = 1
  if k < searchFound {
    s.lookY = k < searchFound / 2 ? -1 : 0
    s.lean = 1
    s.rightArm = k < searchFound / 2 ? .half : .side
  } else {
    s.eyes = k < searchFound + 14 ? .wide : .happy
    s.lift = lift(k, from: searchFound, length: 12, height: 3)
    s.leftArm = .up
  }
  return s
}

func drawResearch(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  let t = scene.t
  let k = t % searchCycle
  let left = left - scene.shift
  let col = left + 20
  let row = groundRow - 18
  let isFound = k >= searchFound
  canvas.fill(col...(col + 13), row...(groundRow - 1), "M")
  canvas.fill((col + 1)...(col + 12), (row + 1)...(groundRow - 2), "C")
  for line in 0..<7 {
    let length = 5 + scramble(t / searchCycle, line) % 6
    let at = row + 3 + line * 2
    if isFound && line == 4 { canvas.fill((col + 1)...(col + 12), (at - 1)...(at + 1), "Y") }
    canvas.fill((col + 2)...(col + 2 + length), at...at, isFound && line == 4 ? "R" : "G")
  }
  // Goes over the page in three sweeps, then stops at the find.
  let part = min(1, Double(k) / Double(searchFound))
  let sweep = isFound ? 0.45 : (1 - cos(part * 6 * .pi)) / 2
  let cx = Double(col) + 3 + sweep * 7
  let cy = Double(row) + 4 + (isFound ? 7 : part * 9)
  if !isFound {
    let hand = scene.rightArm == .half ? top + 1 : top + 5
    canvas.line(left + 18, hand, Int(cx) - 3, Int(cy) + 3, "W")
    canvas.line(left + 18, hand + 1, Int(cx) - 3, Int(cy) + 4, "W")
    canvas.ellipse(cx, cy, 4.6, 4.6, "D")
    canvas.ellipse(cx, cy, 3.6, 3.6, "I")
    // The letters are big under the glass.
    for r in [-1, 1] { canvas.fill((Int(cx) - 2)...(Int(cx) + 1 + (k / 5) % 2), (Int(cy) + r)...(Int(cy) + r), "D") }
    canvas.set(Int(cx) - 2, Int(cy) - 2, "X")
  } else {
    canvas.stamp(bangArt, left + 8, groundRow - 22)
  }
}
