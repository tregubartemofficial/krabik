import Cocoa

// Scenes that answer what Claude Code is doing: reading, searching, writing, testing, building...

private let flaskArt = [".CC.", ".CC.", "CZZC", "CZZC", "CCCC"]
private let checkArt = [
  "........V", ".......VV", "V.....VV.", "VV...VV..", ".VV.VV...", "..VVV....", "...V.....",
]
private let rocketArt = [
  "...R...", "..RRR..", "..CCC..", ".CCZCC.", ".CCCCC.", ".CCZCC.", ".CCCCC.", "CCCCCCC",
  "RC.C.CR", "R.....R",
]
private let domeArt = [".RRR.", "RRRRR", "RRRRR", "DDDDD", "DDDDD"]
private let blockColors: [Character] = ["R", "Z", "Y", "V", "H"]
private let blockSpots = [(0, 0), (6, 0), (0, 1), (6, 1), (3, 2)]

private func hourglass(_ canvas: inout Canvas, _ col: Int, _ row: Int, top amount: Double, flipped: Bool) {
  canvas.fill(col...(col + 5), row...row, "W")
  canvas.fill(col...(col + 5), (row + 6)...(row + 6), "W")
  canvas.stamp(["WCCCCW", ".WCCW.", "..WW..", ".WCCW.", "WCCCCW"], col, row + 1)
  let upper = flipped ? 1 - amount : amount
  let lower = 1 - upper
  if upper > 0.6 { canvas.fill((col + 1)...(col + 4), (row + 1)...(row + 1), "Y") }
  if upper > 0.2 { canvas.fill((col + 2)...(col + 3), (row + 2)...(row + 2), "Y") }
  if lower > 0.6 { canvas.fill((col + 2)...(col + 3), (row + 4)...(row + 4), "Y") }
  if lower > 0.2 { canvas.fill((col + 1)...(col + 4), (row + 5)...(row + 5), "Y") }
  if upper > 0.05 && upper < 0.95 { canvas.set(col + 2, row + 3, "Y") }
}

// MARK: - Conflict

private let conflictPush = 36
private let conflictEnd = conflictPush * 3

/// How far the two versions are from the pet: they come closer, hit it and jump back.
private func conflictGap(_ t: Int) -> Int {
  let step = t % conflictPush
  return step < conflictPush - 8 ? 5 * (conflictPush - 8 - step) / (conflictPush - 8) : 0
}

/// A page of code with an arrow that points at the other version.
private func versionArt(_ color: Character) -> [String] {
  [
    "########", "########", "XXXXXXXX", "XLLLXXXX", "XXXX#XXX", "XXXXX#XX", "X#####XX", "XXXXX#XX",
    "XXXX#XXX", "XLLLLLXX", "XXXXXXXX",
  ].map { $0.replacingOccurrences(of: "#", with: String(color)) }
}

// MARK: - Blueprint

/// One drawing: unroll the sheet, draw, admire it, roll the sheet up.
let blueprintCycle = 240

/// Each drawing is a list of strokes (x0, y0, x1, y1) on a 17 x 11 sheet.
private let plans: [[(Int, Int, Int, Int)]] = [
  // House
  [(3, 9, 13, 9), (13, 9, 13, 5), (14, 5, 8, 1), (8, 1, 2, 5), (3, 5, 13, 5), (3, 5, 3, 9),
    (6, 9, 6, 7), (6, 7, 8, 7), (8, 7, 8, 9), (11, 7, 11, 7)],
  // Rocket
  [(8, 1, 6, 3), (6, 3, 6, 7), (6, 7, 10, 7), (10, 7, 10, 3), (10, 3, 8, 1), (8, 4, 8, 5),
    (5, 6, 4, 8), (11, 6, 12, 8), (7, 9, 9, 9)],
  // Robot
  [(5, 2, 11, 2), (11, 2, 11, 6), (11, 6, 5, 6), (5, 6, 5, 2), (7, 4, 7, 4), (9, 4, 9, 4),
    (8, 1, 8, 1), (8, 7, 8, 7), (4, 8, 12, 8), (4, 9, 4, 9), (12, 9, 12, 9)],
]

