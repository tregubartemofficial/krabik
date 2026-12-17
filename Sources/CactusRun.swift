import Cocoa

// The hidden game: stroke the pet, and double-click while the hearts still fly. The pet runs on
// the spot, cacti come towards it, and a press anywhere on the track is a jump.
// The rules count in cells and steps, so the game is the same for every size of the pet.

struct Obstacle: Equatable {
  enum Kind: CaseIterable { case small, tall, pair, lowBird, highBird }

  let kind: Kind
  /// The near edge, in cells from the back edge of the pet.
  var x: CGFloat

  var isBird: Bool { kind == .lowBird || kind == .highBird }
  var width: Int { art(flap: false)[0].count }
  /// Cells between the ground and the lowest part.
  var bottom: Int {
    switch kind {
    case .lowBird: return 3
    // Passes over a running pet, and hits one that jumps.
    case .highBird: return 19
    default: return 0
    }
  }

  func art(flap: Bool) -> [String] {
    switch kind {
    case .small: return ["..V..", "..V.V", "V.VVV", "VVV..", "..V..", "..V..", "..V.."]
    case .tall:
      return [
        "..VV..", "..VV..", "..VV.V", "V.VV.V", "V.VVVV", "VVVV..", "..VV..", "..VV..", "..VV..",
        "..VV..",
      ]
    case .pair:
      return [
        "..V......", "..V.V..V.", "V.VVV..V.", "VVV..V.V.", "..V..VVVV", "..V....V.", "..V....V.",
      ]
    case .lowBird, .highBird:
      return flap
        ? ["...AA...", "...AAA..", "YAAAAAAA", "..AAA..."]
        : ["..A.....", "YAAAAAAA", "...AAA..", "...AA..."]
    }
  }
}

/// The rules without windows and pictures.
struct CactusRun {
  enum Phase: Equatable { case running, over }

  static let startSpeed: CGFloat = 2.2
  static let maxSpeed: CGFloat = 4.4
  static let speedUp: CGFloat = 0.0012
  static let gravity: CGFloat = 0.28
  static let jumpSpeed: CGFloat = 3.1
  /// From the ground to the ground.
  static let airTicks: CGFloat = 22
  /// The first cactus enters the track after this many steps.
  static let calmTicks = 45
  /// A press this long before the landing still counts.
  static let earlyPress = 5
  static let birdScore = 100
  /// How long a press starts the game again.
  static let overTicks = 90
  /// Arms and the edges of the pictures may touch: only the body counts.
  static let body: ClosedRange<CGFloat> = 5...13
  static let bodyTop: CGFloat = 14
  static let margin: CGFloat = 1

  /// How far the track goes, in cells.
  let length: CGFloat
  private(set) var phase = Phase.running
  private(set) var ticks = 0
  private(set) var overFor = 0
  private(set) var distance: CGFloat = 0
  private(set) var speed = CactusRun.startSpeed
  private(set) var height: CGFloat = 0
  private(set) var rise: CGFloat = 0
  private(set) var jumps = 0
  private(set) var justLanded = false
  var obstacles: [Obstacle] = []
  private var gap: CGFloat = 0
  private var pressedFor = 0

  init(length: CGFloat) { self.length = length }

  var score: Int { Int(distance / 10) }
  var isInAir: Bool { height > 0 || rise > 0 }
  var isFinished: Bool { phase == .over && overFor >= CactusRun.overTicks }

  mutating func press() {
    guard phase == .running else { return }
    pressedFor = CactusRun.earlyPress
    jumpIfAsked()
  }

  private mutating func jumpIfAsked() {
    guard pressedFor > 0, !isInAir else { return }
    pressedFor = 0
    rise = CactusRun.jumpSpeed
    jumps += 1
  }

  mutating func step<R: RandomNumberGenerator>(using random: inout R) {
    fly()
    guard phase == .running else {
      overFor += 1
      return
    }
    jumpIfAsked()
    pressedFor = max(0, pressedFor - 1)
    ticks += 1
    distance += speed
    for i in obstacles.indices { obstacles[i].x -= speed }
    obstacles.removeAll { $0.x + CGFloat($0.width) < -20 }
    speed = min(CactusRun.maxSpeed, speed + CactusRun.speedUp)
    spawn(using: &random)
    if obstacles.contains(where: isHit) { phase = .over }
  }

