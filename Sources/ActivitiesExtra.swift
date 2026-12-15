import Cocoa

// MARK: - The newer, longer activities

private let bookArt = ["WWWW.WWWW", "WCCC.WCCC", "WCWCCCCC", "WCCC.WCWC", "WWWW.WWWW"]
private let easelArt = ["WWWWWWWWW", "WCCCCCCCW", "WCHZZVCCW", "WCCYHRCCW", "WWWWWWWWW"]
private let potArt = [".DDDDDD.", "DCCCCCCD", "DZZZZZZD", ".DDDDDD.", "..W..W.."]
private let cameraArt = ["..DDD...", ".DCCCDD.", "DCCZZCCD", "DCCZZCCD", ".DDDDDD."]
private let rubikColors: [Character] = ["R", "Y", "Z", "V", "N", "H"]

func extraScene(_ activity: Activity, t: Int, dir: CGFloat, seed: Int) -> Scene {
  var s = Scene(prop: activity, t: t, variant: seed)
  let beat = (t / 9) % 2 == 0
  let finale = t > activity.duration - 55
  switch activity {
  case .read:
    s.legs = .short
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.lookY = 1
    s.lookX = (t / 18) % 3 - 1
    if finale { s.eyes = .happy }
  case .paint:
    s.lookX = 1
    s.rightArm = (t / 7) % 3 == 0 ? .up : .side
    s.eyes = finale ? .happy : .open
  case .water:
    s.lookX = 1
    s.lookY = 1
    s.rightArm = t % 80 < 55 ? .up : .side
    s.legs = t % 80 > 62 ? .short : .stand
    if finale { s.leftArm = .up; s.eyes = .happy }
  case .telescope:
    s.legs = .short
    s.rightArm = .hidden
    s.lookX = 1
    s.lookY = -1
    if t % 100 > 82 { s.eyes = .happy }
  case .cook:
    s.lookX = 1
    s.rightArm = (t / 8) % 2 == 0 ? .up : .side
    s.eyes = t % 90 > 72 ? .closed : finale ? .happy : .open
  case .meditate:
    s.legs = .tucked
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.eyes = .closed
    s.lift = 2 + Int((sin(Double(t) * 0.07) + 1).rounded())
    if finale { s.eyes = .happy }
  case .headphones, .dj:
    s.accessory = .headphones
    s.leftArm = beat ? .up : .side
    s.rightArm = beat ? .side : .up
    s.legs = beat ? .stepA : .stepB
    s.shift = beat ? -1 : 1
    s.eyes = .happy
  case .rubik:
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.lookY = 1
    s.lookX = (t / 25) % 3 - 1
    if finale { s.leftArm = .up; s.rightArm = .up; s.eyes = .happy }
  case .chess:
    s.legs = .short
    s.lookX = 1
    s.lookY = 1
    s.rightArm = t % 75 > 55 ? .up : .side
    if finale { s.eyes = .happy }
  case .magic:
    s.lookX = 1
    s.rightArm = (t / 8) % 2 == 0 ? .up : .side
    if finale { s.leftArm = .up; s.rightArm = .up; s.eyes = .happy }
  case .photo:
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.lookX = 1
    if t % 90 > 70 && t % 90 < 77 { s.eyes = .closed }
    if finale { s.eyes = .happy }
  case .origami:
    s.legs = .short
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.lookY = 1
    if finale { s.rightArm = .up; s.eyes = .happy }
  case .knit:
    s.legs = .short
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.lookY = 1
    s.shift = (t / 8) % 2
    if finale { s.eyes = .happy }
  case .picnic:
    s.legs = .short
    s.lookX = 1
    s.rightArm = t % 80 > 45 ? .hidden : .side
    s.eyes = t % 80 > 45 ? .closed : .happy
  case .hammock:
    s.legs = .tucked
    s.eyes = .closed
    s.shift = Int((sin(Double(t) * 0.05) * 2).rounded())
    s.lift = 3
  case .kite:
    s.lookX = dir > 0 ? 1 : -1
    s.lookY = -1
    s.rightArm = .up
    s.legs = (t / 18) % 2 == 0 ? .stepA : .stepB
  case .treasure:
    let phase = t * 3 / max(1, activity.duration)
    if phase == 0 {
      s.legs = (t / 6) % 2 == 0 ? .stepA : .stepB
      s.lookY = 1
    } else if phase == 1 {
      s.lookX = 1; s.lookY = 1
      s.rightArm = (t / 7) % 2 == 0 ? .up : .side
    } else {
      s.leftArm = .up; s.rightArm = .up; s.eyes = .happy
      s.lift = lift(t % 24, from: 0, length: 16, height: 3)
    }
  case .flower:
    s.legs = .short
    s.lookX = 1
    s.lookY = 1
    s.rightArm = (t / 12) % 2 == 0 ? .up : .side
    if finale { s.leftArm = .up; s.eyes = .happy }
  case .sandcastle:
    s.legs = .short
    s.lookX = 1
    s.lookY = 1
    s.rightArm = (t / 8) % 2 == 0 ? .up : .side
    if finale { s.eyes = .happy }
  case .robot:
    s.lookX = 1
    s.rightArm = (t / 9) % 2 == 0 ? .up : .side
    if finale { s.leftArm = .up; s.rightArm = .up; s.eyes = .happy }
  default: break
  }
  return s
}