private func planPoints(_ index: Int) -> [(col: Int, row: Int)] {
  plans[index % plans.count].flatMap { x0, y0, x1, y1 in
    let steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    return (0...steps).map { i in
      let u = Double(i) / Double(steps)
      return (
        x0 + Int((Double(x1 - x0) * u).rounded()), y0 + Int((Double(y1 - y0) * u).rounded())
      )
    }
  }
}

private func drawSheet(_ canvas: inout Canvas, _ col: Int, _ row: Int, width: Int, height: Int) {
  guard width > 0, height > 0 else { return }
  for r in 0..<height {
    for c in 0..<width { canvas.set(col + c, row + r, r % 4 == 1 && c % 4 == 0 ? "Z" : "B") }
  }
}

/// Draws the first part of a plan. Returns the place of the pencil tip.
@discardableResult
private func drawPlan(
  _ index: Int, _ progress: Double, _ canvas: inout Canvas, _ col: Int, _ row: Int
) -> (col: Int, row: Int) {
  let points = planPoints(index)
  let count = max(1, min(points.count, Int(Double(points.count) * progress)))
  for point in points.prefix(count) { canvas.set(col + point.col, row + point.row, "X") }
  return (col + points[count - 1].col, row + points[count - 1].row)
}

private func drawDrafting(_ t: Int, _ canvas: inout Canvas, _ left: Int, _ top: Int) {
  let step = t % blueprintCycle
  let col = left + 18
  let row = top - 4
  // The easel
  canvas.line(col + 4, row + 10, col + 2, groundRow - 1, "W")
  canvas.line(col + 12, row + 10, col + 14, groundRow - 1, "W")
  canvas.fill((col - 1)...(col + 17), (row - 1)...(row - 1), "W")

  let height = step < 20 ? step * 11 / 20 : step < 220 ? 11 : (blueprintCycle - step) * 11 / 20
  drawSheet(&canvas, col, row, width: 17, height: height)
  canvas.fill(col...(col + 16), (row + height)...(row + height), "C")

  let shoulder = (col: left + 15, row: top + 5)
  var tip = (col: left + 20, row: top + 8)
  if step >= 20 && step < 220 {
    let end = drawPlan(
      t / blueprintCycle, Double(step - 20) / 150, &canvas, col, row)
    if step < 170 { tip = end }
  }
  // The arm stretches to the pencil, whose tip follows the line.
  let grip = (col: tip.col - 2, row: tip.row + 2)
  canvas.line(shoulder.col, shoulder.row, grip.col, grip.row, "O")
  canvas.set(tip.col - 1, tip.row + 1, "Y")
  canvas.set(grip.col, grip.row, "Y")
}

