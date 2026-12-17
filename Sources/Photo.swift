import Foundation

// An instant camera: the pet aims at you, the flash goes off, a picture slides out, gets its
// colors while the pet shakes it, and is shown to you.

let cameraCol = 2
private let cameraRaised = 45
let photoFlash = 95
private let photoOut = 108
/// The pet takes the picture out and lowers the camera.
private let photoTaken = 134
private let photoShown = 205
private let photoAway = 262
private let photoGone = 280

let cameraArt = [
  ".....LLLLL.RR.",
  "LLLLLLLLLLLLLL",
  "LXXXLLEEELLLLL",
  "LXXXLEZZZELLLL",
  "DDDDEZXZZZEDDD",
  "DDDDEZZZBZEDDD",
  "DDDDDEZBZEDDDD",
  "LLLLLLLLLLLLLL",
]

private let pictures = [
  ["ZZZZZYY", "ZZZZZYY", "ZZVZZZZ", "ZVVVZVZ", "VVVVVVV", "VVVVVVV"],
  ["CCCCCCC", "CHHCHHC", "CHHHHHC", "CCHHHCC", "CCCHCCC", "CCCCCCC"],
  ["ZZZZZZZ", "ZOOOOOZ", "ZOEOEOZ", "ZOOOOOZ", "ZOZZZOZ", "VVVVVVV"],
]

/// The white card: gray at first, then the picture comes through.
func photoArt(_ seed: Int, _ t: Int) -> [String] {
  let picture = pictures[pick(seed, 1, pictures.count)].map(Array.init)
  let ready = Double(t - photoTaken) / Double(photoShown - photoTaken)
  var art = ["XXXXXXXXX"]
  for r in 0..<6 {
    let row = (0..<7).map { c -> Character in
      Double(scramble(seed + c, r) % 100) / 100 < ready ? picture[r][c] : "G"
    }
    art.append("X" + String(row) + "X")
  }
  return art + ["XXXXXXXXX", "XXXXXXXXX"]
}

/// Over the eyes while the pet aims, on the chest before and after.
func cameraRow(_ t: Int) -> Int {
  let chest = 4
  let eye = -1
  if t < cameraRaised { return chest }
  if t < photoTaken { return max(eye, chest - (t - cameraRaised)) }
  return min(chest, eye + t - photoTaken)
}

func photoScene(_ scene: Scene, _ t: Int) -> Scene {
  var s = scene
  switch t {
  case ..<cameraRaised:
    // Smile, please.
    s.eyes = .happy
    s.leftArm = t > 22 && (t / 5) % 2 == 0 ? .up : .side
  case ..<photoTaken:
    s.leftArm = .half
    s.rightArm = .half
    s.legs = t < photoFlash ? .crouch : .stand
    s.shift = t < photoFlash - 15 ? [0, 1, 0, -1][(t / 10) % 4] : 0
  case ..<photoShown:
    s.rightArm = (t / 4) % 2 == 0 ? .up : .half
    s.lookX = 1
    s.lookY = -1
  case ..<photoAway:
    s.rightArm = .up
    s.eyes = .happy
  default: s.eyes = .happy
  }
  return s
}

func drawPhoto(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  let t = scene.t
  let row = top + cameraRow(t)
  let art = photoArt(scene.variant, t)
  if t >= photoOut && t < photoTaken {
    // Slides out of the slot in the bottom of the camera.
    let out = min(5, (t - photoOut) / 4 + 1)
    canvas.stamp(Array(art.suffix(out)), left + 5, row + cameraArt.count)
  }
  canvas.stamp(cameraArt, left + cameraCol, row)
  // The small lamp blinks faster and faster before the shot.
  if t >= 55 && t < photoFlash && (t / (t < 78 ? 6 : 3)) % 2 == 0 {
    canvas.set(left + cameraCol + 12, row + 2, "R")
  }
  if t >= photoFlash && t < photoFlash + 7 {
    let cx = left + cameraCol + 2
    let cy = row + 2
    let reach = Double(5 + (t - photoFlash) * 2)
    for k in 0..<12 {
      let a = Double(k) * .pi / 6
      let far = k % 2 == 0 ? reach : reach * 0.6
      canvas.line(
        cx + Int(cos(a) * 4), cy + Int(sin(a) * 3), cx + Int(cos(a) * far), cy + Int(sin(a) * far * 0.8), "X")
    }
    canvas.ellipse(Double(cx), Double(cy), 4, 3, "X")
  }
  if t >= photoTaken && t < photoGone {
    let shake = t < photoShown ? (t / 4) % 2 * 2 : 0
    let item = CarriedItem(art: art, col: left + 15 + shake, row: top - 9 + shake / 2)
    let away = Double(photoGone - t) / Double(photoGone - photoAway)
    canvas.carry(item, reveal: min(1, away), left: left, top: top)
  }
}