func drawExtraProp(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  guard let activity = scene.prop else { return }
  let t = scene.t
  let ground = groundRow
  let finale = t > activity.duration - 55
  switch activity {
  case .read:
    canvas.stamp(bookArt, left + 4, ground - 7)
    if t % 55 < 8 { canvas.line(left + 9, ground - 7, left + 12, ground - 10, "C") }
  case .paint:
    canvas.stamp(easelArt, left + 21, ground - 15)
    canvas.line(left + 22, ground - 6, left + 20, ground, "W")
    canvas.line(left + 28, ground - 6, left + 31, ground, "W")
    let brush = (t / 5) % 4
    canvas.line(left + 16, top + 3, left + 23 + brush, top - 1 + brush, "W")
  case .water:
    let tilt = t % 80 < 55
    canvas.stamp(tilt ? [".ZZZZ", "ZZZZZ", "..WW."] : ["ZZZZZ", "ZZZZZ", ".WWW."], left + 17, top + 1)
    let height = min(8, t / 35)
    if height > 0 {
      canvas.fill((left + 27)...(left + 28), (ground - height)...(ground - 1), "V")
    }
    if height > 3 {
      canvas.stamp(["V...V", ".V.V.", "..V.."], left + 25, ground - height - 3)
    }
  case .telescope:
    canvas.line(left + 12, top + 4, left + 29, top - 8, "D")
    canvas.fill((left + 26)...(left + 32), (top - 10)...(top - 7), "Z")
    canvas.fill((left + 28)...(left + 30), (top - 11)...(top - 11), "C")
    canvas.line(left + 23, top - 3, left + 18, ground, "W")
    canvas.line(left + 23, top - 3, left + 29, ground, "W")
    for i in 0..<5 {
      let c = 3 + scramble(scene.variant, i) % 43
      let r = 1 + scramble(scene.variant, i + 9) % 9
      canvas.set(c, r, i == 0 && t % 80 > 60 ? "Y" : "C")
    }
  case .cook:
    canvas.stamp(potArt, left + 21, ground - 8)
    canvas.line(left + 15, top + 2, left + 25 + (t / 6) % 3, ground - 8, "W")
    if finale { canvas.stamp([".CCC.", "CCCCC", ".CCC."], left + 23, ground - 13) }
  case .meditate:
    canvas.ellipse(Double(left + 9), Double(ground - 1), 10, 1.5, "N")
    canvas.ring(Double(left + 9), Double(top + 3), 11 + Double((t / 8) % 3), 9, "Z")
  case .headphones:
    canvas.fill((left - 6)...(left + 24), ground...(ground + 1), (t / 8) % 2 == 0 ? "N" : "H")
    canvas.stamp(["DDD", "DZD", "DDD"], left + 24, ground - 5)
  case .rubik:
    let solved = finale
    for row in 0..<3 {
      for col in 0..<3 {
        let color = solved ? Character("V") : rubikColors[(scramble(scene.variant + t / 18, row * 3 + col)) % rubikColors.count]
        canvas.fill((left + 6 + col * 3)...(left + 7 + col * 3), (top + 4 + row * 2)...(top + 5 + row * 2), color)
      }
    }
  case .chess:
    canvas.fill((left + 18)...(left + 35), (ground - 2)...(ground - 1), "W")
    for row in 0..<2 { for col in 0..<6 {
      canvas.set(left + 20 + col * 3, ground - 3 - row * 2, (col + row) % 2 == 0 ? "C" : "E")
      if (scramble(scene.variant, col + row * 6) + t / 75) % 3 != 0 {
        canvas.set(left + 20 + col * 3, ground - 4 - row * 2, row == 0 ? "C" : "E")
      }
    }}
  case .magic:
    canvas.stamp(["..E..", ".EEE.", "EEEEE", "EEEEE"], left + 22, ground - 5)
    canvas.line(left + 16, top + 2, left + 27, top - 7, "W")
    canvas.set(left + 27, top - 8, "Y")
    if t > 110 {
      let rabbit = pick(scene.variant, 0, 2) == 0
      canvas.stamp(rabbit ? ["C.C", "CCC", "CEC"] : [".C.", "CCC", "C.C"], left + 23, ground - 9 - min(4, (t - 110) / 8))
    }
  case .photo:
    canvas.stamp(cameraArt, left + 6, top + 3)
    canvas.fill((left + 12)...(left + 17), (top + 7)...(top + 7), "O")
    if t % 90 >= 70 && t % 90 < 75 {
      for k in 1...8 {
        let a = Double(k) * .pi / 4
        canvas.line(left + 20, top + 3, left + 20 + Int(cos(a) * 10), top + 3 + Int(sin(a) * 8), "X")
      }
    }
  case .origami:
    let fold = min(3, t / 70)
    let arts = [["CCCCCCC", "CCCCCC.", "CCCCC.."], ["...C...", "..CCC..", ".CCCCC."], ["C...C", ".C.C.", "..C.."], ["C...C", ".CCC.", "..C..", "..C.."]]
    canvas.stamp(arts[fold], left + 6, ground - 7)
  case .knit:
    // The finished part grows to the right, in wide stripes with a fringe at the end.
    let length = min(18, 4 + t / 14)
    for c in 0..<length {
      canvas.fill((left + 10 + c)...(left + 10 + c), (ground - 3)...(ground - 1), (c / 3) % 2 == 0 ? "H" : "N")
    }
    canvas.set(left + 10 + length, ground - 3, "C")
    canvas.set(left + 10 + length, ground - 1, "C")
    // The yarn runs along the ground from a round ball on the left.
    canvas.line(left - 4, ground - 1, left + 6, ground - 1, "H")
    canvas.stamp(
      (t / 8) % 2 == 0
        ? [".HHH.", "HCHHH", "HHCHC", "HHHCH", ".HHH."]
        : [".HHH.", "HHHCH", "HHCHH", "HCHHC", ".HHH."], left - 8, ground - 5)
    // Crossed needles below the face, with round ends. They tap as the pet knits.
    let tap = (t / 8) % 2
    canvas.line(left + 5, ground - 4 + tap, left + 9, ground - 1, "C")
    canvas.line(left + 11, ground - 3 - tap, left + 7, ground - 1, "C")
    canvas.set(left + 5, ground - 4 + tap, "Y")
    canvas.set(left + 11, ground - 3 - tap, "Y")
  case .picnic:
    for row in 0..<5 { for col in 0..<18 {
      canvas.set(left + 18 + col, ground - 5 + row, (row + col) % 4 < 2 ? "R" : "C")
    }}
    canvas.stamp([".YYY.", "YVYVY", ".WWW."], left + 23, ground - 9)
    canvas.stamp(["CCC", "WHW"], left + 31, ground - 8)
  case .hammock:
    canvas.line(left - 10, ground - 15, left - 10, ground, "W")
    canvas.line(left + 28, ground - 15, left + 28, ground, "W")
    for c in -8...26 {
      let u = Double(c + 8) / 34
      let r = ground - 13 + Int(arc(u) * 7)
      canvas.set(left + c, r, c % 2 == 0 ? "N" : "C")
    }
  case .kite:
    let side = scene.lookX >= 0 ? 1 : -1
    let kx = left + 9 + side * 26
    let ky = 2 + (t / 6) % 3
    canvas.line(left + 16, top + 4, kx, ky + 4, "L")
    canvas.stamp(side > 0 ? ["..H..", ".HHH.", "HHHHH", ".HHH.", "..H.."] : ["..Z..", ".ZZZ.", "ZZZZZ", ".ZZZ.", "..Z.."], kx - 2, ky)
    canvas.set(kx, ky + 6, "Y")
    canvas.set(kx + side * 2, ky + 8, "Y")
  case .treasure:
    canvas.stamp(["WWWWWWWW", "WYYWWYYW", "WWWYYWWW", "DDDDDDDD"], left + 23, ground - 5)
    if t < activity.duration * 2 / 3 {
      canvas.line(left + 16, top + 2, left + 27, ground - 3, "W")
      canvas.stamp([".DDD.", "DDDDD"], left + 25, ground - 3)
    } else {
      canvas.stamp(["Y.Y.Y", ".YYY.", "Y.Y.Y"], left + 24, ground - 11)
    }
  case .flower:
    let height = min(10, 1 + t / 35)
    canvas.fill((left + 27)...(left + 27), (ground - height)...(ground - 1), "V")
    if height > 4 { canvas.stamp(["V...V", ".V.V."], left + 25, ground - height / 2) }
    if height >= 9 { canvas.stamp([".H.", "HYH", ".H."], left + 26, ground - height - 3) }
  case .sandcastle:
    let stages = min(3, 1 + t / 90)
    canvas.fill((left + 20)...(left + 34), (ground - 3)...(ground - 1), "J")
    if stages >= 2 { canvas.fill((left + 22)...(left + 27), (ground - 8)...(ground - 4), "J") }
    if stages >= 3 { canvas.fill((left + 29)...(left + 33), (ground - 6)...(ground - 4), "J") }
    for c in [left + 20, left + 24, left + 30, left + 34] { canvas.fill(c...c, (ground - 5)...(ground - 4), "J") }
    canvas.line(left + 25, ground - 9, left + 25, ground - 14, "W")
    canvas.stamp(["RRR", "RR."], left + 26, ground - 14)
  case .dj:
    canvas.fill((left + 18)...(left + 37), (ground - 6)...(ground - 2), "D")
    for cx in [left + 23, left + 32] {
      canvas.ring(Double(cx), Double(ground - 4), 3, 2, "Z")
      canvas.set(cx + (t / 5) % 3 - 1, ground - 4, "X")
    }
    canvas.fill((left + 26)...(left + 28), (ground - 5)...(ground - 3), (t / 6) % 2 == 0 ? "V" : "H")
  case .robot:
    let built = min(4, 1 + t / 65)
    let x = left + 25
    if built >= 1 { canvas.fill((x - 3)...(x + 3), (ground - 7)...(ground - 3), "L") }
    if built >= 2 { canvas.fill((x - 2)...(x + 2), (ground - 12)...(ground - 8), "D"); canvas.set(x - 1, ground - 10, "Z"); canvas.set(x + 1, ground - 10, "Z") }
    if built >= 3 { canvas.line(x - 3, ground - 6, x - 7, ground - 3 + (t / 7) % 2, "L"); canvas.line(x + 3, ground - 6, x + 7, ground - 4 - (t / 7) % 2, "L") }
    if built >= 4 { canvas.line(x - 2, ground - 2, x - 3, ground, "D"); canvas.line(x + 2, ground - 2, x + 3, ground, "D"); canvas.set(x, ground - 5, finale ? "V" : "R") }
  default: break
  }
}

