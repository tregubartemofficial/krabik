import Cocoa

enum Arm { case side, half, up, hidden }
enum Legs {
  case stand, stepA, stepB, crouch, short, shortTap, tucked, kick
  /// Sitting on an edge, with the legs hanging over it.
  case dangleA, dangleB
  /// The back leg is off the skateboard and pushes: the scene draws it.
  case push
  /// Standing, with one foot tapping.
  case shortTapStanding

  /// How many cells the body sits lower than when standing.
  var sink: Int {
    switch self {
    case .crouch: return 1
    case .short, .shortTap: return 2
    case .tucked, .dangleA, .dangleB: return 3
    default: return 0
    }
  }
}
enum Eyes {
  case open, blink, happy, closed, dizzy, wide, squeeze, sad, angry, hearts, shades
}
enum Gear { case none, jet, chute }

let canvasCols = 52
let canvasRows = 35
let mascotCols = 18
let mascotRows = 15
let mascotLeft = 17
let groundRow = 27
/// From the top of the canopy to the top of the body, in cells.
let chuteHeight = 20
var pixel = CGFloat(Settings.size)

let palette: [Character: NSColor] = [
  "O": NSColor(srgbRed: 0.851, green: 0.467, blue: 0.341, alpha: 1),
  "E": NSColor(srgbRed: 0.08, green: 0.08, blue: 0.08, alpha: 1),
  "G": NSColor(srgbRed: 0.5, green: 0.5, blue: 0.52, alpha: 1),
  "D": NSColor(srgbRed: 0.36, green: 0.36, blue: 0.38, alpha: 1),
  "Y": NSColor(srgbRed: 1.0, green: 0.72, blue: 0.15, alpha: 1),
  "F": NSColor(srgbRed: 0.95, green: 0.45, blue: 0.15, alpha: 1),
  "R": NSColor(srgbRed: 0.8, green: 0.33, blue: 0.24, alpha: 1),
  "C": NSColor(srgbRed: 0.96, green: 0.93, blue: 0.84, alpha: 1),
  "L": NSColor(srgbRed: 0.6, green: 0.6, blue: 0.62, alpha: 1),
  "H": NSColor(srgbRed: 0.93, green: 0.27, blue: 0.42, alpha: 1),
  "Z": NSColor(srgbRed: 0.45, green: 0.62, blue: 0.92, alpha: 1),
  "N": NSColor(srgbRed: 0.62, green: 0.45, blue: 0.9, alpha: 1),
  "S": NSColor(srgbRed: 0.75, green: 0.4, blue: 0.3, alpha: 1),
  "P": NSColor(srgbRed: 0.45, green: 0.16, blue: 0.32, alpha: 1),
  "M": NSColor(srgbRed: 0.7, green: 0.68, blue: 0.64, alpha: 1),
  "V": NSColor(srgbRed: 0.35, green: 0.75, blue: 0.4, alpha: 1),
  "W": NSColor(srgbRed: 0.6, green: 0.38, blue: 0.2, alpha: 1),
  "X": NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1),
  "I": NSColor(srgbRed: 0.76, green: 0.86, blue: 0.96, alpha: 1),
  "B": NSColor(srgbRed: 0.2, green: 0.3, blue: 0.62, alpha: 1),
  "U": NSColor(srgbRed: 0.05, green: 0.2, blue: 0.82, alpha: 1),
  "Q": NSColor(srgbRed: 0.62, green: 0.86, blue: 0.4, alpha: 1),
  "J": NSColor(srgbRed: 0.92, green: 0.8, blue: 0.55, alpha: 1),
  "T": NSColor(srgbRed: 0.12, green: 0.33, blue: 0.36, alpha: 1),
  "A": NSColor(srgbRed: 0.64, green: 0.7, blue: 0.9, alpha: 1),
  // The cardboard box: lid, lit side, dark side, edges, tape in the light and in the shadow.
  "a": NSColor(srgbRed: 0.9, green: 0.65, blue: 0.44, alpha: 1),
  "b": NSColor(srgbRed: 0.73, green: 0.44, blue: 0.31, alpha: 1),
  "c": NSColor(srgbRed: 0.46, green: 0.25, blue: 0.22, alpha: 1),
  "d": NSColor(srgbRed: 0.26, green: 0.15, blue: 0.2, alpha: 1),
  "e": NSColor(srgbRed: 0.55, green: 0.62, blue: 0.73, alpha: 1),
  "f": NSColor(srgbRed: 0.24, green: 0.28, blue: 0.42, alpha: 1),
  // The hard hat: its shadow and its shine.
  "g": NSColor(srgbRed: 0.85, green: 0.52, blue: 0.08, alpha: 1),
  "h": NSColor(srgbRed: 1.0, green: 0.88, blue: 0.5, alpha: 1),
  "K": NSColor(srgbRed: 0.1, green: 0.1, blue: 0.2, alpha: 1),
]

