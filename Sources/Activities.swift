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
  case read = "Read a book"
  case paint = "Paint a picture"
  case water = "Water a plant"
  case telescope = "Look at the stars"
  case cook = "Cook noodles"
  case meditate = "Meditate"
  case headphones = "Headphone disco"
  case rubik = "Rubik's cube"
  case chess = "Play chess"
  case magic = "Magic trick"
  case photo = "Take a photo"
  case origami = "Fold origami"
  case knit = "Knit a scarf"
  case picnic = "Picnic"
  case hammock = "Hammock"
  case kite = "Fly a kite"
  case treasure = "Treasure hunt"
  case flower = "Plant a flower"
  case sandcastle = "Sandcastle"
  case dj = "DJ set"
  case robot = "Build a robot"

  static let freeCount = 4
  static let minutesPerUnlock = 10

  /// The first twelve unlock every 10 minutes, the newer ones every 5.
  var unlockMinutes: Int {
    let index = Activity.allCases.firstIndex(of: self)!
    if index <= 11 { return max(0, index - Activity.freeCount + 1) * Activity.minutesPerUnlock }
    return 80 + (index - 11) * 5
  }

  var duration: Int {
    switch self {
    case .hookah: return 540
    case .cake, .knit, .sandcastle, .treasure, .rubik, .magic: return 360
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

func arc(_ u: Double) -> Double { 4 * u * (1 - u) }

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
/// The float twitches, goes under, and only then the pet sees it.
private let fishNibble = 54..<62
private let fishBite = 72
private let fishSeen = 84
private let fishPull = 93

// One lift: grips the bar, pulls it to the chest, gathers strength, pushes it up, holds, drops.
private let liftCycle = 100
private let liftPull = 18
private let liftChest = 32
private let liftPush = 54
private let liftTop = 62
private let liftDrop = 88
private func isPinned(_ seed: Int, _ t: Int) -> Bool { pick(seed, t / liftCycle, 3) == 0 }
private func barRow(_ t: Int, top: Int, pinned: Bool) -> Int {
  let k = t % liftCycle
  let floor = groundRow - 4
  let chest = groundRow - 8
  let high = groundRow - 16
  func between(_ a: Int, _ b: Int, _ from: Int, _ to: Int) -> Int {
    a + (b - a) * min(k - from, to - from) / (to - from)
  }
  if k < liftPull { return floor }
  if k < liftChest { return between(floor, chest, liftPull, liftChest) }
  if k < liftPush { return chest }
  if k < liftTop { return between(chest, high, liftPush, liftTop) }
  if k < liftDrop { return high }
  return between(high, pinned ? groundRow - 7 : floor, liftDrop, liftDrop + 5)
}
private let candlesOutAt = 150

/// A choice that stays the same for one seed and one cycle of an activity.
func pick(_ seed: Int, _ cycle: Int, _ count: Int) -> Int { scramble(seed, cycle) % count }

enum Trick { case ollie, flip, fall }
func skateTrick(_ seed: Int, _ t: Int) -> Trick {
  [Trick.ollie, .flip, .fall][pick(seed, t / 90, 3)]
}
func skateFallen(_ seed: Int, _ t: Int) -> Bool {
  skateTrick(seed, t) == .fall && (64..<90).contains(t % 90)
}

enum Juggle { case normal, drop, three }
func juggle(_ seed: Int, _ t: Int) -> Juggle {
  [Juggle.normal, .drop, .three, .normal][pick(seed, t / 104, 4)]
}

enum Sip { case tasty, burn, spill }
func sip(_ seed: Int, _ t: Int) -> Sip { [Sip.tasty, .burn, .spill][pick(seed, t / 90, 3)] }

enum Catch { case fish, boot, treasure, can, huge, duck, message }
func fishCatch(_ seed: Int, _ t: Int) -> Catch {
  let r = pick(seed, t / fishCycle, 100)
  return r < 14 ? .fish : r < 28 ? .boot : r < 42 ? .treasure : r < 54 ? .can : r < 70 ? .duck
    : r < 84 ? .message : .huge
}

private let finaleLength = 100
func finale(_ activity: Activity, _ t: Int) -> Int { t - (activity.duration - finaleLength) }

/// A laptop seen from the side: the base lies on the ground and the lid leans away from the pet.
func drawSideLaptop(
  on canvas: inout Canvas, left: Int, side: Int, t: Int, glow: Character? = nil
) {
  func column(_ c: Int) -> Int { side > 0 ? left + c : left + 17 - c }
  for c in 18...24 { canvas.set(column(c), groundRow - 1, "L") }
  let colors: [Character] = ["V", "Z", "C", "N"]
  for r in 0..<6 {
    canvas.set(column(25 + r * 3 / 5), groundRow - 2 - r, "L")
    if r > 0 && r < 5 {
      canvas.set(column(24 + r * 3 / 5), groundRow - 2 - r, glow ?? colors[(t / 5 + r) % 4])
    }
  }
}

/// Activities whose prop stands to the right: the pet turns its body to it.
private let facingProp: Set<Activity> = [
  .ball, .hookah, .campfire, .fishing, .bubbles, .paint, .water, .telescope, .cook, .chess,
  .flower, .sandcastle, .robot,
]

func activityScene(_ activity: Activity, t: Int, dir: CGFloat, seed: Int = 0) -> Scene {
  var scene = poseForActivity(activity, t: t, dir: dir, seed: seed)
  if facingProp.contains(activity) && scene.lookX == 1 { scene.turn = 2 }
  if activity == .kite { scene.turn = dir > 0 ? 2 : -2 }
  return scene
}

private func poseForActivity(_ activity: Activity, t: Int, dir: CGFloat, seed: Int) -> Scene {
  var scene = Scene(prop: activity, t: t)
  scene.variant = seed
  let beat = (t / 10) % 2 == 0
  let f = finale(activity, t)
  switch activity {
  case .skate:
    let height = ollieHeight(t) + (skateTrick(seed, t) == .flip ? ollieHeight(t) / 3 : 0)
    let side = dir > 0 ? 1 : -1
    let phase = t % 90
    scene.lift = 5 + height
    scene.turn = side * 2
    scene.aim = side
    scene.lookX = side
    switch phase {
    case ..<30:
      // Two pushes with the back leg, leaning into them.
      scene.legs = .push
      scene.lean = phase % 15 < 9 ? side * 2 : side
      scene.rightArm = side > 0 ? .side : .half
      scene.leftArm = side > 0 ? .half : .side
    case 40..<50:
      scene.legs = .short
      scene.stretch = -1
      scene.eyes = .angry
    case 50..<70:
      scene.leftArm = .up
      scene.rightArm = .up
      scene.eyes = .happy
      scene.stretch = phase < 56 ? 2 : 0
      scene.legs = phase < 56 ? .stand : .crouch
    case 70..<84:
      // A shaky landing.
      scene.legs = .short
      scene.stretch = phase < 74 ? -2 : 0
      scene.lean = phase < 74 ? 0 : (phase / 3) % 2 == 0 ? 2 : -2
      scene.leftArm = (phase / 3) % 2 == 0 ? .up : .side
      scene.rightArm = (phase / 3) % 2 == 0 ? .side : .up
      scene.eyes = .wide
    default: break
    }
    if skateTrick(seed, t) == .fall && t % 90 >= 60 {
      let k = t % 90
      scene.lift = k < 64 ? scene.lift : 0
      scene.stretch = (64..<68).contains(k) ? -2 : 0
      scene.lean = 0
      if k < 64 {
        scene.eyes = .wide
        scene.leftArm = .up
        scene.rightArm = .up
      } else if k < 90 {
        scene.legs = .tucked
        scene.eyes = k < 82 ? .dizzy : .blink
        scene.leftArm = .up
        scene.rightArm = .side
        scene.turn = 0
      }
    }
  case .ball:
    let phase = t % 26
    let kind = juggle(seed, t)
    let round = t % 104
    scene.lookX = 1
    scene.lookY = (6..<20).contains(phase) ? -1 : 0
    scene.legs = phase < 5 || phase > 22 ? .kick : .stand
    if kind == .drop && round >= 52 {
      scene.lookY = round < 70 ? 1 : 0
      scene.legs = .stand
      if round >= 78 {
        scene.leftArm = .up
        scene.rightArm = .up
        scene.eyes = .closed
      }
    }
    if kind == .three && round >= 30 {
      scene.eyes = round < 44 ? .wide : .happy
      scene.leftArm = beat ? .up : .side
    }
  case .coffee:
    let phase = t % 90
    switch sip(seed, t) {
    case .tasty:
      if phase >= 50 {
        scene.rightArm = .hidden
        scene.eyes = .closed
      }
    case .burn:
      if phase >= 50 && phase < 60 {
        scene.rightArm = .hidden
        scene.eyes = .closed
      } else if phase >= 60 {
        scene.eyes = .wide
        scene.mouthOpen = true
        scene.leftArm = (t / 3) % 2 == 0 ? .up : .side
        scene.shift = (t / 2) % 2
      }
    case .spill:
      if phase >= 50 && phase < 62 { scene.eyes = .wide; scene.rightArm = .up }
      if phase >= 62 {
        scene.legs = .short
        scene.lookY = 1
        scene.rightArm = (t / 5) % 2 == 0 ? .side : .hidden
        scene.leftArm = .hidden
      }
    }
  case .hookah:
    scene.lookX = 1
    if inhaling(t) {
      scene.rightArm = .hidden
      scene.eyes = .closed
    } else if exhaling(t) {
      scene.eyes = .happy
    }
  case .laptop:
    scene.legs = .crouch
    scene.aim = dir > 0 ? 1 : -1
    if f < 0 {
      scene.turn = scene.aim * 3
      // Types in bursts and stops to think.
      let isTyping = t % 70 < 52
      scene.typing = isTyping ? (t / 3) % 2 + 1 : 0
      scene.lookY = isTyping ? 0 : -1
    } else {
      switch pick(seed, 0, 4) {
      case 0:
        scene.leftArm = .up
        scene.rightArm = .up
        scene.eyes = .happy
      case 1:
        scene.eyes = f > 10 ? .sad : .wide
        scene.leftArm = f > 30 ? .up : .side
        scene.rightArm = f > 30 ? .up : .side
      case 2:
        scene.legs = .short
        scene.eyes = f < 40 ? .wide : .closed
        scene.leftArm = .up
        scene.rightArm = .up
        scene.shift = f < 40 ? (f / 2) % 2 : 0
      default:
        if f < 14 {
          scene.lookX = 0
        } else if f < 70 {
          scene.shift = -2 * scene.aim
          scene.eyes = f < 30 ? .wide : .dizzy
          scene.leftArm = .up
          scene.rightArm = .up
          scene.legs = .tucked
          scene.body = "D"
        } else {
          scene.eyes = .closed
          scene.body = "D"
        }
      }
    }
  case .guitar:
    scene.shift = beat ? 0 : 1
    scene.legs = beat ? .stepA : .stepB
    scene.eyes = .happy
    if f >= 0 {
      switch pick(seed, 0, 3) {
      case 1:
        scene.shift = (t / 3) % 2 * 2
        scene.lift = lift(t % 12, from: 0, length: 12, height: 2)
        scene.eyes = .squeeze
        scene.legs = .stepA
      case 2:
        if f >= 40 {
          scene.eyes = f < 70 ? .wide : .sad
          scene.leftArm = f < 70 ? .up : .side
          scene.legs = .stand
          scene.shift = 0
        }
      default: break
      }
    }
  case .weights:
    let pinned = isPinned(seed, t)
    let k = t % liftCycle
    switch k {
    case ..<liftPull:
      scene.legs = .short
      scene.lookY = 1
      scene.stretch = k > 10 ? -1 : 0
    case ..<liftChest:
      scene.legs = k < liftChest - 6 ? .short : .crouch
      scene.eyes = .squeeze
    case ..<liftPush:
      // It is heavy: puffs, and bends the knees before the push.
      scene.legs = k > liftPush - 8 ? .short : .stand
      scene.stretch = k > liftPush - 8 ? -1 : 0
      scene.eyes = k < liftPush - 12 ? .wide : .squeeze
      scene.shift = (k / 6) % 2
    case ..<liftTop:
      scene.leftArm = .half
      scene.rightArm = .half
      scene.stretch = 1
      scene.eyes = .squeeze
    case ..<liftDrop:
      scene.leftArm = .up
      scene.rightArm = .up
      scene.eyes = .squeeze
      scene.shift = (t / 2) % 2
      scene.legs = (t / 4) % 2 == 0 ? .stand : .shortTapStanding
    default:
      if pinned && k >= liftDrop + 3 {
        scene.legs = .tucked
        scene.stretch = -2
        scene.eyes = .dizzy
      } else {
        scene.leftArm = .up
        scene.rightArm = .up
        scene.eyes = pinned ? .wide : .happy
      }
    }
  case .bubbles:
    scene.lookX = 1
    if t % 40 < 20 { scene.eyes = .closed }
    if f >= 0 && pick(seed, 0, 2) == 0 {
      scene.eyes = f < 100 ? .wide : .closed
      scene.leftArm = .up
      scene.rightArm = .up
      scene.lookX = 0
      scene.legs = .stand
      scene.lift = f < 40 ? 0 : min(7, (f - 40) / 5)
      if f >= 96 { scene.lift = max(0, 7 - (f - 96) * 2) }
    }
  case .umbrella:
    scene.rightArm = .up
    scene.lookY = -1
  case .campfire:
    scene.legs = .short
    scene.lookX = 1
    if t > 180 { scene.eyes = .happy }
    if f >= 0 {
      switch pick(seed, 0, 3) {
      case 0:
        if f >= 70 { scene.eyes = .happy; scene.mouthOpen = f < 92 && (f / 4) % 2 == 0 }
      case 1:
        if f >= 25 {
          scene.eyes = .closed
          scene.shift = 1
          scene.lookX = 0
        }
      default:
        if f >= 40 && f < 90 {
          scene.eyes = .wide
          scene.rightArm = (f / 3) % 2 == 0 ? .up : .side
          scene.mouthOpen = true
        } else if f >= 90 {
          scene.eyes = .sad
          scene.body = "S"
        }
      }
    }
  case .fishing:
    scene.legs = .short
    scene.lookX = 1
    let wait = t % fishCycle
    switch wait {
    case 14..<50:
      // Nothing happens for a long time.
      scene.lookX = wait < 30 ? -1 : 0
      scene.eyes = wait >= 34 ? .closed : .open
      scene.mouthOpen = wait >= 38 && wait < 47
    case fishSeen..<fishPull:
      scene.eyes = .wide
      scene.stretch = 1
    case fishPull...100:
      scene.legs = .stand
      scene.lean = -2
      scene.rightArm = .half
      scene.eyes = .squeeze
    default: break
    }
    if caught(t) {
      let kind = fishCatch(seed, t)
      let k = t % fishCycle - 100
      // It takes a moment to understand what it is.
      scene.eyes = k < 16 ? .wide : kind == .boot || kind == .can ? .sad : .happy
      scene.leftArm = k < 16 ? .side : .up
      scene.lookY = -1
      if kind == .huge {
        scene.rightArm = .up
        scene.leftArm = .up
        scene.eyes = .wide
        scene.legs = k % 4 < 2 ? .stepA : .stepB
        scene.shift = min(8, k / 5)
        scene.hidden = k >= 47
      }
    }
  case .cake:
    let stubborn = seed >= 0 && pick(seed, 0, 3) == 0
    if stubborn && t > candlesOutAt + 20 && t < candlesOutAt + 70 {
      scene.eyes = .wide
      scene.leftArm = .up
      scene.lookX = 1
      scene.mouthOpen = t > candlesOutAt + 52
    } else if t > candlesOutAt + (stubborn ? 70 : 0) {
      scene.leftArm = beat ? .up : .side
      scene.rightArm = beat ? .side : .up
      scene.eyes = .happy
      if seed < 0 { scene.lift = lift(t % 24, from: 0, length: 14, height: 3) }
    } else {
      scene.lookX = 1
      if t > candlesOutAt - 25 { scene.eyes = .closed }
    }
  default:
    return extraScene(activity, t: t, dir: dir, seed: seed)
  }
  return scene
}

func drawProp(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  guard let activity = scene.prop else { return }
  let t = scene.t
  let ground = groundRow
  switch activity {
  case .skate:
    let trick = skateTrick(scene.variant, t)
    let k = t % 90
    var deck = ground - scene.lift
    var base = left
    if trick == .fall && k >= 64 {
      deck = ground - 4
      base = left + min(24, (k - 64) * 2) * (scene.aim >= 0 ? 1 : -1)
    }
    let frame = trick == .flip && ollieHeight(t) > 0 ? (t / 2) % 4 : 0
    let wheel =
      (t / 3) % 2 == 0
      ? [".YY.", "YYPY", "YPYY", ".YY."] : [".YY.", "YPYY", "YYPY", ".YY."]
    if frame == 1 || frame == 3 {
      canvas.fill((base + 8)...(base + 9), (deck - 3)...(deck + 3), "P")
    } else {
      canvas.fill((base + 1)...(base + 16), deck...deck, "P")
      canvas.fill((base - 1)...base, (deck - 1)...(deck - 1), "P")
      canvas.fill((base + 17)...(base + 18), (deck - 1)...(deck - 1), "P")
      let wheelRow = frame == 2 ? deck - 4 : deck + 1
      canvas.stamp(wheel, base + 2, wheelRow)
      canvas.stamp(wheel, base + 12, wheelRow)
    }
    if scene.legs == .push {
      // The leg reaches for the ground in front, and pushes it back.
      let k = t % 90 % 15
      let side = scene.aim >= 0 ? 1 : -1
      let hip = side > 0 ? left + 3 : left + 14
      let foot = k < 10 ? hip - side * (k * 9 / 10) : hip - side * (15 - k) * 8 / 5
      let height = k < 10 ? ground - 1 : ground - 4
      canvas.line(hip, top + 9, foot, height, "O")
      canvas.set(foot + side, height, "O")
    }
  case .ball:
    let kind = juggle(scene.variant, t)
    let round = t % 104
    func height(_ phase: Int) -> Int { Int((arc(Double((t + phase) % 26) / 26) * 15).rounded()) }
    if scene.legs == .kick {
      canvas.fill((left + 15)...(left + 16), (ground - 3)...(ground - 3), "O")
      canvas.fill((left + 17)...(left + 19), (ground - 2)...(ground - 2), "O")
    }
    if kind == .drop && round >= 52 {
      let fall = round - 52
      let bounce = fall > 6 ? Int((arc(Double((fall - 6) % 16) / 16) * Double(max(0, 6 - (fall - 6) / 16 * 3))).rounded()) : 0
      let roll = fall > 6 ? min(18, (fall - 6) / 2) : 0
      canvas.stamp(ballArt, left + 19 + roll, min(ground - 5, ground - 7 + fall / 2) - bounce)
    } else if kind == .three && round >= 30 {
      canvas.stamp(ballArt, left + 14, ground - 7 - height(0))
      canvas.stamp(ballArt, left + 20, ground - 7 - height(9))
      canvas.stamp(ballArt, left + 26, ground - 7 - height(17))
    } else {
      canvas.stamp(ballArt, left + 19, ground - 7 - height(0))
    }
  case .coffee:
    let phase = t % 90
    let kind = sip(scene.variant, t)
    if kind == .spill && phase >= 50 {
      if phase < 62 {
        canvas.stamp(mugArt, left + 17, top + 1 + (phase - 50) / 4)
        for k in 0..<3 { canvas.set(left + 24, top + 4 + (phase - 50) + k * 2, "W") }
      } else {
        canvas.stamp(mugArt, left + 25, ground - 5)
        canvas.fill((left + 15)...(left + 22), (ground - 1)...(ground - 1), "W")
        let wipe = [0, 2, 4, 2][(t / 5) % 4]
        canvas.fill((left + 15 + wipe)...(left + 17 + wipe), (ground - 2)...(ground - 1), "X")
      }
    } else if scene.rightArm == .hidden {
      canvas.stamp(mugFrontArt, left + 7, top + 4)
      canvas.fill((left + 12)...(left + 13), (top + 5)...(top + 6), "S")
    } else {
      canvas.stamp(mugArt, left + 17, top + 1)
    }
    if kind == .burn && phase >= 62 && phase < 85 { canvas.fill((left + 8)...(left + 9), (top + 7)...(top + 8), "R") }
  case .hookah:
    let hookahLeft = left + 23
    let hookahTop = ground - hookahArt.count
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
    let side = scene.aim >= 0 ? 1 : -1
    let f = finale(.laptop, t)
    let kind = pick(scene.variant, 0, 4)
    let isBroken = f >= 14 && kind == 3
    drawSideLaptop(
      on: &canvas, left: left - scene.shift, side: side, t: t,
      glow: f < 0 ? nil : isBroken ? "D" : kind == 1 ? "R" : kind == 2 ? "Z" : "V")
    if f >= 0 {
      let center = (side > 0 ? left + 24 : left - 7) - scene.shift
      switch kind {
      case 0: canvas.stamp(["....V", "V..V.", ".VV.."], center, ground - 12)
      case 2:
        let spin = [(0, 0), (1, 0), (2, 0), (2, 1), (2, 2), (1, 2), (0, 2), (0, 1)]
        for tail in 0..<4 {
          let (dx, dy) = spin[(t / 3 + tail) % 8]
          canvas.set(center + dx, ground - 11 + dy, tail == 3 ? "C" : "G")
        }
      case 3 where f >= 14 && f < 30:
        let radius = Double(f - 14) * 0.5 + 1
        canvas.ellipse(Double(center), Double(ground - 4), radius * 1.4, radius, "R")
        canvas.ellipse(Double(center), Double(ground - 4), radius, radius * 0.7, "F")
        canvas.ellipse(Double(center), Double(ground - 4), radius * 0.5, radius * 0.4, "Y")
      case 3 where f >= 30 && f < 80:
        canvas.stamp((t / 4) % 2 == 0 ? [".F.", "FYF"] : ["F.F", ".Y."], center - 1, ground - 4)
      default: break
      }
    }
  case .guitar:
    canvas.stamp(guitarArt, left + 3, top + 2)
    let strum = (t / 4) % 3
    canvas.fill((left + 3)...(left + 4), (top + 6 + strum)...(top + 6 + strum), "O")
    let f = finale(.guitar, t)
    if f >= 0 && pick(scene.variant, 0, 3) == 1 && f % 14 < 4 {
      canvas.stamp(["..YY", ".YY.", "YY..", ".YY.", "..Y."], left + 18, top - 7)
    }
    if f >= 40 && pick(scene.variant, 0, 3) == 2 {
      let wave = (t / 3) % 2
      for (i, point) in [(5, 4), (6, 3), (7, 3), (8, 2), (8, 1)].enumerated() {
        canvas.set(left + point.0 + wave * (i / 3), top + point.1, "L")
      }
    }
  case .weights:
    let pinned = isPinned(scene.variant, t)
    let row = barRow(t, top: top, pinned: pinned)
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
    let f = finale(.bubbles, t)
    if f >= 0 && f < 100 && pick(scene.variant, 0, 2) == 0 {
      let grow = min(1.0, Double(f) / 40)
      let cx = Double(left) + 8.5
      let cy = Double(top) + 4.5
      canvas.ring(cx, cy, 5 + 9 * grow, 4 + 9 * grow, "Z")
      canvas.set(Int(cx - 6 * grow), Int(cy - 6 * grow), "C")
      canvas.set(Int(cx - 5 * grow), Int(cy - 7 * grow), "C")
    }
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
    let f = finale(.campfire, t)
    let kind = pick(scene.variant, 0, 3)
    var marshmallow: Character = t > 180 ? "Y" : "C"
    var row = top
    var visible = true
    if f >= 0 {
      switch kind {
      case 0:
        marshmallow = f >= 60 ? "Y" : "C"
        visible = f < 90
      case 1:
        marshmallow = "C"
        row = min(ground - 2, top + max(0, (f - 80) / 2))
      default:
        marshmallow = f >= 70 ? "E" : "C"
        if f >= 40 && f < 90 {
          canvas.stamp((t / 3) % 2 == 0 ? ["F.F", ".YF"] : [".F.", "FYF"], left + 23, top - 2)
        }
      }
    }
    if visible { canvas.fill((left + 23)...(left + 25), row...(row + 1), marshmallow) }
  case .fishing:
    let wait = t % fishCycle
    let isPulling = (fishPull...100).contains(wait)
    if isPulling {
      // The rod bends under the weight.
      canvas.line(left + 16, top + 1, left + 22, top - 7, "W")
      canvas.line(left + 22, top - 7, left + 27, top - 5, "W")
    } else {
      for k in 0..<10 { canvas.set(left + 17 + k, top + 2 - k, "W") }
    }
    if (fishSeen..<fishPull).contains(wait) { canvas.stamp(bangArt, left + 8, top - 8) }
    canvas.fill((left + 22)...(left + 31), (ground - 1)...(ground - 1), "Z")
    canvas.fill((left + 24)...(left + 29), (ground - 2)...(ground - 2), "Z")
    let kind = fishCatch(scene.variant, t)
    if caught(t) && kind == .huge {
      canvas.ellipse(Double(left + 27), Double(ground - 2), 5, 1.6, "B")
      canvas.fill((left + 27)...(left + 27), (top - 7)...(ground - 3), "L")
      canvas.line(left + 17, top + 2, left + 26, ground - 6, "W")
      return
    }
    let isUnder = (fishBite...100).contains(wait)
    let twitch = fishNibble.contains(wait) ? (t / 2) % 2 : 0
    let end = caught(t) ? top - 2 : isUnder ? ground - 2 : ground - 5 + twitch
    canvas.fill((left + 27)...(left + 27), (isPulling ? top - 5 : top - 7)...end, "L")
    if caught(t) {
      let art: [String]
      switch kind {
      case .boot: art = ["WW..", "WW..", "WWWW"]
      case .can: art = ["LLL", "LCL", "LLL"]
      case .treasure: art = ["YYYY", "WYYW", "WWWW"]
      case .duck: art = [".YY..", "FYEY.", ".YYYY", ".YYY."]
      case .message: art = [".W.", ".I.", "ICI", "ICI", "III"]
      default: art = fishArt
      }
      canvas.stamp(art, left + 25 + (t / 4) % 2, end + 1)
    } else {
      if isUnder {
        // Only rings are left on the water.
        let ring = 1 + (t / 3) % 4
        for side in [-1, 1] { canvas.set(left + 27 + side * ring, ground - 2, "X") }
      } else {
        canvas.fill((left + 26)...(left + 27), (end + 1)...(end + 1), "R")
        canvas.fill((left + 26)...(left + 27), (end + 2)...(end + 2), "C")
        if twitch > 0 { for col in [24, 29] { canvas.set(left + col, ground - 3, "X") } }
      }
    }
  case .cake:
    let birthday = scene.variant < 0
    let art = birthday ? cakeArt.map { $0.replacingOccurrences(of: "H", with: "Y") } : cakeArt
    canvas.stamp(art, left + 21, ground - cakeArt.count)
    let stubborn = !birthday && pick(scene.variant, 0, 3) == 0
    if t < candlesOutAt {
      for (i, c) in [24, 26, 28].enumerated() {
        canvas.set(left + c, ground - cakeArt.count - 1, (t / 4 + i) % 2 == 0 ? "Y" : "F")
      }
    }
    if stubborn && t >= candlesOutAt + 20 && t < candlesOutAt + 60 {
      canvas.set(left + 26, ground - cakeArt.count - 1, (t / 3) % 2 == 0 ? "Y" : "F")
      canvas.set(left + 26, ground - cakeArt.count - 2, "F")
    }
    if birthday, (1...9).contains(World.shared.age) {
      canvas.stamp(glyphArt("\(World.shared.age)", "Y"), left + 25, ground - cakeArt.count - 7)
    }
    canvas.stamp(["...Y...", "...Z...", "..ZHZ..", ".ZZHZZ."], left + 6, top - 4)
  default:
    drawExtraProp(scene, on: &canvas, left: left, top: top)
  }
}

extension Pet {
  func stepActivity(_ activity: Activity) -> Scene {
    let t = activityTicks
    activityTicks += 1
    if activityTicks >= activity.duration {
      stopActivity()
      tossCup()
    }
    if activity == .skate && !skateFallen(seed, t) {
      let edge = CGFloat(min(t + 1, activity.duration - t, 24)) / 24
      x += dir * Pet.skateSpeed * edge
    }
    emitEffects(activity, t)
    return activityScene(activity, t: t, dir: dir, seed: seed)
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
      if ollieHeight(t) == 0 && t % 8 == 0 && !skateFallen(seed, t) {
        spray(dustArt, dir > 0 ? 0 : 17, 11, -0.2...0.2, -0.15, 10)
      }
      if skateTrick(seed, t) == .flip && ollieHeight(t) >= 8 && t % 3 == 0 {
        spray(sparkleArt, CGFloat.random(in: 2...14), 2, -0.1...0.1, -0.1, 10)
      }
      if skateTrick(seed, t) == .fall && t % 90 == 64 {
        for _ in 0..<3 { spray(starArt, CGFloat.random(in: 4...14), -2, -0.3...0.3, -0.15, 22) }
        for _ in 0..<4 { spray(dustArt, CGFloat.random(in: 2...16), 11, -0.5...0.5, -0.2, 12) }
      }
    case .ball: break
    case .coffee:
      if t % 90 < 45 && t % 12 == 0 { spray(steamArt, 20, -2, -0.05...0.05, -0.2, 22) }
      let phase = t % 90
      if sip(seed, t) == .burn && phase == 60 {
        for _ in 0..<4 { spray(puffArt, CGFloat.random(in: 5...12), -1, -0.2...0.2, -0.3, 20) }
      }
      if sip(seed, t) == .spill && phase >= 50 && phase < 62 && phase % 3 == 0 {
        spray(["W"], 24, 5, -0.05...0.05, 0.4, 12)
      }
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
      let f = finale(.laptop, t)
      let kind = pick(seed, 0, 4)
      if f == 6 && kind == 1 { spray(glyphArt("404", "R"), 2, -3, 0...0, -0.12, 70) }
      if f == 4 && kind == 0 {
        for _ in 0..<4 { spray(sparkleArt, CGFloat.random(in: 2...14), -3, -0.2...0.2, -0.1, 14) }
      }
      if f == 14 && kind == 3 {
        for _ in 0..<8 {
          spray(["F"], dir > 0 ? 24 : -7, 8, -0.9...0.9, CGFloat.random(in: -0.8 ... -0.1), 14)
        }
      }
      if f >= 14 && f < 80 && kind == 3 && f % 5 == 0 {
        spray(smokeArt, (dir > 0 ? 23 : -8) + CGFloat.random(in: -2...2), 5, -0.1...0.1, -0.3, 22)
      }
      if t % 14 == 0 && f < 0 {
        let art = Bool.random() ? ["ZZZ", "Z.Z", "ZZZ"] : [".Z", "ZZ", ".Z"]
        spray(art, (dir > 0 ? 23 : -9) + CGFloat.random(in: -2...2), 2, -0.1...0.1, -0.25, 26)
      }
    case .guitar:
      let f = finale(.guitar, t)
      let rock = f >= 0 && pick(seed, 0, 3) == 1
      if t % (rock ? 6 : 18) == 0 {
        spray(noteArt, CGFloat.random(in: 12...22), -3, -0.1...0.2, -0.25, 30)
      }
      if f == 40 && pick(seed, 0, 3) == 2 {
        for _ in 0..<2 {
          spray(["L", "L"], 5, 3, 0.2...0.5, CGFloat.random(in: -0.5 ... -0.2), 14)
        }
      }
    case .weights:
      let k = t % liftCycle
      if (liftChest..<liftDrop).contains(k) && t % 8 == 0 {
        spray(["Z"], t % 16 == 0 ? 2 : 15, 0, -0.2...0.2, 0.25, 16)
      }
      if k == liftChest + 6 || k == liftChest + 16 {
        for side in [-1, 1] as [CGFloat] { spray(puffArt, 7 + side * 7, 5, side * 0.3...side * 0.3, -0.1, 14) }
      }
      if k == liftDrop + 5 {
        for _ in 0..<6 { spray(dustArt, CGFloat.random(in: -4...20), 11, -0.6...0.6, -0.25, 14) }
        if isPinned(seed, t) { for _ in 0..<3 { spray(starArt, CGFloat.random(in: 2...14), 0, -0.3...0.3, -0.15, 20) } }
      }
    case .bubbles:
      let f = finale(.bubbles, t)
      let giant = f >= 0 && pick(seed, 0, 2) == 0
      if !giant && t % 40 < 20 && t % 7 == 0 {
        spray(bubbleArts.randomElement()!, 19, -2, 0.05...0.35, -0.22, 60)
      }
      if f == 100 && giant {
        for k in 0..<10 {
          let a = Double(k) * 0.628
          spray(["Z"], 8.5 + CGFloat(cos(a)) * 10, 4 + CGFloat(sin(a)) * 9,
            CGFloat(cos(a)) * 0.5...CGFloat(cos(a)) * 0.5, CGFloat(sin(a)) * 0.5, 14)
        }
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
      let f = finale(.campfire, t)
      if f >= 40 && f < 100 && pick(seed, 0, 3) == 2 && f % 6 == 0 {
        spray(smokeArt, 25, -3, -0.1...0.1, -0.3, 20)
      }
      if f >= 25 && pick(seed, 0, 3) == 1 && f % 40 == 25 { spray(sleepArt, 14, -2, 0.08...0.08, -0.2, 55) }
    case .fishing:
      if t % fishCycle == 101 {
        for _ in 0..<6 { spray(["Z"], 27, 9, -0.5...0.5, -0.5, 14) }
      }
      if t % fishCycle == 147 && fishCatch(seed, t) == .huge {
        for _ in 0..<12 {
          spray(
            ["Z", "Z"], CGFloat.random(in: 18...30), 10, -0.6...0.6,
            CGFloat.random(in: -0.8 ... -0.2), 18)
        }
      }
    case .cake:
      if t == candlesOutAt {
        for c: CGFloat in [23, 25, 27] { spray(puffArt, c, 1, -0.1...0.1, -0.25, 24) }
      }
      if seed >= 0 && pick(seed, 0, 3) == 0 && t == candlesOutAt + 60 {
        spray(puffArt, 25, 1, -0.1...0.1, -0.25, 24)
      }
      if seed < 0 && t % 20 == 0 {
        spray(heartArt, CGFloat.random(in: -2...28), -6, -0.1...0.1, -0.3, 30)
      }
      if t > candlesOutAt && t % (seed < 0 ? 2 : 3) == 0 {
        spray(
          [["H", "Y", "Z", "N"].randomElement()!], CGFloat.random(in: -12...30), -14,
          -0.1...0.1, 0.45, 50)
      }
    default:
      emitExtra(activity, t)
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
