import Cocoa

// Moments are short scenes (2-10 seconds) that happen between the long activities:
// tiny habits, reactions to the cursor, reactions to Claude Code, rare visitors and
// scenes that depend on the time of day, the season and the state of the Mac.

enum MomentGroup: String, CaseIterable {
  case micro = "Little habits"
  case cursor = "Cursor games"
  case code = "Claude Code"
  case rare = "Rare visitors"
  case world = "Time and season"
}

enum Moment: String, CaseIterable {
  // Little habits
  case stretch, scratch, lookAround, tapFoot, catchFly, sneeze, hiccup, stumble, rubEyes
  case pocketWatch, mirror, sweep, findCoin, magnifier, paperPlane, smoke, tossCup, snus, bulbulator
  // Cursor games
  case grabCursor, dodge, leanSleep, jumpForCursor, laserPlay, hideBox, highFive, angry
  // Claude Code
  case readFile, search, writeCode, runTests, build, testsPass, testsFail, error, permission
  case longOp, git, conflict, deploy, taskDone
  case blueprint, planReady, planApproved
  // Rare visitors
  case ufo, portal, meteor, ghost, chest, butterfly, clone, frog, glitch, wish
  // Time and season
  case fireflies, exercise, disco, snowball, snowman, leaves, outlet, offline, headphones

  var group: MomentGroup {
    switch self {
    case .stretch, .scratch, .lookAround, .tapFoot, .catchFly, .sneeze, .hiccup, .stumble,
      .rubEyes, .pocketWatch, .mirror, .sweep, .findCoin, .magnifier, .paperPlane,
      .smoke, .tossCup, .snus, .bulbulator:
      return .micro
    case .grabCursor, .dodge, .leanSleep, .jumpForCursor, .laserPlay, .hideBox, .highFive,
      .angry:
      return .cursor
    case .readFile, .search, .writeCode, .runTests, .build, .testsPass, .testsFail, .error,
      .permission, .longOp, .git, .conflict, .deploy, .taskDone, .blueprint, .planReady, .planApproved:
      return .code
    case .ufo, .portal, .meteor, .ghost, .chest, .butterfly, .clone, .frog, .glitch, .wish:
      return .rare
    case .fireflies, .exercise, .disco, .snowball, .snowman, .leaves, .outlet, .offline,
      .headphones:
      return .world
    }
  }

  var title: String {
    var result = ""
    for ch in rawValue {
      if ch.isUppercase { result += " " + ch.lowercased() } else { result.append(ch) }
    }
    return result.prefix(1).uppercased() + result.dropFirst()
  }

  /// Length in ticks (30 per second). Loops last until Claude Code reports a result.
  var duration: Int {
    switch self {
    case .stretch, .scratch, .lookAround, .rubEyes, .dodge, .hiccup, .sneeze: return 100
    case .tapFoot, .mirror, .catchFly, .paperPlane, .magnifier: return 150
    // Both can be over earlier, see isGameOver.
    case .grabCursor: return grabMiss + grabHold + grabSulk
    case .stumble, .pocketWatch, .sweep, .findCoin, .angry, .highFive: return 120
    case .leanSleep: return 300
    case .jumpForCursor: return leapCycle * leapCount + 40
    case .laserPlay: return 240
    case .hideBox: return boxLength
    case .readFile, .search, .testsPass, .taskDone, .error: return 140
    case .writeCode, .git, .conflict, .deploy, .testsFail, .snowball: return 170
    case .runTests, .build, .blueprint: return 1800
    case .planReady: return 3600
    case .planApproved: return 90
    case .permission: return 190
    case .longOp: return 260
    case .ufo: return 320
    case .portal, .clone, .chest, .butterfly, .ghost, .snowman: return 240
    case .meteor, .frog, .wish, .fireflies, .exercise, .disco, .leaves, .outlet, .offline: return 210
    case .glitch: return 120
    case .headphones: return 220
    case .smoke: return 340
    case .tossCup: return 95
    case .snus: return 280
    case .bulbulator: return 340
    }
  }

