import Cocoa

extension Canvas {
  mutating func line(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ ch: Character) {
    let steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in 0...steps {
      let c = x0 + (x1 - x0) * i / steps
      let r = y0 + (y1 - y0) * i / steps
      set(c, r, ch)
    }
  }

  mutating func ellipse(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ ch: Character) {
    for r in Int(cy - ry - 1)...Int(cy + ry + 1) {
      for c in Int(cx - rx - 1)...Int(cx + rx + 1) {
        let dx = (Double(c) - cx) / rx
        let dy = (Double(r) - cy) / ry
        if dx * dx + dy * dy <= 1 { set(c, r, ch) }
      }
    }
  }

  mutating func ring(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ ch: Character) {
    for r in Int(cy - ry - 1)...Int(cy + ry + 1) {
      for c in Int(cx - rx - 1)...Int(cx + rx + 1) {
        let dx = (Double(c) - cx) / rx
        let dy = (Double(r) - cy) / ry
        let d = dx * dx + dy * dy
        if d <= 1 && d > 0.55 { set(c, r, ch) }
      }
    }
  }
}

private let watchArt = [".YYY.", "YCCCY", "YCECY", "YCCCY", ".YYY."]
private let mirrorArt = [".DDD.", "DZCZD", "DCZCD", "DZCZD", ".DDD.", "..W..", "..W.."]
private let coinArt = ["YY", "YC"]
private let boxArt = (0..<13).map { _ in String(repeating: "M", count: 18) }

private func flyOffset(_ t: Int) -> (Int, Int) {
  (Int((12 * sin(Double(t) * 0.11)).rounded()), Int((5 * sin(Double(t) * 0.23 + 1)).rounded()))
}

// MARK: - Little habits

/// Lights up, then three times: breathe in, breathe out.
private let smokeLit = 40
private let smokeBreath = 70
/// The butt is dropped, and a foot rubs it out.
private let smokeDropped = smokeLit + smokeBreath * 3
private let smokeRubbed = smokeDropped + 18..<smokeDropped + 64

let cupTaken = 12
private let cupThrown = 38
private let cupBroken = 58
private let cupArt = ["MMM.", "MMMM", "MMM.", "MMM."]

private func isInhaling(_ t: Int) -> Bool { t < smokeLit || (t - smokeLit) % smokeBreath < 28 }

