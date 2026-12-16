import Cocoa

// Rare visitors, and scenes that depend on the time of day, the season and the state of the Mac.

private let ufoArt = [
  "....ZZZZ....", "..ZZZZZZZZ..", "GGGGGGGGGGGG", ".DYDYDYDYDD.",
]
private let ghostArt = [
  "..CCCC..", ".CCCCCC.", "CCECCECC", "CCCCCCCC", "CCCOOCCC", "CCCCCCCC", "C.CC.CCC",
]
private let chestArt = ["WWWWWWWW", "WWWWWWWW", "WYYWWYYW", "WWWYYWWW", "WWWWWWWW", "DDDDDDDD"]
private let frogArt = [
  ".VV..VV.", "VCEVVECV", "VVVVVVVV", ".VVVVVV.", "V.V..V.V",
]
private let wandArt = ["..Y", ".Y.", "W..", "W.."]
private let butterflyArts = [["H.H", ".N.", "H.H"], ["HHH", ".N.", ".H."]]
private let jarArt = ["C...C", "CCCCC", "C...C", "C...C", "CCCCC"]
private let outletArt = ["CCCC", "CECE", "CCCC", "CECE", "CCCC"]

func rareScene(_ m: Moment, _ c: MomentCtx) -> Scene {
  var s = Scene()
  let t = c.t
  let side = c.aim >= 0 ? 1 : -1
  switch m {
  case .ufo:
    switch t {
    case 0..<80:
      s.lookY = -1
      s.eyes = t > 50 ? .wide : .open
    case 80..<170:
      s.lift = min(12, (t - 80) / 4)
      s.leftArm = .up
      s.rightArm = .up
      s.eyes = .wide
      s.legs = .tucked
    case 170..<205:
      s.lift = 12
      s.hidden = t < 195
      s.body = "O"
    case 205..<225:
      s.lift = max(0, 12 - (t - 205) * 2)
      s.eyes = .dizzy
      s.leftArm = .up
      s.rightArm = .up
    default:
      s.eyes = (t / 12) % 2 == 0 ? .dizzy : .open
      s.lookY = -1
    }
  case .portal:
    switch t {
    case 0..<70:
      s.lookX = 1
      s.eyes = t > 40 ? .wide : .open
    case 70..<170:
      s.lookX = 1
      s.rightArm = (t / 10) % 2 == 0 ? .up : .side
      s.eyes = .happy
    default:
      s.lookX = 1
      s.eyes = .wide
    }
  case .meteor:
    switch t {
    case 0..<60: s.lookY = -1
    case 60..<80:
      s.eyes = .wide
      s.shift = -1
    case 80..<130:
      s.legs = (t / 6) % 2 == 0 ? .stepA : .stepB
      s.lookY = 1
    default:
      s.rightArm = .up
      s.eyes = .happy
    }
  case .ghost:
    switch t {
    case 0..<80: s.lookX = 1
    case 80..<110:
      s.lift = lift(t, from: 80, length: 14, height: 5)
      s.eyes = .wide
      s.leftArm = .up
      s.rightArm = .up
    case 110..<170:
      s.eyes = .angry
      s.leftArm = .up
      s.rightArm = .up
      s.mouthOpen = true
      s.shift = (t / 3) % 2
    default: s.eyes = .happy
    }
  case .chest:
    switch t {
    case 0..<50: s.lookX = 1
    case 50..<110:
      s.lookX = 1
      s.legs = .short
      s.rightArm = .up
    case 110..<200:
      s.eyes = .wide
      s.leftArm = .up
      s.rightArm = .up
      s.lift = lift(t % 20, from: 0, length: 14, height: 3)
    default: s.eyes = .happy
    }
  case .butterfly:
    s.legs = (t / 6) % 2 == 0 ? .stepA : .stepB
    s.lookY = -1
    s.rightArm = (t / 14) % 2 == 0 ? .up : .side
    if t > 200 { s.legs = .stand; s.eyes = .sad; s.rightArm = .side }
  case .clone:
    switch t {
    case 0..<60: s.lookX = 1
    case 60..<125:
      s.lookX = 1
      s.eyes = .wide
    case 125..<170:
      s.rightArm = .up
      s.eyes = .happy
      s.lift = lift(t - 125, from: 0, length: 16, height: 3)
    default:
      s.lookX = 1
      s.eyes = .happy
    }
  case .frog:
    switch t {
    case 0..<50: s.rightArm = .up
    case 50..<78:
      s.rightArm = .up
      s.shift = (t / 2) % 2
      s.eyes = .wide
    case 78..<150: s.hidden = true
    case 150..<172: s.eyes = .dizzy
    default:
      s.eyes = .sad
      s.lookX = side
    }
  case .glitch:
    s.glitch = min(4, 1 + t / 12, max(1, (c.t > 90 ? (120 - t) / 8 : 4)))
    s.eyes = .wide
    s.leftArm = .up
  case .wish:
    switch t {
    case 0..<60: s.lookY = -1
    case 60..<150:
      s.leftArm = .hidden
      s.rightArm = .hidden
      s.eyes = .closed
    default: s.eyes = .happy
    }
  default: break
  }
  return s
}