  private mutating func fly() {
    justLanded = false
    guard isInAir else { return }
    // The mean of the old and the new speed, so the height does not depend on the step.
    height += rise - CactusRun.gravity / 2
    rise -= CactusRun.gravity
    if height <= 0 {
      height = 0
      rise = 0
      justLanded = true
    }
  }

  /// Between two obstacles there is always time to land, look and jump again.
  static func shortestGap(at speed: CGFloat) -> CGFloat { speed * (airTicks + 14) }

  private mutating func spawn<R: RandomNumberGenerator>(using random: inout R) {
    guard ticks >= CactusRun.calmTicks else { return }
    if let last = obstacles.last, last.x + CGFloat(last.width) + gap > length { return }
    let kinds: [Obstacle.Kind] = score < CactusRun.birdScore ? [.small, .tall, .pair] : Obstacle.Kind.allCases
    obstacles.append(Obstacle(kind: kinds.randomElement(using: &random)!, x: length))
    gap = CactusRun.shortestGap(at: speed) + speed * .random(in: 0...30, using: &random)
  }

  func isHit(_ obstacle: Obstacle) -> Bool {
    let margin = CactusRun.margin
    let left = obstacle.x + margin
    let right = obstacle.x + CGFloat(obstacle.width) - margin
    let bottom = CGFloat(obstacle.bottom) + margin
    let top = CGFloat(obstacle.bottom + obstacle.art(flap: false).count) - margin
    return left < CactusRun.body.upperBound && right > CactusRun.body.lowerBound
      && height < top && height + CactusRun.bodyTop > bottom
  }
}

// MARK: - The track

final class TrackView: NSView {
  var onPress: (() -> Void)?
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func mouseDown(with event: NSEvent) { onPress?() }

  var draw: (() -> Void)?
  override func draw(_ dirtyRect: NSRect) { draw?() }
}

/// The strip that the cacti run on. It takes every press on it, so it is there only while
/// the game goes on.
final class CactusTrack {
  static let length: CGFloat = 160
  /// Cells behind the pet.
  static let back = 6
  static let rows = 42

  let window: NSWindow
  let side: Int
  let view = TrackView()
  private let cell = pixel
  private let columns: Int
  private let isNight: Bool
  private var run: CactusRun
  private var shift: CGFloat = 0
  private var record = 0

  init(x: CGFloat, ground: CGFloat, side: Int, run: CactusRun, isNight: Bool) {
    self.side = side
    self.run = run
    self.isNight = isNight
    columns = Int(run.length) + CactusTrack.back
    let size = NSSize(width: CGFloat(columns) * cell, height: CGFloat(CactusTrack.rows) * cell)
    let left =
      side > 0
      ? x - CGFloat(CactusTrack.back) * cell
      : x + CGFloat(mascotCols + CactusTrack.back) * cell - size.width
    window = NSWindow(
      contentRect: NSRect(origin: NSPoint(x: left, y: ground), size: size),
      styleMask: .borderless, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = false
    // A click raises a window inside its level, so the track has its own one under the pet.
    window.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue - 1)
    window.collectionBehavior = NSWindow.onEveryDesktop
    window.contentView = view
    view.draw = { [weak self] in self?.paintTrack() }
  }

  func show(_ run: CactusRun, record: Int, part: CGFloat) {
    self.run = run
    self.record = record
    // Before the end of the step everything is a little further away.
    shift = run.phase == .running ? run.speed * (1 - part) : 0
    view.needsDisplay = true
  }

  /// `column` counts from the back edge of the pet, forward. `row` counts up from the ground.
  private func fill(_ column: Int, _ row: Int, _ width: Int = 1, _ height: Int = 1) {
    let first = column + CactusTrack.back
    let from = max(0, first)
    let to = min(columns, first + width)
    guard from < to else { return }
    let col = side > 0 ? from : columns - to
    NSRect(
      x: CGFloat(col) * cell, y: CGFloat(row) * cell, width: CGFloat(to - from) * cell,
      height: CGFloat(height) * cell
    ).fill()
  }

  private func stamp(_ art: [String], _ column: Int, _ row: Int) {
    for (r, line) in art.enumerated() {
      for (c, ch) in line.enumerated() {
        guard let color = palette[ch] else { continue }
        color.setFill()
        fill(column + c, row + art.count - 1 - r)
      }
    }
  }

