import Cocoa

// Games that answer to what the cursor really does. The pet never moves the cursor itself:
// it is pulled along by it, and the cursor always gets away.

/// What the pet is doing in a cursor game. Kept in `Scene.variant` for the drawing.
enum Beat: Int {
  case none, notice, aim, dash, hold, tumble, flop, glare, turnAway, search
}

let grabAim = 22
let grabDash = 46
/// Without a catch by this time the jump was a miss.
let grabMiss = 66
let grabHold = 75
private let tumbleEnd = 24
private let glareEnd = 74
let grabSulk = 112

func grabBeat(_ c: MomentCtx) -> Beat {
  if let freed = c.freed {
    let k = c.t - freed
    if k < tumbleEnd { return c.hit == nil ? .flop : .tumble }
    return k < glareEnd ? .glare : .turnAway
  }
  if c.hit != nil { return .hold }
  return c.t < grabAim ? .notice : c.t < grabDash ? .aim : .dash
}

func grabScene(_ c: MomentCtx) -> Scene {
  var s = Scene()
  let t = c.t
  let side = c.aim >= 0 ? 1 : -1
  let beat = grabBeat(c)
  s.variant = beat.rawValue
  s.lookX = side
  s.turn = side * 2
  func raise(_ arm: Arm) { if side > 0 { s.rightArm = arm } else { s.leftArm = arm } }
  switch beat {
  case .notice:
    // Freezes, then hops with surprise.
    s.turn = t < 6 ? 0 : side * 2
    s.eyes = t < 4 ? .open : .wide
    s.lift = lift(t, from: 5, length: 10, height: 3)
    s.stretch = (5..<12).contains(t) ? 1 : 0
  case .aim:
    // Low to the ground, with the back wiggling like a cat's.
    s.legs = .short
    s.stretch = -1
    s.eyes = .angry
    s.shift = (t / 3) % 2 * -side
    s.lookY = c.reach > 0 ? -1 : 0
  case .dash:
    s.lean = side * 2
    s.stretch = 1
    s.legs = (t / 2) % 2 == 0 ? .stepA : .stepB
    s.lift = c.reach
    raise(.half)
    s.eyes = .wide
  case .hold:
    // Holds on with both hands while the cursor pulls.
    s.eyes = t - (c.hit ?? t) < 14 ? .happy : .squeeze
    s.lift = c.reach
    s.lean = (t / 4) % 2 == 0 ? side * 2 : side
    s.shift = (t / 2) % 2 * side
    s.legs = c.reach > 0 ? ((t / 4) % 2 == 0 ? .stepA : .stepB) : .crouch
  case .tumble:
    let k = t - (c.freed ?? t)
    s.turn = 0
    s.lift = lift(k, from: 0, length: 10, height: 4)
    s.legs = k < 10 ? .stand : .tucked
    s.stretch = (10..<14).contains(k) ? -2 : 0
    s.leftArm = k < 12 ? .up : .side
    s.rightArm = k < 12 ? .up : .side
    s.eyes = k < 10 ? .wide : .dizzy
  case .flop:
    // Lands on the belly, with nothing in the hands.
    s.legs = .tucked
    s.stretch = -2
    s.shift = side
    s.eyes = .squeeze
  case .glare:
    s.eyes = .angry
    s.leftArm = .hidden
    s.rightArm = .hidden
    s.legs = (t / 6) % 2 == 0 ? .stand : .shortTapStanding
  default:
    // Hmph. One look back over the shoulder.
    let k = t - (c.freed ?? t) - glareEnd
    let peeks = (18..<28).contains(k)
    s.turn = peeks ? 0 : -side * 2
    s.eyes = peeks ? .open : .closed
    s.leftArm = .hidden
    s.rightArm = .hidden
  }
  return s
}

