import Cocoa

// A toy that the user throws with the cursor. The pet runs after it, catches it or hits it back,
// and brings it to the cursor.

enum ToyKind: String, CaseIterable {
  case ball = "Ball"
  case yarn = "Ball of yarn"
  case plane = "Paper plane"

  var gravity: CGFloat { self == .plane ? 0.3 : 0.6 }
  /// How much speed is left after hitting the ground.
  var bounce: CGFloat { self == .ball ? 0.72 : self == .yarn ? 0.35 : 0 }
  /// How much speed is left after each step on the ground.
  var roll: CGFloat { self == .ball ? 0.98 : self == .yarn ? 0.95 : 0.8 }
  /// How often, in percent, the pet hits it back instead of catching it.
  var hitChance: Int { self == .ball ? 50 : self == .yarn ? 35 : 0 }

  var art: [String] {
    switch self {
    case .ball:
      return [
        "..RRCC..", ".RRRCCC.", "RRRRCCCC", "RRRRCCCC", "CCCCRRRR", "CCCCRRRR", ".CCCRRR.", "..CCRR..",
      ]
    case .yarn:
      return [
        "..NNNN..", ".NHNNHN.", "NNHNHNNN", "HNNHNNNH", "NHHNNHHN", "NNNNHNNN", ".NHHNNN.", "..NNNN..",
      ]
    case .plane:
      return [
        "GG..........", "GXXGG.......", ".GXXXXGG....", "..GLLLXXXGGG", "...GXXXGG...", "...GXG......",
        "...G........",
      ]
    }
  }
}

final class Toy {
  static let maxSpeed: CGFloat = 32
  /// Nobody has touched it for so long that it goes away.
  static let forgottenTicks = 30 * 120

  let kind: ToyKind
  let window: NSWindow
  private let view: ToyView
  /// The middle of the bottom edge.
  var x: CGFloat
  var y: CGFloat
  var vx: CGFloat = 0
  var vy: CGFloat = 0
  var isHeld = false
  var isCarried = false
  private(set) var idleTicks = 0
  private var spin: CGFloat = 0
  private var isFlipped = false
  private var previous = NSPoint.zero
  private var grabOffset = NSPoint.zero
  private var hand: NSPoint?
  private var shown: NSPoint
  var onGrab: () -> Void = {}
  var onRelease: () -> Void = {}

  var size: NSSize {
    NSSize(width: CGFloat(kind.art[0].count) * pixel, height: CGFloat(kind.art.count) * pixel)
  }
  var isMoving: Bool { hypot(x - shown.x, y - shown.y) > 0.1 }

  init(_ kind: ToyKind, at point: NSPoint) {
    self.kind = kind
    x = point.x
    y = point.y
    shown = point
    view = ToyView(art: kind.art)
    window = NSWindow(
      contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = false
    window.level = .floating
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
    window.contentView = view
    view.toy = self
    present(1)
  }

  func grab(at point: NSPoint) {
    isHeld = true
    isCarried = false
    vx = 0
    vy = 0
    grabOffset = NSPoint(x: point.x - x, y: point.y - y)
    previous = NSPoint(x: x, y: y)
    hand = nil
    onGrab()
  }

  func drag(to point: NSPoint) {
    hand = NSPoint(x: point.x - grabOffset.x, y: point.y - grabOffset.y)
  }

  func release() {
    guard isHeld else { return }
    isHeld = false
    vx = max(-Toy.maxSpeed, min(Toy.maxSpeed, vx))
    vy = max(-Toy.maxSpeed, min(Toy.maxSpeed, vy))
    onRelease()
  }

  func step(in area: NSRect) {
    shown = NSPoint(x: x, y: y)
    idleTicks += 1
    if isHeld {
      idleTicks = 0
      if let hand {
        x = hand.x
        y = hand.y
      }
      vx = vx * 0.5 + (x - previous.x) * 0.5
      vy = vy * 0.5 + (y - previous.y) * 0.5
      previous = NSPoint(x: x, y: y)
      return
    }
    guard !isCarried else {
      idleTicks = 0
      return
    }
    let isOnGround = y <= area.minY + 0.5 && vy <= 0
    if isOnGround {
      y = area.minY
      vy = 0
      vx *= kind.roll
      if abs(vx) < 0.15 { vx = 0 }
    } else {
      vy -= kind.gravity
      if kind == .plane {
        // Speed carries the plane, so it glides down instead of falling.
        vy = max(vy, abs(vx) > 3 ? -2.2 : -3.5)
        vx *= 0.993
      }
    }
    x += vx
    y += vy
    spin += vx / size.width
    let half = size.width / 2
    if x < area.minX + half {
      x = area.minX + half
      vx = abs(vx) * 0.7
    } else if x > area.maxX - half {
      x = area.maxX - half
      vx = -abs(vx) * 0.7
    }
    if y + size.height > area.maxY {
      y = area.maxY - size.height
      vy = min(0, -vy * 0.5)
    }
    if y <= area.minY && vy < 0 {
      y = area.minY
      vy = -vy * kind.bounce
      if vy < 2 { vy = 0 }
    }
  }

  func present(_ part: CGFloat) {
    let point = NSPoint(x: shown.x + (x - shown.x) * part, y: shown.y + (y - shown.y) * part)
    if kind == .plane {
      if abs(vx) > 0.5 { isFlipped = vx < 0 }
      view.turn = isFlipped ? 1 : 0
    } else {
      view.turn = ((Int(spin.rounded(.down)) % 4) + 4) % 4
    }
    let frame = NSRect(origin: NSPoint(x: point.x - size.width / 2, y: point.y), size: size)
    if window.frame != frame { window.setFrame(frame, display: false) }
  }

  /// The art after some quarter turns, or the mirrored plane.
  static func turned(_ art: [String], _ turn: Int) -> [String] {
    guard art.count == art[0].count else { return turn == 0 ? art : art.map { String($0.reversed()) } }
    return (0..<turn).reduce(art) { grid, _ in
      let cells = grid.map(Array.init)
      return cells.indices.map { row in
        String(cells.indices.map { cells[cells.count - 1 - $0][row] })
      }
    }
  }
}

final class ToyView: NSView {
  private let art: [String]
  weak var toy: Toy?
  var turn = 0 { didSet { if turn != oldValue { needsDisplay = true } } }