  private func paintTrack() {
    let end = columns - CactusTrack.back
    let back = -CactusTrack.back
    let sky =
      isNight
      ? NSColor(srgbRed: 0.1, green: 0.11, blue: 0.22, alpha: 0.92)
      : NSColor(srgbRed: 0.9, green: 0.95, blue: 1, alpha: 0.92)
    sky.setFill()
    // Pixel corners, like the bubble.
    fill(back + 2, 0, columns - 4, CactusTrack.rows)
    for column in [back, back + 1, end - 2, end - 1] {
      let inset = column == back || column == end - 1 ? 2 : 1
      fill(column, inset, 1, CactusTrack.rows - inset * 2)
    }

    // Far things move slower than the ground.
    let moved = run.distance - shift
    let cloud: Character = isNight ? "D" : "I"
    for i in 0..<3 {
      let span = end + 40
      let offset = (CGFloat(i * 67 + 30) - moved * 0.15).truncatingRemainder(dividingBy: CGFloat(span))
      let column = Int(offset < 0 ? offset + CGFloat(span) : offset) - 20
      stamp(["...XXX....".map { $0 == "X" ? String(cloud) : "." }.joined(),
             String(repeating: String(cloud), count: 10)], column, 24 + i * 4)
    }
    if isNight {
      palette["C"]!.setFill()
      for i in 0..<14 { fill((i * 47 + 11) % end, 18 + (i * 29) % 22) }
    }
    palette[isNight ? "L" : "W"]!.setFill()
    fill(back + 2, 0, columns - 4)
    let pebbles = Int(moved.rounded())
    for column in back + 3..<end - 4 where (column + pebbles) % 23 == 0 || (column + pebbles) % 37 == 0 {
      fill(column, 1, 2)
    }

    for obstacle in run.obstacles {
      stamp(
        obstacle.art(flap: (run.ticks / 6) % 2 == 0), Int((obstacle.x + shift).rounded()),
        obstacle.bottom)
    }
    paintScore()
  }

  private static let digits = [
    "XXXX.XX.XX.XXXX", ".X.XX..X..X.XXX", "XXX..XXXXX..XXX", "XXX..XXXX..XXXX", "X.XX.XXXX..X..X",
    "XXXX..XXX..XXXX", "XXXX..XXXX.XXXX", "XXX..X..X..X..X", "XXXX.XXXXX.XXXX", "XXXX.XXXX..XXXX",
  ].map(Array.init)

  /// Never mirrored, and always in the corner that the pet does not stand in.
  private func paintScore() {
    let ink = palette[isNight ? "C" : "E"]!
    let width = { (number: Int) in String(number).count * 4 - 1 }
    var column = side > 0 ? columns - 5 - width(run.score) : 5 + (record > 0 ? width(record) + 6 : 0)
    ink.setFill()
    paint(run.score, at: column)
    guard record > 0 else { return }
    column -= width(record) + 6
    ink.withAlphaComponent(0.45).setFill()
    paint(record, at: column)
  }

  private func paint(_ number: Int, at column: Int) {
    for (i, digit) in String(number).enumerated() {
      let cells = CactusTrack.digits[digit.wholeNumberValue ?? 0]
      for (j, ch) in cells.enumerated() where ch == "X" {
        NSRect(
          x: CGFloat(column + i * 4 + j % 3) * cell,
          y: CGFloat(CactusTrack.rows - 5 - j / 3) * cell, width: cell, height: cell
        ).fill()
      }
    }
  }
}

// MARK: - The pet in the game

/// One visit to the game, from the double click until the track goes away.
struct CactusGame {
  /// nil while the pet still falls to the ground.
  var run: CactusRun?
  var track: CactusTrack?
  var side = 1
  var isRecord = false
  var pressed = NSPoint.zero
}

struct RunResult: Equatable {
  let score: Int
  let record: Int
  let isNew: Bool

  var text: String {
    isNew ? "New record: \(score)!" : "Score \(score), record \(record)."
  }
}

extension Pet {
  /// A hand that moves this far on the pet takes it out of the game. Quick presses shake less.
  static let runDragDistance: CGFloat = 40

  func startCactusRun() {
    endCactusRun()
    detach()
    guard mood == nil, energy != .empty, isSettled else { return }
    putToyAway()
    halt()
    loveTicks = 0
    dizzyTicks = 0
    squashTicks = 0
    windup = 0
    clicks = []
    pendingMoment = nil
    gear = .none
    vy = min(vy, 0)
    cactus = CactusGame()
  }