func drawGrab(_ s: Scene, _ canvas: inout Canvas, _ left: Int, _ top: Int) {
  let side = s.aim >= 0 ? 1 : -1
  switch Beat(rawValue: s.variant) ?? .none {
  case .notice where s.t >= 5: canvas.stamp(bangArt, left + 8, top - 8)
  case .hold:
    // Both hands closed around it.
    let col = side > 0 ? left + 17 : left - 3
    canvas.fill(col...(col + 3), (top + 4)...(top + 6), "O")
    canvas.fill((side > 0 ? col + 2 : col)...(side > 0 ? col + 3 : col + 1), (top + 5)...(top + 6), "S")
    if (s.t / 3) % 2 == 0 {
      for row in [top + 1, top + 9] { canvas.fill((col + side * 2)...(col + side * 2 + 1), row...row, "L") }
    }
  case .dash:
    for (i, row) in [2, 5, 8].enumerated() {
      let start = side > 0 ? left - 8 + i * 2 : left + 20 - i * 2
      canvas.fill(start...(start + 4), (top + row)...(top + row), "L")
    }
  case .glare:
    canvas.fill((left + 5)...(left + 12), (top + 6)...(top + 7), "S")
    canvas.stamp(["R.R", ".R.", "R.R"], left + 13, top - 5)
  case .turnAway: canvas.fill((left + 5)...(left + 12), (top + 6)...(top + 7), "S")
  default: break
  }
}

// MARK: - Jumping for the cursor above the head

let leapCycle = 30
let leapCount = 4
private let leapStart = 8
private let leapLength = 14

func leapForCursorScene(_ c: MomentCtx) -> Scene {
  var s = Scene()
  s.lookY = -1
  if let hit = c.hit {
    // Touched it!
    let k = c.t - hit
    s.lift = max(0, 8 - k) + lift(k % 16, from: 8, length: 8, height: 2)
    s.eyes = .happy
    s.leftArm = .up
    s.rightArm = .up
    return s
  }
  if c.t >= leapCycle * leapCount {
    // Gives up, out of breath.
    s.legs = .short
    s.eyes = .sad
    s.stretch = (c.t / 8) % 2 == 0 ? -1 : 0
    return s
  }
  let phase = c.t % leapCycle
  switch phase {
  case ..<leapStart:
    s.legs = .short
    s.stretch = phase < 3 ? -1 : -2
  case ..<(leapStart + leapLength):
    let k = phase - leapStart
    s.lift = lift(k, from: 0, length: leapLength, height: 8)
    s.stretch = k < 5 ? 2 : k < 9 ? 1 : 0
    s.leftArm = .up
    s.rightArm = .up
    s.eyes = .wide
  case ..<(leapStart + leapLength + 4):
    s.legs = .tucked
    s.stretch = -2
    s.eyes = .squeeze
  default: s.eyes = .open
  }
  return s
}

// MARK: - The cat and the dot

func pounceScene(_ c: MomentCtx) -> Scene {
  var s = Scene()
  let k = c.t - (c.freed ?? c.t)
  let side = c.aim >= 0 ? 1 : -1
  switch k {
  case ..<12:
    s.lift = lift(k, from: 0, length: 12, height: 5)
    s.stretch = k < 6 ? 1 : 0
    s.leftArm = .up
    s.rightArm = .up
    s.eyes = .wide
  case ..<40:
    // It is under the paws. Surely.
    s.legs = .tucked
    s.stretch = k < 16 ? -2 : -1
    s.eyes = .happy
    s.shift = (k / 6) % 2
  case ..<62:
    s.variant = Beat.search.rawValue
    s.legs = .short
    s.lookY = 1
    s.lookX = (k / 8) % 2 == 0 ? side : -side
    s.leftArm = (k / 8) % 2 == 0 ? .half : .side
    s.rightArm = (k / 8) % 2 == 0 ? .side : .half
  default:
    s.variant = Beat.search.rawValue
    s.eyes = .sad
  }
  return s
}
let pounceLength = 85

/// The cursor it was sleeping on is gone.
func wokenScene(_ c: MomentCtx) -> Scene {
  var s = Scene()
  let k = c.t - (c.freed ?? c.t)
  let side = c.aim >= 0 ? 1 : -1
  if k < 18 {
    s.shift = side * min(4, k)
    s.legs = k < 4 ? .short : .tucked
    s.stretch = (4..<9).contains(k) ? -2 : 0
    s.eyes = k < 4 ? .wide : .squeeze
  } else {
    s.eyes = k < 40 ? .angry : .blink
    s.lookX = side
    s.legs = .short
  }
  return s
}
let wokenLength = 55

// MARK: - The pet side

extension Pet {
  /// How far the cursor is from the hand of the pet, sideways, if it faces `side`.
  private func handGoal(_ side: Int) -> CGFloat { cursor.x - width / 2 - CGFloat(side) * 13 * pixel }

