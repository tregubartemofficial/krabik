import Foundation

// MARK: - Meditation: a monk in a saffron robe, with crossed legs and hands in the lap

private let floatStart = 200

/// Rises over the mat near the end, and is back before the scene is over.
private func hover(_ t: Int) -> Int {
  guard t >= floatStart else { return 0 }
  let up = min(1, Double(t - floatStart) / 25, Double(max(0, Activity.meditate.duration - 12 - t)) / 25)
  return Int((up * 4).rounded())
}

func meditationScene(_ scene: Scene, _ t: Int) -> Scene {
  var s = scene
  s.legs = .tucked
  s.leftArm = .hidden
  s.rightArm = .hidden
  s.eyes = t >= floatStart + 20 ? .happy : .closed
  // Breathes slowly: one cell up, one cell down.
  s.lift = 3 + hover(t) + (t % 80 < 40 ? 0 : 1)
  return s
}

func drawMeditation(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  let t = scene.t
  let ground = groundRow
  canvas.fill((left - 5)...(left + 22), (ground - 1)...(ground - 1), "N")
  let seat = ground - 1 - hover(t)
  // While the pet is still sitting down or getting up, the body is lower than in the scene.
  let top = min(top, seat - 9)

  // One arm is bare, the other one is under the robe.
  canvas.fill((left + 1)...(left + 2), (top + 4)...(seat - 4), "O")
  canvas.fill((left + 15)...(left + 16), (top + 4)...(seat - 4), "Y")
  canvas.fill((left + 2)...(left + 2), (top + 5)...(seat - 4), "S")
  for row in (top + 4)...(seat - 3) {
    let start = left + max(3, 11 - (row - top - 4) * 3)
    canvas.fill(start...(left + 14), row...row, "Y")
    canvas.set(start, row, "F")
    canvas.set(left + 14, row, "F")
  }
  // The crossed legs, wider than the body, with the feet on top.
  canvas.fill((left + 1)...(left + 16), (seat - 3)...(seat - 3), "Y")
  canvas.fill((left - 1)...(left + 18), (seat - 2)...(seat - 2), "Y")
  canvas.fill((left - 2)...(left + 19), (seat - 1)...(seat - 1), "F")
  canvas.fill((left + 2)...(left + 4), (seat - 2)...(seat - 2), "O")
  canvas.fill((left + 13)...(left + 15), (seat - 2)...(seat - 2), "O")
  canvas.fill((left + 6)...(left + 11), (seat - 3)...(seat - 3), "O")
  canvas.fill((left + 7)...(left + 10), (seat - 4)...(seat - 4), "S")

  // Incense.
  canvas.fill((left + 26)...(left + 26), (ground - 7)...(ground - 3), "W")
  canvas.set(left + 26, ground - 8, (t / 8) % 2 == 0 ? "F" : "R")
  canvas.stamp(["GGGGG", ".GGG."], left + 24, ground - 2)
}

// MARK: - DJ: behind the decks, with the face to the crowd

private func isHandUp(_ t: Int) -> Bool { t % 120 >= 72 }

func djScene(_ scene: Scene, _ t: Int) -> Scene {
  var s = scene
  let beat = (t / 9) % 2 == 0
  s.accessory = .headphones
  s.eyes = .happy
  s.lift = beat ? 4 : 5
  if isHandUp(t) {
    s.rightArm = beat ? .up : .half
  } else {
    s.shift = beat ? -1 : 1
  }
  return s
}

func drawDJ(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  let t = scene.t
  let ground = groundRow
  // The decks do not dance.
  let left = left - scene.shift
  let deck = ground - 9

  // The sign hangs over the pet.
  canvas.fill((left - 1)...(left - 1), 0...0, "D")
  canvas.fill((left + 18)...(left + 18), 0...0, "D")
  canvas.fill((left - 4)...(left + 21), 1...7, (t / 15) % 4 == 3 ? "P" : "H")
  canvas.stamp(glyphArt("ON", "X"), left - 2, 2)
  canvas.stamp(glyphArt("AIR", "X"), left + 8, 2)

  // Two turntables and the mixer between them.
  canvas.fill((left - 8)...(left + 25), deck...(deck + 5), "D")
  for (i, center) in [left - 3, left + 20].enumerated() {
    let cx = Double(center)
    let cy = Double(deck) + 2.5
    canvas.ellipse(cx, cy, 4.6, 2.9, "E")
    // The shine runs around, so the record is seen to spin.
    let a = Double(t) * (i == 0 && !isHandUp(t) ? 0.12 : 0.3)
    for side in [0, Double.pi] {
      canvas.set(Int((cx + cos(a + side) * 3).rounded()), Int((cy + sin(a + side) * 1.8).rounded()), "L")
    }
    canvas.fill((center - 1)...(center + 1), (deck + 2)...(deck + 3), i == 0 ? "H" : "Z")
    canvas.set(center, deck + 2, "X")
  }
  canvas.fill((left + 3)...(left + 14), deck...(deck + 5), "G")
  for k in 0..<5 {
    let height = 1 + scramble(t / 5, k) % 4
    for level in 0..<4 {
      let on: Character = level == 3 ? "R" : level == 2 ? "Y" : "V"
      canvas.set(left + 4 + k * 2, deck + 3 - level, level < height ? on : "D")
    }
    canvas.set(left + 4 + k * 2, deck + 5, (t / 9 + k) % 3 == 0 ? "Y" : "C")
  }
  // The table and the cables.
  canvas.fill((left - 9)...(left + 26), (deck + 6)...(deck + 6), "W")
  for col in [left - 7, left + 24] { canvas.fill(col...col, (deck + 7)...(ground - 1), "W") }
  for (col, color) in [(left + 4, "Z"), (left + 8, "D"), (left + 12, "Z")] as [(Int, Character)] {
    canvas.set(col, deck + 7, color)
    canvas.fill((col + 1)...(col + 2), (ground - 1)...(ground - 1), color)
  }

  // The hands on the records: one scratches, the other one joins when it is not in the air.
  let scratch = isHandUp(t) ? 0 : [0, 1, 2, 1][(t / 3) % 4]
  canvas.fill((left - 2 + scratch)...(left + scratch), deck...(deck + 1), "O")
  if !isHandUp(t) { canvas.fill((left + 17)...(left + 19), deck...(deck + 1), "O") }
}