  /// Every press during the game: on the track, or on the pet itself.
  func pressCactusRun() {
    guard let run = cactus?.run else { return }
    if run.phase == .running {
      cactus?.run?.press()
    } else {
      onRunStart?()
      dizzyTicks = 0
      cactus?.isRecord = false
      cactus?.run = CactusRun(length: run.length)
    }
  }

  func endCactusRun() {
    guard let game = cactus else { return }
    if let run = game.run, run.phase == .running { saveRecord(run) }
    game.track?.window.orderOut(nil)
    cactus = nil
    if let run = game.run, run.isInAir { vy = min(0, run.rise * pixel) }
  }

  /// Returns whether it is a new one. A run without a jump was not a game.
  @discardableResult
  private func saveRecord(_ run: CactusRun) -> Bool {
    guard run.jumps > 0, run.score > Settings.runRecord else { return false }
    Settings.runRecord = run.score
    return true
  }

  private var isRunInterrupted: Bool {
    if dragging || activity != nil || moment != nil || napping || danceTicks > 0 || waveTicks > 0
      || toy != nil || runTarget != nil || roaming.leap != nil || roaming.hide != nil
    { return true }
    // After the end the bubble with the score is open, and it has a mood.
    return cactus?.run?.phase != .over && (mood != nil || !isSettled)
  }

  func stepCactusRun() {
    guard cactus != nil else { return }
    if isRunInterrupted { return endCactusRun() }
    // Claude Code finished somewhere: the pet would jump by itself.
    windup = 0
    let ground = area.minY
    guard var run = cactus?.run else { return fallToTrack(ground) }
    let wasRunning = run.phase == .running
    var random = SystemRandomNumberGenerator()
    run.step(using: &random)
    cactus?.run = run
    y = ground + run.height * pixel
    let side = CGFloat(cactus?.side ?? 1)
    if run.phase == .running {
      if run.justLanded {
        for way: CGFloat in [-1, 1] { emit(dustArt, 17.5 + way * 6, 26, way * 0.4, -0.15, 10) }
      } else if !run.isInAir && run.ticks % 6 == 0 {
        emit(dustArt, side > 0 ? 10 : 25, 26, -side * 0.5, -0.1, 10)
      }
    } else if wasRunning {
      let isNew = saveRecord(run)
      cactus?.isRecord = isNew
      dizzyTicks = CactusRun.overTicks / 2
      if run.jumps > 0 {
        onRunOver?(RunResult(score: run.score, record: Settings.runRecord, isNew: isNew))
      }
    }
    if run.isFinished { endCactusRun() }
  }

  private func fallToTrack(_ ground: CGFloat) {
    vy -= Pet.gravity
    y = max(ground, y + vy)
    keepInside(area)
    guard y <= ground else { return }
    vy = 0
    vx = 0
    thud()
    squashTicks = 0
    // Towards the side with more room. Near the edge of a small screen the track gets shorter.
    let side = x + width / 2 < area.midX ? 1 : -1
    let room = side > 0 ? area.maxX - x : x + width - area.minX
    let run = CactusRun(length: min(CactusTrack.length, (room / pixel).rounded(.down)))
    let track = CactusTrack(
      x: x, ground: ground, side: side, run: run, isNight: World.shared.isNight)
    track.view.onPress = { [weak self] in self?.pressCactusRun() }
    track.show(run, record: Settings.runRecord, part: 1)
    if window.isVisible { track.window.orderFrontRegardless() }
    cactus?.side = side
    cactus?.run = run
    cactus?.track = track
    dir = CGFloat(side)
  }

  func cactusScene() -> Scene {
    let side = cactus?.side ?? 1
    guard let run = cactus?.run else {
      return Scene(leftArm: .up, rightArm: .up, eyes: .happy, lookY: 1)
    }
    guard run.phase == .running else {
      guard cactus?.isRecord == true, dizzyTicks == 0 else { return Scene() }
      let beat = (ticks / 8) % 2 == 0
      if ticks % 16 == 0 { emit(noteArt, beat ? 5 : 27, 12, 0, -0.25, 28) }
      return Scene(
        leftArm: beat ? .up : .side, rightArm: beat ? .side : .up, legs: beat ? .stepA : .stepB,
        eyes: .happy, shift: beat ? -1 : 1)
    }
    if run.isInAir {
      return Scene(leftArm: .half, rightArm: .half, eyes: .happy, turn: side * 2)
    }
    return Scene(legs: .stepA, lookX: side, t: ticks * 2, turn: side * 2)
  }
}
