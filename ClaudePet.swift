import Cocoa

// MARK: - Pixel art

enum Arm { case side, up, hidden }
enum Legs { case stand, stepA, stepB, short, tucked, kick }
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
let pixel: CGFloat = 3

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
  "W": NSColor(srgbRed: 0.6, green: 0.38, blue: 0.2, alpha: 1),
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
  var shade = 0
  var particles: [Particle] = []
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

func render(_ scene: Scene) -> Canvas {
  var canvas = Canvas()
  let left = mascotLeft + scene.shift
  let legLengths: [Int]
  switch scene.legs {
  case .stand: legLengths = [3, 3, 3, 3]
  case .stepA: legLengths = [3, 2, 3, 2]
  case .stepB: legLengths = [2, 3, 2, 3]
  case .short: legLengths = [1, 1, 1, 1]
  case .tucked: legLengths = [0, 0, 0, 0]
  case .kick: legLengths = [3, 3, 3, 1]
  }
  let sink = scene.legs == .short ? 2 : scene.legs == .tucked ? 3 : 0
  let top = groundRow - 12 + sink - scene.lift

  canvas.fill((left + 3)...(left + 14), top...(top + 8), "O")
  if scene.shade != 0 {
    let col = scene.shade < 0 ? left + 3 : left + 13
    canvas.fill(col...(col + 1), top...(top + 8), "S")
  }
  for (index, col) in [3, 6, 11, 14].enumerated() where legLengths[index] > 0 {
    canvas.fill((left + col)...(left + col), (top + 9)...(top + 8 + legLengths[index]), "O")
  }
  for (arm, col) in [(scene.leftArm, left), (scene.rightArm, left + 15)] {
    switch arm {
    case .side: canvas.fill(col...(col + 2), (top + 3)...(top + 5), "O")
    case .up: canvas.fill(col...(col + 2), (top - 3)...top, "O")
    case .hidden: break
    }
  }

  for eye in [left + 5, left + 12] {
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
        eye == left + 5 ? ["E..", ".E.", "E.."] : ["..E", ".E.", "..E"], eye - 1, top + 1)
    case .sad:
      canvas.stamp(
        eye == left + 5 ? ["..E", "EE.", ".E.", ".E."] : ["E..", ".EE", ".E.", ".E."],
        eye - 1, top)
    case .angry:
      canvas.stamp(
        eye == left + 5 ? ["E..", ".EE", ".E.", ".E."] : ["..E", "EE.", ".E.", ".E."],
        eye - 1, top)
    case .hearts: canvas.stamp(heartArt, eye - 2, top + 1)
    case .shades:
      canvas.fill((left + 3)...(left + 14), (top + 1)...(top + 1), "E")
      canvas.stamp(["ECEEE", ".EEE."], eye - 2, top + 2)
    }
  }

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
  for p in scene.particles { canvas.stamp(p.art, Int(p.x.rounded()), Int(p.y.rounded())) }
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
  static let activityPause = 600...1500
  static let lookRadius: CGFloat = 300
  static let strokeDistance: CGFloat = 160
  static let shakesToDizzy = 5
  static let sleepAfterSeconds: Double = 60

  let window: NSWindow
  let view = PetView()
  let width = CGFloat(mascotCols) * pixel
  let height = CGFloat(mascotRows) * pixel

  var x: CGFloat
  var y: CGFloat
  var vx: CGFloat = 0
  var vy: CGFloat = 0
  var dir: CGFloat = -1
  var gear: Gear = .none
  var jetTicks = 0
  var ticks = 0
  var step = 0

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
    moveWindow()
  }

  var area: NSRect {
    let center = NSPoint(x: x + width / 2, y: y + height / 2)
    let screen =
      NSScreen.screens.first { $0.frame.contains(center) } ?? window.screen ?? NSScreen.screens[0]
    return screen.visibleFrame
  }

  func moveWindow() {
    window.setFrameOrigin(
      NSPoint(
        x: x - CGFloat(mascotLeft) * pixel,
        y: y - CGFloat(canvasRows - groundRow) * pixel))
  }

  // MARK: Interaction

  func grab(at point: NSPoint) {
    dragging = true
    wake()
    stopActivity()
    gear = .none
    vx = 0
    vy = 0
    shakes = 0
    danceTicks = 0
    grabOffset = NSPoint(x: point.x - x, y: point.y - y)
    previous = NSPoint(x: x, y: y)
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
  }

  func stopActivity() {
    activity = nil
    nextActivity = ticks + Int.random(in: Pet.activityPause)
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

    if scene.eyes == .open {
      let dx = cursor.x - (x + width / 2)
      let dy = cursor.y - (y + height / 2)
      if scene.prop == nil && scene.mood == nil && hypot(dx, dy) < Pet.lookRadius {
        scene.lookX = dx > 30 ? 1 : dx < -30 ? -1 : 0
        scene.lookY = dy > 40 ? -1 : 0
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
    scene.particles = particles
    view.scene = scene
    moveWindow()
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

  private func keepInside(_ bounds: NSRect) {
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
      vy = 5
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

    if let activity { return stepActivity(activity) }
    if let mood {
      moodTicks += 1
      emitMood(mood, moodTicks)
      return moodScene(mood, t: moodTicks, speaking: isSpeaking)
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
    guard walking && !hovering else { return Scene() }
    x += dir * Pet.walkSpeed
    return Scene(legs: (ticks / 6) % 2 == 0 ? .stepA : .stepB)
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

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  let pet = Pet(progress: Progress(store: .standard))
  var timer: Timer?
  var statusItem: NSStatusItem?
  lazy var chat = Chat(pet: pet)
  var hotKey: HotKey?

  func applicationDidFinishLaunching(_ notification: Notification) {
    pet.window.orderFrontRegardless()
    let anyInput = CGEventType(rawValue: ~0)!
    let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [pet, chat] _ in
      pet.tick(
        cursor: NSEvent.mouseLocation,
        idleSeconds: CGEventSource.secondsSinceLastEventType(
          .combinedSessionState, eventType: anyInput))
      chat.tick()
    }
    RunLoop.main.add(timer, forMode: .common)
    self.timer = timer

    hotKey = HotKey { [chat] in chat.toggle() }

    let menu = NSMenu()
    menu.delegate = self

    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.title = "🐾"
    item.menu = menu
    statusItem = item
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    add(
      hotKey == nil ? "Chat (\(HotKey.label) is taken)" : "Chat  \(HotKey.label)",
      #selector(openChat), to: menu)
    if chat.isBusy { add("Stop thinking", #selector(stopChat), to: menu) }
    add("Open notes folder", #selector(openNotes), to: menu)
    add("Forget conversation", #selector(forgetChat), to: menu)
    menu.addItem(.separator())
    for activity in Activity.allCases {
      let unlocked = pet.progress.isUnlocked(activity)
      let title =
        unlocked
        ? activity.rawValue
        : "🔒 \(activity.rawValue) (in \(pet.progress.minutesLeft(activity)) min)"
      let item = NSMenuItem(
        title: title, action: unlocked ? #selector(startActivity(_:)) : nil, keyEquivalent: "")
      item.target = self
      item.representedObject = activity.rawValue
      menu.addItem(item)
    }
    if !Activity.allCases.allSatisfy(pet.progress.isUnlocked) {
      add("Unlock everything now", #selector(unlockAll), to: menu)
    }
    menu.addItem(.separator())
    add("Dance", #selector(dance), to: menu)
    add("Wave", #selector(wave), to: menu)
    add("Jetpack", #selector(launch), to: menu)
    add("Parachute", #selector(parachute), to: menu)
    add("Nap", #selector(nap), to: menu)
    menu.addItem(.separator())
    menu.addItem(
      NSMenuItem(
        title: "Quit Claude Pet", action: #selector(NSApplication.terminate(_:)),
        keyEquivalent: "q"))
  }

  private func add(_ title: String, _ action: Selector, to menu: NSMenu) {
    let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
    item.target = self
    menu.addItem(item)
  }

  @objc func startActivity(_ sender: NSMenuItem) {
    guard let name = sender.representedObject as? String, let activity = Activity(rawValue: name)
    else { return }
    pet.start(activity)
  }

  @objc func openChat() { if !chat.isOpen { chat.toggle() } }
  @objc func stopChat() { chat.stop() }
  @objc func openNotes() {
    try? FileManager.default.createDirectory(at: Notes.folder, withIntermediateDirectories: true)
    NSWorkspace.shared.open(Notes.folder)
  }
  @objc func forgetChat() { chat.forget() }
  @objc func unlockAll() { pet.progress.unlockAll() }
  @objc func dance() { pet.dance() }
  @objc func wave() { pet.wave() }
  @objc func launch() { pet.launch() }
  @objc func parachute() { pet.parachute() }
  @objc func nap() { pet.nap() }
}

@main
enum Main {
  @MainActor static let delegate = AppDelegate()

  @MainActor static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--preview" {
      writePreview(to: CommandLine.arguments[2])
      return
    }
    if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--ask" {
      let actions = Pet(progress: Progress(store: nil)).actionNames
      let brain = Brain()
      brain.ask(CommandLine.arguments[2], actions: actions, progress: { print($0) }) { result in
        switch result {
        case .success(let reply):
          print("mood: \(reply.mood), action: \(reply.action ?? "none")\n\(reply.text)")
          if let note = reply.note { print("note: \(Notes.safeName(note.name)).md\n\(note.body)") }
        case .failure(let error): print(error.message)
        }
        exit(0)
      }
      RunLoop.main.run()
    }
    if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--preview-chat" {
      let chat = Chat(pet: Pet(progress: Progress(store: nil)))
      chat.show(
        ProcessInfo.processInfo.environment["REPLY"]
          ?? "Привіт! Я тут клацаю клешнями по твоєму Dock. Хочеш, покажу фокус на скейті?")
      if let draft = ProcessInfo.processInfo.environment["DRAFT"] { chat.input.stringValue = draft }
      if let note = ProcessInfo.processInfo.environment["NOTE"] {
        chat.noteURL = URL(fileURLWithPath: note)
      }
      chat.reveal()
      let view = chat.bubble
      let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
      view.cacheDisplay(in: view.bounds, to: bitmap)
      try? bitmap.representation(using: .png, properties: [:])?
        .write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
      return
    }
    app.delegate = delegate
    app.run()
  }
}