func microScene(_ m: Moment, _ c: MomentCtx) -> Scene {
  var s = Scene()
  let t = c.t
  let side = c.aim >= 0 ? 1 : -1
  switch m {
  case .snus: s = snusScene(t)
  case .smoke where t >= smokeDropped:
    s.lookX = 1
    s.lookY = 1
    if smokeRubbed.contains(t) {
      s.shift = [1, 2, 3, 2][(t / 4) % 4]
      s.eyes = .blink
    } else if t >= smokeRubbed.upperBound {
      s.eyes = .happy
    }
  case .tossCup:
    s.lookX = -1
    switch t {
    case ..<cupTaken: break
    case ..<cupThrown:
      // Swings back, then throws.
      s.leftArm = .up
      s.shift = t < cupThrown - 14 ? 0 : 2
      s.eyes = t < cupThrown - 14 ? .open : .squeeze
    case ..<cupBroken: s.shift = t < cupThrown + 6 ? -2 : 0
    case ..<(cupBroken + 10): s.eyes = .wide
    default: s.eyes = .happy
    }
  case .smoke:
    s.rightArm = isInhaling(t) ? .hidden : .side
    s.leftArm = t < smokeLit ? .hidden : .side
    s.eyes = t < smokeLit ? .open : isInhaling(t) ? .closed : .happy
    s.mouthOpen = !isInhaling(t) && (t - smokeLit) % smokeBreath < 52
  case .stretch:
    let up = t < 85
    s.leftArm = up ? .up : .side
    s.rightArm = up ? .up : .side
    s.eyes = (18..<90).contains(t) ? .closed : .open
    s.lift = (18..<60).contains(t) ? 1 : 0
    s.mouthOpen = (45..<85).contains(t)
    s.shift = (t / 12) % 2 == 0 || t > 85 ? 0 : 1
  case .scratch:
    s.rightArm = t < 70 && (t / 4) % 2 == 0 ? .up : .side
    s.eyes = t < 70 ? .happy : .open
    s.shift = t < 70 ? (t / 4) % 2 : 0
    s.lookY = 0
  case .lookAround:
    switch t {
    case 0..<20: break
    case 20..<32: s.lookY = -1
    case 32..<60:
      s.lookX = -1
      s.shift = -1
    case 60..<88:
      s.lookX = 1
      s.shift = 1
    default: s.eyes = .blink
    }
  case .tapFoot:
    s.legs = (t / 6) % 2 == 0 ? .short : .shortTap
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.lookX = side
    s.lookY = t % 70 > 55 ? -1 : 0
  case .catchFly:
    let (dx, dy) = flyOffset(t)
    s.lookX = t < 130 ? (dx > 1 ? 1 : dx < -1 ? -1 : 0) : 0
    s.lookY = t < 130 && dy < -1 ? -1 : 0
    s.rightArm = (t % 46 > 38 && t < 130) || t >= 130 ? .up : .side
    if t >= 130 { s.eyes = .happy }
  case .sneeze:
    switch t {
    case 0..<30:
      s.shift = -1
      s.mouthOpen = t > 12
      s.eyes = t > 14 ? .squeeze : .open
      s.rightArm = t > 6 ? .up : .side
    case 30..<38:
      s.shift = 2 * side
      s.eyes = .closed
      s.mouthOpen = true
    case 38..<70:
      s.eyes = .closed
      s.rightArm = .up
    default: s.eyes = .blink
    }
  case .hiccup:
    let hop = lift(t, from: 15, length: 8, height: 2) + lift(t, from: 55, length: 8, height: 2)
      + lift(t, from: 95, length: 8, height: 2)
    s.lift = hop
    s.eyes = hop > 0 ? .wide : .open
    s.mouthOpen = hop > 0
    s.shift = hop > 0 ? 1 : 0
  case .stumble:
    switch t {
    case 0..<40: s.legs = (t / 5) % 2 == 0 ? .stepA : .stepB
    case 40..<48:
      s.shift = 2 * side
      s.lift = 2
      s.leftArm = .up
      s.rightArm = .up
      s.eyes = .wide
    case 48..<72:
      s.legs = .tucked
      s.eyes = .closed
    case 72..<98:
      s.legs = .short
      s.lookX = (t / 12) % 2 == 0 ? -1 : 1
    default:
      s.eyes = .closed
      s.lookY = -1
      s.rightArm = .hidden
    }
  case .rubEyes:
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.eyes = t < 60 ? .closed : t < 76 ? .blink : .open
    s.legs = .short
  case .pocketWatch:
    s.leftArm = .side
    s.lookX = -1
    s.lookY = 1
    if t >= 70 && t < 95 {
      s.eyes = .wide
      s.lift = lift(t, from: 70, length: 12, height: 3)
    } else if t >= 95 {
      s.leftArm = .up
      s.rightArm = .up
      s.eyes = .closed
    }
  case .mirror:
    s.rightArm = .up
    s.shift = (t / 18) % 2
    s.eyes = t > 40 && t < 100 ? .happy : t >= 100 ? .hearts : .open
    s.lookX = 0
  case .sweep:
    s.legs = (t / 8) % 2 == 0 ? .stepA : .stepB
    s.rightArm = .side
    s.lookX = side
    s.lookY = 1
  case .findCoin:
    switch t {
    case 0..<30:
      s.legs = (t / 5) % 2 == 0 ? .stepA : .stepB
      s.lookY = 1
    case 30..<55:
      s.legs = .short
      s.lookY = 1
      s.lookX = side
    case 55..<85:
      if side > 0 { s.rightArm = .up } else { s.leftArm = .up }
      s.eyes = .wide
    default:
      s.leftArm = .up
      s.rightArm = .up
      s.eyes = .happy
      s.lift = lift(t % 24, from: 0, length: 12, height: 2)
    }
  case .magnifier:
    if side > 0 { s.rightArm = .up } else { s.leftArm = .up }
    s.shift = side
    s.lookX = side
    s.lookY = -1
  case .paperPlane:
    if t < planeFolded {
      s.leftArm = .hidden
      s.rightArm = .hidden
      s.lookY = 1
    } else {
      let arm: Arm = t < planeThrown ? .up : .side
      if side > 0 { s.rightArm = arm } else { s.leftArm = arm }
      // Swings back, then throws.
      if t >= planeThrown - 8 && t < planeThrown + 6 { s.shift = t < planeThrown ? -side : side }
      s.eyes = .happy
      s.lookX = side
    }
  default: break
  }
  return s
}

