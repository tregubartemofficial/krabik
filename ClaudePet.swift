import Cocoa

// MARK: - Pixel art

enum Arm { case side, half, up, hidden }
enum Legs {
  case stand, stepA, stepB, crouch, short, shortTap, tucked, kick

  /// How many cells the body sits lower than when standing.
  var sink: Int {
    switch self {
    case .crouch: return 1
    case .short, .shortTap: return 2
    case .tucked: return 3
    default: return 0
    }
  }
}
enum Eyes {
  case open, blink, happy, closed, dizzy, wide, squeeze, sad, angry, hearts, shades
}
enum Gear { case none, jet, chute }

let canvasCols = 52
let canvasRows = 35
let mascotCols = 18
let mascotRows = 15
let mascotLeft = 17
let groundRow = 27
var pixel = CGFloat(Settings.size)

let palette: [Character: NSColor] = [
  "O": NSColor(srgbRed: 0.851, green: 0.467, blue: 0.341, alpha: 1),
  "E": NSColor(srgbRed: 0.08, green: 0.08, blue: 0.08, alpha: 1),
  "G": NSColor(srgbRed: 0.5, green: 0.5, blue: 0.52, alpha: 1),
  "D": NSColor(srgbRed: 0.36, green: 0.36, blue: 0.38, alpha: 1),
  "Y": NSColor(srgbRed: 1.0, green: 0.72, blue: 0.15, alpha: 1),
  "F": NSColor(srgbRed: 0.95, green: 0.45, blue: 0.15, alpha: 1),
  "R": NSColor(srgbRed: 0.8, green: 0.33, blue: 0.24, alpha: 1),
  "C": NSColor(srgbRed: 0.96, green: 0.93, blue: 0.84, alpha: 1),
  "L": NSColor(srgbRed: 0.6, green: 0.6, blue: 0.62, alpha: 1),
  "H": NSColor(srgbRed: 0.93, green: 0.27, blue: 0.42, alpha: 1),
  "Z": NSColor(srgbRed: 0.45, green: 0.62, blue: 0.92, alpha: 1),
  "N": NSColor(srgbRed: 0.62, green: 0.45, blue: 0.9, alpha: 1),
  "S": NSColor(srgbRed: 0.75, green: 0.4, blue: 0.3, alpha: 1),
  "P": NSColor(srgbRed: 0.45, green: 0.16, blue: 0.32, alpha: 1),
  "M": NSColor(srgbRed: 0.7, green: 0.68, blue: 0.64, alpha: 1),
  "V": NSColor(srgbRed: 0.35, green: 0.75, blue: 0.4, alpha: 1),
  "W": NSColor(srgbRed: 0.6, green: 0.38, blue: 0.2, alpha: 1),
  "X": NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1),
  "B": NSColor(srgbRed: 0.2, green: 0.3, blue: 0.62, alpha: 1),
  "Q": NSColor(srgbRed: 0.62, green: 0.86, blue: 0.4, alpha: 1),
  "J": NSColor(srgbRed: 0.92, green: 0.8, blue: 0.55, alpha: 1),
  "K": NSColor(srgbRed: 0.1, green: 0.1, blue: 0.2, alpha: 1),
]

let heartArt = [".H.H.", "HHHHH", ".HHH.", "..H.."]
let sleepArt = ["ZZZZ", "..Z.", ".Z..", "ZZZZ"]
let noteArt = [".NNN", ".N.N", "NN.N", "NN.."]
let starArt = [".Y.", "YYY", ".Y."]
let smokeArt = ["GG", "GG"]
let dustArt = ["L"]

struct Particle {
  let art: [String]
  var x: CGFloat
  var y: CGFloat
  var vx: CGFloat
  var vy: CGFloat
  var life: Int
}

struct Scene {
  var leftArm: Arm = .side
  var rightArm: Arm = .side
  var legs: Legs = .stand
  var eyes: Eyes = .open
  var lookX = 0
  var lookY = 0
  var shift = 0
  var gear: Gear = .none
  var flicker = 0
  var prop: Activity? = nil
  var mood: Mood? = nil
  var mouthOpen = false
  var t = 0
  var lift = 0
  /// -3...3: how far the body is turned. Negative is left, 3 is almost a profile.
  var turn = 0
  /// 1 or 2: the front arm taps the keys. 0: not typing.
  var typing = 0
  var particles: [Particle] = []
  var accessory: Accessory = .none
  var moment: Moment? = nil
  var variant = 0
  var body: Character = "O"
  var hidden = false
  var glitch = 0
  var aim = 0
  var moon = false
  /// 0...1: how much of the props is visible while one scene changes into another.
  var reveal = 1.0
  var worn: Accessory = .none
}

struct Canvas: Equatable {
  var cells = Array(
    repeating: Array(repeating: Character("."), count: canvasCols), count: canvasRows)

  mutating func set(_ col: Int, _ row: Int, _ ch: Character) {
    guard cells.indices.contains(row), cells[row].indices.contains(col) else { return }
    cells[row][col] = ch
  }

