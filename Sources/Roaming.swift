import Cocoa

// Life on the windows: sitting on an edge, leaping between them, hiding behind one and peeking
// out from the side. The pet never goes behind a window for real. Its own window stays in front
// and the part that should be hidden is not drawn.

enum Side { case top, left, right }

struct Perch {
  let id: Int
  var frame: NSRect
  var minX: CGFloat
  var maxX: CGFloat
}

struct Leap {
  enum Goal {
    /// `offset` is from the left edge of the window, so the goal moves with it.
    case ledge(id: Int, offset: CGFloat)
    /// `depth` is from the top edge of the window.
    case side(id: Int, Side, depth: CGFloat)
  }
  static let crouchTicks = 6

  let from: NSPoint
  let goal: Goal
  let length: Int
  var t = 0
}

struct Hide {
  struct Step {
    let side: Side
    /// How many cells of the pet are outside of the cover.
    let out: CGFloat
    var hold = 0
    /// At the level of the Dock instead of high up at the side.
    var isLow = false
  }
  static let speed: CGFloat = 0.9
  static let runSpeed: CGFloat = 14
  static let forever = Int.max
  /// The most cells that show while the pet looks out at the left or the right side.
  static let peekCells: CGFloat = 14

  /// nil: the cover is the edge of the screen.
  let window: Int?
  var cover: NSRect
  let area: NSRect
  var side: Side
  var out: CGFloat
  /// From the left edge of the cover, for the top side.
  var along: CGFloat = 0
  /// From the top edge of the cover, for the left and the right side.
  var depth: CGFloat = 0
  var steps: [Step]
  /// Claude waits for the user, so the pet stays until that changes.
  var isCalling = false
  var isLeaving = false
  var isLow = false
  /// Still running to the edge of the screen.
  var isApproaching = false

  static func full(_ side: Side) -> CGFloat { CGFloat(side == .top ? mascotRows : mascotCols) }

  var isHolding: Bool {
    guard let step = steps.first else { return false }
    return !isApproaching && step.hold == Hide.forever && step.side == side && step.out == out
  }
}

struct Roaming {
  /// The app connects these to the real desktop. Previews and tests have their own.
  var read: () -> [DeskWindow] = { [] }
  var frame: (Int) -> NSRect? = { _ in nil }

  var windows: [DeskWindow] = []
  var ledges: [Ledge] = []
  var perch: Perch?
  var leap: Leap?
  var hide: Hide?
  var isSitting = true
  var nextScan = 0
  var nextMove = 450
  /// On the way down to the Dock: other windows do not catch the pet.
  var isPassing = false
  /// How long the window under the pet has not moved.
  var stillTicks = 0

  var isClaudeWaiting = false { didSet { if !isClaudeWaiting { isCalledOff = false } } }
  /// How long the pet has been on its way to call the user.
  var callTicks = 0
  /// The user has answered or sent the pet away.
  var isCalledOff = false

  var active: DeskWindow? { windows.first(where: \.isActive) }
}

extension Pet {
  var size: NSSize { NSSize(width: width, height: height) }

  /// What the pet stands on: the Dock level or the top of a window.
  var floor: CGFloat { roaming.perch?.frame.maxY ?? area.minY }

  var walkBounds: NSRect {
    guard let perch = roaming.perch else { return area }
    return NSRect(x: perch.minX, y: area.minY, width: perch.maxX - perch.minX, height: area.height)
  }

  private func area(around point: NSPoint) -> NSRect {
    NSScreen.screens.first { $0.frame.contains(point) }?.visibleFrame ?? area
  }

  // MARK: Every step

  func roam() {
    guard Settings.usesWindows else { return detach() }
    guard !dragging else { return }
    if ticks >= roaming.nextScan && isOnScreen() { scan() }
    followPerch()
    // Never holds the news back for long, whatever happens to the windows on the way.
    roaming.callTicks = wantsToCall ? roaming.callTicks + 1 : 0
    if roaming.callTicks > 300 { roaming.isCalledOff = true }
    if wantsToCall && roaming.leap == nil && squashTicks == 0 && y <= floor + 0.5 && vy <= 0 {
      callOver()
    }
  }

