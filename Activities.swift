import Cocoa

enum Activity: String, CaseIterable {
  case skate = "Skateboard"
  case ball = "Juggle a ball"
  case coffee = "Coffee"
  case hookah = "Hookah"
  case laptop = "Code on a laptop"
  case guitar = "Guitar"
  case weights = "Lift weights"
  case bubbles = "Blow bubbles"
  case umbrella = "Umbrella in the rain"
  case campfire = "Campfire"
  case fishing = "Fishing"
  case cake = "Birthday cake"

  static let freeCount = 4
  static let minutesPerUnlock = 10

  var unlockMinutes: Int {
    let index = Activity.allCases.firstIndex(of: self)!
    return max(0, index - Activity.freeCount + 1) * Activity.minutesPerUnlock
  }

  var duration: Int {
    switch self {
    case .hookah: return 540
    case .fishing, .cake: return 360
    default: return 300
    }
  }
}

let ballArt = [".CCC.", "CECEC", "CCECC", "CECEC", ".CCC."]
let mugArt = ["..MEEEM", "MMMMMMM", "M.MMMMM", "MMMMMMM", "..MMMMM"]
let mugFrontArt = ["MMMMM", "MMMMM", "MMMMM", "MMMMM"]
let hookahArt = [
  ".RRRRR.", "..RRR..", "YYYYYYY", "...Y...", "...Y...", "...Y...", "...Y...",
  "..YYY..", "...Z...", "..ZZZ..", ".ZZZZZ.", "ZZZZZZZ", "ZZZZZZZ", ".ZZZZZ.",
]
let puffArt = [".LL.", "LLLL", ".LL."]
let ringArt = [".LLL.", "L...L", "L...L", ".LLL."]
let steamArt = ["L.", ".L"]
let bubbleArts = [
  [".ZZ.", "Z.CZ", "Z..Z", ".ZZ."],
  [".Z.", "Z.Z", ".Z."],
  [".ZZZ.", "Z..CZ", "Z...Z", "Z...Z", ".ZZZ."],
]
let guitarArt = [
  "................DD",
  "..............DDDD",
  "...........DDD....",
  ".WWW..WWDDD.......",
  "WWWWWWWDW.........",
  "WWWEEWWWW.........",
  "WWWEEWWWW.........",
  ".WWW..WW..........",
]
let fishArt = [".ZZ.Z", "ZEZZZ", ".ZZ.Z"]
let cakeArt = [
  "...C.C.C...", "...C.C.C...", ".HHHHHHHHH.", ".CHCCHCCHC.", ".WWWWWWWWW.",
  ".HHHHHHHHH.", ".WWWWWWWWW.", "MMMMMMMMMMM",
]

private func arc(_ u: Double) -> Double { 4 * u * (1 - u) }

func ollieHeight(_ t: Int) -> Int {
  let phase = t % 90
  return (50..<70).contains(phase) ? Int((arc(Double(phase - 50) / 20) * 9).rounded()) : 0
}

private let hookahSetup = 70
private let hookahBreath = 100
private func inhaling(_ t: Int) -> Bool {
  t >= hookahSetup && (t - hookahSetup) % hookahBreath < 45
}
private func exhaling(_ t: Int) -> Bool {
  t >= hookahSetup && (45..<75).contains((t - hookahSetup) % hookahBreath)
}

private let fishCycle = 150
private func caught(_ t: Int) -> Bool { t % fishCycle > 100 }
private let candlesOutAt = 150