let heartArt = [".H.H.", "HHHHH", ".HHH.", "..H.."]
let sleepArt = ["ZZZZ", "..Z.", ".Z..", "ZZZZ"]
let noteArt = [".NNN", ".N.N", "NN.N", "NN.."]
let starArt = [".Y.", "YYY", ".Y."]
let smokeArt = ["GG", "GG"]
let dustArt = ["L"]

struct Particle {
  let art: [String]
  var x: CGFloat
  var y: CGFloat
  var vx: CGFloat
  var vy: CGFloat
  var life: Int
}

struct Scene {
  var leftArm: Arm = .side
  var rightArm: Arm = .side
  var legs: Legs = .stand
  var eyes: Eyes = .open
  var lookX = 0
  var lookY = 0
  var shift = 0
  var gear: Gear = .none
  var flicker = 0
  var prop: Activity? = nil
  var mood: Mood? = nil
  var mouthOpen = false
  var t = 0
  var lift = 0
  /// How many cells lower the pet is drawn to make room above it.
  /// The window moves up by the same amount, so the pet stays in place on the screen.
  var drop = 0
  /// -3...3: how far the body is turned. Negative is left, 3 is almost a profile.
  var turn = 0
  /// 1 or 2: the front arm taps the keys. 0: not typing.
  var typing = 0
  /// Above 0: the body is longer and thinner. Below 0: flat and wide. The feet stay in place.
  var stretch = 0
  /// How many cells the head is ahead of the feet. Negative is to the left.
  var lean = 0
  var particles: [Particle] = []
  var accessory: Accessory = .none
  var moment: Moment? = nil
  var variant = 0
  var body: Character = "O"
  var hidden = false
  var glitch = 0
  var aim = 0
  var moon = false
  /// 0...1: how much of the props is visible while one scene changes into another.
  var reveal = 1.0
  var worn: Accessory = .none
  /// The scarf on its way to the neck, or already there.
  var scarf = Scarf()
}

struct Canvas: Equatable {
  var cells = Array(
    repeating: Array(repeating: Character("."), count: canvasCols), count: canvasRows)

  mutating func set(_ col: Int, _ row: Int, _ ch: Character) {
    guard cells.indices.contains(row), cells[row].indices.contains(col) else { return }
    cells[row][col] = ch
  }

  mutating func fill(_ cols: ClosedRange<Int>, _ rows: ClosedRange<Int>, _ ch: Character) {
    for r in rows { for c in cols { set(c, r, ch) } }
  }

  /// Moves the rows above the pivot sideways, and the two rows below it half as far.
  mutating func tilt(_ columns: Int, pivot: Int) {
    for r in 0..<min(canvasRows, pivot + 2) {
      let by = r < pivot ? columns : columns / 2
      let line = cells[r]
      for c in 0..<canvasCols { cells[r][c] = line.indices.contains(c - by) ? line[c - by] : "." }
    }
  }

  mutating func stamp(_ art: [String], _ col: Int, _ row: Int) {
    for (r, line) in art.enumerated() {
      for (c, ch) in line.enumerated() where ch != "." { set(col + c, row + r, ch) }
    }
  }
}

/// Where the eyes are: they slide to the front edge and get closer when the pet turns.
func eyeColumns(_ turn: Int, left: Int) -> [Int] {
  let right = [(5, 12), (6, 12), (7, 13), (8, 13)][min(3, abs(turn))]
  return turn >= 0 ? [left + right.0, left + right.1] : [left + 17 - right.1, left + 17 - right.0]
}