func codeScene(_ m: Moment, _ c: MomentCtx) -> Scene {
  var s = Scene()
  let t = c.t
  switch m {
  case .readFile:
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.lookY = 1
    s.lookX = (t / 14) % 3 - 1
    if t > 100 { s.eyes = .happy }
  case .search:
    s.rightArm = .hidden
    s.lookX = Int((sin(Double(t) * 0.08) * 1.4).rounded())
    if t > 100 { s.eyes = .happy }
  case .writeCode:
    s.legs = .crouch
    s.turn = t > 140 ? 0 : 3
    s.typing = t > 140 ? 0 : (t / 3) % 2 + 1
    if t > 140 {
      s.leftArm = .up
      s.rightArm = .up
      s.eyes = .happy
    }
  case .runTests:
    s.lookX = 1
    s.rightArm = .up
    s.legs = (t / 20) % 2 == 0 ? .stand : .kick
  case .build:
    s.lookX = 1
    s.rightArm = (t / 10) % 2 == 0 ? .up : .side
    s.legs = (t / 10) % 2 == 0 ? .stand : .short
  case .blueprint:
    s.lookX = 1
    s.rightArm = .hidden
    let step = t % blueprintCycle
    if step > 180 && step < 220 { s.eyes = .happy }
  case .planReady:
    s.leftArm = .up
    s.rightArm = .up
    s.eyes = t % 90 < 5 ? .blink : .open
    s.lookX = (t / 60) % 3 - 1
  case .planApproved:
    s.leftArm = .up
    s.rightArm = .up
    s.eyes = .happy
    s.lift = lift(t, from: 45, length: 18, height: 3)
  case .testsPass:
    s.leftArm = .up
    s.rightArm = .up
    s.eyes = .happy
    s.lift = lift(t % 22, from: 0, length: 18, height: 4)
  case .testsFail:
    switch t {
    case 0..<30: s.lookX = 1
    case 30..<44:
      s.shift = -2
      s.eyes = .wide
      s.leftArm = .up
      s.rightArm = .up
      s.body = "D"
    case 44..<125:
      s.body = "D"
      s.lookX = 1
      s.eyes = (t / 10) % 2 == 0 ? .open : .wide
      s.rightArm = t > 60 ? .up : .side
      s.legs = (t / 5) % 2 == 0 ? .stepA : .stepB
    default:
      s.eyes = .closed
      s.leftArm = .up
      s.rightArm = .up
    }
  case .error:
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.eyes = .squeeze
    s.shift = (t / 2) % 2
    s.mouthOpen = true
  case .permission:
    if t < 100 {
      s.lookX = 1
      s.rightArm = (t / 8) % 2 == 0 && t < 64 ? .up : .side
      s.shift = t % 16 < 4 && t < 64 ? 1 : 0
    } else {
      s.leftArm = .up
      s.rightArm = .up
      s.shift = Int((sin(Double(t) * 0.12) * 1).rounded())
      s.eyes = (t / 40) % 2 == 0 ? .open : .blink
    }
  case .longOp:
    if t < 150 {
      s.rightArm = .up
      s.lookY = -1
      s.lookX = 1
    }
    if t >= 110 && t < 150 {
      s.mouthOpen = true
      s.eyes = .closed
      s.rightArm = .side
    }
    if t >= 150 {
      s.legs = (t / 6) % 2 == 0 ? .stepA : .stepB
      s.eyes = .happy
    }
  case .git:
    s.lookX = 1
    s.lookY = t < 120 ? -1 : 0
    if t > 140 {
      s.leftArm = .up
      s.rightArm = .up
      s.eyes = .happy
    }
  case .conflict:
    if t < conflictEnd {
      let gap = conflictGap(t)
      s.leftArm = gap > 0 ? .side : .hidden
      s.rightArm = gap > 0 ? .side : .hidden
      s.eyes = gap > 1 ? .wide : .squeeze
    } else {
      // Which of the two is right?
      s.leftArm = .up
      s.rightArm = .up
      s.lookX = (t / 15) % 2 == 0 ? -1 : 1
    }
  case .deploy:
    s.lookX = 1
    if t < 90 {
      s.rightArm = t > 70 ? .up : .side
      s.lookY = 0
    } else {
      s.leftArm = .up
      s.rightArm = .up
      s.eyes = .happy
      s.lookY = -1
      s.lift = lift(t % 26, from: 0, length: 16, height: 3)
    }
  case .taskDone:
    s.lookX = 1
    s.rightArm = .up
    if t > 40 {
      s.eyes = .happy
      s.leftArm = .up
      s.lift = lift(t % 24, from: 0, length: 16, height: 3)
    }
  default: break
  }
  return s
}

