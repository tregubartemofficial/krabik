import Cocoa

// The skateboard: the pet takes it out from behind its back, hops on, rides with a rare trick,
// hops off, kicks the board up into its hand and puts it behind its back again.

enum Trick: CaseIterable { case cruise, ollie, flip, shuvit, manual, fall }

enum SkatePhase: Equatable {
  /// The board is in the hand: before the ride and after it.
  case mount(Int), ride(Int), dismount(Int)
}

let skateMount = 42
let skateCycle = 90
let skateCycles = 4
let skateDismount = 46
let skateDuration = skateMount + skateCycle * skateCycles + skateDismount
/// From the ground to the deck, in cells.
let deckHeight = 3

private let drop = 24  // The pet jumps and puts the board under itself.
private let jumpStart = 50
private let jumpEnd = 70
private let crash = 62
private let getUp = 80
private let manualTime = 46..<80
// Steps of getting off.
private let hopOff = 8..<18
private let kickUp = 24..<30
/// How far in front the board stops when the pet gets off, in cells.
private let boardAhead = 12

func skatePhase(_ t: Int) -> SkatePhase {
  if t < skateMount { return .mount(max(0, t)) }
  let ride = t - skateMount
  if ride < skateCycle * skateCycles { return .ride(ride) }
  return .dismount(ride - skateCycle * skateCycles)
}

/// Most of the time the pet just rides. The first stretch never has a trick.
func skateTrick(_ seed: Int, cycle: Int) -> Trick {
  guard cycle > 0 else { return .cruise }
  let r = pick(seed, cycle, 100)
  return r < 60 ? .cruise : r < 72 ? .ollie : r < 80 ? .flip : r < 88 ? .shuvit : r < 95 ? .manual : .fall
}

private func isJump(_ trick: Trick) -> Bool { [.ollie, .flip, .shuvit, .fall].contains(trick) }

/// Cells above the rolling board. Low enough for raised arms and a hat to stay in the picture.
func skateJump(_ trick: Trick, _ k: Int) -> Int {
  guard isJump(trick), (jumpStart..<(trick == .fall ? crash : jumpEnd)).contains(k) else { return 0 }
  return Int((arc(Double(k - jumpStart) / Double(jumpEnd - jumpStart)) * (trick == .ollie ? 5 : 7)).rounded())
}

/// 0...1 of the full speed.
func skatePace(_ seed: Int, _ t: Int) -> CGFloat {
  switch skatePhase(t) {
  case .mount: return 0
  case .dismount(let t): return CGFloat(max(0, hopOff.lowerBound - t)) / 24
  case .ride(let ride):
    let k = ride % skateCycle
    let cycle = ride / skateCycle
    if skateTrick(seed, cycle: cycle) == .fall && k >= crash { return 0 }
    let isFresh = cycle == 0 || skateTrick(seed, cycle: cycle - 1) == .fall
    let start = isFresh ? min(1, CGFloat(k + 1) / 24) : 1
    let left = skateCycle * skateCycles + hopOff.lowerBound - ride
    return min(start, CGFloat(left) / 24, 1)
  }
}