extension Pet {
  func emitExtra(_ activity: Activity, _ t: Int) {
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    switch activity {
    case .paint where t % 32 == 0:
      fx([["H"], ["Z"], ["V"], ["Y"]].randomElement()!, 25, 1, random(-0.2...0.2), -0.2, 14)
    case .water where t % 80 < 55 && t % 5 == 0:
      fx(["Z"], 22, 5, random(0.1...0.3), 0.45, 16)
    case .telescope where t % 45 == 0:
      fx(starArt, random(-12...32), random(-13 ... -7), 0, -0.05, 18)
    case .cook where t % 12 == 0:
      fx(steamArt, random(22...28), 1, random(-0.05...0.05), -0.22, 24)
    case .meditate where t % 18 == 0:
      fx(sparkleArt, random(-2...20), random(-7...8), 0, -0.08, 16)
    case .headphones where t % 18 == 0, .dj where t % 18 == 0:
      fx(noteArt, random(-5...28), random(-5...4), random(-0.1...0.1), -0.25, 28)
    case .magic where t > 95 && t % 5 == 0:
      fx(sparkleArt, random(18...30), random(-8...5), random(-0.2...0.2), -0.15, 16)
    case .photo where t % 90 == 72:
      for _ in 0..<8 { fx(["X"], 20, -2, random(-0.8...0.8), random(-0.7...0.7), 10) }
    case .knit where t % 25 == 0:
      fx([Bool.random() ? "H" : "N"], random(10...30), 10, random(-0.2...0.2), 0.1, 12)
    case .kite where t % 16 == 0:
      fx(["L", ".L"], random(17...34), random(-11...2), random(-0.4 ... -0.1), 0.05, 14)
    case .treasure where t > activity.duration * 2 / 3 && t % 5 == 0:
      fx(["Y"], random(20...31), random(-2...8), random(-0.4...0.4), random(-0.6 ... -0.2), 18)
    case .flower where t > 240 && t % 15 == 0:
      fx(sparkleArt, random(20...30), random(-8...5), 0, -0.08, 14)
    case .sandcastle where t % 22 == 0:
      fx(["J"], random(18...34), 10, random(-0.3...0.3), -0.1, 10)
    case .robot where t > 190 && t % 12 == 0:
      fx(["Y"], random(20...30), random(-5...7), random(-0.3...0.3), -0.2, 10)
    default: break
    }
  }
}