/// The mascot itself: body, legs, arms and eyes. Used for the pet, and for clones.
func drawMascot(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  let legLengths: [Int]
  switch scene.legs {
  case .stand: legLengths = [3, 3, 3, 3]
  case .stepA: legLengths = [3, 2, 3, 2]
  case .stepB: legLengths = [2, 3, 2, 3]
  case .crouch: legLengths = [2, 2, 2, 2]
  case .short: legLengths = [1, 1, 1, 1]
  case .shortTap: legLengths = [1, 1, 1, 0]
  case .tucked: legLengths = [0, 0, 0, 0]
  case .kick: legLengths = [3, 3, 3, 1]
  case .dangleA: legLengths = [3, 2, 3, 2]
  case .dangleB: legLengths = [2, 3, 2, 3]
  case .push: legLengths = scene.turn >= 0 ? [0, 3, 3, 3] : [3, 3, 3, 0]
  case .shortTapStanding: legLengths = [3, 3, 3, 2]
  }
  let skin = scene.body
  let feet = top
  let top = top - scene.stretch
  let wide = scene.stretch < 0 ? 1 : scene.stretch >= 2 ? -1 : 0
  let body = (left + 3 - wide)...(left + 14 + wide)
  if !scene.hidden {
    let turn = scene.turn
    let depth = abs(turn)
    let front = turn.signum()
    // The far arm goes first: the body covers it as the pet turns.
    for (arm, col, side) in [(scene.leftArm, left - wide, -1), (scene.rightArm, left + 15 + wide, 1)] {
      let isFar = turn != 0 && side != front
      let c = isFar ? col + turn : col
      let drop = depth >= 2 && !isFar ? 1 + scene.typing : 0
      switch arm {
      case .side:
        canvas.fill(c...(c + 2), (top + 3 + drop)...(top + 5 + drop), skin)
        if drop > 0 && skin == "O" { canvas.fill(c...(c + 2), (top + 5 + drop)...(top + 5 + drop), "S") }
      case .half: canvas.fill(c...(c + 2), top...(top + 2), skin)
      case .up: canvas.fill(c...(c + 2), (top - 3)...top, skin)
      case .hidden: break
      }
    }
    canvas.fill(body, top...(feet + 8), skin)
    if turn != 0 && skin == "O" {
      let col = turn > 0 ? body.lowerBound : body.upperBound + 1 - depth
      canvas.fill(col...(col + depth - 1), top...(feet + 8), "S")
    }
    let isStepping = turn != 0 && (scene.legs == .stepA || scene.legs == .stepB)
    for (index, col) in [3, 6, 11, 14].enumerated() where legLengths[index] > 0 {
      var length = legLengths[index]
      var foot = 0
      if isStepping {
        // Four phases: foot ahead, under the body, behind, lifted and carried forward.
        let phase = (scene.t / 3 + index % 2 * 2) % 4
        length = phase == 3 ? 2 : 3
        foot = [front, 0, -front, 0][phase]
      } else if depth == 3 && length > 1 {
        foot = -front
      }
      for r in 0..<length {
        let isFoot = r == length - 1
        let c = min(max(left + col, body.lowerBound), body.upperBound)
        canvas.set(c + (isFoot ? foot : 0), feet + 9 + r, skin)
      }
    }
  }

  for (index, eye) in eyeColumns(scene.turn, left: left).enumerated() where !scene.hidden {
    switch scene.eyes {
    case .open:
      let c = eye + scene.lookX
      let r = top + 2 + scene.lookY
      canvas.fill(c...c, r...(r + 1), "E")
    case .blink: canvas.set(eye, top + 3, "E")
    case .happy: canvas.stamp([".E.", "E.E"], eye - 1, top + 2)
    case .closed: canvas.fill((eye - 1)...(eye + 1), (top + 3)...(top + 3), "E")
    case .dizzy: canvas.stamp(["E.E", ".E.", "E.E"], eye - 1, top + 1)
    case .wide: canvas.stamp(["EEE", "ECE", "EEE"], eye - 1, top + 1)
    case .squeeze:
      canvas.stamp(
        index == 0 ? ["E..", ".E.", "E.."] : ["..E", ".E.", "..E"], eye - 1, top + 1)
    case .sad:
      canvas.stamp(
        index == 0 ? ["..E", "EE.", ".E.", ".E."] : ["E..", ".EE", ".E.", ".E."],
        eye - 1, top)
    case .angry:
      canvas.stamp(
        index == 0 ? ["E..", ".EE", ".E.", ".E."] : ["..E", "EE.", ".E.", ".E."],
        eye - 1, top)
    case .hearts: canvas.stamp(heartArt, eye - 2, top + 1)
    case .shades:
      canvas.fill((left + 3)...(left + 14), (top + 1)...(top + 1), "E")
      canvas.stamp(["ECEEE", ".EEE."], eye - 2, top + 2)
    }
  }
}

