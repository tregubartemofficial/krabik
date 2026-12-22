import Cocoa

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
  static let moves = ["Dance", "Wave", "Jump", "Jetpack", "Parachute", "Nap", "Snus", "Bulbulator"]
  static let lookRadius: CGFloat = 300
  static let strokeDistance: CGFloat = 160
  static let shakesToDizzy = 5
  static let clicksToBox = 8
  /// All the clicks must come within this time.
  static let boxClickTicks = 300
  static let sleepAfterSeconds: Double = 60
  /// In cells per step. Slower particles do not need frames in between.
  static let fastParticle: CGFloat = 0.5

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
  /// Set by every step: a frame in the middle of it is worth drawing.
  var needsInBetween = false
  /// Nothing is drawn while the window is hidden or covered.
  var isOnScreen: () -> Bool = { true }
  private var shownOrigin: NSPoint?
  var currentScene = Scene()
  var previousScene = Scene()
  var frameStart = NSPoint.zero
  var shownX: CGFloat?
  var shownY: CGFloat?

  var walking = true
  var nextChange = 90
  var danceTicks = 0
  var loveTicks = 0
  var waveTicks = 0
  var dizzyTicks = 0
  var squashTicks = 0
  /// The pet squats before a jump.
  static let windupTicks = 5
  var windup = 0
  var activity: Activity?
  var activityTicks = 0
  var nextActivity = 300
  var queue: [Activity] = []
  let progress: Progress
  var runTarget: CGFloat?
  var runTicks = 0
  var onClick: (() -> Bool)?
  /// VoiceOver opens the chat with a press.
  var onOpen: (() -> Void)?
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
  /// When the cursor got away in a game with it.
  var momentFreed: Int?
  /// How many cells up the pet has to reach for the cursor.
  var momentReach = 0
  /// The cursor one step ago.
  var lastCursor = NSPoint.zero
  var momentAim = 0
  var momentAimUp = false
  var style = Style()
  var scarf = Scarf()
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
  var roaming = Roaming()
  var toy: Toy?
  var game: Game?
  var snowball: Snowball?
  var paperPlane: PaperPlane?
  /// The hidden game with the cacti.
  var cactus: CactusGame?
  var onRunOver: ((RunResult) -> Void)?
  /// Played again right after the end.
  var onRunStart: (() -> Void)?
  /// Something is being dragged over the pet and could be dropped.
  var isCatching = false
  var onDrop: ((NSPasteboard) -> Bool)?

  init(progress: Progress) {
    self.progress = progress
    let area = Display.main.visible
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
    window.collectionBehavior = NSWindow.onEveryDesktop
    window.contentView = view
    window.title = "Krabik"
    view.pet = self
    scheduleMicro()
    scheduleRare()
    scheduleVeryRare()
    moveWindow()
  }

  /// The pet starts nothing by itself: no walks, no games, no scenes. What the user asks for works.
  var isStill: Bool { Settings.motion.isReduced() }

  /// In words, for VoiceOver.
  var doing: String {
    if asleep { return "Sleeping" }
    if let moment { return moment.menuTitle }
    if let activity { return activity.menuTitle }
    if let mood { return mood.rawValue.capitalized }
    return roaming.perch == nil ? "Standing on the Dock" : "Sitting on a window"
  }

  private var center: NSPoint { NSPoint(x: x + width / 2, y: y + height / 2) }

  var screen: NSScreen? {
    NSScreen.screens.first { $0.frame.contains(center) } ?? window.screen
  }

  var area: NSRect {
    if let display = Display.at(center) { return display.visible }
    // Between the monitors, for example while it is thrown.
    if Display.fixed == nil, let screen = window.screen { return screen.visibleFrame }
    return Display.all[0].visible
  }

  func moveWindow(to position: NSPoint? = nil) {
    let position = position ?? NSPoint(x: x, y: y)
    let origin = NSPoint(
      x: position.x - CGFloat(mascotLeft) * pixel,
      y: position.y - CGFloat(canvasRows - groundRow - view.scene.drop) * pixel)
    view.cover = cover.map { view.flip($0, origin: origin) }
    // Once a second the window is placed anyway, in case macOS moved it.
    guard origin != shownOrigin || ticks % 30 == 0 else { return }
    shownOrigin = origin
    window.setFrameOrigin(origin)
  }

  // MARK: Interaction

  func grab(at point: NSPoint) {
    if cactus != nil {
      cactus?.pressed = point
      return pressCactusRun()
    }
    // A click only knocks on the box. Dragging takes the pet out of it, see `drag`.
    if moment == .hideBox && !dragging { return }
    pickUp(at: point)
  }

  private func pickUp(at point: NSPoint) {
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
    windup = 0
    swinging = Int.random(in: 0..<100) < 35
  }

  func drag(to point: NSPoint) {
    if let cactus {
      let pressed = cactus.pressed
      guard hypot(point.x - pressed.x, point.y - pressed.y) > Pet.runDragDistance else { return }
      endCactusRun()
    }
    if !dragging { pickUp(at: point) }
    if roaming.hide?.isCalling == true { roaming.isCalledOff = true }
    detach()
    x = point.x - grabOffset.x
    y = point.y - grabOffset.y
  }

  func release() {
    guard cactus == nil else { return }
    dragging = false
    vx = max(-25, min(25, vx))
    vy = max(-25, min(25, vy))
    if hypot(vx, vy) > Pet.jetMinSpeed { startJet() }
  }

  func click(count: Int) {
    dragging = false
    // The press was already a jump.
    if cactus != nil { return }
    if onClick?() == true { return }
    if roaming.hide != nil {
      roaming.isCalledOff = true
      return comeOut()
    }
    if moment == .hideBox {
      if momentTicks >= boxLanded { momentHit = momentTicks }
      return
    }
    // Exactly two: a row of quick clicks moves the pet under the cursor, strokes it, and means the box.
    if count == 2 && loveTicks > 0 && mood == nil { return startCactusRun() }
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
    if y <= floor + 0.5 && roaming.leap == nil && roaming.hide == nil { windup = Pet.windupTicks }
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
    detach()
    wake()
    stopActivity()
    vx = dir * 5
    vy = 16
    startJet()
  }

  func parachute() {
    detach()
    wake()
    stopActivity()
    y = area.maxY - height - CGFloat(chuteHeight) * pixel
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
    shownOrigin = nil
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

  func startRandomActivity() {
    if queue.isEmpty { queue = Activity.allCases.filter { progress.isUnlocked($0) && $0.isOn }.shuffled() }
    // Without a new time the short scenes would wait for an activity forever.
    if let next = queue.popLast() { start(next) } else { scheduleActivity() }
  }

  func celebrate(_ unlocked: Activity) {
    queue.removeAll()
    guard unlocked.isOn else { return }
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
}