func skateScene(_ t: Int, dir: CGFloat, seed: Int) -> Scene {
  var scene = Scene(prop: .skate, t: t)
  let side = dir > 0 ? 1 : -1
  scene.variant = seed
  scene.aim = side
  scene.lookX = side
  func arms(front: Arm, back: Arm) {
    scene.rightArm = side > 0 ? front : back
    scene.leftArm = side > 0 ? back : front
  }
  switch skatePhase(t) {
  case .mount(let t):
    if t < drop { break }
    if t < drop + 4 {
      scene.legs = .short
      scene.stretch = -1
      break
    }
    // Jumps up, and the board is already there on the way down.
    let u = Double(t - drop - 4) / Double(skateMount - drop - 4)
    scene.lift = Int((arc(u) * 5 + u * Double(deckHeight)).rounded())
    scene.turn = side * 2
    scene.eyes = .happy
    if u < 0.8 { arms(front: .up, back: .up) }
  case .ride(let ride):
    let k = ride % skateCycle
    let cycle = ride / skateCycle
    let trick = skateTrick(seed, cycle: cycle)
    scene.lift = deckHeight + skateJump(trick, k)
    scene.turn = side * 2
    if k < 30 {
      // Two pushes with the back leg, leaning into them.
      scene.legs = .push
      scene.lean = k % 15 < 9 ? side * 2 : side
      arms(front: .side, back: .half)
      break
    }
    switch trick {
    case .cruise: cruise(&scene, k, side, pick(seed, cycle + 50, 3))
    case .manual:
      guard manualTime.contains(k) else { break }
      // Balances on the back wheels.
      scene.lean = -side * (1 + (k / 5) % 2)
      arms(front: .up, back: (k / 5) % 2 == 0 ? .up : .half)
      scene.eyes = .wide
    default:
      switch k {
      case 40..<jumpStart:
        scene.legs = .short
        scene.stretch = -1
        scene.eyes = .angry
      case jumpStart..<jumpEnd:
        arms(front: .up, back: .up)
        scene.eyes = .happy
        scene.stretch = k < 56 ? 1 : 0
        scene.legs = k < 56 ? .stand : .crouch
      case jumpEnd..<84:
        // A shaky landing.
        scene.legs = .short
        scene.stretch = k < 74 ? -2 : 0
        scene.lean = k < 74 ? 0 : (k / 3) % 2 == 0 ? 1 : -1
        arms(front: (k / 3) % 2 == 0 ? .up : .side, back: (k / 3) % 2 == 0 ? .side : .up)
        scene.eyes = trick == .ollie ? .happy : .wide
      default: break
      }
    }
    if trick == .fall && k >= crash {
      scene.stretch = k < crash + 4 ? -2 : 0
      scene.lean = 0
      if k < getUp {
        scene.lift = 0
        scene.turn = 0
        scene.legs = .tucked
        scene.eyes = .dizzy
        arms(front: .side, back: .up)
      } else {
        // Hops back on the board that has rolled under it.
        let u = Double(k - getUp) / Double(skateCycle - getUp)
        scene.lift = Int((arc(u) * 4 + u * Double(deckHeight)).rounded())
        scene.legs = .stand
        arms(front: .up, back: .up)
        scene.eyes = .open
      }
    }
  case .dismount(let t):
    switch t {
    case ..<hopOff.lowerBound:
      scene.lift = deckHeight
      scene.turn = side * 2
      scene.legs = .short
    case hopOff:
      let u = Double(t - hopOff.lowerBound) / Double(hopOff.count)
      scene.lift = Int((arc(u) * 4 + (1 - u) * Double(deckHeight)).rounded())
      scene.turn = side * 2
      arms(front: .up, back: .up)
    case ..<kickUp.lowerBound:
      scene.turn = side * 2
      scene.lookY = 1
      scene.legs = t > kickUp.lowerBound - 4 ? .crouch : .stand
    case kickUp:
      scene.turn = side
      scene.eyes = .wide
    default: scene.eyes = .happy
    }
  }
  return scene
}

/// Three ways to ride without a trick.
private func cruise(_ scene: inout Scene, _ k: Int, _ side: Int, _ way: Int) {
  switch way {
  case 0:
    // Low, against the wind.
    guard (36..<82).contains(k) else { return }
    scene.legs = .short
    scene.lean = side
    scene.eyes = .happy
  case 1:
    // Sways from side to side.
    scene.lean = [0, 1, 1, 0, -1, -1][(k - 30) / 5 % 6]
    scene.legs = (k - 30) / 15 % 2 == 0 ? .stand : .crouch
  default: break
  }
}

// MARK: - The board

/// `angle` 0: on its wheels, 90 and -90: upright. `cx`, `cy` are the middle of the deck.
func drawBoard(on canvas: inout Canvas, cx: Double, cy: Double, angle: Double = 0, width: Double = 1, spin: Int = 0) {
  let a = angle * .pi / 180
  func cell(_ along: Double, _ down: Double) -> (Int, Int) {
    let s = along * width
    // Rounds away the noise of cos(90°), so the cells are the same on both sides.
    func whole(_ v: Double) -> Int { Int((v + 0.001).rounded(.down)) }
    return (whole(cx + s * cos(a) - down * sin(a) + 0.5), whole(cy + s * sin(a) + down * cos(a) + 0.5))
  }
  func dot(_ along: Double, _ down: Double, _ ch: Character) {
    let (c, r) = cell(along, down)
    canvas.set(c, r, ch)
  }
  for s in stride(from: -5.5, through: 5.5, by: 0.5) { dot(s, 0, "P") }
  for end in [-6.5, 6.5] { dot(end, -1, "P") }
  for axle in [-4.0, 4.0] {
    for (i, at) in [(-0.5, 1.0), (0.5, 1.0), (0.5, 2.0), (-0.5, 2.0)].enumerated() {
      dot(axle + at.0, at.1, (i + spin) % 2 == 0 ? "Y" : "F")
    }
  }
}