func drawRare(
  _ m: Moment, _ s: Scene, _ canvas: inout Canvas, _ left: Int, _ top: Int
) {
  let t = s.t
  let ground = groundRow
  switch m {
  case .ufo:
    let ufoX = left + 3 + (t < 70 ? (70 - t) * 2 : t > 235 ? (t - 235) * 3 : 0)
    let bob = (t / 6) % 2
    let ufoY = 1 + bob - (t > 235 ? (t - 235) / 3 : 0)
    canvas.stamp(ufoArt, ufoX, ufoY)
    if t >= 70 && t < 225 {
      let reach = t < 80 ? (t - 70) : ground - ufoY - 4
      for r in 0..<max(0, min(reach, ground - ufoY - 4)) {
        let row = ufoY + 4 + r
        let half = 2 + r * 4 / (ground - ufoY)
        for col in (ufoX + 6 - half)...(ufoX + 5 + half) where (col + row + t / 3) % 2 == 0 {
          canvas.set(col, row, "Y")
        }
      }
      if t < 80 { canvas.set(ufoX + 6, ufoY + 4, "Y") }
    }
  case .portal:
    let open = min(1.0, Double(t) / 40) * (t > 200 ? max(0, Double(240 - t) / 40) : 1)
    let pcx = Double(left + 28)
    let ry = 8.0 * open
    if ry > 0.5 {
      canvas.ellipse(pcx, Double(ground - 8), 3.2 * open + 0.3, ry, "K")
      for k in 0..<10 {
        let a = Double(k) * 0.628 + Double(t) * 0.25
        let px = Int((pcx + cos(a) * 3.2 * open).rounded())
        let py = Int((Double(ground - 8) + sin(a) * ry).rounded())
        canvas.set(px, py, k % 2 == 0 ? "N" : "Z")
      }
      canvas.ring(pcx, Double(ground - 8), 3.6 * open + 0.4, ry + 0.8, "N")
    }
    if t >= 60 && t < 190 {
      let out = min(1.0, Double(t - 60) / 30) * (t > 170 ? max(0, Double(190 - t) / 20) : 1)
      var alt = Scene()
      alt.body = "N"
      alt.eyes = .happy
      alt.rightArm = (t / 10) % 2 == 0 ? .up : .side
      alt.leftArm = .up
      var temp = Canvas()
      drawMascot(alt, on: &temp, left: left + 27 - Int(out * 12), top: ground - 12)
      let limit = left + 26
      for r in 0..<canvasRows {
        for col in 0..<limit where temp.cells[r][col] != "." {
          canvas.set(col, r, temp.cells[r][col])
        }
      }
    }
  case .meteor:
    if t < 62 {
      let k = Double(t) / 62
      let mx = Int(Double(left - 10) + k * 36)
      let my = Int(k * Double(ground - 4))
      for tail in 0..<7 { canvas.set(mx - tail, my - tail * 6 / 10, tail < 2 ? "Y" : tail < 4 ? "F" : "R") }
      canvas.fill(mx...(mx + 1), my...(my + 1), "Y")
    }
    if t >= 62 {
      if t < 72 { canvas.ellipse(Double(left + 26), Double(ground - 2), Double(72 - t) * 0.8, Double(72 - t) * 0.5, "Y") }
      if t < 130 { canvas.stamp(["GG", "GGG"], left + 25, ground - 2) }
    }
    if t >= 130 {
      canvas.stamp(["GG", "GGG"], left + 16, top - 4)
      canvas.set(left + 17, top - 4, "X")
    }
  case .ghost:
    var gx = left + 28
    var gy = top - 1 + Int((sin(Double(t) * 0.15) * 2).rounded())
    if t < 70 { gx += (70 - t) / 2 } else if t > 120 {
      gx += (t - 120) * 2
      gy -= (t - 120) / 6
    }
    canvas.stamp(ghostArt, gx, gy)
    if t >= 80 && t < 120 { canvas.stamp(["B.O.O.", ".B.O.."], left + 1, top - 7) }
  case .chest:
    let bx = left + 21
    let by = ground - chestArt.count
    if t >= 20 {
      let rise = t < 40 ? (40 - t) / 3 : 0
      canvas.stamp(chestArt, bx, by + rise)
    }
    if t >= 110 && t < 205 {
      canvas.fill((bx + 1)...(bx + 6), (by - 1)...(by - 1), "Y")
      canvas.stamp(["Y...Y...Y", ".Y.Y.Y.Y.", "..YYYYY.."], bx - 1, by - 5)
      let glow: Character = (t / 4) % 2 == 0 ? "Y" : "C"
      canvas.fill((bx + 2)...(bx + 5), (by + 1)...(by + 1), glow)
    }
  case .butterfly:
    let dirSign = s.aim >= 0 ? 1 : -1
    let bx = left + 9 + dirSign * (15 + Int((sin(Double(t) * 0.1) * 3).rounded()))
    let by = top - 3 + Int((sin(Double(t) * 0.23) * 4).rounded()) - (t > 200 ? (t - 200) / 3 : 0)
    canvas.stamp(butterflyArts[(t / 4) % 2], bx, by)
  case .clone:
    var alt = Scene()
    alt.body = "V"
    alt.eyes = .happy
    var altLeft = left + 36
    switch t {
    case 0..<60: altLeft = left + 36 - t * 18 / 60
    case 60..<125: altLeft = left + 18
    case 125..<170: altLeft = left + 18
    default: altLeft = left + 18 + (t - 170) * 20 / 70
    }
    if t >= 20 {
      alt.legs = (t / 5) % 2 == 0 ? .stepA : .stepB
      if t >= 60 && t < 170 { alt.legs = .stand }
      if t >= 60 && t < 125 { alt.leftArm = (t / 10) % 2 == 0 ? .up : .side }
      if t >= 125 && t < 170 { alt.leftArm = .up }
      drawMascot(alt, on: &canvas, left: altLeft, top: ground - 12)
    }
  case .frog:
    if t >= 20 && t < 78 { canvas.stamp(wandArt, left + 17, top - 7) }
    if t >= 50 && t < 78 {
      canvas.line(left + 19, top - 7, left + 12, top + 3, t % 2 == 0 ? "Y" : "C")
    }
    if t >= 74 && t < 84 { canvas.ellipse(Double(left + 9), Double(top + 4), Double(84 - t) * 1.3, Double(84 - t), "Y") }
    if t >= 78 && t < 150 {
      let hop = lift(t, from: 90, length: 14, height: 5) + lift(t, from: 114, length: 14, height: 5)
      canvas.stamp(frogArt, left + 5, ground - 5 - hop)
      if (t / 20) % 2 == 0 { canvas.stamp(["ZZ"], left + 15, ground - 7 - hop) }
    }
    if t >= 144 && t < 154 { canvas.ellipse(Double(left + 9), Double(top + 4), Double(154 - t) * 1.3, Double(154 - t), "C") }
    if t >= 150 { canvas.stamp(questionArt, left + 7, top - 8) }
  case .wish:
    if t < 60 {
      let k = t
      canvas.set(left + 38 - k * 38 / 60, 2 + k * 8 / 60, "Y")
      for tail in 1..<7 { canvas.set(left + 38 - k * 38 / 60 + tail * 2, 2 + k * 8 / 60 - tail / 3, tail < 3 ? "C" : "L") }
    }
    if t >= 60 && t < 150 {
      canvas.fill((left + 7)...(left + 10), (top + 5)...(top + 6), "S")
      canvas.fill((left + 6)...(left + 13), (top - 13)...(top - 5), "C")
      canvas.fill((left + 7)...(left + 12), (top - 12)...(top - 6), "X")
      let wishes = [heartArt, ["..Y..", ".YYY.", "YYYYY", ".YYY.", "..Y.."], ["MMM.", "MMMM", "MMM.", "MMM."]]
      canvas.stamp(wishes[(t / 40) % 3], left + 8, top - 11)
    }
  default: break
  }
}