  private func scan() {
    let isFalling = roaming.perch == nil && y > floor + 0.5
    roaming.nextScan = ticks + (isFalling ? 5 : 15)
    let before = roaming.active?.id
    roaming.windows = roaming.read()
    roaming.ledges = Desk.ledges(
      of: roaming.windows, areas: NSScreen.screens.map(\.visibleFrame), pet: size)
    // Another window came to the front: without this the pet would look out of the middle of it.
    if let hide = roaming.hide, !isVisible(hide) { detach() }
    guard let perch = roaming.perch else { return }
    if let ledge = roaming.ledges.first(where: { $0.id == perch.id }) {
      roaming.perch?.minX = ledge.minX
      roaming.perch?.maxX = ledge.maxX
    } else {
      losePerch()
    }
    // Goes along when the user switches to another window, but not at every quick look.
    if let active = roaming.active?.id, active != before, active != perch.id {
      roaming.nextMove = min(roaming.nextMove, ticks + 45)
    }
  }

  private func followPerch() {
    guard let perch = roaming.perch else { return }
    roaming.stillTicks += 1
    // A window that rests is asked less often.
    guard roaming.stillTicks < 30 || ticks % 6 == 0 else { return }
    guard let frame = roaming.frame(perch.id) else { return losePerch() }
    guard frame != perch.frame else { return }
    roaming.stillTicks = 0
    let dx = frame.minX - perch.frame.minX
    roaming.perch?.frame = frame
    roaming.perch?.minX += dx
    roaming.perch?.maxX = min(perch.maxX + dx, frame.maxX - Desk.cornerWidth)
    x += dx
    y = frame.maxY
    if frame.maxY + height > area(around: NSPoint(x: x + width / 2, y: frame.maxY - 1)).maxY {
      losePerch()
    }
  }

  /// The window is gone or covered: the pet falls from where it stands.
  private func losePerch() {
    roaming.perch = nil
    vy = 0
    let top = area.maxY - height
    if y > top { y = top }
  }

  /// Leaves everything that has to do with windows.
  func detach() {
    if roaming.hide != nil || roaming.leap != nil { vy = 0 }
    if roaming.hide != nil { vx = 0 }
    roaming.perch = nil
    roaming.leap = nil
    roaming.hide = nil
    roaming.isPassing = false
  }

  // MARK: Edges

  func stand(on ledge: Ledge) {
    let frame = roaming.frame(ledge.id) ?? NSRect(x: ledge.minX, y: 0, width: 0, height: ledge.y)
    roaming.perch = Perch(id: ledge.id, frame: frame, minX: ledge.minX, maxX: ledge.maxX)
    roaming.isPassing = false
    roaming.isSitting = true
    roaming.stillTicks = 0
    walking = false
    nextChange = ticks + Int.random(in: 240...600)
    scheduleMove()
  }

  func scheduleMove() { roaming.nextMove = ticks + Int.random(in: Settings.playfulness.pause) }

  /// The window edge that a falling pet passes between two heights.
  func ledge(from old: CGFloat, to new: CGFloat) -> Ledge? {
    guard Settings.usesWindows, !roaming.isPassing else { return nil }
    return roaming.ledges.filter {
      old >= $0.y - 0.5 && new <= $0.y && x + width / 2 > $0.minX && x + width / 2 < $0.maxX
    }.max { $0.y < $1.y }
  }

  /// Called when the pet is idle. Returns true when it goes somewhere else.
  func maybeMove() -> Bool {
    guard Settings.usesWindows, ticks > roaming.nextMove else { return false }
    scheduleMove()
    let active = roaming.ledges.first(where: \.isActive)
    let roll = Int.random(in: 0..<100)
    guard let perch = roaming.perch else {
      if let ledge = active ?? roaming.ledges.randomElement() {
        guard roll < 75 else { return false }
        leap(to: ledge)
        return true
      }
      guard roll < 50, let window = roaming.active, let goal = leapSide(of: window) else {
        return false
      }
      leap(to: goal)
      return true
    }
    if let active, active.id != perch.id {
      leap(to: active)
      return true
    }
    switch roll {
    case ..<35 where active != nil: hideBehind()
    case 35..<60:
      guard let other = roaming.ledges.filter({ $0.id != perch.id }).randomElement() else {
        return false
      }
      leap(to: other)
    case 60..<75: climbDown()
    default: return false
    }
    return true
  }