func drawMicro(
  _ m: Moment, _ s: Scene, _ canvas: inout Canvas, _ left: Int, _ top: Int
) {
  let t = s.t
  let side = s.aim >= 0 ? 1 : -1
  let ground = groundRow
  switch m {
  case .snus: drawSnus(t, on: &canvas, left: left, top: top)
  case .smoke where t >= smokeDropped:
    let fallen = min(1, Double(t - smokeDropped) / 12)
    let row = top + 4 + Int((fallen * fallen * Double(ground - 1 - top - 4)).rounded())
    let isOut = t >= smokeRubbed.lowerBound + 24
    let butt = isOut ? "JCG" : "FCR"
    // The foot stays in front of the butt.
    for (i, ch) in butt.enumerated() {
      let col = left - s.shift + 15 + i
      if canvas.cells[row][col] == "." { canvas.set(col, row, ch) }
    }
  case .tossCup where t >= cupTaken && t < cupThrown:
    let rise = min(1, Double(t - cupTaken) / 5)
    canvas.stamp(cupArt, left - 3 + Int((rise * 2).rounded()), top + 3 - Int((rise * 10).rounded()))
  case .tossCup where t >= cupThrown && t < cupBroken:
    let u = Double(t - cupThrown) / Double(cupBroken - cupThrown)
    let from = Double(top - 7)
    let row = from + (Double(ground - 4) - from) * u * u - arc(u) * 4
    canvas.stamp(
      Toy.turned(cupArt, (t / 4) % 4), left - 1 - Int((u * 13).rounded()), Int(row.rounded()))
  case .tossCup: break
  case .smoke:
    let glow: Character = isInhaling(t) && t > 22 ? ((t / 4) % 2 == 0 ? "Y" : "F") : "R"
    if isInhaling(t) {
      canvas.stamp(["FCCCC" + (t > 22 ? String(glow) : "C")], left + 11, top + 6)
      if (10..<30).contains(t) {
        canvas.stamp([(t / 3) % 2 == 0 ? ".Y" : "Y.", "YF", "DD", "DD"], left + 16, top + 7)
      }
    } else {
      canvas.stamp(["FCCC" + String(glow)], left + 17, top + 4)
    }
  case .lookAround where (20..<44).contains(t):
    canvas.stamp(questionArt, left + 7, top - 7)
  case .catchFly:
    let (dx, dy) = flyOffset(t)
    let fc = t < 130 ? left + 9 + dx : left + 16
    let fr = t < 130 ? top - 6 + dy : top - 5
    canvas.set(fc, fr, "E")
    if t < 130 { canvas.set(fc + (t / 2) % 2 * 2 - 1, fr - 1, "L") }
  case .rubEyes where t < 60:
    let wobble = (t / 4) % 2
    canvas.fill((left + 4 + wobble)...(left + 6 + wobble), (top + 2)...(top + 4), "S")
    canvas.fill((left + 11 - wobble)...(left + 13 - wobble), (top + 2)...(top + 4), "S")
  case .pocketWatch where t < 95:
    canvas.stamp(watchArt, left - 4, top + 5)
    canvas.line(left, top + 5, left - 2, top + 6, "Y")
    let tick = (t / 10) % 3
    canvas.set(left - 2 + [0, 1, 0][tick], top + 8 - [0, 0, 1][tick], "E")
  case .mirror:
    canvas.stamp(mirrorArt, left + 14, top - 10)
    if t % 36 < 4 { canvas.set(left + 15 + t % 3, top - 9, "X") }
  case .sweep:
    let sway = [0, 1, 2, 1, 0, -1, -2, -1][(t / 5) % 8]
    let col = side > 0 ? left + 19 + sway : left - 2 + sway
    canvas.fill(col...col, (top + 1)...(ground - 3), "W")
    canvas.stamp([".YYY.", "YYYYY"], col - 2, ground - 2)
  case .findCoin:
    if (30..<55).contains(t) {
      canvas.stamp(coinArt, side > 0 ? left + 19 : left - 3, ground - 2)
    } else if t >= 55 && t < 120 {
      let flip = (t / 4) % 2 == 0
      let col = side > 0 ? left + 16 : left - 1
      canvas.stamp(flip ? coinArt : ["Y", "Y"], col, top - 5)
    }
  case .magnifier:
    let col = side > 0 ? left + 14 : left - 3
    canvas.ring(Double(col) + 3, Double(top - 8), 3.4, 3.4, "D")
    canvas.fill((col + 2)...(col + 4), (top - 9)...(top - 7), "Z")
    canvas.set(col + 3, top - 4, "W")
    canvas.set(col + 3, top - 5, "W")
    if t > 60 && t < 120 { canvas.stamp(questionArt, left + 7, top - 10) }
  case .paperPlane:
    if t < planeFolded {
      let stage = t / 17
      let art =
        stage == 0
        ? ["CCCCCC", "CCCCCC", "CCCCCC"]
        : stage == 1 ? ["CCCCC.", "CCCCCC", "CCCCC."] : ["C....", "CCCC.", "CCCCC", "CCCC.", "C...."]
      canvas.stamp(art, left + 6, top + 5)
    } else if t < planeThrown {
      let hand = Pet.planeHand(side)
      let art = ToyKind.plane.art
      canvas.stamp(side > 0 ? art : mirrored(art), left + hand.col, top + hand.row)
    }
  default: break
  }
}