  mutating func fill(_ cols: ClosedRange<Int>, _ rows: ClosedRange<Int>, _ ch: Character) {
    for r in rows { for c in cols { set(c, r, ch) } }
  }

  mutating func stamp(_ art: [String], _ col: Int, _ row: Int) {
    for (r, line) in art.enumerated() {
      for (c, ch) in line.enumerated() where ch != "." { set(col + c, row + r, ch) }
    }
  }
}

/// Where the eyes are: they slide to the front edge and get closer when the pet turns.
func eyeColumns(_ turn: Int, left: Int) -> [Int] {
  let right = [(5, 12), (6, 12), (7, 13), (8, 13)][min(3, abs(turn))]
  return turn >= 0 ? [left + right.0, left + right.1] : [left + 17 - right.1, left + 17 - right.0]
}

/// The mascot itself: body, legs, arms and eyes. Used for the pet, and for clones.
func drawMascot(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  let legLengths: [Int]
  switch scene.legs {
  case .stand: legLengths = [3, 3, 3, 3]
  case .stepA: legLengths = [3, 2, 3, 2]
  case .stepB: legLengths = [2, 3, 2, 3]
  case .crouch: legLengths = [2, 2, 2, 2]
  case .short: legLengths = [1, 1, 1, 1]
  case .shortTap: legLengths = [1, 1, 1, 0]
  case .tucked: legLengths = [0, 0, 0, 0]
  case .kick: legLengths = [3, 3, 3, 1]
  }
  let skin = scene.body
  if !scene.hidden {
    let turn = scene.turn
    let depth = abs(turn)
    let front = turn.signum()
    // The far arm goes first: the body covers it as the pet turns.
    for (arm, col, side) in [(scene.leftArm, left, -1), (scene.rightArm, left + 15, 1)] {
      let isFar = turn != 0 && side != front
      let c = isFar ? col + turn : col
      let drop = depth >= 2 && !isFar ? 1 + scene.typing : 0
      switch arm {
      case .side:
        canvas.fill(c...(c + 2), (top + 3 + drop)...(top + 5 + drop), skin)
        if drop > 0 && skin == "O" { canvas.fill(c...(c + 2), (top + 5 + drop)...(top + 5 + drop), "S") }
      case .half: canvas.fill(c...(c + 2), top...(top + 2), skin)
      case .up: canvas.fill(c...(c + 2), (top - 3)...top, skin)
      case .hidden: break
      }
    }
    canvas.fill((left + 3)...(left + 14), top...(top + 8), skin)
    if turn != 0 && skin == "O" {
      let col = turn > 0 ? left + 3 : left + 15 - depth
      canvas.fill(col...(col + depth - 1), top...(top + 8), "S")
    }
    let isStepping = turn != 0 && (scene.legs == .stepA || scene.legs == .stepB)
    for (index, col) in [3, 6, 11, 14].enumerated() where legLengths[index] > 0 {
      var length = legLengths[index]
      var foot = 0
      if isStepping {
        // Four phases: foot ahead, under the body, behind, lifted and carried forward.
        let phase = (scene.t / 3 + index % 2 * 2) % 4
        length = phase == 3 ? 2 : 3
        foot = [front, 0, -front, 0][phase]
      } else if depth == 3 && length > 1 {
        foot = -front
      }
      for r in 0..<length {
        let isFoot = r == length - 1
        canvas.set(left + col + (isFoot ? foot : 0), top + 9 + r, skin)
      }
    }
  }

  for (index, eye) in eyeColumns(scene.turn, left: left).enumerated() where !scene.hidden {
    switch scene.eyes {
    case .open:
      let c = eye + scene.lookX
      let r = top + 2 + scene.lookY
      canvas.fill(c...c, r...(r + 1), "E")
    case .blink: canvas.set(eye, top + 3, "E")
    case .happy: canvas.stamp([".E.", "E.E"], eye - 1, top + 2)
    case .closed: canvas.fill((eye - 1)...(eye + 1), (top + 3)...(top + 3), "E")
    case .dizzy: canvas.stamp(["E.E", ".E.", "E.E"], eye - 1, top + 1)
    case .wide: canvas.stamp(["EEE", "ECE", "EEE"], eye - 1, top + 1)
    case .squeeze:
      canvas.stamp(
        index == 0 ? ["E..", ".E.", "E.."] : ["..E", ".E.", "..E"], eye - 1, top + 1)
    case .sad:
      canvas.stamp(
        index == 0 ? ["..E", "EE.", ".E.", ".E."] : ["E..", ".EE", ".E.", ".E."],
        eye - 1, top)
    case .angry:
      canvas.stamp(
        index == 0 ? ["E..", ".EE", ".E.", ".E."] : ["..E", "EE.", ".E.", ".E."],
        eye - 1, top)
    case .hearts: canvas.stamp(heartArt, eye - 2, top + 1)
    case .shades:
      canvas.fill((left + 3)...(left + 14), (top + 1)...(top + 1), "E")
      canvas.stamp(["ECEEE", ".EEE."], eye - 2, top + 2)
    }
  }
}