/// The step when the headphones reach the head.
private let headphonesOn = 36

func worldScene(_ m: Moment, _ c: MomentCtx) -> Scene {
  var s = Scene()
  let t = c.t
  let side = c.aim >= 0 ? 1 : -1
  switch m {
  case .fireflies:
    s.lookY = -1
    s.lookX = (t / 25) % 3 - 1
    if t > 120 {
      s.leftArm = .hidden
      s.rightArm = .hidden
      s.eyes = .happy
    } else if t % 40 > 30 {
      s.leftArm = .up
      s.rightArm = .up
      s.lift = lift(t % 40, from: 30, length: 10, height: 3)
    }
  case .exercise:
    let up = (t / 12) % 2 == 0
    s.leftArm = up ? .up : .side
    s.rightArm = up ? .up : .side
    s.legs = up ? .stand : .short
    s.lift = up ? 2 : 0
    s.eyes = .happy
    if t > 180 { s.eyes = .closed; s.legs = .stand; s.leftArm = .side; s.rightArm = .side }
  case .disco:
    let beat = (t / 8) % 2 == 0
    s.leftArm = beat ? .up : .side
    s.rightArm = beat ? .side : .up
    s.legs = beat ? .stepA : .stepB
    s.shift = beat ? -1 : 1
    s.eyes = .happy
  case .snowball:
    switch t {
    case 0..<70:
      s.legs = .short
      s.leftArm = .hidden
      s.rightArm = .hidden
      s.lookY = 1
    case 70..<84:
      s.rightArm = .up
      s.lookX = side
    default:
      s.eyes = (t / 4) % 2 == 0 ? .happy : .open
      s.lookX = side
    }
  case .snowman:
    s.lookX = 1
    if t < 150 {
      s.legs = (t / 40) % 2 == 0 ? .short : .stand
      s.rightArm = (t / 10) % 2 == 0 ? .up : .side
    } else {
      s.leftArm = .up
      s.rightArm = .up
      s.eyes = .happy
    }
  case .leaves:
    s.lookY = -1
    if t > 110 {
      s.rightArm = .up
      s.eyes = .happy
    } else if t > 80 {
      s.lift = lift(t, from: 80, length: 16, height: 5)
      s.leftArm = .up
      s.rightArm = .up
    }
  case .outlet:
    switch t {
    case 0..<90:
      s.legs = (t / 12) % 2 == 0 ? .stepA : .stepB
      s.eyes = .sad
    case 90..<120:
      s.legs = .short
      s.rightArm = .up
      s.lookX = 1
    case 120..<132:
      s.eyes = .dizzy
      s.shift = (t / 2) % 2
    default:
      s.eyes = .happy
      s.leftArm = .up
      s.rightArm = .up
      s.lift = lift(t % 24, from: 0, length: 14, height: 2)
    }
  case .offline:
    s.legs = .short
    s.lookY = 1
    s.eyes = t < 40 ? .open : .sad
    s.rightArm = .up
    if t > 150 { s.eyes = .closed }
  case .headphones:
    switch t {
    case 0..<headphonesOn:
      s.leftArm = .up
      s.rightArm = .up
      s.lookY = -1
    case headphonesOn..<(headphonesOn + 8):
      s.legs = .short
      s.eyes = .squeeze
    default:
      // Nods to the music, and later the arms join in.
      let beat = (t / 10) % 2 == 0
      s.eyes = t < 130 ? .closed : .happy
      s.legs = beat ? .stand : .short
      s.shift = (t / 20) % 2 == 0 ? -1 : 1
      if t >= 130 {
        s.leftArm = beat ? .up : .side
        s.rightArm = beat ? .side : .up
      }
    }
  default: break
  }
  return s
}