  /// Gear that belongs to the scene. It replaces the random accessory.
  var accessory: Accessory? {
    switch self {
    case .readFile: return .glasses
    case .search: return .detective
    case .runTests: return .goggles
    case .build: return .helmet
    case .blueprint, .planReady, .planApproved: return .pencil
    case .exercise: return .headband
    case .disco: return .headphones
    // The scene draws them itself, because they come down from above.
    case .headphones: return Accessory.none
    // A hat would be in the way of the can.
    case .snus: return Accessory.none
    // A cup would end up in the cloud.
    case .bulbulator: return Accessory.none
    default: return nil
    }
  }

  var isLoop: Bool { [.runTests, .build, .blueprint, .planReady].contains(self) }
}

struct MomentCtx {
  var t: Int
  var dir: CGFloat
  var aim: Int
  var aimUp: Bool
  var hit: Int?
  var freed: Int? = nil
  var reach = 0
}

// MARK: - Small helpers shared by all scenes

func lift(_ t: Int, from start: Int, length: Int, height: Int) -> Int {
  guard t >= start && t < start + length else { return 0 }
  return Int((arc(Double(t - start) / Double(length)) * Double(height)).rounded())
}

func scramble(_ a: Int, _ b: Int = 0) -> Int {
  var h = (a &* 73_856_093) ^ (b &* 19_349_663)
  h = (h ^ (h >> 13)) &* 1_274_126_177
  return (h ^ (h >> 16)) & 0x7fff_ffff
}

let glyphs: [Character: [String]] = [
  "0": ["XXX", "X.X", "X.X", "X.X", "XXX"], "1": [".X.", "XX.", ".X.", ".X.", "XXX"],
  "2": ["XXX", "..X", "XXX", "X..", "XXX"], "3": ["XXX", "..X", "XXX", "..X", "XXX"],
  "4": ["X.X", "X.X", "XXX", "..X", "..X"], "5": ["XXX", "X..", "XXX", "..X", "XXX"],
  "6": ["XXX", "X..", "XXX", "X.X", "XXX"], "7": ["XXX", "..X", "..X", ".X.", ".X."],
  "8": ["XXX", "X.X", "XXX", "X.X", "XXX"], "9": ["XXX", "X.X", "XXX", "..X", "XXX"], "D": ["XX.", "X.X", "X.X", "X.X", "XX."],
  "O": ["XXX", "X.X", "X.X", "X.X", "XXX"], "N": ["XXX", "X.X", "X.X", "X.X", "X.X"],
  "G": ["XXX", "X..", "X.X", "X.X", "XXX"], "I": ["XXX", ".X.", ".X.", ".X.", "XXX"],
  "A": [".X.", "X.X", "XXX", "X.X", "X.X"], "R": ["XX.", "X.X", "XX.", "X.X", "X.X"],
  "T": ["XXX", ".X.", ".X.", ".X.", ".X."],
  "E": ["XXX", "X..", "XXX", "X..", "XXX"], "?": ["XXX", "..X", ".XX", "...", ".X."],
]

func glyphArt(_ text: String, _ color: Character) -> [String] {
  var rows = Array(repeating: "", count: 5)
  for (i, ch) in text.enumerated() {
    guard let glyph = glyphs[ch] else { continue }
    for r in 0..<5 {
      rows[r] += (i > 0 ? "." : "") + glyph[r].replacingOccurrences(of: "X", with: String(color))
    }
  }
  return rows
}

func mirrored(_ art: [String]) -> [String] { art.map { String($0.reversed()) } }

let moonArt = [".XXX.", "XX...", "XX...", "XX...", ".XXX."]
let bangArt = ["RR", "RR", "RR", "..", "RR"]
let confettiColors: [Character] = ["H", "Y", "Z", "N", "V", "F"]

func glitchMascot(_ canvas: inout Canvas, level: Int, seed: Int) {
  let left = mascotLeft
  let top = groundRow - 15
  let original = canvas
  for r in top..<groundRow { for c in left..<(left + mascotCols + 2) { canvas.set(c, r, ".") } }
  let size = 3
  for by in stride(from: top, to: groundRow, by: size) {
    for bx in stride(from: left, to: left + mascotCols + 2, by: size) {
      let h = scramble(seed, bx * 31 + by)
      var dx = 0
      var dy = 0
      if h % 4 < level {
        dx = (h >> 4) % (level * 4 + 1) - level * 2
        dy = (h >> 9) % (level * 2 + 1) - level
      }
      for r in 0..<size {
        for c in 0..<size {
          let ch = original.cells[by + r][bx + c]
          if ch != "." { canvas.set(bx + c + dx, by + r + dy, h % 7 == 0 ? "N" : ch) }
        }
      }
    }
  }
}