func render(_ scene: Scene) -> Canvas {
  if scene.reveal < 1 {
    var whole = scene
    whole.reveal = 1
    return blend(render(scene.bare), render(whole), reveal: scene.reveal)
  }
  var canvas = Canvas()
  let left = mascotLeft + scene.shift
  let top = groundRow - 12 + scene.legs.sink - scene.lift
  if scene.moon { canvas.stamp(moonArt, 2, 1) }
  drawMascot(scene, on: &canvas, left: left, top: top)
  if !scene.hidden { drawAccessory(scene.accessory, on: &canvas, left: left, top: top, turn: scene.turn) }

  switch scene.gear {
  case .none: break
  case .jet:
    for col in [left - 1, left + 17] {
      canvas.fill(col...(col + 1), (top - 1)...(top - 1), "R")
      canvas.fill(col...(col + 1), top...(top + 5), "G")
      canvas.fill(col...(col + 1), (top + 6)...(top + 6), "D")
      let length = 3 + scene.flicker % 3
      canvas.fill(col...(col + 1), (top + 7)...(top + 6 + length), "Y")
      canvas.set(col + scene.flicker % 2, top + 7 + length, "F")
      canvas.set(col + 1 - scene.flicker % 2, top + 6 + length, "F")
    }
  case .chute:
    let chuteLeft = left - 5
    let chuteTop = top - 13
    for (row, inset) in [6, 3, 1, 0].enumerated() {
      for c in inset..<(28 - inset) {
        let stripe = min(c * 5 / 28, 4)
        canvas.set(chuteLeft + c, chuteTop + row, stripe % 2 == 0 ? "R" : "C")
      }
    }
    for k in 0..<6 {
      let outer = 1 + k
      let inner = 10 - k / 2
      for c in [outer, inner, 27 - outer, 27 - inner] {
        canvas.set(chuteLeft + c, chuteTop + 4 + k, "L")
      }
    }
  }

  drawMood(scene, on: &canvas, left: left, top: top)
  drawProp(scene, on: &canvas, left: left, top: top)
  drawMoment(scene, on: &canvas, left: left, top: top)
  for p in scene.particles { canvas.stamp(p.art, Int(p.x.rounded()), Int(p.y.rounded())) }
  if scene.glitch > 0 { glitchMascot(&canvas, level: scene.glitch, seed: scene.t / 3) }
  return canvas
}

func paint(_ canvas: Canvas, at origin: NSPoint = .zero) {
  for (r, line) in canvas.cells.enumerated() {
    for (c, ch) in line.enumerated() {
      guard let color = palette[ch] else { continue }
      color.setFill()
      NSRect(
        x: origin.x + CGFloat(c) * pixel, y: origin.y + CGFloat(r) * pixel,
        width: pixel, height: pixel
      ).fill()
    }
  }
}

// MARK: - View

final class PetView: NSView {
  var scene = Scene() {
    didSet {
      let next = render(scene)
      if next != canvas {
        canvas = next
        needsDisplay = true
      }
    }
  }
  private var canvas = Canvas()
  weak var pet: Pet?
  private var dragged = false

  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func draw(_ dirtyRect: NSRect) { paint(canvas) }

  override func mouseDown(with event: NSEvent) {
    dragged = false
    pet?.grab(at: NSEvent.mouseLocation)
  }

  override func mouseDragged(with event: NSEvent) {
    dragged = true
    pet?.drag(to: NSEvent.mouseLocation)
  }

  override func mouseUp(with event: NSEvent) {
    if dragged {
      pet?.release()
    } else {
      pet?.click(count: event.clickCount)
    }
  }
}

// MARK: - Behaviour

enum Energy { case full, low, empty }

final class Pet {
  static let gravity: CGFloat = 0.6
  static let jetGravity: CGFloat = 0.15
  static let jetMinSpeed: CGFloat = 10
  static let jetDuration = 40
  static let chuteFallSpeed: CGFloat = 2
  static let chuteMinHeight: CGFloat = 150
  static let chuteMinFallSpeed: CGFloat = 8
  static let walkSpeed: CGFloat = 1.2
  static let skateSpeed: CGFloat = 4
  static let runSpeed: CGFloat = 8
  static let moves = ["Dance", "Wave", "Jump", "Jetpack", "Parachute", "Nap"]
  static let lookRadius: CGFloat = 300
  static let strokeDistance: CGFloat = 160
  static let shakesToDizzy = 5
  static let sleepAfterSeconds: Double = 60

  let window: NSWindow
  let view = PetView()
  var width: CGFloat { CGFloat(mascotCols) * pixel }
  var height: CGFloat { CGFloat(mascotRows) * pixel }