func drawWorld(
  _ m: Moment, _ s: Scene, _ canvas: inout Canvas, _ left: Int, _ top: Int
) {
  let t = s.t
  let ground = groundRow
  let side = s.aim >= 0 ? 1 : -1
  switch m {
  case .fireflies:
    if t > 120 {
      canvas.stamp(jarArt, left + 6, top + 4)
      for i in 0..<3 where (t / 6 + i) % 3 != 0 {
        canvas.set(left + 7 + i, top + 6 + i % 2, "Y")
      }
    }
  case .exercise:
    canvas.ellipse(4, 4, 2.5, 2.5, "Y")
    for k in 0..<8 {
      let a = Double(k) * .pi / 4
      canvas.set(4 + Int((cos(a) * 4.2).rounded()), 4 + Int((sin(a) * 4.2).rounded()), "Y")
    }
  case .disco:
    canvas.fill(24...24, 0...3, "L")
    canvas.ellipse(24.5, 5, 3.5, 3, "L")
    for r in 3...7 { for c in 21...27 where (c + r + t / 6) % 3 == 0 { canvas.set(c, r, "X") } }
    let flash: [Character] = ["H", "Y", "Z", "N", "V"]
    for c in stride(from: left - 8, to: left + 27, by: 3) {
      canvas.fill(c...(c + 2), (ground)...(ground + 1), flash[((c - left) / 3 + t / 8 + 20) % flash.count])
    }
    for k in 0..<3 {
      let a = Double(t) * 0.1 + Double(k) * 2.1
      canvas.line(24, 7, 24 + Int((cos(a) * 14).rounded()), 7 + Int((abs(sin(a)) * 18).rounded()), flash[(k + t / 10) % flash.count])
    }
  case .snowball:
    if t < 70 {
      let size = 1 + t / 22
      canvas.ellipse(Double(left + 9), Double(top + 7), Double(size) + 0.4, Double(size) + 0.4, "X")
    } else {
      let k = Double(t - 70)
      let bx = left + 12 + side * Int(k * 0.9)
      let by = top + 1 - Int(arc(min(1, k / 40)) * 9) + Int(max(0, k - 40) * 0.2)
      if by < ground - 1 && t < 150 { canvas.ellipse(Double(bx), Double(by), 1.6, 1.6, "X") }
      if t >= 100 && t < 112 {
        canvas.stamp(["X.X.X", ".XXX.", "X.X.X"], left + 12 + side * 36, ground - 3)
      }
    }
  case .snowman:
    let melt = t > 210 ? (t - 210) / 6 : 0
    let cx = Double(left + 26)
    let g = Double(ground - 1 + melt)
    let k = min(3, t / 40 + 1)
    if k >= 1 { canvas.ellipse(cx, g - 3, 4.6, 3.6, "X") }
    if k >= 2 { canvas.ellipse(cx, g - 8, 3.4, 2.8, "X") }
    if k >= 3 {
      canvas.ellipse(cx, g - 12, 2.6, 2.3, "X")
      canvas.set(Int(cx) - 1, Int(g) - 13, "E")
      canvas.set(Int(cx) + 1, Int(g) - 13, "E")
      canvas.stamp(["FF"], Int(cx), Int(g) - 12)
      canvas.fill((Int(cx) - 2)...(Int(cx) + 2), (Int(g) - 15)...(Int(g) - 15), "E")
      canvas.fill((Int(cx) - 1)...(Int(cx) + 1), (Int(g) - 17)...(Int(g) - 16), "E")
      canvas.set(Int(cx), Int(g) - 8, "E")
      canvas.set(Int(cx), Int(g) - 6, "E")
    }
  case .outlet:
    canvas.fill((left + 28)...(left + 33), (ground - 9)...(ground - 1), "J")
    canvas.stamp(outletArt, left + 29, ground - 8)
    if t < 90 {
      canvas.line(left + 17, top + 6, left + 22 + t / 12, ground - 2, "E")
    } else if t < 132 {
      canvas.line(left + 17, top + 6, left + 24, ground - 4, "E")
      canvas.fill((left + 25)...(left + 28), (ground - 6)...(ground - 5), "D")
    } else {
      canvas.line(left + 17, top + 6, left + 24, ground - 4, "E")
      canvas.fill((left + 25)...(left + 28), (ground - 6)...(ground - 5), "D")
    }
    let cells = t < 125 ? 0 : min(4, 1 + (t - 125) / 12)
    canvas.fill(left + 4...(left + 13), (top - 9)...(top - 5), "L")
    canvas.fill((left + 5)...(left + 12), (top - 8)...(top - 6), "E")
    for cell in 0..<cells { canvas.fill((left + 5 + cell * 2)...(left + 6 + cell * 2), (top - 8)...(top - 6), "V") }
    if t < 125 && (t / 15) % 2 == 0 { canvas.fill((left + 5)...(left + 6), (top - 8)...(top - 6), "R") }
    if t >= 120 && t < 130 { canvas.stamp(["Y.Y", ".Y.", "Y.Y"], left + 25, ground - 8) }
  case .offline:
    canvas.stamp(["..LLLL..", ".L....L.", "L..LL..L", "..L..L..", "....LL.."], left + 20, top - 4)
    canvas.stamp(["R...R", ".R.R.", "..R..", ".R.R.", "R...R"], left + 22, top + 2)
    canvas.line(left + 16, top + 2, left + 19, ground - 3, "E")
    canvas.line(left + 19, ground - 3, left + 27, ground - 2, "E")
    canvas.fill((left + 26)...(left + 28), (ground - 3)...(ground - 2), "D")
    if t % 24 < 6 { canvas.stamp(["Y.Y", ".Y."], left + 17, top + 3) }
  case .headphones:
    let height = max(0, headphonesOn - t) * 9 / headphonesOn
    drawAccessory(.headphones, on: &canvas, left: left, top: top - height, turn: 0)
  case .leaves:
    break
  default: break
  }
  _ = side
}