// MARK: - Dispatch

func momentScene(_ m: Moment, _ c: MomentCtx) -> Scene {
  var scene: Scene
  switch m.group {
  case .micro: scene = microScene(m, c)
  case .cursor: scene = cursorScene(m, c)
  case .code: scene = codeScene(m, c)
  case .rare: scene = rareScene(m, c)
  case .world: scene = worldScene(m, c)
  }
  let heading = c.dir > 0 ? 2 : -2
  switch m {
  case .stumble where c.t < 48, .findCoin where c.t < 30, .outlet where c.t < 90, .butterfly:
    scene.turn = heading
  case .runTests, .build, .blueprint, .permission, .git, .deploy, .testsFail, .portal, .chest, .clone, .ghost,
    .sweep, .highFive, .magnifier, .laserPlay:
    scene.turn = scene.lookX * 2
  default: break
  }
  scene.moment = m
  scene.t = c.t
  scene.aim = c.aim
  return scene
}

func drawMoment(_ scene: Scene, on canvas: inout Canvas, left: Int, top: Int) {
  guard let m = scene.moment else { return }
  switch m.group {
  case .micro: drawMicro(m, scene, &canvas, left, top)
  case .cursor: drawCursor(m, scene, &canvas, left, top)
  case .code: drawCode(m, scene, &canvas, left, top)
  case .rare: drawRare(m, scene, &canvas, left, top)
  case .world: drawWorld(m, scene, &canvas, left, top)
  }
}

// MARK: - The pet side

enum CodeAction: String, Codable {
  case promptStarted, read, search, code, testStarted, testPassed, testFailed
  case buildStarted, buildFinished, buildFailed, git, conflict
  case deployStarted, deployFinished, failed, permission, done
  case planning, planReady, planApproved

  /// For the list of chats.
  var words: String {
    switch self {
    case .promptStarted: return "thinking"
    case .read: return "reading"
    case .search: return "searching"
    case .code: return "coding"
    case .testStarted: return "running tests"
    case .testPassed: return "tests passed"
    case .testFailed: return "tests failed"
    case .buildStarted: return "building"
    case .buildFinished: return "build is ready"
    case .buildFailed: return "build failed"
    case .git: return "using Git"
    case .conflict: return "Git conflict"
    case .deployStarted: return "deploying"
    case .deployFinished: return "deployed"
    case .failed: return "got an error"
    case .permission, .done, .planApproved: return "working"
    case .planning: return "planning"
    case .planReady: return "plan is ready"
    }
  }
}

struct CursorMemory {
  var speed: CGFloat = 0
  var fastTicks = 0
  var moderateTicks = 0
  var stillTicks = 0
  var handTicks = 0
  var overheadTicks = 0
  var nearSlowTicks = 0
  var lastDistance: CGFloat = 0
  var anchor = NSPoint.zero
  var cooldown: [Moment: Int] = [:]
  /// No cursor game starts before this, whichever was the last one.
  var restUntil = 0
}

extension Pet {
  func start(_ next: Moment, aim: Int = 0) {
    wake()
    danceTicks = 0
    waveTicks = 0
    runTarget = nil
    chasing = false
    activity = nil
    moment = next
    momentTicks = 0
    momentHit = nil
    momentFreed = nil
    momentReach = 0
    momentAim = next == .runTests ? Int.random(in: 0..<Experiment.allCases.count) : aim
    style = Style.roll()
    if let forced = next.accessory { style.accessory = forced }
    if next == .tossCup { style.accessory = .cup }
    nextActivity = max(nextActivity, ticks + 240)
    nextMicro = max(nextMicro, ticks + next.duration + 300)
  }

  func endMoment() {
    guard let finished = moment else { return }
    moment = nil
    if finished == .longOp && progress.isUnlocked(.coffee) && Activity.coffee.isOn {
      start(.coffee)
    } else {
      tossCup()
    }
  }

  /// A scene that ends by itself ends with the cup too: it flies away instead of vanishing.
  func tossCup() {
    if style.accessory == .cup && Moment.tossCup.isOn { start(.tossCup) }
  }