private func heldX(_ side: Int) -> Double { side > 0 ? 18 : -1 }
private let heldY = Double(groundRow) - 7.5

func drawSkate(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  let side = scene.aim >= 0 ? 1 : -1
  let x = Double(left)
  let middle = x + 8.5
  let floor = Double(groundRow - deckHeight)
  let spin = scene.t / 3 % 2
  func held() { drawBoard(on: &canvas, cx: x + heldX(side), cy: heldY, angle: Double(-side * 90)) }
  switch skatePhase(scene.t) {
  case .mount(let t):
    if t < drop + 4 { return held() }
    let u = min(1, Double(t - drop - 4) / 6)
    let from = x + heldX(side)
    let angle = 90 * (1 - u)
    // A leaning board needs room under it.
    let lowest = Double(groundRow - 1) - 6.5 * sin(angle * .pi / 180) - 2 * cos(angle * .pi / 180)
    drawBoard(
      on: &canvas, cx: (from + (middle - from) * u).rounded(.down) + 0.5,
      cy: min(heldY + (floor - heldY) * u, lowest).rounded(.down), angle: Double(-side) * angle)
  case .ride(let ride):
    let k = ride % skateCycle
    let trick = skateTrick(scene.variant, cycle: ride / skateCycle)
    let deck = Double(groundRow - scene.lift)
    if trick == .fall && k >= crash {
      // Rolls on without the pet, and comes back.
      let away = k < getUp ? min(16, (k - crash) * 2) : max(0, 16 - (k - getUp) * 4)
      return drawBoard(on: &canvas, cx: middle + Double(side * away), cy: floor, spin: spin)
    }
    if trick == .manual && manualTime.contains(k) {
      // The front goes up and hides the foot that stands on it.
      let edge = min(k - manualTime.lowerBound, manualTime.upperBound - 1 - k)
      let angle = Double(min(14, edge * 4))
      let rise = tan(angle * .pi / 180) * 4
      for c in 0..<14 {
        let col = side > 0 ? left + 2 + c : left + 15 - c
        let row = Int((floor - rise * (Double(c) - 2) / 4).rounded())
        if row < groundRow { canvas.fill(col...col, row...max(row, groundRow - deckHeight - 1), ".") }
      }
      return drawBoard(on: &canvas, cx: middle, cy: floor - rise, angle: -Double(side) * angle, spin: spin)
    }
    let jump = skateJump(trick, k)
    if jump >= 3 && (trick == .flip || trick == .shuvit) {
      // Turns in the air a little below the feet.
      let turn = (k - jumpStart) / 2 % 4
      if trick == .shuvit {
        drawBoard(on: &canvas, cx: middle, cy: deck + 1, width: [1, 0.55, 0.15, 0.55][turn], spin: spin)
      } else if turn == 2 {
        drawBoard(on: &canvas, cx: middle, cy: deck + 3, angle: 180)
      } else if turn == 0 {
        drawBoard(on: &canvas, cx: middle, cy: deck + 1)
      } else {
        // Seen from its flat side.
        canvas.fill((left + 2)...(left + 15), Int(deck + 1)...Int(deck + 2), turn == 1 ? "P" : "H")
      }
      return
    }
    drawBoard(on: &canvas, cx: middle, cy: deck, spin: spin)
    if scene.legs == .push {
      // The leg reaches for the ground in front, and pushes it back.
      let k = k % 15
      let hip = side > 0 ? left + 3 : left + 14
      let foot = k < 10 ? hip - side * (k * 9 / 10) : hip - side * (15 - k) * 8 / 5
      let height = k < 10 ? groundRow - 1 : groundRow - 4
      canvas.line(hip, top + 9, foot, height, "O")
      canvas.set(foot + side, height, "O")
    }
  case .dismount(let t):
    if t < kickUp.lowerBound {
      let ahead = max(0, min(boardAhead, (t - hopOff.lowerBound) * 2))
      let deck = t < hopOff.lowerBound ? Double(groundRow - scene.lift) : floor
      return drawBoard(on: &canvas, cx: middle + Double(side * ahead), cy: deck, spin: ahead < boardAhead ? spin : 0)
    }
    if t >= kickUp.upperBound { return held() }
    // The foot hits the tail: the board stands up and flies into the hand.
    let u = Double(t - kickUp.lowerBound + 1) / Double(kickUp.count)
    let from = middle + Double(side * boardAhead)
    let to = x + heldX(side)
    drawBoard(
      on: &canvas, cx: (from + (to - from) * u).rounded(), cy: floor + (heldY - floor) * u - arc(u) * 2,
      angle: Double(-side) * 90 * u)
  }
}