  var x: CGFloat
  var y: CGFloat
  var vx: CGFloat = 0
  var vy: CGFloat = 0
  var dir: CGFloat = -1
  var gear: Gear = .none
  var jetTicks = 0
  var ticks = 0
  var step = 0
  /// Current walking or running speed: it grows and fades instead of switching.
  var stride: CGFloat = 0
  var transition = Transition()
  /// Draws the in-between frames. Off for the preview sheets, which need exact poses.
  var isSmooth = false
  private var currentScene = Scene()
  private var previousScene = Scene()
  private var frameStart = NSPoint.zero
  private var shownX: CGFloat?
  private var shownY: CGFloat?

  var walking = true
  var nextChange = 90
  var danceTicks = 0
  var loveTicks = 0
  var waveTicks = 0
  var dizzyTicks = 0
  var squashTicks = 0
  var activity: Activity?
  var activityTicks = 0
  var nextActivity = 300
  var queue: [Activity] = []
  let progress: Progress
  var runTarget: CGFloat?
  var runTicks = 0
  var onClick: (() -> Bool)?
  var energy: Energy = .full { didSet { if energy != oldValue { energyTicks = 0 } } }
  var energyTicks = 0
  var mood: Mood?
  var moodTicks = 0
  var isSpeaking = false
  var asleep = false
  var napping = false

  var dragging = false
  var grabOffset = NSPoint.zero
  var previous = NSPoint.zero
  var shakes: CGFloat = 0
  var shakeSign: CGFloat = 0

  var cursor = NSPoint.zero
  var stroke: CGFloat = 0
  var particles: [Particle] = []

  var moment: Moment?
  var momentTicks = 0
  var momentHit: Int?
  var momentAim = 0
  var momentAimUp = false
  var style = Style()
  var seed = 0
  var nextMicro = 600
  var nextRare = 0
  var nextVeryRare = 0
  var lastMicro: [Moment] = []
  var reactionAt = -9999
  var lastError = -9999
  var workStart: Int?
  var longOpShown = false
  var clicks: [Int] = []
  var teasing = 0
  var chasing = false
  var swinging = false
  var pendingMoment: Moment?
  var cursorMemory = CursorMemory()

  init(progress: Progress) {
    self.progress = progress
    let area = (NSScreen.main ?? NSScreen.screens[0]).visibleFrame
    x = area.midX
    y = area.minY
    let size = NSSize(width: CGFloat(canvasCols) * pixel, height: CGFloat(canvasRows) * pixel)
    window = NSWindow(
      contentRect: NSRect(origin: .zero, size: size),
      styleMask: .borderless, backing: .buffered, defer: false)
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = false
    window.level = .floating
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
    window.contentView = view
    view.pet = self
    scheduleMicro()
    scheduleRare()
    scheduleVeryRare()
    moveWindow()
  }

  var area: NSRect {
    let center = NSPoint(x: x + width / 2, y: y + height / 2)
    let screen =
      NSScreen.screens.first { $0.frame.contains(center) } ?? window.screen ?? NSScreen.screens[0]
    return screen.visibleFrame
  }

  func moveWindow(to position: NSPoint? = nil) {
    let position = position ?? NSPoint(x: x, y: y)
    window.setFrameOrigin(
      NSPoint(
        x: position.x - CGFloat(mascotLeft) * pixel,
        y: position.y - CGFloat(canvasRows - groundRow) * pixel))
  }

  // MARK: Interaction

  func grab(at point: NSPoint) {
    dragging = true
    wake()
    stopActivity()
    gear = .none
    vx = 0
    vy = 0
    runTarget = nil
    shakes = 0
    danceTicks = 0
    grabOffset = NSPoint(x: point.x - x, y: point.y - y)
    previous = NSPoint(x: x, y: y)
    swinging = Int.random(in: 0..<100) < 35
  }

  func drag(to point: NSPoint) {
    x = point.x - grabOffset.x
    y = point.y - grabOffset.y
  }

  func release() {
    dragging = false
    vx = max(-25, min(25, vx))
    vy = max(-25, min(25, vy))
    if hypot(vx, vy) > Pet.jetMinSpeed { startJet() }
  }

  func click(count: Int) {
    dragging = false
    if onClick?() == true { return }
    noteClick()
    if moment == .hideBox { return }
    if count >= 2 { dance() } else { jump() }
  }

  func startJet() {
    gear = .jet
    jetTicks = Pet.jetDuration
  }

  func jump() {
    wake()
    stopActivity()
    if y <= area.minY + 0.5 { vy = 9 }
  }

  func dance() {
    wake()
    stopActivity()
    dizzyTicks = 0
    danceTicks = 120
  }

  func wave() {
    wake()
    stopActivity()
    waveTicks = 60
  }

  func launch() {
    wake()
    stopActivity()
    vx = dir * 5
    vy = 16
    startJet()
  }

  func parachute() {
    wake()
    stopActivity()
    y = area.maxY - height - CGFloat(13) * pixel
    vx = dir * 3
    vy = 0
    gear = .chute
  }

  func nap() {
    stopActivity()
    napping = true
  }

  func start(_ next: Activity) {
    wake()
    danceTicks = 0
    waveTicks = 0
    activity = next
    activityTicks = 0
    moment = nil
    seed = Int.random(in: 0..<1_000_000)
    style = Style.roll()
    if next == .laptop || next == .guitar { style.pose = .normal }
  }