  func climbDown() {
    roaming.perch = nil
    roaming.isPassing = true
    vy = 6
    vx = dir * 2
  }

  // MARK: Leaps

  func leap(to ledge: Ledge) {
    guard let frame = roaming.frame(ledge.id) else { return }
    // Lands near the place it comes from, but not right on the end of the edge.
    let range = ledge.minX...max(ledge.minX, ledge.maxX - width)
    let target = min(range.upperBound, max(range.lowerBound, x + CGFloat.random(in: -90...90)))
    leap(to: .ledge(id: ledge.id, offset: target - frame.minX))
  }

  private func leap(to goal: Leap.Goal) {
    guard let point = position(of: goal) else { return }
    wake()
    stopActivity()
    runTarget = nil
    stride = 0
    vx = 0
    vy = 0
    roaming.perch = nil
    let distance = hypot(point.x - x, point.y - y)
    roaming.leap = Leap(
      from: NSPoint(x: x, y: y), goal: goal, length: Int(min(45, 18 + distance / 28)))
  }

  private func position(of goal: Leap.Goal) -> NSPoint? {
    switch goal {
    case .ledge(let id, let offset):
      guard let frame = roaming.frame(id),
        frame.maxY + height <= area(around: NSPoint(x: frame.midX, y: frame.maxY - 1)).maxY
      else { return nil }
      return NSPoint(x: frame.minX + offset, y: frame.maxY)
    case .side(let id, let side, let depth):
      guard let frame = roaming.frame(id) else { return nil }
      let x = side == .left ? frame.minX - width : frame.maxX
      return NSPoint(x: x, y: sideY(of: frame, depth: depth))
    }
  }

  func leapScene(_ leap: Leap) -> Scene {
    roaming.leap?.t += 1
    guard let goal = position(of: leap.goal) else {
      roaming.leap = nil
      return Scene(leftArm: .up, rightArm: .up)
    }
    let turn = goal.x > leap.from.x ? 2 : -2
    if leap.t < Leap.crouchTicks { return Scene(legs: .short, turn: turn, stretch: -1) }
    let part = min(1, CGFloat(leap.t - Leap.crouchTicks) / CGFloat(leap.length))
    let top = max(leap.from.y, goal.y)
    let room = area(around: NSPoint(x: goal.x + width / 2, y: goal.y)).maxY - height - top
    let height = max(8, min(70, room))
    dir = turn > 0 ? 1 : -1
    x = leap.from.x + (goal.x - leap.from.x) * part
    y = leap.from.y + (goal.y - leap.from.y) * part + height * 4 * part * (1 - part)
    if part >= 1 { finish(leap) }
    return Scene(leftArm: .up, rightArm: .up, eyes: .happy, turn: part > 0.8 ? 0 : turn, stretch: part < 0.35 ? 2 : part < 0.6 ? 1 : 0)
  }

  private func finish(_ leap: Leap) {
    roaming.leap = nil
    switch leap.goal {
    case .ledge(let id, _):
      roaming.windows = roaming.read()
      roaming.ledges = Desk.ledges(
        of: roaming.windows, areas: NSScreen.screens.map(\.visibleFrame), pet: size)
      guard let ledge = roaming.ledges.first(where: { $0.id == id }) else { return }
      stand(on: ledge)
      thud()
    case .side(let id, let side, let depth):
      guard let frame = roaming.frame(id) else { return }
      var hide = Hide(
        window: id, cover: frame, area: area(around: NSPoint(x: frame.midX, y: frame.midY)),
        side: side, out: Hide.full(side), steps: [])
      hide.depth = depth
      hide.isCalling = wantsToCall
      hide.steps = [Hide.Step(side: side, out: 0, hold: 20)] + peek(side, hide)
      roaming.hide = hide
    }
  }

  // MARK: Behind a window

  /// Keeps the pet on the screen, also when the window moves partly off it.
  private func sideY(of frame: NSRect, depth: CGFloat) -> CGFloat {
    let area = area(around: NSPoint(x: frame.midX, y: frame.midY))
    return max(area.minY, min(area.maxY - height, frame.maxY - depth))
  }