extension Pet {
  func emitRare(_ m: Moment, _ t: Int) {
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    switch m {
    case .ufo where t >= 205 && t < 215:
      for _ in 0..<2 { fx(starArt, random(4...14), random(-4...6), random(-0.4...0.4), random(-0.3...0.1), 20) }
    case .ufo where t >= 80 && t < 170 && t % 8 == 0:
      fx(["Y"], random(6...12), random(0...10), 0, -0.4, 12)
    case .portal where t % 10 == 0 && t > 20 && t < 210:
      fx(["N"], 27, random(-1...8), random(-0.3...0.3), random(-0.2...0.2), 14)
    case .meteor where t == 62:
      for _ in 0..<8 { fx(dustArt, 25, 11, random(-0.7...0.7), random(-0.5 ... -0.1), 16) }
    case .meteor where t > 140 && t % 14 == 0:
      fx(sparkleArt, random(12...22), random(-8 ... -2), 0, -0.1, 12)
    case .ghost where t > 120 && t < 160 && t % 6 == 0:
      fx(["C"], random(20...30), random(-3...6), random(0.2...0.6), 0, 10)
    case .chest where t == 110:
      for _ in 0..<10 {
        fx(["Y", "Y"], random(22...28), 6, random(-0.5...0.5), random(-0.8 ... -0.3), 22)
      }
    case .chest where t > 110 && t < 200 && t % 5 == 0:
      fx(["Y", "Y"], random(20...30), 6, random(-0.4...0.4), random(-0.6 ... -0.2), 22)
    case .frog where t == 76 || t == 148:
      for _ in 0..<8 { fx(sparkleArt, random(2...14), random(-2...8), random(-0.6...0.6), random(-0.5...0.1), 14) }
    case .frog where t >= 90 && t < 150 && t % 24 == 0:
      fx(["R", "R"], 14, 9, 0.3, -0.1, 10)
    case .wish where t > 150 && t % 6 == 0:
      fx(sparkleArt, random(0...18), random(-8...8), 0, -0.1, 12)
    case .clone where t >= 125 && t < 140:
      if t == 125 { for _ in 0..<5 { fx(sparkleArt, random(14...20), random(-5 ... -1), random(-0.3...0.3), -0.2, 14) } }
    default: break
    }
  }