  init(art: [String]) {
    self.art = art
    super.init(frame: .zero)
  }

  required init?(coder: NSCoder) { fatalError("not used") }

  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }

  override func draw(_ dirtyRect: NSRect) {
    for (row, line) in Toy.turned(art, turn).enumerated() {
      for (col, ch) in line.enumerated() {
        guard let color = palette[ch] else { continue }
        color.setFill()
        NSRect(x: CGFloat(col) * pixel, y: CGFloat(row) * pixel, width: pixel, height: pixel).fill()
      }
    }
  }

  override func mouseDown(with event: NSEvent) { toy?.grab(at: NSEvent.mouseLocation) }
  override func mouseDragged(with event: NSEvent) { toy?.drag(to: NSEvent.mouseLocation) }
  override func mouseUp(with event: NSEvent) { toy?.release() }
}

// MARK: - The game

struct Game {
  static let giveUpTicks = 30 * 20
  static let maxHits = 3

  var isCarrying = false
  var ticks = 0
  var hits = 0
  /// The pet does not touch the toy right after a throw or a hit.
  var wait = 8
}

extension Pet {
  static let throwSpeed: CGFloat = 4

  func bring(_ kind: ToyKind) {
    putToyAway()
    wake()
    let area = area
    let side: CGFloat = x + width / 2 < area.midX ? 1 : -1
    let new = Toy(kind, at: NSPoint(x: x + width / 2 + side * width, y: y + height))
    new.vx = side * 1.5
    new.vy = 5
    new.onGrab = { [weak self] in
      guard let self else { return }
      self.game = nil
      self.wake()
      if self.mood == nil { self.stopActivity() }
    }
    new.onRelease = { [weak self] in self?.chase() }
    toy = new
    if window.isVisible { new.window.orderFrontRegardless() }
  }

  func putToyAway() {
    toy?.window.orderOut(nil)
    toy = nil
    game = nil
  }

  /// Runs after a toy that was really thrown. One that was only put down stays where it is.
  func chase() {
    guard let toy, hypot(toy.vx, toy.vy) > Pet.throwSpeed, mood == nil, !dragging,
      energy != .empty, roaming.hide?.isCalling != true, moment != .planReady
    else { return }
    wake()
    stopActivity()
    danceTicks = 0
    waveTicks = 0
    loveTicks = 0
    runTarget = nil
    if roaming.hide != nil { comeOut() }
    game = Game()
  }

  private func toyArea(_ toy: Toy) -> NSRect {
    let middle = NSPoint(x: toy.x, y: toy.y + toy.size.height / 2)
    return NSScreen.screens.first { $0.frame.contains(middle) }?.visibleFrame ?? area
  }