  /// The frames of the windows in front of this one.
  private func fronts(of id: Int) -> [NSRect] {
    roaming.windows.prefix { $0.id != id }.map(\.frame)
  }

  /// What the pet takes up beside a window, with a bit of the window itself: the pet looks out from
  /// behind an edge only when that edge can be seen.
  private func sideSpot(_ side: Side, of frame: NSRect, y: CGFloat, cells: CGFloat) -> NSRect {
    let inside: CGFloat = 12
    let out = cells * pixel
    return NSRect(
      x: side == .left ? frame.minX - out : frame.maxX - inside, y: y, width: out + inside,
      height: height)
  }

  /// How far below the top edge the pet can look out at this side. nil when the screen ends there
  /// or other windows cover the whole side.
  private func sideDepth(_ side: Side, of id: Int, frame: NSRect, cells: CGFloat) -> CGFloat? {
    let area = area(around: NSPoint(x: frame.midX, y: frame.midY))
    let hasRoom =
      side == .left
      ? frame.minX - cells * pixel >= area.minX : frame.maxX + cells * pixel <= area.maxX
    guard hasRoom else { return nil }
    let fronts = fronts(of: id)
    let best = sideY(of: frame, depth: height + max(60, frame.height * 0.3))
    let lowest = max(area.minY, frame.minY)
    let highest = min(area.maxY, frame.maxY) - height
    // Right above and right below the windows in front are the nearest free places.
    let others = fronts.flatMap { [$0.minY - height, $0.maxY] }
      .filter { $0 >= lowest && $0 <= highest }
    let free = ([best] + others).filter { y in
      let spot = sideSpot(side, of: frame, y: y, cells: cells)
      return !fronts.contains { $0.intersects(spot) }
    }
    return free.min { abs($0 - best) < abs($1 - best) }.map { frame.maxY - $0 }
  }

  /// The sides of a window where that many cells of the pet can be seen.
  private func sides(
    of id: Int, frame: NSRect, cells: CGFloat
  ) -> [(side: Side, depth: CGFloat)] {
    [Side.left, .right].compactMap { side in
      sideDepth(side, of: id, frame: frame, cells: cells).map { (side, $0) }
    }
  }

  private func nearest(
    _ sides: [(side: Side, depth: CGFloat)], to frame: NSRect
  ) -> (side: Side, depth: CGFloat)? {
    sides.min {
      abs(x - ($0.side == .left ? frame.minX : frame.maxX))
        < abs(x - ($1.side == .left ? frame.minX : frame.maxX))
    }
  }

  private func leapSide(of window: DeskWindow) -> Leap.Goal? {
    let sides = sides(of: window.id, frame: window.frame, cells: CGFloat(mascotCols))
    return nearest(sides, to: window.frame).map {
      .side(id: window.id, $0.side, depth: $0.depth)
    }
  }

  /// Whether the edge where the pet hides, or is about to look out, is not covered.
  private func isVisible(_ hide: Hide) -> Bool {
    guard let id = hide.window, let frame = roaming.windows.first(where: { $0.id == id })?.frame
    else { return true }
    let side = hide.steps.first?.side ?? hide.side
    // On the way to the top it goes to the free part of the edge.
    if side == .top && hide.side != .top { return roaming.ledges.contains { $0.id == id } }
    let spot =
      side == .top
      ? NSRect(x: frame.minX + hide.along, y: frame.maxY - 1, width: width, height: height)
        .insetBy(dx: 2, dy: 0)
      : sideSpot(side, of: frame, y: sideY(of: frame, depth: hide.depth), cells: Hide.peekCells)
    return !fronts(of: id).contains { $0.intersects(spot) }
  }

  private func peek(_ side: Side, _ hide: Hide) -> [Hide.Step] {
    if hide.isCalling {
      return [Hide.Step(side: side, out: side == .top ? 10 : Hide.peekCells, hold: Hide.forever)]
    }
    return [
      Hide.Step(side: side, out: side == .top ? 8 : 11, hold: Int.random(in: 70...130)),
      Hide.Step(side: side, out: 0, hold: 25),
    ]
  }