func drawCode(
  _ m: Moment, _ s: Scene, _ canvas: inout Canvas, _ left: Int, _ top: Int
) {
  let t = s.t
  let ground = groundRow
  switch m {
  case .readFile:
    canvas.fill((left + 4)...(left + 13), (top + 4)...(top + 8), "R")
    canvas.fill((left + 5)...(left + 12), (top + 5)...(top + 7), "C")
    canvas.fill((left + 8)...(left + 9), (top + 4)...(top + 8), "R")
    let page = t % 30
    for row in [top + 5, top + 7] {
      canvas.fill((left + 5)...(left + 5 + (t / 30) % 2 + 1), row...row, "G")
      canvas.fill((left + 10)...(left + 11 + (t / 30) % 2), row...row, "G")
    }
    if page < 9 {
      let col = left + 12 - page * 7 / 8
      canvas.fill(col...col, (top + 4)...(top + 7), "X")
      canvas.fill(col...col, (top + 8)...(top + 8), "L")
    }
  case .search:
    let sway = sin(Double(t) * 0.08)
    let cx = Double(left) + 8.5 + sway * 5
    canvas.line(Int(cx) + 3, top + 6, left + 16, top + 8, "W")
    canvas.ellipse(cx, Double(top + 3), 3.4, 3.4, "Z")
    canvas.ring(cx, Double(top + 3), 3.6, 3.6, "D")
    canvas.set(Int(cx) - 1, top + 2, "X")
    if t > 100 { canvas.stamp(sparkleArt, left + 8, top - 8) } else if t % 60 < 40 {
      canvas.stamp(questionArt, left + 7 + Int(sway * 3), top - 8)
    }
  case .writeCode:
    drawSideLaptop(on: &canvas, left: left, side: 1, t: t, glow: t > 140 ? "V" : nil)
  case .runTests:
    canvas.fill((left + 18)...(left + 33), (ground - 5)...(ground - 5), "W")
    for col in [left + 19, left + 32] { canvas.fill(col...col, (ground - 4)...(ground - 1), "W") }
    let liquids: [Character] = ["V", "H", "N"]
    for i in 0..<3 {
      let color = liquids[(t / 45 + i) % 3]
      let art = flaskArt.map { $0.replacingOccurrences(of: "Z", with: String(color)) }
      canvas.stamp(art, left + 19 + i * 5, ground - 10)
    }
    let own = liquids[(t / 45) % 3]
    canvas.stamp(
      flaskArt.map { $0.replacingOccurrences(of: "Z", with: String(own)) }, left + 15, top - 7)
  case .build:
    let count = min(blockSpots.count, t / 45 + 1)
    for i in 0..<count {
      let (dx, level) = blockSpots[i]
      var row = ground - 3 * (level + 1)
      if i == count - 1 && t % 45 < 8 { row -= (8 - t % 45) }
      canvas.fill(
        (left + 20 + dx)...(left + 24 + dx), row...(row + 2), blockColors[i % blockColors.count])
      canvas.fill((left + 20 + dx)...(left + 24 + dx), row...row, "C")
    }
    if (t / 10) % 2 == 0 {
      canvas.line(left + 17, top - 2, left + 20, top - 8, "W")
      canvas.fill((left + 18)...(left + 21), (top - 10)...(top - 9), "D")
    } else {
      canvas.line(left + 17, top + 3, left + 21, ground - 5, "W")
      canvas.fill((left + 20)...(left + 22), (ground - 6)...(ground - 4), "D")
    }
  case .blueprint:
    drawDrafting(t, &canvas, left, top)
  case .planReady:
    drawSheet(&canvas, left, top - 11, width: 17, height: 11)
    drawPlan(s.aim, 1, &canvas, left, top - 11)
    if (t / 20) % 2 == 0 { canvas.stamp(glyphArt("?", "Y"), left + 21, top - 8) }
  case .planApproved:
    let width = max(3, 17 - t / 2)
    let col = left + (17 - width) / 2
    if width > 3 {
      drawSheet(&canvas, col, top - 11, width: width, height: 11)
    } else {
      canvas.fill(left...(left + 17), (top - 5)...(top - 4), "B")
      for end in [left, left + 17] { canvas.fill(end...end, (top - 5)...(top - 4), "C") }
      canvas.fill((left + 8)...(left + 9), (top - 5)...(top - 4), "R")
    }
  case .testsPass:
    let grow = min(1.0, Double(t) / 10)
    if t >= 4 {
      let rows = max(1, Int(Double(checkArt.count) * grow))
      canvas.stamp(Array(checkArt.suffix(rows)), left + 4, top - 14 + (checkArt.count - rows))
    }
  case .testsFail:
    let laptopLeft = left + 19
    if t < 30 || t > 119 || true {
      canvas.fill((laptopLeft)...(laptopLeft + 9), (ground - 6)...(ground - 2), "M")
      canvas.fill((laptopLeft + 1)...(laptopLeft + 8), (ground - 5)...(ground - 3), t < 30 ? "E" : "D")
      canvas.fill((laptopLeft - 2)...(laptopLeft + 11), (ground - 1)...(ground - 1), "D")
    }
    if t < 30 {
      canvas.fill((laptopLeft + 3)...(laptopLeft + 6), (ground - 4)...(ground - 4), "R")
    }
    if t >= 30 && t < 46 {
      let radius = Double(t - 30) * 0.5 + 1
      canvas.ellipse(Double(laptopLeft + 5), Double(ground - 5), radius * 1.3, radius, "R")
      canvas.ellipse(Double(laptopLeft + 5), Double(ground - 5), radius * 0.95, radius * 0.75, "F")
      canvas.ellipse(Double(laptopLeft + 5), Double(ground - 5), radius * 0.55, radius * 0.45, "Y")
    }
    if t >= 46 && t < 118 && (t / 4) % 2 == 0 {
      canvas.stamp([".F.", "FYF", "FFF"], laptopLeft + 3, ground - 8)
    }
    if t >= 46 && t < 118 && (t / 4) % 2 == 1 {
      canvas.stamp(["F.F", ".Y.", "FFF"], laptopLeft + 3, ground - 8)
    }
    if t >= 62 {
      canvas.fill((left + 15)...(left + 17), (top + 1)...(top + 6), "R")
      canvas.fill((left + 16)...(left + 18), (top - 1)...(top), "D")
    }
  case .error:
    canvas.stamp(domeArt, left + 21, ground - 7)
    let phase = (t / 6) % 2 == 0
    canvas.fill((left + 21)...(left + 25), (ground - 6)...(ground - 5), phase ? "R" : "F")
    for k in 1...4 {
      if phase { canvas.set(left + 20 - k, ground - 6, "R") } else { canvas.set(left + 26 + k, ground - 6, "R") }
    }
    canvas.stamp(bangArt, left + 8, top - 8)
  case .permission:
    if t < 100 {
      canvas.fill((left + 20)...(left + 28), (ground - 15)...(ground - 1), "W")
      canvas.fill((left + 21)...(left + 27), (ground - 14)...(ground - 2), "P")
      canvas.fill((left + 21)...(left + 27), (ground - 14)...(ground - 14), "W")
      canvas.fill((left + 23)...(left + 25), (ground - 10)...(ground - 6), "W")
      canvas.fill((left + 21)...(left + 21), (ground - 8)...(ground - 8), "Y")
      if t < 64 && t % 16 < 4 {
        canvas.stamp(["L.", ".L", "L."], left + 18, top + 3)
      }
    } else {
      canvas.fill((left + 2)...(left + 15), (top - 14)...(top - 5), "W")
      canvas.fill((left + 3)...(left + 14), (top - 13)...(top - 6), "C")
      canvas.stamp(glyphArt("?", "N"), left + 7, top - 12)
      canvas.fill((left + 2)...(left + 2), (top - 4)...(top - 3), "W")
      canvas.fill((left + 15)...(left + 15), (top - 4)...(top - 3), "W")
    }
  case .longOp:
    if t < 150 {
      let flip = t >= 60
      let u = flip ? Double(t - 60) / 55 : Double(t) / 55
      let amount = max(0, 1 - min(1, u))
      hourglass(&canvas, left + 15, top - 12, top: amount, flipped: false)
    }
  case .git:
    let cx = left + 25
    let base = ground - 1
    let h = min(14, 2 + t * 14 / 120)
    canvas.fill(cx...cx, (base - h + 1)...base, "W")
    canvas.fill((cx - 1)...(cx + 1), base...base, "W")
    func leaf(_ x: Int, _ y: Int) {
      canvas.ellipse(Double(x), Double(y), 2.3, 1.7, "V")
      canvas.set(x, y, "H")
    }
    if h >= 6 {
      canvas.line(cx, base - 4, cx - 4, base - 7, "W")
      leaf(cx - 5, base - 8)
    }
    if h >= 9 {
      canvas.line(cx, base - 7, cx + 4, base - 10, "W")
      leaf(cx + 5, base - 11)
    }
    if h >= 12 {
      canvas.line(cx, base - 10, cx - 3, base - 12, "W")
      leaf(cx - 4, base - 13)
    }
    canvas.ellipse(Double(cx), Double(base - h), 2.6, 2.0, "V")
    canvas.set(cx, base - h, "H")
  case .conflict:
    // Two versions of one file push from both sides and do not fit together.
    let gap = t < conflictEnd ? conflictGap(t) : 4
    canvas.stamp(versionArt("R"), left - 8 - gap, top + 1)
    canvas.stamp(mirrored(versionArt("Z")), left + 17 + gap, top + 1)
    canvas.stamp(glyphArt("GIT", "F"), left + 1, top - 8)
    if (t / 10) % 3 != 2 { canvas.stamp(bangArt, left + 14, top - 8) }
  case .deploy:
    let lift = t >= 90 ? (t - 90) * (t - 90) / 14 : 0
    let rocketTop = ground - rocketArt.count - lift
    let shake = t > 70 && t < 90 ? t % 2 : 0
    canvas.stamp(rocketArt, left + 23 + shake, rocketTop)
    if t >= 85 {
      let flame = (t / 2) % 2 == 0
      canvas.stamp(flame ? [".YFY.", "..F.."] : ["..Y..", ".YFY.", "..F.."], left + 25 + shake, rocketTop + rocketArt.count)
    }
    if t < 90 {
      let digit = ["3", "2", "1"][min(2, t / 30)]
      canvas.stamp(glyphArt(digit, "Y"), left + 8, top - 9)
      canvas.fill((left + 17)...(left + 20), (ground - 2)...(ground - 1), "D")
      canvas.fill((left + 18)...(left + 19), (ground - 3)...(ground - 3), "R")
    }
  case .taskDone:
    canvas.fill((left + 18)...(left + 34), (top - 2)...(top + 7), "L")
    canvas.fill((left + 19)...(left + 33), (top - 1)...(top + 6), "C")
    if t >= 40 { canvas.stamp(glyphArt("DONE", "R"), left + 19, top + 1) }
    let down = t >= 34 && t < 46
    let headRow = down ? top - 3 : top - 8
    canvas.fill((left + 19)...(left + 25), headRow...(headRow + 1), "D")
    canvas.fill((left + 21)...(left + 23), (headRow - 3)...(headRow - 1), "W")
    canvas.line(left + 17, top - 2, left + 22, headRow - 3, "O")
  default: break
  }
}