private struct BoardPicture {
  var art: [String]
  /// From the left of the pet, and from the ground.
  var col: Int
  var row: Int

  init(_ draw: (inout Canvas) -> Void) {
    var canvas = Canvas()
    draw(&canvas)
    let rows = canvas.cells.indices.filter { canvas.cells[$0].contains { $0 != "." } }
    let cols = (0..<canvasCols).filter { c in rows.contains { canvas.cells[$0][c] != "." } }
    art = rows.map { String(canvas.cells[$0][cols[0]...cols.last!]) }
    col = cols[0] - mascotLeft
    row = rows[0] - groundRow
  }
}

private let uprightBoards = [1, -1].map { side in
  BoardPicture {
    drawBoard(on: &$0, cx: Double(mascotLeft) + heldX(side), cy: heldY, angle: Double(-side * 90))
  }
}
private let flatBoard = BoardPicture {
  drawBoard(on: &$0, cx: Double(mascotLeft) + 8.5, cy: Double(groundRow - deckHeight))
}

/// The board on its way behind the back: from the hand, or from under the feet in the middle of a ride.
func carriedBoard(_ scene: Scene, left: Int) -> CarriedItem {
  let side = scene.aim >= 0 ? 1 : -1
  let inHand: Bool
  switch skatePhase(scene.t) {
  case .mount(let t): inHand = t < drop + 4
  case .ride: inHand = false
  case .dismount(let t): inHand = t >= kickUp.upperBound
  }
  let board = inHand ? uprightBoards[side > 0 ? 0 : 1] : flatBoard
  return CarriedItem(art: board.art, col: left + board.col, row: groundRow + board.row, side: side)
}

extension Pet {
  func emitSkate(_ t: Int) {
    let left = CGFloat(mascotLeft)
    let top = CGFloat(groundRow - 12)
    func spray(_ art: [String], _ c: CGFloat, _ r: CGFloat, _ dx: ClosedRange<CGFloat>, _ dy: CGFloat, _ life: Int) {
      particles.append(
        Particle(art: art, x: left + c, y: top + r, vx: CGFloat.random(in: dx), vy: dy, life: life))
    }
    guard case .ride(let ride) = skatePhase(t) else { return }
    let k = ride % skateCycle
    let trick = skateTrick(seed, cycle: ride / skateCycle)
    let jump = skateJump(trick, k)
    if jump == 0 && t % 8 == 0 && skatePace(seed, t) > 0 {
      spray(dustArt, dir > 0 ? 1 : 16, 11, -0.2...0.2, -0.15, 10)
    }
    if (trick == .flip || trick == .shuvit) && jump >= 6 && t % 3 == 0 {
      spray(sparkleArt, CGFloat.random(in: 2...14), 2, -0.1...0.1, -0.1, 10)
    }
    if trick == .fall && k == crash {
      for _ in 0..<3 { spray(starArt, CGFloat.random(in: 4...14), -2, -0.3...0.3, -0.15, 22) }
      for _ in 0..<4 { spray(dustArt, CGFloat.random(in: 2...16), 11, -0.5...0.5, -0.2, 12) }
    }
  }
}
