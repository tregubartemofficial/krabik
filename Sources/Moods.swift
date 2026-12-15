import Cocoa

enum Mood: String, CaseIterable {
  case listening, thinking, researching, reminding, drinking, exercising
  case tired, exhausted, recharged
  case neutral, happy, laugh, love, sad, angry, surprised, confused, cool, shy, proud, sleepy

  static let replies = allCases.filter { mood in
    ![
      .listening, .thinking, .researching, .reminding, .drinking, .exercising, .tired, .exhausted,
      .recharged,
    ].contains(mood)
  }
}

let exclamationArt = ["RR", "RR", "RR", "..", "RR"]
let questionArt = [".NN.", "N..N", "..N.", "....", "..N."]
private let laughArt = ["Y.Y.YYY", "Y.Y.Y.Y", "YYY.YYY", "Y.Y.Y.Y", "Y.Y.Y.Y"]
let crownArt = ["Y..Y..Y", "YY.Y.YY", "YYYYYYY", "YHYZYHY"]
private let cloudArt = ["...GGGG.....", ".GGGGGGGGG..", "GGGGGGGGGGGG", ".GGGGGGGGGG."]
let sparkleArt = [".C.", "CYC", ".C."]

func moodScene(_ mood: Mood, t: Int, speaking: Bool) -> Scene {
  var scene = Scene()
  let beat = (t / 8) % 2 == 0
  let slow = (t / 20) % 2 == 0
  scene.mood = mood
  scene.t = t
  scene.mouthOpen = speaking && (t / 4) % 2 == 0
  switch mood {
  case .listening:
    scene.lookY = -1
    scene.rightArm = .up
    scene.shift = slow ? 0 : 1
  case .thinking:
    scene.rightArm = .hidden
    scene.lookY = -1
    scene.lookX = (t / 30) % 2 == 0 ? -1 : 1
    scene.legs = beat ? .stand : .kick
  case .researching:
    scene.legs = .short
    scene.lookX = (t / 6) % 8 < 2 || (t / 6) % 8 > 5 ? -1 : 0
    scene.lookY = 0
  case .reminding:
    scene.leftArm = .up
    scene.rightArm = .up
    scene.legs = beat ? .stepA : .stepB
    scene.lift = beat ? 1 : 0
  case .drinking:
    scene.rightArm = (t / 30) % 2 == 0 ? .side : .hidden
    scene.eyes = (t / 30) % 2 == 0 ? .open : .happy
    scene.lookX = 1
  case .tired:
    scene.legs = .short
    scene.eyes = (t / 25) % 3 == 2 ? .closed : .blink
    scene.mouthOpen = (30..<55).contains(t % 110)
    if scene.mouthOpen {
      scene.rightArm = .up
      scene.eyes = .closed
    }
  case .exhausted:
    scene.legs = .tucked
    scene.eyes = .closed
  case .recharged:
    scene.eyes = t < 40 ? .wide : .happy
    scene.leftArm = t < 40 ? .side : .up
    scene.rightArm = t < 40 ? .side : .up
    scene.lift = t < 40 ? 0 : Int((abs(sin(Double(t) * 0.25)) * 6).rounded())
  case .exercising:
    let up = (t / 10) % 2 == 0
    scene.leftArm = up ? .up : .side
    scene.rightArm = up ? .up : .side
    scene.legs = up ? .stand : .short
    scene.lift = up ? 2 : 0
    scene.eyes = .happy
  case .neutral:
    if speaking {
      scene.leftArm = (t / 16) % 3 == 0 ? .up : .side
      scene.rightArm = (t / 16) % 3 == 1 ? .up : .side
    }
  case .happy:
    scene.eyes = .happy
    scene.lift = Int((abs(sin(Double(t) * 0.2)) * 4).rounded())
    scene.leftArm = beat ? .up : .side
    scene.rightArm = beat ? .up : .side
  case .laugh:
    scene.eyes = .squeeze
    scene.shift = (t / 3) % 2
    scene.legs = beat ? .short : .stand
    scene.mouthOpen = (t / 3) % 2 == 0
  case .love:
    scene.eyes = .hearts
    scene.shift = slow ? -1 : 1
  case .sad:
    scene.eyes = .sad
    scene.legs = .short
  case .angry:
    scene.eyes = .angry
    scene.shift = (t / 2) % 2
    scene.legs = beat ? .stepA : .stepB
  case .surprised:
    scene.eyes = .wide
    scene.leftArm = .up
    scene.rightArm = .up
    scene.lift = t < 16 ? Int((sin(Double(t) / 16 * .pi) * 8).rounded()) : 0
  case .confused:
    scene.lookX = slow ? -1 : 1
    scene.shift = slow ? -1 : 1
    scene.rightArm = .up
  case .cool:
    scene.eyes = .shades
    scene.legs = beat ? .stand : .kick
    scene.leftArm = slow ? .side : .up
  case .shy:
    scene.lookX = -1
    scene.lookY = 1
    scene.shift = slow ? 0 : 1
    scene.legs = .short
  case .proud:
    scene.eyes = .closed
    scene.leftArm = .up
    scene.rightArm = .up
    scene.legs = slow ? .stand : .short
  case .sleepy:
    scene.eyes = slow ? .closed : .blink
    scene.legs = .short
  }
  return scene
}