extension Pet {
  func emitCode(_ m: Moment, _ t: Int) {
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    switch m {
    case .runTests where t % 9 == 0:
      let liquids = ["V", "H", "N"]
      fx([liquids[(t / 45 + Int.random(in: 0..<3)) % 3]], CGFloat(20 + Int.random(in: 0..<3) * 5), 6,
        random(-0.05...0.05), -0.3, 16)
    case .build where t % 45 == 8:
      for _ in 0..<5 { fx(["Y"], random(22...28), 9, random(-0.5...0.5), random(-0.5 ... -0.1), 10) }
    case .build where t % 20 == 10:
      fx(["Y"], 21, 7, random(-0.3...0.3), -0.3, 8)
    case .testsPass where t < 90 && t % 2 == 0:
      fx([String(confettiColors.randomElement()!)], random(-14...32), -15, random(-0.15...0.15),
        random(0.3...0.6), 60)
    case .testsPass where t == 4:
      for _ in 0..<4 { fx(sparkleArt, random(2...16), random(-12 ... -4), random(-0.3...0.3), -0.1, 14) }
    case .testsFail:
      if t >= 30 && t < 120 && t % 4 == 0 {
        fx(smokeArt, random(21...27), 5, random(-0.1...0.2), -0.3, 24)
      }
      if t >= 62 && t < 118 && t % 2 == 0 {
        fx(["X"], 19, 3, random(0.6...1.0), random(-0.15...0.15), 14)
      }
      if t == 30 {
        for _ in 0..<8 { fx(["F"], 23, 7, random(-0.9...0.9), random(-0.8 ... -0.1), 16) }
      }
    case .error where t % 12 == 0:
      fx(["R"], random(22...26), 4, random(-0.4...0.4), -0.3, 8)
    case .git where t > 120 && t % 10 == 0:
      fx(sparkleArt, random(18...30), random(-5...2), 0, -0.1, 12)
    case .conflict where t < conflictEnd && t % conflictPush == conflictPush - 8:
      for side: CGFloat in [-1, 1] {
        for _ in 0..<3 { fx(["Y"], 8.5 + side * 9, random(0...4), side * random(0.1...0.4), -0.4, 12) }
      }
    case .deploy where t >= 90 && t < 130 && t % 2 == 0:
      fx(smokeArt, random(22...32), 11, random(-0.6...0.6), random(-0.1...0.05), 30)
    case .taskDone where t >= 36 && t % 6 == 0:
      fx(sparkleArt, random(2...34), random(-8...4), 0, -0.1, 14)
    case .taskDone where t == 34:
      for _ in 0..<4 { fx(["L"], random(19...33), -3, random(-0.5...0.5), random(-0.3 ... -0.05), 8) }
    default: break
    }
  }
}