func activityScene(_ activity: Activity, t: Int, dir: CGFloat) -> Scene {
  var scene = Scene(prop: activity, t: t)
  let beat = (t / 10) % 2 == 0
  switch activity {
  case .skate:
    let height = ollieHeight(t)
    scene.lift = 5 + height
    scene.shade = dir > 0 ? -1 : 1
    scene.lookX = dir > 0 ? 1 : -1
    if height > 0 {
      scene.leftArm = .up
      scene.rightArm = .up
      scene.eyes = .happy
    }
  case .ball:
    let phase = t % 26
    scene.shade = -1
    scene.lookX = 1
    scene.lookY = (6..<20).contains(phase) ? -1 : 0
    scene.legs = phase < 5 || phase > 22 ? .kick : .stand
  case .coffee:
    if t % 90 >= 50 {
      scene.rightArm = .hidden
      scene.eyes = .closed
    }
  case .hookah:
    scene.lookX = 1
    if t < 20 { scene.rightArm = .up }
    if inhaling(t) {
      scene.rightArm = .hidden
      scene.eyes = .closed
    } else if exhaling(t) {
      scene.eyes = .happy
    }
  case .laptop:
    scene.legs = .short
    scene.lookX = (t / 15) % 3 - 1
    if t > activity.duration - 60 {
      scene.leftArm = .up
      scene.rightArm = .up
      scene.eyes = .happy
    }
  case .guitar:
    scene.shift = beat ? 0 : 1
    scene.legs = beat ? .stepA : .stepB
    scene.eyes = .happy
  case .weights:
    if t % 60 >= 25 {
      scene.leftArm = .up
      scene.rightArm = .up
      scene.eyes = .closed
    } else {
      scene.legs = .short
    }
  case .bubbles:
    scene.lookX = 1
    if t % 40 < 20 { scene.eyes = .closed }
  case .umbrella:
    scene.rightArm = .up
    scene.lookY = -1
  case .campfire:
    scene.legs = .short
    scene.lookX = 1
    if t > 180 { scene.eyes = .happy }
  case .fishing:
    scene.legs = .short
    scene.lookX = 1
    if caught(t) {
      scene.leftArm = .up
      scene.eyes = .happy
    }
  case .cake:
    if t > candlesOutAt {
      scene.leftArm = beat ? .up : .side
      scene.rightArm = beat ? .side : .up
      scene.eyes = .happy
    } else {
      scene.lookX = 1
      if t > candlesOutAt - 25 { scene.eyes = .closed }
    }
  }
  return scene
}