private func drawBattery(
  _ cells: Int, _ color: Character, on canvas: inout Canvas, left: Int, top: Int
) {
  canvas.fill(left...(left + 9), top...(top + 4), "L")
  canvas.fill((left + 1)...(left + 8), (top + 1)...(top + 3), "E")
  canvas.fill((left + 10)...(left + 10), (top + 1)...(top + 3), "L")
  for cell in 0..<cells {
    canvas.fill((left + 1 + cell * 2)...(left + 2 + cell * 2), (top + 1)...(top + 3), color)
  }
}

func drawMood(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  if scene.mouthOpen { 
    let col = left + 8 + scene.turn
    canvas.fill(col...(col + 1), (top + 5)...(top + 6), "E")
  }
  guard let mood = scene.mood else { return }
  let t = scene.t
  switch mood {
  case .thinking:
    canvas.fill((left + 10)...(left + 14), (top + 6)...(top + 7), "S")
    canvas.fill((left + 9)...(left + 10), (top + 5)...(top + 6), "S")
    for dot in 0..<min(3, (t / 10) % 5) {
      canvas.fill(
        (left + 18 + dot * 3)...(left + 19 + dot * 3), (top - 2 - dot)...(top - 1 - dot), "L")
    }
  case .researching:
    let page = (t / 24) % 2 == 0
    canvas.fill((left + 2)...(left + 15), (groundRow - 6)...(groundRow - 2), "C")
    canvas.fill((left + 1)...(left + 16), (groundRow - 1)...(groundRow - 1), "P")
    canvas.fill((left + 8)...(left + 9), (groundRow - 6)...(groundRow - 2), "L")
    for row in [groundRow - 5, groundRow - 3] {
      canvas.fill((left + 3)...(left + (page ? 6 : 5)), row...row, "G")
      canvas.fill((left + 11)...(left + (page ? 13 : 14)), row...row, "G")
    }
    let sweep = [0, 1, 2, 3, 3, 2, 1, 0][(t / 6) % 8]
    let glass = left + 4 + sweep
    let row = groundRow - 6
    canvas.fill((glass + 7)...(left + 17), (row + 1)...(row + 3), "O")
    canvas.fill((glass + 5)...(glass + 7), (row + 2)...(row + 2), "W")
    canvas.stamp([".DDD.", "DZZCD", "DZZZD", "DZZZD", ".DDD."], glass, row)
  case .reminding:
    canvas.fill(left...(left + 17), (top - 11)...(top - 4), "W")
    canvas.fill((left + 1)...(left + 16), (top - 10)...(top - 5), "C")
    canvas.fill((left + 8)...(left + 9), (top - 10)...(top - 7), "R")
    canvas.fill((left + 8)...(left + 9), (top - 5)...(top - 5), "R")
  case .tired: drawBattery(1, "F", on: &canvas, left: left + 4, top: top - 8)
  case .recharged:
    let cells = min(4, t / 10 + 1)
    drawBattery(cells, "V", on: &canvas, left: left + 4, top: top - 9)
  case .exhausted:
    let breath = (t / 25) % 2
    canvas.fill((left - 1)...(left + 18), (groundRow - 3 - breath)...(groundRow - 1), "Z")
    canvas.fill((left - 1)...(left + 18), (groundRow - 4 - breath)...(groundRow - 4 - breath), "C")
    for c in stride(from: left + 1, to: left + 18, by: 5) {
      canvas.fill(c...(c + 1), (groundRow - 2)...(groundRow - 2), "N")
    }
    drawBattery((t / 15) % 2, "R", on: &canvas, left: left + 4, top: top - 8)
  case .drinking:
    let isSipping = (t / 30) % 2 == 1
    let glass = ["M...M", "MZZZM", "MZCZM", "MZZZM", "MZZZM", "MMMMM"]
    canvas.stamp(glass, isSipping ? left + 7 : left + 18, isSipping ? top + 3 : top)
  case .exercising:
    canvas.fill(left + 3...left + 14, top...top, "H")
    canvas.fill(left + 3...left + 14, (top + 1)...(top + 1), "C")
  case .surprised: canvas.stamp(exclamationArt, left + 8, top - 7)
  case .confused: canvas.stamp(questionArt, left + 7 + (t / 20) % 2, top - 7)
  case .sad: canvas.stamp(cloudArt, left + 3, top - 8)
  case .shy:
    for c in [left + 3, left + 12] { canvas.fill(c...(c + 2), (top + 5)...(top + 5), "H") }
  case .proud: canvas.stamp(crownArt, left + 5, top - 4)
  default: break
  }
}