  func stopActivity() {
    activity = nil
    moment = nil
    chasing = false
    scheduleActivity()
  }

  func scheduleActivity() { nextActivity = ticks + Int.random(in: Settings.playfulness.pause) }

  func resize() {
    pixel = CGFloat(Settings.size)
    window.setContentSize(
      NSSize(width: CGFloat(canvasCols) * pixel, height: CGFloat(canvasRows) * pixel))
    view.needsDisplay = true
    moveWindow()
  }

  func run(to point: CGFloat) {
    wake()
    stopActivity()
    danceTicks = 0
    waveTicks = 0
    runTarget = point
    runTicks = 300
  }


  private func startRandomActivity() {
    if queue.isEmpty { queue = Activity.allCases.filter(progress.isUnlocked).shuffled() }
    if let next = queue.popLast() { start(next) }
  }

  private func celebrate(_ unlocked: Activity) {
    queue.removeAll()
    start(unlocked)
    for _ in 0..<8 {
      emit(
        starArt, 17, 14, CGFloat.random(in: -0.5...0.5), CGFloat.random(in: -0.5 ... -0.1), 30)
    }
  }

  func wake() {
    asleep = false
    napping = false
  }

  // MARK: Simulation

  func emit(
    _ art: [String], _ px: CGFloat, _ py: CGFloat, _ pvx: CGFloat, _ pvy: CGFloat, _ life: Int
  ) {
    particles.append(Particle(art: art, x: px + CGFloat(mascotLeft - 9), y: py, vx: pvx, vy: pvy, life: life))
  }

  func tick(cursor newCursor: NSPoint, idleSeconds: Double) {
    ticks += 1
    let origin = NSPoint(x: shownX ?? x, y: shownY ?? y)
    if ticks % 30 == 0, let unlocked = progress.addSecond() { celebrate(unlocked) }
    particles = particles.compactMap { p in
      guard p.life > 1 else { return nil }
      var next = p
      next.x += p.vx
      next.y += p.vy
      next.life -= 1
      return next
    }

    let moved = hypot(newCursor.x - cursor.x, newCursor.y - cursor.y)
    cursor = newCursor
    let hovering = NSRect(x: x, y: y, width: width, height: height).contains(cursor)

    var scene = Scene()
    if dragging {
      scene = heldScene()
    } else if y > area.minY + 0.5 || vy > 0 {
      scene = airborneScene()
    } else {
      scene = groundScene(hovering: hovering, moved: moved, idleSeconds: idleSeconds)
    }

    let styled = scene.prop != nil || scene.moment != nil
    if styled {
      applyPose(style.pose, to: &scene, ticks: ticks)
      emitStyle(style, ticks)
      // A worn scarf would blend with the one being knitted.
      let hidesScarf = scene.prop == .knit && style.accessory == .scarf
      scene.accessory = hidesScarf ? .none : style.accessory
    } else {
      scene.accessory = ambientAccessory()
    }
    scene.moon = World.shared.isNight && !dragging
    if ticks % 300 == 0 { World.shared.refresh() }
    if ticks == 240 && World.shared.isBirthday {
      World.shared.markBirthday()
      start(.cake)
      seed = -1
    }
    checkLongOperation()

    if scene.eyes == .open {
      let dx = cursor.x - (x + width / 2)
      let dy = cursor.y - (y + height / 2)
      if scene.prop == nil && scene.mood == nil && scene.moment == nil && hypot(dx, dy) < Pet.lookRadius {
        scene.lookX = dx > 30 ? 1 : dx < -30 ? -1 : 0
        scene.lookY = dy > 40 ? -1 : 0
        // Turns the whole body to a cursor that is off to the side.
        if sceneKind == .idle && scene.turn == 0 && abs(dx) > width { scene.turn = dx > 0 ? 2 : -2 }
      }
      if ticks % 150 < 4 { scene.eyes = .blink }
    }
    if dizzyTicks > 0 {
      dizzyTicks -= 1
      scene.eyes = .dizzy
      if ticks % 14 == 0 {
        emit(starArt, CGFloat.random(in: 11...22), 12, CGFloat.random(in: -0.2...0.2), -0.15, 24)
      }
    }

    scene.flicker = ticks / 2
    let wasLeaving = transition.leaving > 0
    var dropped: Scene?
    scene = transition.apply(scene, kind: kind(of: scene), dropped: &dropped)
    if let dropped { scatter(dropped) }
    if transition.leaving > 0 && !wasLeaving {
      // Take a breath after a scene before walking on.
      walking = false
      nextChange = max(nextChange, ticks + Int.random(in: 40...90))
    }
    scene.particles = particles
    frameStart = origin
    previousScene = currentScene
    currentScene = scene
    shownX = x
    shownY = y
    present(isSmooth ? 0.5 : 1)
  }