  func playGrab(_ t: Int) {
    let dx = cursor.x - (x + width / 2)
    let speed = hypot(cursor.x - lastCursor.x, cursor.y - lastCursor.y)
    if let freed = momentFreed {
      let k = t - freed
      if k < 10 && momentHit != nil { x -= CGFloat(momentAim) * 3 }
      // Follows the offender with its eyes.
      if k > tumbleEnd && k < glareEnd && abs(dx) > width * 0.3 { momentAim = dx >= 0 ? 1 : -1 }
      return
    }
    let room = (cursor.y - y) / pixel - 9
    momentReach = max(0, min(9, Int(room.rounded())))
    if let hit = momentHit {
      let goal = handGoal(momentAim)
      let pull = goal - x
      x += max(-16, min(16, pull))
      // A real jerk frees it, and so does patience.
      if abs(pull) > 80 || speed > 60 || t - hit >= grabHold || !isWithinReach { freeCursor(t) }
      return
    }
    if abs(dx) > width * 0.3 { momentAim = dx >= 0 ? 1 : -1 }
    guard t >= grabDash else { return }
    let goal = handGoal(momentAim)
    x += max(-10, min(10, goal - x))
    if t - grabDash >= 4 && abs(goal - x) < 8 && isWithinReach {
      momentHit = t
      fx(sparkleArt, momentAim > 0 ? 19 : -3, 2, 0, -0.15, 14)
    } else if t >= grabMiss {
      freeCursor(t)
    }
  }

  private var isWithinReach: Bool {
    let rows = (cursor.y - y) / pixel
    return rows > -4 && rows < 22
  }

  private func freeCursor(_ t: Int) {
    momentFreed = t
    for _ in 0..<5 {
      fx(dustArt, CGFloat.random(in: 2...16), 11, CGFloat.random(in: -0.6...0.6), -0.2, 14)
    }
    if momentHit != nil {
      for _ in 0..<3 { fx(starArt, CGFloat.random(in: 2...14), -3, CGFloat.random(in: -0.3...0.3), -0.15, 24) }
    }
  }

  func playLeap(_ t: Int) {
    guard momentHit == nil, t < leapCycle * leapCount else { return }
    let phase = t % leapCycle
    // The hands at the top of the jump.
    let hands = NSPoint(x: x + width / 2, y: y + 23 * pixel)
    if (13...18).contains(phase), abs(cursor.x - hands.x) < width * 0.5, abs(cursor.y - hands.y) < 5 * pixel {
      momentHit = t
      for _ in 0..<5 { fx(sparkleArt, CGFloat.random(in: 2...14), -11, CGFloat.random(in: -0.4...0.4), -0.15, 16) }
    }
  }

  /// Returns whether the dot is under the paws.
  func pounceIfClose(_ t: Int) {
    guard momentFreed == nil, t > 48, abs(cursor.x - (x + width / 2)) < width * 0.6 else { return }
    momentFreed = t
    momentAim = cursor.x >= x + width / 2 ? 1 : -1
  }

  /// Games that end by what happened in them, not by the clock.
  var isGameOver: Bool {
    guard let moment else { return false }
    if moment == .jumpForCursor, let hit = momentHit { return momentTicks - hit >= 45 }
    guard let freed = momentFreed else { return false }
    let length = [Moment.grabCursor: grabSulk, .laserPlay: pounceLength, .leanSleep: wokenLength][moment]
    return length.map { momentTicks - freed >= $0 } ?? false
  }

  func emitGrab(_ t: Int) {
    if let freed = momentFreed {
      // An offended puff.
      if [tumbleEnd + 4, glareEnd + 2].contains(t - freed) {
        for side in [-1, 1] as [CGFloat] { fx(puffArt, 7 + side * 8, 4, side * 0.3, -0.15, 20) }
      }
    } else if momentHit != nil && t % 6 == 0 {
      fx(["Z"], CGFloat.random(in: 3...14), -1, CGFloat.random(in: -0.4...0.4), -0.25, 12)
    } else if t >= grabDash && t % 3 == 0 {
      fx(dustArt, momentAim > 0 ? 2 : 15, 11, CGFloat(-momentAim) * 0.4, -0.12, 12)
    }
  }
}