// MARK: - Cursor games

func cursorScene(_ m: Moment, _ c: MomentCtx) -> Scene {
  var s = Scene()
  let t = c.t
  let side = c.aim >= 0 ? 1 : -1
  func raise(_ arm: Arm) {
    if side > 0 { s.rightArm = arm } else { s.leftArm = arm }
  }
  switch m {
  case .grabCursor:
    raise((t / 12) % 2 == 0 ? .up : .side)
    s.lookX = side
    s.lookY = c.aimUp ? -1 : 0
    s.shift = (t / 12) % 2 == 0 ? side : 0
    if t > 110 { s.eyes = .sad }
  case .dodge:
    if t < 16 { s.lift = lift(t, from: 0, length: 16, height: 5) }
    s.leftArm = t < 30 ? .up : .side
    s.rightArm = t < 30 ? .up : .side
    s.eyes = t < 30 ? .wide : t < 70 ? .open : .blink
    s.lookX = t >= 16 ? side : 0
  case .leanSleep:
    s.shift = side
    s.legs = .short
    s.eyes = .closed
  case .jumpForCursor:
    let phase = t % 22
    s.lift = lift(phase, from: 0, length: 20, height: 7)
    s.leftArm = .up
    s.rightArm = .up
    s.eyes = s.lift > 0 ? .happy : .open
    s.lookY = -1
    s.legs = s.lift > 0 ? .stand : .short
  case .laserPlay:
    let phase = t % 24
    if phase < 8 {
      s.legs = phase % 4 < 2 ? .stepA : .stepB
      s.lift = lift(phase, from: 3, length: 5, height: 2)
      s.leftArm = .up
      s.rightArm = .up
      s.eyes = .happy
    } else {
      s.legs = .short
      s.shift = (t / 3) % 2 * side
      s.lookX = side
    }
  case .hideBox: s.eyes = .wide
  case .highFive:
    let hitAt = c.hit
    let offered = hitAt == nil || t - hitAt! < 18
    if offered { raise(.up) }
    s.lookX = side
    if let hit = hitAt {
      s.eyes = .happy
      s.lift = lift(t - hit, from: 0, length: 12, height: 3)
    } else if t > 80 {
      s.eyes = .sad
      raise(.side)
    }
  case .angry:
    s.eyes = t < 100 ? .angry : .closed
    s.legs = (t / 3) % 2 == 0 ? .stepA : .stepB
    s.shift = (t / 2) % 2
    s.leftArm = (t / 6) % 2 == 0 ? .up : .side
    s.rightArm = (t / 6) % 2 == 0 ? .side : .up
  case .net:
    raise(.up)
    s.lookX = side
    s.shift = Int((sin(Double(t) * 0.18) * 1.5).rounded()) * side
    s.eyes = t > 100 ? .sad : .open
  default: break
  }
  return s
}