  /// The simulation runs 30 times a second. The screen gets a frame in the middle of each step
  /// too, so the movement is drawn at 60 frames per second.
  func present(_ part: CGFloat) {
    var scene = currentScene
    var position = NSPoint(x: x, y: y)
    let isJump = hypot(x - frameStart.x, y - frameStart.y) > 60
    if part < 1 && !dragging && !isJump {
      position.x = frameStart.x + (x - frameStart.x) * part
      position.y = frameStart.y + (y - frameStart.y) * part
    }
    if part < 1 {
      scene.lift = (scene.lift + previousScene.lift) / 2
      scene.shift = (scene.shift + previousScene.shift) / 2
      for i in scene.particles.indices {
        scene.particles[i].x -= scene.particles[i].vx * (1 - part)
        scene.particles[i].y -= scene.particles[i].vy * (1 - part)
      }
    }
    view.scene = scene
    moveWindow(to: position)
  }

  private func heldScene() -> Scene {
    let dx = x - previous.x
    vx = vx * 0.5 + dx * 0.5
    vy = vy * 0.5 + (y - previous.y) * 0.5
    previous = NSPoint(x: x, y: y)
    shakes = max(0, shakes - 0.04)
    if abs(dx) > 6 {
      let sign: CGFloat = dx > 0 ? 1 : -1
      if shakeSign != 0 && sign != shakeSign { shakes += 1 }
      shakeSign = sign
    }
    if shakes >= CGFloat(Pet.shakesToDizzy) {
      shakes = 0
      dizzyTicks = 110
    }
    if swinging && shakes < 1 {
      let swing = sin(Double(ticks) * 0.12)
      return Scene(
        leftArm: .up, rightArm: .hidden, legs: swing > 0 ? .kick : .stand, eyes: .happy,
        shift: Int((swing * 2).rounded()))
    }
    return Scene(leftArm: .up, rightArm: .up, legs: (ticks / 6) % 2 == 0 ? .stepA : .stepB)
  }

  private func airborneScene() -> Scene {
    if gear == .jet {
      jetTicks -= 1
      if jetTicks <= 0 { gear = .none }
    }
    vy -= gear == .jet ? Pet.jetGravity : Pet.gravity
    if gear == .none && vy < -Pet.chuteMinFallSpeed && y - area.minY > Pet.chuteMinHeight {
      gear = .chute
    }
    if gear == .chute {
      vy = max(vy, -Pet.chuteFallSpeed)
      vx *= 0.98
      x += sin(CGFloat(ticks) * 0.12) * 1.2
    }
    x += vx
    y += vy
    if gear == .jet && ticks % 3 == 0 {
      for col: CGFloat in [8, 26] {
        emit(
          smokeArt, col + CGFloat.random(in: -1...1), 27,
          -vx / pixel * 0.3, 0.5 + max(0, vy / pixel * 0.3), 12)
      }
    }

    let bounds = area
    keepInside(bounds)
    if y + height > bounds.maxY {
      y = bounds.maxY - height
      vy = min(vy, 0)
    }
    if y <= bounds.minY + 0.5 { land(on: bounds.minY) }

    switch gear {
    case .jet: return Scene(legs: .stepA, gear: .jet)
    case .chute: return Scene(leftArm: .up, rightArm: .up, eyes: .happy, gear: .chute)
    case .none: return Scene(leftArm: .up, rightArm: .up, eyes: vy > 0 ? .happy : .open)
    }
  }

  private func land(on floor: CGFloat) {
    let impact = -vy
    y = floor
    vy = 0
    gear = .none
    if impact > 6 && Int.random(in: 0..<100) < 45 { pendingMoment = .sweep }
    if impact > 4 {
      squashTicks = 7
      for i in 0..<4 {
        let side: CGFloat = i % 2 == 0 ? -1 : 1
        emit(
          dustArt, 17.5 + side * 8, 26, side * CGFloat.random(in: 0.3...0.7),
          CGFloat.random(in: -0.3 ... -0.05), 12)
      }
    }
  }

  func keepInside(_ bounds: NSRect) {
    if x < bounds.minX {
      x = bounds.minX
      vx = abs(vx) * 0.6
      dir = 1
    }
    if x + width > bounds.maxX {
      x = bounds.maxX - width
      vx = -abs(vx) * 0.6
      dir = -1
    }
  }