  func stepMoment(_ m: Moment) -> Scene {
    let t = momentTicks
    momentTicks += 1
    moveForMoment(m, t)
    emitMoment(m, t)
    let context = MomentCtx(
      t: t, dir: dir, aim: momentAim, aimUp: momentAimUp, hit: momentHit, freed: momentFreed,
      reach: momentReach)
    let scene = momentScene(m, context)
    if momentTicks >= m.duration || isGameOver { endMoment() }
    return scene
  }

  /// Walking and hopping that a scene needs. The picture alone cannot move the window.
  private func moveForMoment(_ m: Moment, _ t: Int) {
    let walk = Pet.walkSpeed
    switch m {
    case .stumble: if t < 40 { x += dir * walk * 1.5 }
    case .findCoin: if t < 30 { x += dir * walk }
    // From here on the scene draws the cup itself.
    case .tossCup: if t == cupTaken { style.accessory = .none }
    case .dodge: if t < 14 { x -= CGFloat(momentAim) * 5 }
    case .butterfly:
      x += dir * 1.1
      if t % 70 == 69 { dir = -dir }
    case .outlet: if t < 90 { x += dir * 0.8 }
    case .grabCursor: playGrab(t)
    case .hideBox: playBox(t)
    case .jumpForCursor: playLeap(t)
    case .laserPlay where momentFreed == nil: followCursorLikeACat(t)
    case .leanSleep where momentFreed == nil:
      if hypot(cursor.x - cursorMemory.anchor.x, cursor.y - cursorMemory.anchor.y) > 40 {
        momentFreed = t
      }
    case .highFive: watchHand(t)
    case .portal, .clone: break
    default: break
    }
    keepInside(walkBounds)
  }

  private func followCursorLikeACat(_ t: Int) {
    let center = x + width / 2
    let dx = cursor.x - center
    let dash = t % 24 < 8
    if dash && abs(dx) > 30 {
      dir = dx > 0 ? 1 : -1
      x += dir * 6
    }
    pounceIfClose(t)
    if momentFreed == nil && lastCursor == cursor && t > 150 { moment = nil }
  }

  private func watchHand(_ t: Int) {
    guard momentHit == nil else { return }
    // Coming close is enough, also when the cursor was there before the hand went up.
    let hand = NSPoint(x: x + width / 2 + CGFloat(momentAim) * width * 0.5, y: y + height * 0.9)
    if t >= 12 && hypot(cursor.x - hand.x, cursor.y - hand.y) < width * 1.5 {
      momentHit = t
      for _ in 0..<5 {
        fx(sparkleArt, CGFloat(momentAim > 0 ? 17 : -1), -3, CGFloat.random(in: -0.4...0.4),
          CGFloat.random(in: -0.4 ... -0.1), 14)
      }
    }
  }

  // MARK: Picking scenes

  private var playMultiplier: Double {
    switch Settings.playfulness {
    case .calm: return 2
    case .normal: return 1
    case .wild: return 0.5
    }
  }

  func scheduleMicro() {
    nextMicro = ticks + Int(Double(Int.random(in: 450...1200)) * Settings.playfulness.habitPause)
  }

  func scheduleRare() {
    nextRare = ticks + Int(Double(Int.random(in: 54_000...162_000)) * playMultiplier)
  }

  func scheduleVeryRare() {
    nextVeryRare = ticks + Int(Double(Int.random(in: 216_000...540_000)) * playMultiplier)
  }

