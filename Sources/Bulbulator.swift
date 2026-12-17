import Foundation

// A homemade pipe of glass: it bubbles, fills with smoke, and a cloud comes out.
// All times are in ticks of the scene.

private let lighterOn = 30
private let inhaleStart = 50
let bulbulatorExhale = 135
private let exhaleEnd = 180
private let coughEnd = 215
private let floatEnd = 325

/// Glass with a thick neck and a round flask, water in it, and a green bowl on a stem.
private let glassArt = [
  "..TXXXXXT......",
  "...TXIIT.......",
  "...TXIIT.......",
  "...TXIIT.......",
  "...TXIIT.......",
  "..TXXIIIT......",
  "..TXXIIIT......",
  "...TXIIT.......",
  "...TXIIT....VVV",
  "..TXIIIIT...VQV",
  ".TXXIIIIIT.TVT.",
  "TXXIIIIIIITIT..",
  "TAXAAAAAAATT...",
  "TAXAAAAAAAT....",
  ".TAAAAAAAT.....",
  "..TTTTTTT......",
]
private let waterRow = 12
let bulbulatorHeight = glassArt.count

/// A part of the neck slides in, so that the glass fits behind the back.
let packedBulbulatorArt = [glassArt[0]] + Array(glassArt[5...])

private let stretchStart = 34
private let stretchHeight = 9
/// The glass is taller than the pet, so the pet stretches its legs to reach the top.
private func stretch(_ t: Int) -> Int {
  if t < bulbulatorExhale { return max(0, min(stretchHeight, (t - stretchStart) * 2 / 3)) }
  return max(0, stretchHeight - max(0, t - bulbulatorExhale - 12) / 2)
}

private func isInhaling(_ t: Int) -> Bool { t >= inhaleStart && t < bulbulatorExhale - 15 }

/// The glass stands next to the pet, and moves to the mouth for the inhale.
func bulbulatorCol(_ t: Int) -> Int {
  let aside = 19
  let mouth = 13
  if t < inhaleStart - 10 { return aside }
  if t < bulbulatorExhale { return max(mouth, aside - (t - inhaleStart + 10) / 2) }
  return min(aside, mouth + (t - bulbulatorExhale) / 2)
}

func bulbulatorArt(_ t: Int) -> [String] {
  var art = glassArt.map(Array.init)
  // The smoke rises above the water, and is gone after the inhale.
  let smoke = isInhaling(t) ? min(waterRow, (t - inhaleStart) / 4) : 0
  for r in (waterRow - smoke)..<waterRow {
    for c in art[r].indices where "XI".contains(art[r][c]) {
      art[r][c] = ["L", "C", "M"][(c + r + t / 5) % 3]
    }
  }
  if isInhaling(t) {
    for k in 0..<3 {
      let rise = (t / 3 + k) % 3
      art[waterRow + 2 - rise][2 + (k * 3 + t / 9) % 6] = "X"
    }
  }
  let isLit = t >= lighterOn && t < bulbulatorExhale
  if isLit {
    let glow: Character = isInhaling(t) && (t / 3) % 2 == 0 ? "Y" : "F"
    art[8][12] = "F"
    art[8][13] = glow
    art[8][14] = "F"
  }
  return art.map { String($0) }
}

func bulbulatorScene(_ t: Int) -> Scene {
  var s = Scene()
  switch t {
  case ..<(inhaleStart - 10):
    s.lookX = 1
    s.lookY = 1
    s.turn = 2
  case ..<(bulbulatorExhale - 15):
    s.turn = 2
    s.rightArm = .hidden
    s.eyes = t < inhaleStart ? .open : .closed
  case ..<bulbulatorExhale:
    // Holds its breath.
    s.eyes = .squeeze
    s.shift = (t / 2) % 2
  case ..<exhaleEnd:
    s.eyes = .closed
    s.mouthOpen = true
  case ..<coughEnd:
    s.eyes = .squeeze
    s.leftArm = .hidden
    s.mouthOpen = (t / 5) % 2 == 0
    s.shift = (t / 5) % 2 * 2
    s.legs = .crouch
  case ..<floatEnd:
    // Light as a feather.
    let up = min(1, Double(t - coughEnd) / 20, Double(floatEnd - t) / 20)
    s.lift = Int((up * (4 + sin(Double(t) * 0.1) * 1.5)).rounded())
    s.eyes = t < coughEnd + 45 ? .dizzy : .happy
    s.leftArm = .half
    s.shift = Int((sin(Double(t) * 0.07) * 2 * up).rounded())
  default: s.eyes = .happy
  }
  s.lift += stretch(t)
  return s
}

func drawBulbulator(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  let t = scene.t
  if stretch(t) > 0 {
    for leg in [3, 6, 11, 14] where top + 12 < groundRow {
      canvas.fill((left + leg)...(left + leg), (top + 12)...(groundRow - 1), scene.body)
    }
  }
  // The glass stays on the ground while the pet shakes and floats.
  let col = left - scene.shift + bulbulatorCol(t)
  canvas.stamp(bulbulatorArt(t), col, groundRow - bulbulatorHeight)
  if isInhaling(t) {
    // The lips on the rim, and a hand on the neck.
    canvas.fill((left + 15)...(left + 15), (top + 5)...(top + 6), "S")
    canvas.fill((left + 15)...(left + 17), (top + 8)...(top + 9), scene.body)
  }
  if t >= lighterOn && t < inhaleStart + 25 {
    canvas.stamp([(t / 3) % 2 == 0 ? "Y." : ".Y", "FY", "HH", "HH", "HH"], col + 14, groundRow - 12)
  }
}

extension Pet {
  func emitBulbulator(_ t: Int) {
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    switch t {
    case inhaleStart..<(bulbulatorExhale - 15) where t % 10 == 0:
      fx(["G"], CGFloat(bulbulatorCol(t)) + 13, 2, random(-0.05...0.1), -0.2, 20)
    case bulbulatorExhale..<exhaleEnd where t % 2 == 0:
      fx(t % 3 == 0 ? smokeArt : puffArt, 8, 5 - CGFloat(stretch(t)), random(-0.6...0.6), random(-0.45 ... -0.1), 45)
    case exhaleEnd..<coughEnd where t % 10 == 0:
      fx(puffArt, 9, 5, random(0.2...0.5), random(-0.3 ... -0.1), 18)
    case coughEnd..<floatEnd where t % 16 == 0:
      fx([starArt, sparkleArt].randomElement()!, random(-2...18), -4, random(-0.1...0.1), -0.12, 24)
    default: break
    }
  }
}