  func emitWorld(_ m: Moment, _ t: Int) {
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    switch m {
    case .fireflies where t % 5 == 0:
      let c = t > 120 ? random(7...10) : random(-10...30)
      fx(["Y"], c, t > 120 ? random(6...8) : random(-10...12), random(-0.12...0.12), random(-0.1...0.1), 40)
    case .exercise where t % 24 == 12:
      fx(["Z"], t % 48 == 12 ? 2 : 15, 0, t % 48 == 12 ? -0.2 : 0.2, 0.2, 14)
    case .disco where t % 20 == 0:
      fx(noteArt, random(-2...20), -3, random(-0.2...0.2), -0.25, 28)
    case .headphones where t > headphonesOn && t % 20 == 0:
      fx(noteArt, t % 40 == 0 ? -3 : 18, -2, random(-0.15...0.15), -0.25, 30)
    case .snowball where t >= 100 && t < 104:
      for _ in 0..<3 { fx(["X"], 36, 10, random(-0.4...0.4), random(-0.4 ... -0.1), 12) }
    case .snowman where t > 150 && t % 14 == 0:
      fx(sparkleArt, random(18...30), random(-4...8), 0, -0.1, 12)
    case .leaves:
      if t % 6 == 0 {
        fx([["F"], ["Y"], ["R"], ["W"]].randomElement()!, random(-14...32), -15, random(0.05...0.3), 0.35, 90)
      }
    case .outlet where t == 120:
      for _ in 0..<6 { fx(["Y"], 24, 8, random(-0.7...0.7), random(-0.7...0.1), 10) }
    case .outlet where t > 125 && t % 8 == 0:
      fx(sparkleArt, random(2...14), random(-12 ... -6), 0, -0.1, 10)
    case .offline where t % 24 == 0:
      fx(["Y"], 17, 4, random(0.1...0.3), random(-0.4 ... -0.1), 8)
    case .offline where t % 70 == 40:
      fx(smokeArt, 10, 2, 0, -0.15, 20)
    default: break
    }
  }
}
