import Foundation

// The picture appears stroke by stroke, under the tip of the brush.

private let landscape = [
  "ZZZZZYYZ", "ZCCZZYYZ", "CCCCZZZZ", "ZZZZVVZZ", "ZVVVVVVZ", "VVVVVVVV", "VHVVHVYV",
].map(Array.init)
private let paintStart = 20
private let strokeTicks = 4
private let width = landscape[0].count
let paintingDone = paintStart + landscape.count * width * strokeTicks

/// How many cells are painted: rows from the top, there and back.
private func painted(_ t: Int) -> Int { max(0, min(landscape.count * width, (t - paintStart) / strokeTicks)) }
private func cell(_ index: Int) -> (row: Int, col: Int) {
  let row = index / width
  return (row, row % 2 == 0 ? index % width : width - 1 - index % width)
}

func paintingScene(_ scene: Scene, _ t: Int) -> Scene {
  var s = scene
  if t >= paintingDone {
    s.leftArm = .up
    s.rightArm = .up
    s.eyes = .happy
    return s
  }
  let tip = cell(painted(t))
  s.lookX = 1
  s.lookY = tip.row < 3 ? -1 : 0
  // Leans after the brush, and raises the hand for the sky.
  s.shift = tip.col / 2
  s.rightArm = tip.row < 4 ? .half : .side
  return s
}

func drawPainting(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  let t = scene.t
  let ground = groundRow
  let col = left - scene.shift + 22
  let row = ground - 16
  // The easel: a post, a shelf, and two legs.
  canvas.fill((col + 4)...(col + 5), (row - 1)...(row - 1), "W")
  canvas.line(col, row + 10, col - 2, ground - 1, "W")
  canvas.line(col + 9, row + 10, col + 11, ground - 1, "W")
  canvas.fill((col - 1)...(col + 10), (row + 9)...(row + 9), "W")
  canvas.fill(col...(col + 9), row...(row + 8), "M")
  canvas.fill((col + 1)...(col + 8), (row + 1)...(row + 7), "X")
  let count = painted(t)
  for index in 0..<count {
    let at = cell(index)
    canvas.set(col + 1 + at.col, row + 1 + at.row, landscape[at.row][at.col])
  }
  guard t < paintingDone else { return }
  let tip = cell(count)
  let hand = scene.rightArm == .half ? top + 1 : top + 5
  canvas.line(left + 18, hand, col + 1 + tip.col, row + 1 + tip.row, "D")
  canvas.set(col + 1 + tip.col, row + 1 + tip.row, landscape[tip.row][tip.col])
}