  /// Before the pet moves: the toy flies, and the pet may reach it.
  func stepToy() {
    guard let toy else { return }
    toy.step(in: toyArea(toy))
    if toy.idleTicks > Toy.forgottenTicks { return putToyAway() }
    guard var current = game else { return }
    let isInterrupted =
      mood != nil || dragging || activity != nil || moment != nil || napping
      || danceTicks > 0 || waveTicks > 0 || roaming.leap != nil || roaming.hide?.isCalling == true
    current.ticks += 1
    if isInterrupted || current.ticks > Game.giveUpTicks { return dropToy() }
    current.wait = max(0, current.wait - 1)
    let center = x + width / 2
    let isInReach =
      abs(toy.x - center) < width / 2 + toy.size.width / 2 && toy.y < y + height + pixel * 2
      && toy.y + toy.size.height > y
    if !current.isCarrying && current.wait == 0 && isInReach && roaming.hide == nil {
      if current.hits < Game.maxHits && Int.random(in: 0..<100) < toy.kind.hitChance {
        hit(toy)
        current.hits += 1
        current.wait = 20
      } else {
        current.isCarrying = true
        current.ticks = 0
        toy.isCarried = true
        toy.vx = 0
        toy.vy = 0
        emit(starArt, 17, 9, 0, -0.2, 18)
      }
    }
    game = current
  }

  private func hit(_ toy: Toy) {
    let distance = cursor.x - toy.x
    toy.vx = max(-10, min(10, distance / 35))
    if abs(toy.vx) < 2 { toy.vx = distance < 0 ? -2 : 2 }
    toy.vy = CGFloat.random(in: 11...15)
    toy.y = max(toy.y, y + height * 0.6)
    for side: CGFloat in [-1, 1] { emit(starArt, 17 + side * 5, 10, side * 0.3, -0.25, 14) }
  }

  /// Stops playing. A toy in the arms falls to the ground.
  private func dropToy() {
    game = nil
    guard let toy, toy.isCarried else { return }
    toy.isCarried = false
    toy.vx = dir * 2
    toy.vy = 3
  }

  /// After the pet has moved: a caught toy lies on its head, between the arms.
  func carryToy() {
    guard let toy, toy.isCarried else { return }
    toy.x = x + width / 2
    toy.y = y + 12 * pixel
  }

  /// The pet's part of the game on the ground. nil: it has nothing to do with the toy now.
  func gameScene() -> Scene? {
    guard let toy, mood == nil else { return nil }
    guard let current = game else {
      guard toy.isHeld, activity == nil, moment == nil else { return nil }
      stride = 0
      let dx = toy.x - (x + width / 2)
      // Cannot wait for the throw.
      return Scene(
        legs: roaming.perch != nil ? .dangleA : (ticks / 5) % 2 == 0 ? .stepA : .stepB,
        lookX: dx > 20 ? 1 : dx < -20 ? -1 : 0, lookY: toy.y > y + height ? -1 : 0)
    }
    if roaming.perch != nil && !current.isCarrying {
      climbDown()
      return Scene()
    }
    let bounds = walkBounds
    let center = x + width / 2
    var target = toy.x + toy.vx * 6
    if current.isCarrying { target = cursor.x + (center < cursor.x ? -1 : 1) * width }
    let goal = max(bounds.minX, min(bounds.maxX - width, target - width / 2))
    let distance = goal - x
    if current.isCarrying && (abs(distance) < 4 || current.ticks > 240) {
      handOver(toy)
      return Scene(eyes: .happy)
    }
    if !current.isCarrying && abs(toy.x - center) < width && toy.vy < 0 {
      let height = toy.y - (y + self.height)
      if height > 20 && height < 70 {
        vy = 8
        return Scene(leftArm: .up, rightArm: .up, legs: .short, eyes: .happy)
      }
    }
    guard abs(distance) >= 4 else {
      stride = 0
      return Scene(leftArm: .up, rightArm: .up, lookY: -1)
    }
    dir = distance > 0 ? 1 : -1
    let top: CGFloat = current.isCarrying ? 5 : 11
    stride += (dir * min(top, max(1.5, abs(distance) * 0.25)) - stride) * 0.3
    x += abs(stride) > abs(distance) && stride * distance > 0 ? distance : stride
    if ticks % 5 == 0 && !current.isCarrying { emit(dustArt, dir > 0 ? 8 : 26, 26, -dir * 0.3, -0.1, 10) }
    return Scene(
      leftArm: .up, rightArm: .up, legs: .stepA, eyes: current.isCarrying ? .happy : .open,
      t: ticks * 2, turn: dir > 0 ? 2 : -2)
  }

  private func handOver(_ toy: Toy) {
    let side: CGFloat = cursor.x > x + width / 2 ? 1 : -1
    toy.isCarried = false
    toy.vx = side * 2.5
    toy.vy = 3
    game = nil
    stride = 0
    loveTicks = 45
  }
}