func drawCursor(
  _ m: Moment, _ s: Scene, _ canvas: inout Canvas, _ left: Int, _ top: Int
) {
  let t = s.t
  let side = s.aim >= 0 ? 1 : -1
  let ground = groundRow
  switch m {
  case .hideBox:
    var drop = 0
    if t < 12 { drop = (12 - t) * 3 } else if t > 125 { drop = (t - 125) * 2 }
    let boxTop = top + 1 - drop
    for r in 0..<13 { canvas.stamp([boxArt[r]], left, boxTop + r) }
    canvas.fill(left...(left + 17), boxTop...boxTop, "W")
    canvas.fill(left...(left + 17), (boxTop + 12)...(boxTop + 12), "W")
    canvas.fill(left...left, boxTop...(boxTop + 12), "W")
    canvas.fill((left + 17)...(left + 17), boxTop...(boxTop + 12), "W")
    canvas.fill((left + 4)...(left + 13), (boxTop + 5)...(boxTop + 7), "E")
    if t > 12 && t < 125 && (t / 30) % 2 == 0 {
      canvas.fill((left + 6)...(left + 6), (boxTop + 6)...(boxTop + 6), "C")
      canvas.fill((left + 11)...(left + 11), (boxTop + 6)...(boxTop + 6), "C")
    }
    _ = ground
  case .net:
    let swing = sin(Double(t) * 0.18)
    let hx = side > 0 ? left + 17 : left
    let nx = (side > 0 ? left + 21 : left - 9) + Int((swing * 4).rounded()) * side
    let ny = top - 8 + Int((abs(cos(Double(t) * 0.18)) * 8).rounded())
    canvas.line(hx, top - 3, nx + 3, ny + 5, "W")
    canvas.ring(Double(nx) + 3, Double(ny) + 2, 3.6, 2.8, "D")
    canvas.stamp(["L.L.L", ".LLL."], nx + 1, ny + 4)
  case .angry:
    if (t / 6) % 2 == 0 { canvas.stamp(["R.R", ".R.", "R.R"], left + 13, top - 6) }
  case .grabCursor:
    if t % 24 < 6 { canvas.stamp(["Y.Y", ".Y.", "Y.Y"], side > 0 ? left + 20 : left - 6, top - 4) }
  default: break
  }
}

// MARK: - Particles

extension Pet {
  func emitMoment(_ m: Moment, _ t: Int) {
    switch m.group {
    case .micro: emitMicro(m, t)
    case .cursor: emitCursor(m, t)
    case .code: emitCode(m, t)
    case .rare: emitRare(m, t)
    case .world: emitWorld(m, t)
    }
  }