  /// Ducks behind the window it stands on and peeks out somewhere else.
  func hideBehind(calling: Bool = false) {
    guard let perch = roaming.perch else { return }
    stopActivity()
    runTarget = nil
    stride = 0
    vx = 0
    var hide = Hide(
      window: perch.id, cover: perch.frame,
      area: area(around: NSPoint(x: perch.frame.midX, y: perch.frame.midY)),
      side: .top, out: Hide.full(.top), steps: [])
    hide.along = x - perch.frame.minX
    hide.isCalling = calling
    let sides = sides(of: perch.id, frame: perch.frame, cells: Hide.peekCells)
    let spot = calling ? nearest(sides, to: perch.frame) : sides.randomElement()
    let side = spot?.side ?? .top
    hide.depth = spot?.depth ?? 0
    hide.steps =
      (calling ? [] : [Hide.Step(side: .top, out: 8, hold: 45)])
      + [Hide.Step(side: .top, out: 0, hold: calling ? 6 : 25)] + peek(side, hide)
    roaming.perch = nil
    roaming.hide = hide
  }

  /// Runs off the nearest side of the screen and looks back in. For windows without any room
  /// around them.
  private func hideBehindScreenEdge() {
    let area = area
    let side: Side = x + width / 2 > area.midX ? .left : .right
    let cover = NSRect(
      x: side == .left ? area.maxX : area.minX - 400, y: area.minY - 200, width: 400,
      height: area.height + 400)
    stopActivity()
    runTarget = nil
    vx = 0
    var hide = Hide(
      window: nil, cover: cover, area: area, side: side, out: Hide.full(side), steps: [],
      isCalling: true, isLow: true, isApproaching: true)
    hide.steps = [Hide.Step(side: side, out: 0, hold: 6, isLow: true)] + peek(side, hide)
    roaming.hide = hide
  }

  // MARK: Claude waits

  private var wantsToCall: Bool {
    Settings.usesWindows && roaming.isClaudeWaiting && !roaming.isCalledOff && roaming.hide == nil
      && mood == nil && !dragging && moment != .planReady
  }

  /// News wait until the pet has arrived, so the bubble and its buttons stay in place.
  var isSettled: Bool {
    if roaming.leap != nil || wantsToCall { return false }
    return roaming.hide?.isHolding ?? true
  }

  private func callOver() {
    wake()
    danceTicks = 0
    waveTicks = 0
    let active = roaming.ledges.first(where: \.isActive)
    if let perch = roaming.perch {
      if active == nil || active?.id == perch.id { return hideBehind(calling: true) }
    }
    if let active { return leap(to: active) }
    if let window = roaming.active, let goal = leapSide(of: window) {
      return leap(to: goal)
    }
    hideBehindScreenEdge()
  }

  /// For news: a pet that plays hide and seek comes back, one that calls the user stays.
  func comeOutOfHiding() {
    if roaming.hide?.isCalling == false { comeOut() }
  }

  func callOff() {
    roaming.isCalledOff = true
    if roaming.hide?.isCalling == true { comeOut() }
  }

  /// Ends hiding: back to the top of the window, or out at the side when there is no room on top.
  func comeOut() {
    guard var hide = roaming.hide, !hide.isLeaving else { return }
    hide.isLeaving = true
    hide.isCalling = false
    let side = hide.side
    if hide.isApproaching {
      roaming.hide = nil
      return
    }
    if hide.window != nil, roaming.ledges.contains(where: { $0.id == hide.window }) {
      let down = side == .top ? [] : [Hide.Step(side: side, out: 0, hold: 6)]
      hide.steps = down + [Hide.Step(side: .top, out: Hide.full(.top))]
    } else if side == .top {
      hide.steps = [Hide.Step(side: .top, out: Hide.full(.top))]
    } else {
      hide.steps = [
        Hide.Step(side: side, out: 0, hold: 6, isLow: hide.isLow),
        Hide.Step(side: side, out: Hide.full(side), isLow: hide.window == nil),
      ]
    }
    roaming.hide = hide
  }