  /// Called when the pet is idle. Returns true when a scene was started.
  func maybeStartMoment() -> Bool {
    let world = World.shared
    if ticks > nextVeryRare {
      scheduleVeryRare()
      if let visitor = [Moment.ufo, .portal].filter(\.isOn).randomElement() {
        start(visitor)
        return true
      }
    }
    if ticks > nextRare {
      scheduleRare()
      let visitors: [Moment] = [
        .meteor, .ghost, .chest, .butterfly, .clone, .frog, .glitch, .wish,
      ]
      if let visitor = visitors.filter(\.isOn).randomElement() {
        start(visitor)
        return true
      }
    }
    guard ticks > nextMicro else { return false }
    scheduleMicro()
    var pool = Moment.allCases.filter { $0.group == .micro && $0 != .tossCup }
    if world.lowBattery && Moment.outlet.isOn && ticks > (cursorMemory.cooldown[.outlet] ?? 0) {
      cursorMemory.cooldown[.outlet] = ticks + 18_000
      start(.outlet)
      return true
    }
    if world.isOffline && Moment.offline.isOn && ticks > (cursorMemory.cooldown[.offline] ?? 0) {
      cursorMemory.cooldown[.offline] = ticks + 9_000
      start(.offline)
      return true
    }
    let flavour = timeFlavour(world)
    pool += flavour + flavour
    pool.removeAll { !$0.isOn }
    // With only a few scenes left on, all of them can be recent.
    let fresh = pool.filter { !lastMicro.contains($0) }
    guard let pick = (fresh.isEmpty ? pool : fresh).randomElement() else { return false }
    lastMicro = Array((lastMicro + [pick]).suffix(4))
    start(pick, aim: cursor.x > x + width / 2 ? 1 : -1)
    return true
  }

  private func timeFlavour(_ world: World) -> [Moment] {
    var list: [Moment] = []
    if world.isNight { list.append(.fireflies) }
    if world.isMorning { list.append(.exercise) }
    if world.isFridayEvening { list.append(.disco) }
    switch world.season {
    case .winter: list += [.snowball, .snowman]
    case .autumn: list.append(.leaves)
    default: break
    }
    return list
  }

  // MARK: Claude Code

  func react(to action: CodeAction) {
    // The raised plan stays up under an open bubble, so it must also hear the answer.
    guard !isStill, !dragging, game == nil, cactus == nil, toy?.isHeld != true, mood == nil || moment == .planReady, energy != .empty else { return }
    func light(_ m: Moment) {
      guard m.isOn, !asleep, moment == nil, ticks - reactionAt > 360 else { return }
      reactionAt = ticks
      start(m)
    }
    func loop(_ m: Moment) {
      guard m.isOn, !asleep, moment == nil || !(moment?.group == .code) else { return }
      reactionAt = ticks
      start(m)
    }
    func result(_ m: Moment) {
      guard m.isOn else {
        // The work is over, so its endless scene must not go on.
        if let moment, [.runTests, .build, .blueprint, .planReady].contains(moment) { endMoment() }
        return
      }
      reactionAt = ticks
      start(m)
    }
    switch action {
    case .promptStarted:
      workStart = ticks
      longOpShown = false
    case .read: light(.readFile)
    case .search: light(.search)
    case .code: light(.writeCode)
    case .git: light(.git)
    case .testStarted: loop(.runTests)
    case .buildStarted: loop(.build)
    case .testPassed: result(.testsPass)
    case .testFailed: result(.testsFail)
    case .buildFinished: if moment == .build { endMoment() }
    case .buildFailed, .failed:
      guard ticks - lastError > 1800 else { return }
      lastError = ticks
      result(.error)
    case .conflict: result(.conflict)
    case .deployStarted: result(.deploy)
    case .deployFinished: break
    case .permission:
      // The plan is a question too: keep holding it up.
      if moment != .planReady { result(.permission) }
    case .planning:
      if workStart == nil {
        workStart = ticks
        longOpShown = false
      }
      if moment == .planReady { result(.blueprint) } else { loop(.blueprint) }
    case .planReady:
      guard moment != .planReady else { return }
      guard Moment.planReady.isOn else { return result(.planReady) }
      let drawing = moment == .blueprint ? momentTicks / blueprintCycle : 0
      reactionAt = ticks
      start(.planReady, aim: drawing)
    case .planApproved:
      guard Moment.planApproved.isOn else { return result(.planApproved) }
      reactionAt = ticks
      start(.planApproved, aim: moment == .planReady ? momentAim : 0)
    case .done:
      workStart = nil
      result(.taskDone)
    }
  }

  func checkLongOperation() {
    guard !isStill, Moment.longOp.isOn, let begin = workStart, !longOpShown, ticks - begin > 3600, cactus == nil, moment == nil, mood == nil
    else { return }
    longOpShown = true
    start(.longOp)
  }

  // MARK: Cursor

  func noteClick() {
    clicks = clicks.filter { ticks - $0 < Pet.boxClickTicks } + [ticks]
    if clicks.count >= Pet.clicksToBox {
      clicks = []
      guard Moment.hideBox.isOn else { return }
      // Enough: nothing left from the earlier clicks may hold the box up.
      loveTicks = 0
      dizzyTicks = 0
      windup = 0
      start(.hideBox)
    }
  }