  private func groundScene(hovering: Bool, moved: CGFloat, idleSeconds: Double) -> Scene {
    y = area.minY
    x += vx
    vx *= 0.8
    defer { keepInside(area) }
    // The old scene is being put away: the next one waits.
    if transition.leaving > 0 { return Scene() }

    if squashTicks > 0 {
      squashTicks -= 1
      return Scene(legs: .short, eyes: .blink)
    }
    if dizzyTicks > 0 {
      return Scene(shift: (ticks / 8) % 2)
    }

    stroke = hovering ? stroke * 0.97 + moved : 0
    if stroke > Pet.strokeDistance {
      stroke = 0
      loveTicks = 50
      wake()
    }

    if asleep && !napping && idleSeconds < 1 {
      wake()
      if Bool.random() { pendingMoment = .stretch }
    }
    if napping || (activity == nil && mood == nil && idleSeconds > Pet.sleepAfterSeconds) { asleep = true }
    if asleep {
      if ticks % 40 == 0 { emit(sleepArt, 24, 15, 0.08, -0.2, 55) }
      return Scene(legs: .tucked, eyes: .closed)
    }

    if loveTicks > 0 {
      loveTicks -= 1
      if loveTicks % 12 == 0 {
        emit(heartArt, CGFloat.random(in: 9...22), 11, CGFloat.random(in: -0.1...0.1), -0.3, 30)
      }
      return Scene(eyes: .happy)
    }
    if danceTicks > 0 {
      danceTicks -= 1
      let beat = (danceTicks / 8) % 2 == 0
      if danceTicks % 24 == 0 { emit(noteArt, beat ? 5 : 27, 12, 0, -0.25, 28) }
      return Scene(
        leftArm: beat ? .up : .side, rightArm: beat ? .side : .up,
        legs: beat ? .stepA : .stepB, eyes: .happy, shift: beat ? -1 : 1)
    }
    if waveTicks > 0 {
      waveTicks -= 1
      return Scene(rightArm: (waveTicks / 8) % 2 == 0 ? .up : .side, eyes: .happy)
    }

    if let target = runTarget {
      let bounds = area
      let goal = max(bounds.minX, min(bounds.maxX - width, target - width / 2))
      let distance = goal - x
      runTicks -= 1
      if abs(distance) < 2 || runTicks <= 0 {
        runTarget = nil
        if chasing {
          chasing = false
          start(Bool.random() ? .grabCursor : .net, aim: cursor.x > x + width / 2 ? 1 : -1)
        }
      } else {
        dir = distance > 0 ? 1 : -1
        let pace = dir * min(Pet.runSpeed, max(1.5, abs(distance) * 0.25))
        stride += (pace - stride) * 0.3
        x += abs(stride) > abs(distance) && stride * distance > 0 ? distance : stride
        if ticks % 5 == 0 { emit(dustArt, dir > 0 ? 8 : 26, 26, -dir * 0.3, -0.1, 10) }
        return Scene(
          leftArm: .up, rightArm: .up, legs: (ticks / 2) % 2 == 0 ? .stepA : .stepB,
          t: ticks * 2, turn: dir > 0 ? 3 : -3)
      }
    }
    if moment != nil || activity != nil || mood != nil { stride = 0 }
    if let moment { return stepMoment(moment) }
    if let activity { return stepActivity(activity) }
    if let mood {
      moodTicks += 1
      emitMood(mood, moodTicks)
      return moodScene(mood, t: moodTicks, speaking: isSpeaking)
    }
    if energy == .empty && waveTicks == 0 {
      energyTicks += 1
      emitMood(.exhausted, energyTicks)
      return moodScene(.exhausted, t: energyTicks, speaking: false)
    }
    if energy == .low {
      energyTicks += 1
      if energyTicks % 600 < 220 {
        return moodScene(.tired, t: energyTicks % 600, speaking: false)
      }
    }
    if mood == nil && energy == .full {
      watchCursor(moved: moved, hovering: hovering)
      if let moment { return stepMoment(moment) }
      if let pending = pendingMoment {
        pendingMoment = nil
        start(pending)
        return Scene()
      }
      if !hovering && ticks < nextActivity && maybeStartMoment() { return Scene() }
    }
    if ticks > nextActivity && !hovering {
      startRandomActivity()
      return Scene()
    }

    if ticks > nextChange {
      let roll = Int.random(in: 0..<10)
      walking = roll < 6
      if roll == 9 { waveTicks = 60 }
      if Bool.random() { dir = -dir }
      nextChange = ticks + Int.random(in: 60...180)
    }
    let pace = walking && !hovering ? dir * Pet.walkSpeed * (energy == .low ? 0.5 : 1) : 0
    stride += (pace - stride) * 0.15
    if abs(stride) < 0.15 && pace == 0 { stride = 0 }
    guard stride != 0 else { return Scene() }
    x += stride
    return Scene(legs: .stepA, t: energy == .low ? ticks / 2 : ticks, turn: stride > 0 ? 2 : -2)
  }
}

// MARK: - Preview sheet