extension Pet {
  func emitMood(_ mood: Mood, _ t: Int) {
    switch mood {
    case .laugh where t % 22 == 0:
      emit(laughArt, CGFloat.random(in: 4...24), 9, CGFloat.random(in: -0.1...0.1), -0.25, 24)
    case .love where t % 12 == 0:
      emit(heartArt, CGFloat.random(in: 9...22), 11, CGFloat.random(in: -0.1...0.1), -0.3, 30)
    case .sad:
      if t % 5 == 0 { emit(["Z", "Z"], CGFloat.random(in: 13...22), 13, 0, 0.6, 5) }
      if t % 30 == 0 { emit(["Z", "Z"], 14, 21, 0, 0.3, 14) }
    case .exercising where t % 12 == 0:
      emit(["Z"], t % 24 == 0 ? 10 : 24, 16, t % 24 == 0 ? -0.2 : 0.2, 0.2, 16)
    case .angry where t % 10 == 0:
      emit(puffArt, t % 20 == 0 ? 6 : 25, 12, t % 20 == 0 ? -0.3 : 0.3, -0.3, 18)
    case .cool where t % 25 == 0, .proud where t % 18 == 0:
      emit(sparkleArt, CGFloat.random(in: 5...28), CGFloat.random(in: 9...18), 0, -0.05, 14)
    case .recharged where t % 10 == 0:
      emit(sparkleArt, CGFloat.random(in: 4...28), CGFloat.random(in: 8...20), 0, -0.1, 14)
    case .exhausted where t % 45 == 0: emit(sleepArt, 25, 13, 0.08, -0.2, 55)
    case .sleepy where t % 40 == 0:
      emit(sleepArt, 24, 15, 0.08, -0.2, 55)
    default: break
    }
  }
}