func render(_ scene: Scene) -> Canvas {
  if scene.reveal < 1 {
    let left = mascotLeft + scene.shift
    let top = groundRow - 12 + scene.legs.sink - scene.lift + scene.drop
    if let item = carriedItem(scene, left: left, top: top) {
      // The hat still changes in place, only the thing in the hand travels.
      var dressed = scene.bare
      dressed.accessory = scene.accessory
      var canvas = blend(render(scene.bare), render(dressed), reveal: scene.reveal)
      canvas.carry(item, reveal: scene.reveal, left: left, top: top)
      return canvas
    }
    var whole = scene
    whole.reveal = 1
    return blend(render(scene.bare), render(whole), reveal: scene.reveal)
  }
  var canvas = Canvas()
  let left = mascotLeft + scene.shift
  let top = groundRow - 12 + scene.legs.sink - scene.lift + scene.drop
  drawMascot(scene, on: &canvas, left: left, top: top)
  if !scene.hidden { drawAccessory(scene.accessory, on: &canvas, left: left, top: top - scene.stretch, turn: scene.turn) }
  if !scene.hidden { scene.scarf.draw(on: &canvas, left: left, top: top - scene.stretch) }
  if scene.lean != 0 { canvas.tilt(scene.lean, pivot: top + 4) }
  if scene.moon { canvas.stamp(moonArt, 2, 1) }

  switch scene.gear {
  case .none: break
  case .jet:
    for col in [left - 1, left + 17] {
      canvas.fill(col...(col + 1), (top - 1)...(top - 1), "R")
      canvas.fill(col...(col + 1), top...(top + 5), "G")
      canvas.fill(col...(col + 1), (top + 6)...(top + 6), "D")
      let length = 3 + scene.flicker % 3
      canvas.fill(col...(col + 1), (top + 7)...(top + 6 + length), "Y")
      canvas.set(col + scene.flicker % 2, top + 7 + length, "F")
      canvas.set(col + 1 - scene.flicker % 2, top + 6 + length, "F")
    }
  case .chute:
    let chuteLeft = left - 5
    let chuteTop = top - chuteHeight
    let insets = [9, 6, 4, 3, 2, 1, 1, 0, 0]
    for (row, inset) in insets.enumerated() {
      // The stripes get narrower towards the top, so the canopy looks round.
      for c in inset..<14 {
        let stripe = (c - inset) * 5 / (28 - inset * 2)
        for col in [c, 27 - c] {
          canvas.set(chuteLeft + col, chuteTop + row, stripe % 2 == 0 ? "R" : "C")
        }
      }
    }
    for k in 0..<8 {
      let outer = 1 + k * 5 / 8
      let inner = 9 - k / 3
      for c in [outer, inner, 27 - outer, 27 - inner] {
        canvas.set(chuteLeft + c, chuteTop + insets.count + k, "L")
      }
    }
  }

  drawMood(scene, on: &canvas, left: left, top: top)
  drawProp(scene, on: &canvas, left: left, top: top)
  drawMoment(scene, on: &canvas, left: left, top: top)
  for p in scene.particles { canvas.stamp(p.art, Int(p.x.rounded()), Int(p.y.rounded()) + scene.drop) }
  if scene.glitch > 0 { glitchMascot(&canvas, level: scene.glitch, seed: scene.t / 3) }
  return canvas
}

func paint(_ canvas: Canvas, at origin: NSPoint = .zero, unit: CGFloat = pixel) {
  for (r, line) in canvas.cells.enumerated() {
    for (c, ch) in line.enumerated() {
      guard let color = palette[ch] else { continue }
      color.setFill()
      NSRect(
        x: origin.x + CGFloat(c) * unit, y: origin.y + CGFloat(r) * unit,
        width: unit, height: unit
      ).fill()
    }
  }
}