func drawProp(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  guard let activity = scene.prop else { return }
  let t = scene.t
  let ground = groundRow
  switch activity {
  case .skate:
    let deck = ground - scene.lift
    canvas.fill((left + 1)...(left + 16), deck...deck, "P")
    canvas.fill((left - 1)...left, (deck - 1)...(deck - 1), "P")
    canvas.fill((left + 17)...(left + 18), (deck - 1)...(deck - 1), "P")
    let wheel =
      (t / 3) % 2 == 0
      ? [".YY.", "YYPY", "YPYY", ".YY."] : [".YY.", "YPYY", "YYPY", ".YY."]
    canvas.stamp(wheel, left + 2, deck + 1)
    canvas.stamp(wheel, left + 12, deck + 1)
  case .ball:
    let height = Int((arc(Double(t % 26) / 26) * 15).rounded())
    if scene.legs == .kick {
      canvas.fill((left + 15)...(left + 16), (ground - 3)...(ground - 3), "O")
      canvas.fill((left + 17)...(left + 19), (ground - 2)...(ground - 2), "O")
    }
    canvas.stamp(ballArt, left + 19, ground - 7 - height)
  case .coffee:
    if scene.rightArm == .hidden {
      canvas.stamp(mugFrontArt, left + 7, top + 4)
      canvas.fill((left + 12)...(left + 13), (top + 5)...(top + 6), "S")
    } else {
      canvas.stamp(mugArt, left + 17, top + 1)
    }
  case .hookah:
    let drop = t < 20 ? (20 - t) / 2 : 0
    let hookahLeft = left + 23
    let hookahTop = ground - hookahArt.count - drop
    canvas.stamp(hookahArt, hookahLeft, hookahTop)
    if t > 45 {
      let glow = inhaling(t) && (t / 3) % 2 == 0
      canvas.stamp([glow ? ".YFYFY." : "..FRF.."], hookahLeft, hookahTop - 1)
    }
    if inhaling(t) {
      canvas.set(hookahLeft + 2 + (t / 4) % 3, ground - 2 - (t / 3) % 3, "C")
    }
    if t >= 25 {
      let hose = [(24, 20), (23, 21), (22, 22), (21, 22), (20, 21), (19, 20), (18, 20)]
      for (c, r) in hose { canvas.set(left + c, r, "N") }
      if inhaling(t) {
        canvas.fill((left + 10)...(left + 17), (top + 5)...(top + 5), "N")
        canvas.fill((left + 8)...(left + 9), (top + 5)...(top + 5), "Y")
      } else {
        canvas.fill((left + 18)...(left + 18), (top + 2)...(top + 4), "N")
        canvas.set(left + 18, top + 1, "Y")
      }
    }
  case .laptop:
    canvas.fill((left + 4)...(left + 13), (ground - 6)...(ground - 2), "M")
    canvas.fill((left + 8)...(left + 9), (ground - 5)...(ground - 4), "R")
    canvas.fill((left + 2)...(left + 15), (ground - 1)...(ground - 1), "D")
    if scene.leftArm == .side {
      let tap = (t / 4) % 2
      canvas.fill((left + 1)...(left + 2), (ground - 4 + tap)...(ground - 3 + tap), "O")
      canvas.fill((left + 15)...(left + 16), (ground - 3 - tap)...(ground - 2 - tap), "O")
    }
  case .guitar:
    canvas.stamp(guitarArt, left + 3, top + 2)
    let strum = (t / 4) % 3
    canvas.fill((left + 3)...(left + 4), (top + 6 + strum)...(top + 6 + strum), "O")
  case .weights:
    let row = scene.leftArm == .up ? top - 4 : top + 4
    canvas.fill((left - 4)...(left + 21), row...row, "L")
    for col in [left - 4, left + 20] {
      canvas.fill(col...(col + 1), (row - 3)...(row + 3), "D")
    }
    for col in [left - 2, left + 19] {
      canvas.fill(col...col, (row - 2)...(row + 2), "G")
    }
  case .bubbles:
    canvas.fill((left + 18)...(left + 18), (top + 1)...(top + 4), "Y")
    canvas.stamp([".Y.", "Y.Y", ".Y."], left + 17, top - 2)
  case .umbrella:
    for (row, inset) in [8, 5, 2, 0].enumerated() {
      for c in inset..<(26 - inset) {
        canvas.set(left - 2 + c, top - 10 + row, (c * 5 / 26) % 2 == 0 ? "H" : "C")
      }
    }
    canvas.fill((left + 16)...(left + 16), (top - 6)...(top - 4), "L")
  case .campfire:
    let fireLeft = left + 23
    let flames = [
      ["...F....", "..FF.F..", ".FFYFF..", ".FYYYFF.", "FFYCYYF.", ".FYCCYF."],
      ["....F...", "..F.FF..", "..FFYFF.", ".FFYYYF.", ".FYYCYFF", ".FYCCYF."],
    ]
    canvas.stamp(flames[(t / 5) % 2], fireLeft, ground - 8)
    canvas.stamp([".WWWWWW.", "WW.WW.WW"], fireLeft, ground - 2)
    for k in 0..<5 { canvas.set(left + 18 + k, top + 3 - k / 2, "W") }
    canvas.fill(
      (left + 23)...(left + 25), top...(top + 1), t > 180 ? "Y" : "C")
  case .fishing:
    for k in 0..<10 { canvas.set(left + 17 + k, top + 2 - k, "W") }
    canvas.fill((left + 22)...(left + 31), (ground - 1)...(ground - 1), "Z")
    canvas.fill((left + 24)...(left + 29), (ground - 2)...(ground - 2), "Z")
    let bite = t % fishCycle > 80 && (t / 3) % 2 == 0
    let end = caught(t) ? top - 2 : ground - 4 + (bite ? 1 : 0)
    canvas.fill((left + 27)...(left + 27), (top - 7)...end, "L")
    if caught(t) {
      canvas.stamp(fishArt, left + 25 + (t / 4) % 2, end + 1)
    } else {
      canvas.set(left + 27, end + 1, "R")
    }
  case .cake:
    canvas.stamp(cakeArt, left + 21, ground - cakeArt.count)
    if t < candlesOutAt {
      for (i, c) in [24, 26, 28].enumerated() {
        canvas.set(left + c, ground - cakeArt.count - 1, (t / 4 + i) % 2 == 0 ? "Y" : "F")
      }
    }
    canvas.stamp(["...Y...", "...Z...", "..ZHZ..", ".ZZHZZ."], left + 6, top - 4)
  }
}

extension Pet {
  func stepActivity(_ activity: Activity) -> Scene {
    let t = activityTicks
    activityTicks += 1
    if activityTicks >= activity.duration { stopActivity() }
    if activity == .skate { x += dir * Pet.skateSpeed }
    emitEffects(activity, t)
    return activityScene(activity, t: t, dir: dir)
  }