  func hideScene() -> Scene {
    let isAsked = activity != nil || danceTicks > 0 || waveTicks > 0 || napping
    if roaming.hide?.isCalling == true {
      if isAsked { callOff() }
      if (!roaming.isClaudeWaiting && mood == nil) || moment == .planReady { comeOut() }
      // Reactions to other chats would start late, when nobody remembers why.
      if moment != nil && moment != .planReady { moment = nil }
    } else if isAsked || mood != nil || moment != nil {
      comeOut()
    }
    guard var hide = roaming.hide else { return Scene() }
    if let id = hide.window {
      guard let frame = roaming.frame(id) else {
        detach()
        return Scene(leftArm: .up, rightArm: .up)
      }
      hide.cover = frame
    }
    if hide.isApproaching {
      let goal = hide.side == .left ? hide.cover.minX - width : hide.cover.maxX
      let gap = goal - x
      y = hide.area.minY
      x += gap.sign == .minus ? max(gap, -Hide.runSpeed) : min(gap, Hide.runSpeed)
      if x == goal { hide.isApproaching = false }
      roaming.hide = hide
      return Scene(
        leftArm: .up, rightArm: .up, legs: .stepA, t: ticks * 2, turn: gap > 0 ? 3 : -3)
    }
    let isMoving = advance(&hide)
    place(&hide)
    roaming.hide = hide
    if hide.steps.isEmpty { finish(hide) }
    if let mood {
      moodTicks += 1
      emitMood(mood, moodTicks)
      return moodScene(mood, t: moodTicks, speaking: isSpeaking)
    }
    return pose(hide, isMoving: isMoving)
  }

  /// Returns whether the pet slid in or out.
  private func advance(_ hide: inout Hide) -> Bool {
    guard let step = hide.steps.first else { return false }
    if step.side != hide.side || step.isLow != hide.isLow {
      // Nobody sees the pet move to another side: it is completely behind the cover.
      if step.side == .top, let ledge = roaming.ledges.first(where: { $0.id == hide.window }) {
        let end = hide.side == .left ? ledge.minX : ledge.maxX - width
        hide.along = end - hide.cover.minX
      }
      hide.side = step.side
      hide.isLow = step.isLow
      hide.out = 0
    }
    if hide.out != step.out {
      let gap = step.out - hide.out
      hide.out += max(-Hide.speed, min(Hide.speed, gap))
      return true
    }
    if step.hold == Hide.forever { return false }
    if step.hold > 0 {
      hide.steps[0].hold -= 1
    } else {
      hide.steps.removeFirst()
      if hide.steps.isEmpty && !hide.isLeaving {
        roaming.hide = hide
        comeOut()
        hide = roaming.hide ?? hide
      }
    }
    return false
  }

  private func place(_ hide: inout Hide) {
    let cover = hide.cover
    switch hide.side {
    case .top:
      x = cover.minX + hide.along
      y = cover.maxY - height + hide.out * pixel
    case .left, .right:
      x = hide.side == .left ? cover.minX - hide.out * pixel : cover.maxX - width + hide.out * pixel
      if hide.window == nil {
        y = hide.area.minY + (hide.isLow ? 0 : hide.area.height * 0.55)
      } else {
        y = sideY(of: cover, depth: hide.depth)
      }
    }
  }

  private func finish(_ hide: Hide) {
    roaming.hide = nil
    vx = 0
    vy = 0
    scheduleMove()
    if hide.side == .top, let ledge = roaming.ledges.first(where: { $0.id == hide.window }) {
      stand(on: ledge)
    }
  }

  private func pose(_ hide: Hide, isMoving: Bool) -> Scene {
    if hide.isLow {
      let turn = (hide.side == .left) == hide.isLeaving ? -2 : 2
      return Scene(legs: .stepA, t: ticks, turn: turn)
    }
    var scene = Scene(legs: hide.side == .top ? .stand : .tucked)
    if isMoving { return scene }
    let look = (ticks / 25) % 4
    scene.lookX = look == 1 ? -1 : look == 3 ? 1 : 0
    if hide.isCalling && ticks % 120 < 64 {
      let arm: Arm = (ticks / 8) % 2 == 0 ? .up : .side
      if hide.side == .left { scene.leftArm = arm } else { scene.rightArm = arm }
      scene.eyes = .happy
    }
    return scene
  }

  /// What must not be drawn, on the screen. `.infinite`: the pet is completely hidden.
  var cover: NSRect? {
    guard let hide = roaming.hide, !hide.isApproaching else { return nil }
    return hide.out < 0.5 ? .infinite : hide.cover
  }
}