  func watchCursor(moved: CGFloat, hovering: Bool) {
    var memory = cursorMemory
    defer { cursorMemory = memory }
    memory.speed = memory.speed * 0.7 + moved * 0.3
    if ticks % 600 == 0 && teasing > 0 { teasing -= 1 }

    let center = NSPoint(x: x + width / 2, y: y + height / 2)
    let dx = cursor.x - center.x
    let dy = cursor.y - center.y
    let distance = hypot(dx, dy)
    let side = dx >= 0 ? 1 : -1
    let closing = memory.lastDistance - distance
    memory.lastDistance = distance
    let pause = Settings.playfulness.cursorPause
    let isRested = ticks > memory.restUntil
    func ready(_ m: Moment) -> Bool {
      m.isOn && isRested && ticks > (memory.cooldown[m] ?? 0)
    }
    func begin(_ m: Moment, wait: Int, aim: Int = 0) {
      memory.cooldown[m] = ticks + wait * pause.each
      memory.restUntil = ticks + pause.all
      memory.fastTicks = 0
      memory.handTicks = 0
      memory.overheadTicks = 0
      memory.nearSlowTicks = 0
      memory.stillTicks = 0
      start(m, aim: aim)
      momentAimUp = dy > height
      cursorMemory = memory
    }

    memory.fastTicks = moved > 25 ? memory.fastTicks + 1 : 0
    memory.moderateTicks = (4...25).contains(moved) ? memory.moderateTicks + 1 : 0
    memory.stillTicks = moved < 2 ? memory.stillTicks + 1 : 0
    if memory.stillTicks == 1 { memory.anchor = cursor }

    // Rushes at the pet: jump away
    if moved > 60 && closing > 60 && distance < 110 && !hovering && ready(.dodge) {
      teasing += 1
      return begin(.dodge, wait: 1800, aim: side)
    }
    // Teasing too much makes it angry
    if teasing >= 4 {
      teasing = 0
      if Moment.angry.isOn { return begin(.angry, wait: 600) }
    }
    // Hand held out to the side: high five
    let hand = abs(dx) > width * 0.6 && abs(dx) < width * 0.6 + 90 && dy > -height * 0.2
      && dy < height * 0.9
    memory.handTicks = hand && moved < 6 ? memory.handTicks + 1 : 0
    if memory.handTicks > 25 && ready(.highFive) { return begin(.highFive, wait: 900, aim: side) }
    // Held right above the head: jump for it
    let overhead = abs(dx) < width * 0.6 && dy > height * 0.7 && dy < height * 2.5
    memory.overheadTicks = overhead && moved < 4 ? memory.overheadTicks + 1 : 0
    if memory.overheadTicks > 40 && ready(.jumpForCursor) {
      return begin(.jumpForCursor, wait: 1200, aim: side)
    }
    // A slow cursor lingering nearby: reach for it
    let near = distance > width * 0.7 && distance < 170 && moved < 8
    memory.nearSlowTicks = near ? memory.nearSlowTicks + 1 : 0
    if memory.nearSlowTicks > 45 && ready(.grabCursor) {
      teasing += 1
      return begin(.grabCursor, wait: 1200, aim: side)
    }
    // Still cursor nearby for a long time: lean on it and sleep
    if memory.stillTicks > 240 && distance < 110 && !hovering && ready(.leanSleep) {
      memory.anchor = cursor
      return begin(.leanSleep, wait: 3600, aim: side)
    }
    // Cat and laser dot: steady movement along the floor
    let low = cursor.y < y + height * 1.6
    if memory.moderateTicks > 60 && low && abs(dx) > 90 && ready(.laserPlay) {
      return begin(.laserPlay, wait: 2400, aim: side)
    }
    // A fast swipe past: run after the cursor
    if memory.fastTicks > 3 && abs(dx) > 160 && low && ready(.grabCursor) {
      memory.cooldown[.grabCursor] = ticks + 900 * pause.each
      memory.restUntil = ticks + pause.all
      memory.fastTicks = 0
      chasing = true
      run(to: cursor.x)
      chasing = true
    }
  }
}