  private func emitEffects(_ activity: Activity, _ t: Int) {
    let left = CGFloat(mascotLeft)
    let top = CGFloat(groundRow - 12)
    func spray(
      _ art: [String], _ c: CGFloat, _ r: CGFloat, _ dx: ClosedRange<CGFloat>, _ dy: CGFloat,
      _ life: Int
    ) {
      particles.append(
        Particle(
          art: art, x: left + c, y: top + r, vx: CGFloat.random(in: dx), vy: dy, life: life))
    }
    switch activity {
    case .skate:
      if ollieHeight(t) == 0 && t % 8 == 0 {
        spray(dustArt, dir > 0 ? 0 : 17, 11, -0.2...0.2, -0.15, 10)
      }
    case .ball: break
    case .coffee:
      if t % 90 < 45 && t % 12 == 0 { spray(steamArt, 20, -2, -0.05...0.05, -0.2, 22) }
    case .hookah:
      if exhaling(t) {
        let cycle = (t - hookahSetup) / hookahBreath
        if cycle % 2 == 1 {
          if t % 10 == 0 { spray(ringArt, 4, 3, -0.35 ... -0.25, -0.35, 50) }
        } else if t % 3 == 0 {
          spray(puffArt, 4, 4, -0.5 ... -0.2, -0.35, 40)
        }
      }
      if t > 50 && t % 25 == 0 { spray(dustArt, 26, -4, -0.1...0.1, -0.2, 20) }
    case .laptop:
      if t % 14 == 0 && t < activity.duration - 60 {
        let art = Bool.random() ? ["ZZZ", "Z.Z", "ZZZ"] : [".Z", "ZZ", ".Z"]
        spray(art, CGFloat.random(in: 2...14), -2, -0.1...0.1, -0.25, 26)
      }
    case .guitar:
      if t % 18 == 0 { spray(noteArt, CGFloat.random(in: 12...22), -3, -0.1...0.2, -0.25, 30) }
    case .weights:
      if t % 60 >= 25 && t % 8 == 0 {
        spray(["Z"], t % 16 == 0 ? 2 : 15, 0, -0.2...0.2, 0.25, 16)
      }
    case .bubbles:
      if t % 40 < 20 && t % 7 == 0 {
        spray(bubbleArts.randomElement()!, 19, -2, 0.05...0.35, -0.22, 60)
      }
    case .umbrella:
      for _ in 0..<2 {
        let c = CGFloat.random(in: -14...31)
        let covered = (-3...24).contains(c)
        let start = CGFloat.random(in: -15 ... -12)
        let distance = (covered ? -9 : 11) - start
        spray(["Z", "Z"], c, start, 0...0, 1.1, max(2, Int(distance / 1.1)))
      }
    case .campfire:
      if t % 9 == 0 {
        spray([Bool.random() ? "F" : "Y"], CGFloat.random(in: 24...29), 2, -0.1...0.1, -0.4, 22)
      }
    case .fishing:
      if t % fishCycle == 101 {
        for _ in 0..<6 { spray(["Z"], 27, 9, -0.5...0.5, -0.5, 14) }
      }
    case .cake:
      if t == candlesOutAt {
        for c: CGFloat in [23, 25, 27] { spray(puffArt, c, 1, -0.1...0.1, -0.25, 24) }
      }
      if t > candlesOutAt && t % 3 == 0 {
        spray(
          [["H", "Y", "Z", "N"].randomElement()!], CGFloat.random(in: -12...30), -14,
          -0.1...0.1, 0.45, 50)
      }
    }
  }
}

final class Progress {
  private let key = "playSeconds"
  private let store: UserDefaults?
  private(set) var seconds: Int

  init(store: UserDefaults?) {
    self.store = store
    seconds = store?.integer(forKey: key) ?? 0
  }

  func isUnlocked(_ activity: Activity) -> Bool { seconds >= activity.unlockMinutes * 60 }

  func minutesLeft(_ activity: Activity) -> Int {
    max(0, (activity.unlockMinutes * 60 - seconds + 59) / 60)
  }

  func addSecond() -> Activity? {
    let before = Activity.allCases.filter(isUnlocked).count
    seconds += 1
    let unlocked = Activity.allCases.filter(isUnlocked)
    if seconds % 30 == 0 || unlocked.count > before { store?.set(seconds, forKey: key) }
    return unlocked.count > before ? unlocked.last : nil
  }

  func unlockAll() {
    seconds = max(seconds, Activity.allCases.map(\.unlockMinutes).max()! * 60)
    store?.set(seconds, forKey: key)
  }
}