func writePreview(to path: String) {
  let pet = Pet(progress: Progress(store: nil))
  let far = NSPoint(x: -9999, y: -9999)
  var shots: [Canvas] = []
  func run(_ count: Int, idle: Double = 5) {
    for _ in 0..<count { pet.tick(cursor: far, idleSeconds: idle) }
  }
  func shoot() { shots.append(render(pet.view.scene)) }
  func settle() {
    for _ in 0..<2000 where pet.y > pet.area.minY || pet.vy > 0 { run(1) }
    run(12)
  }

  run(5); shoot()
  pet.grab(at: NSPoint(x: pet.x, y: pet.y))
  pet.drag(to: NSPoint(x: pet.x, y: pet.y + 300))
  run(3); shoot()
  for i in 0..<14 {
    pet.drag(to: NSPoint(x: pet.x + (i % 2 == 0 ? 40 : -40), y: pet.y))
    run(1)
  }
  run(20); shoot()
  pet.dizzyTicks = 0
  pet.vx = 0
  pet.vy = 0
  pet.release()
  run(40); shoot()
  settle()
  pet.launch(); run(20); shoot()
  settle()
  pet.jump()
  run(5); shoot()
  for _ in 0..<200 where pet.squashTicks == 0 { run(1) }
  run(3); shoot()
  run(10)
  pet.dance(); run(30); shoot()
  run(8); shoot()
  pet.danceTicks = 0
  pet.loveTicks = 50; run(30); shoot()
  pet.loveTicks = 0
  pet.wave(); run(12); shoot()
  pet.waveTicks = 0
  run(90, idle: 100); shoot()
  let moments: [Activity: [Int]] = [
    .skate: [20, 40], .ball: [27, 13], .coffee: [40, 30], .hookah: [110, 30],
    .fishing: [60, 60], .cake: [100, 120], .weights: [10, 30], .campfire: [60, 140],
  ]
  for mood in Mood.allCases {
    pet.particles = []
    pet.stopActivity()
    pet.setMood(mood)
    pet.isSpeaking = true
    run(34)
    shoot()
    if mood == .researching {
      run(24)
      shoot()
    }
  }
  pet.endTalk()
  for activity in Activity.allCases {
    pet.particles = []
    pet.x = 600
    pet.start(activity)
    for count in moments[activity] ?? [30, 235] {
      run(count)
      shoot()
    }
  }

  let columns = 6
  let cell = NSSize(width: CGFloat(canvasCols) * pixel, height: CGFloat(canvasRows) * pixel)
  let rows = (shots.count + columns - 1) / columns
  let image = NSImage(
    size: NSSize(width: cell.width * CGFloat(columns), height: cell.height * CGFloat(rows)),
    flipped: true
  ) { rect in
    NSColor(white: 0.15, alpha: 1).setFill()
    rect.fill()
    for (i, shot) in shots.enumerated() {
      paint(
        shot,
        at: NSPoint(
          x: CGFloat(i % columns) * cell.width, y: CGFloat(i / columns) * cell.height))
    }
    return true
  }
  guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
    let png = bitmap.representation(using: .png, properties: [:])
  else { exit(1) }
  do { try png.write(to: URL(fileURLWithPath: path)) } catch { exit(1) }
}

func writeChatPreview(to path: String) {
  let environment = ProcessInfo.processInfo.environment
  let chat = Chat(pet: Pet(progress: Progress(store: nil)), store: Store(file: nil),
    health: Health(file: nil))
  chat.show(environment["REPLY"] ?? "Привіт! Я тут клацаю клешнями по твоєму Dock.")
  if let draft = environment["DRAFT"] { chat.input.stringValue = draft }
  if let note = environment["NOTE"] { chat.noteURL = URL(fileURLWithPath: note) }
  if let news = environment["NEWS"] {
    let titles = (environment["BUTTONS"] ?? "Dismiss").components(separatedBy: ",")
    chat.showNews(
      Chat.News(
        text: news, isPlain: true,
        choices: titles.enumerated().map { Chat.Choice(title: $1, isPrimary: $0 == 0) }))
  }
  chat.reveal()
  let view = chat.bubble
  let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
  view.cacheDisplay(in: view.bounds, to: bitmap)
  try? bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}

func writeFormPreview(to path: String) {
  var profile = HealthProfile()
  profile.weight = 75
  let view = HealthForm(profile) { _ in }.content
  view.layoutSubtreeIfNeeded()
  let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
  view.cacheDisplay(in: view.bounds, to: bitmap)
  try? bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}

func writeIcon(to folder: String) {
  let canvas = render(Scene())
  for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
      let side = size * scale
      let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
      NSGraphicsContext.saveGraphicsState()
      NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
      let full = CGFloat(side)
      let plate = NSRect(x: 0, y: 0, width: full, height: full).insetBy(
        dx: full * 0.1, dy: full * 0.1)
      palette["C"]!.setFill()
      NSBezierPath(roundedRect: plate, xRadius: full * 0.18, yRadius: full * 0.18).fill()
      let cell = max(0.5, (full * 0.64 / CGFloat(mascotCols) * 2).rounded(.down) / 2)
      let left = (full - cell * CGFloat(mascotCols)) / 2
      let bottom = (full - cell * 12) / 2
      for row in (groundRow - 12)..<groundRow {
        for col in 0..<mascotCols {
          guard let color = palette[canvas.cells[row][mascotLeft + col]] else { continue }
          color.setFill()
          NSRect(
            x: left + CGFloat(col) * cell, y: bottom + CGFloat(groundRow - 1 - row) * cell,
            width: cell, height: cell
          ).fill()
        }
      }
      NSGraphicsContext.restoreGraphicsState()
      let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
      try? bitmap.representation(using: .png, properties: [:])?
        .write(to: URL(fileURLWithPath: folder).appendingPathComponent(name))
    }
  }
}