  private func emitMicro(_ m: Moment, _ t: Int) {
    let side: CGFloat = momentAim >= 0 ? 1 : -1
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    switch m {
    case .sneeze where t == 30:
      for _ in 0..<9 {
        fx([Bool.random() ? "Z" : "C"], side > 0 ? 14 : 3, 5, side * random(0.4...1.3),
          random(-0.35...0.15), 14)
      }
    case .hiccup where [15, 55, 95].contains(t):
      for _ in 0..<3 { fx(["L"], random(6...12), -1, random(-0.3...0.3), -0.3, 8) }
    case .stumble where t == 46:
      for _ in 0..<4 { fx(dustArt, random(2...16), 11, random(-0.5...0.5), -0.2, 12) }
    case .scratch where t < 70 && t % 12 == 0:
      fx(["L"], random(12...16), -3, random(0.1...0.3), -0.2, 8)
    case .sweep where t % 5 == 0:
      fx(dustArt, side > 0 ? 18 : -2, 10, side * random(0.2...0.5), -0.15, 12)
    case .catchFly where t == 130:
      fx(sparkleArt, 14, -7, 0, -0.1, 14)
    case .findCoin where t >= 85 && t % 8 == 0:
      fx(sparkleArt, random(-1...18), random(-6...6), 0, -0.1, 12)
    case .mirror where t > 100 && t % 18 == 0:
      fx(heartArt, random(8...14), -4, random(-0.1...0.1), -0.3, 26)
    case .smoke where smokeRubbed.contains(t) && t % 8 == 0:
      fx(t % 16 == 0 ? ["G"] : dustArt, random(15...18), 10, random(-0.15...0.15), -0.15, 16)
    case .smoke where t >= smokeDropped: break
    case .tossCup where t == cupBroken:
      for _ in 0..<12 {
        fx([Bool.random() ? "M" : "C"], random(-14 ... -10), 10, random(-0.5...0.5),
          random(-0.6 ... -0.1), Int.random(in: 10...20))
      }
    case .smoke where t > 30 && isInhaling(t) && t % 9 == 0:
      fx(["G"], 17, 5, random(-0.05...0.05), -0.2, 24)
    case .smoke where t > smokeLit && !isInhaling(t) && (t - smokeLit) % smokeBreath < 52 && t % 4 == 0:
      fx(smokeArt, 12, 5, random(0.2...0.4), random(-0.3 ... -0.15), 34)
    case .snus: emitSnus(t)
    case .paperPlane where t == planeThrown: throwPaperPlane()
    case .stretch where t == 84:
      fx(["Z"], 11, 3, 0.1, 0.3, 12)
    default: break
    }
  }

  private func emitCursor(_ m: Moment, _ t: Int) {
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    switch m {
    case .leanSleep where t % 40 == 0:
      fx(sleepArt, 12, -2, 0.08, -0.2, 55)
    case .jumpForCursor where t % 22 == 0:
      for _ in 0..<2 { fx(dustArt, random(2...16), 11, random(-0.4...0.4), -0.1, 10) }
    case .laserPlay where t % 24 == 8:
      fx(dustArt, random(4...14), 11, random(-0.3...0.3), -0.1, 10)
    case .dodge where t == 1:
      fx(dustArt, 8, 11, -0.3, -0.1, 10)
      fx(bangArt, 8, -6, 0, -0.1, 24)
    case .hideBox where t == 12:
      for _ in 0..<5 { fx(dustArt, random(-2...20), 11, random(-0.6...0.6), -0.2, 14) }
    case .angry where t % 10 == 0:
      fx(puffArt, t % 20 == 0 ? 2 : 14, 5, t % 20 == 0 ? -0.3 : 0.3, -0.3, 18)
    case .highFive:
      if let hit = momentHit, t - hit == 1 {
        for _ in 0..<3 { fx(heartArt, random(2...16), -2, random(-0.2...0.2), -0.3, 24) }
      }
    default: break
    }
  }
}
