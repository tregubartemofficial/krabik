// The script of the video, shot by shot. 30 frames are one second.
import Cocoa

/// One shot with one pet: `act` moves things before each step and returns where the cursor is.
func shot(
  _ film: Film, _ pet: Pet, _ length: Int, _ look: Look, _ title: String, _ subtitle: String = "",
  zoom: CGFloat = 4.7, idle: Double = 5, showCursor: Bool = false, pressed: (Int) -> Bool = { _ in false },
  view: Camera? = nil, alpha: (Int) -> CGFloat = { _ in 1 }, over: (Int, Camera) -> Void = { _, _ in }, act: (Int) -> NSPoint? = { _ in nil }
) {
  film.cut()
  let view = view ?? camera(pet, zoom: zoom)
  for t in 0..<length {
    let cursor = act(t)
    pet.tick(cursor: cursor ?? nowhere, idleSeconds: idle)
    film.add {
      backdrop(look)
      dock()
      let context = NSGraphicsContext.current!.cgContext
      context.saveGState()
      context.setAlpha(alpha(t))
      drawPet(pet, view)
      context.restoreGState()
      over(t, view)
      if showCursor, let cursor { drawCursor(view.point(cursor), pressed: pressed(t)) }
      caption(title, subtitle, age: t)
    }
  }
}

func story(_ film: Film) {
  intro(film)
  basics(film)
  windows(film)
  toys(film)
  hobbies(film)
  claudeCode(film)
  talking(film)
  secrets(film)
  outro(film)
}

private func intro(_ film: Film) {
  let pet = scriptPet()
  pet.parachute()
  pet.y = pet.area.minY + 150
  pet.vx = 0
  film.play(.fall)
  film.play(.thud, in: 72)
  shot(film, pet, 90, .night, "MEET CLAUDE PET", "it lives above your Dock. it pays no rent.", zoom: 4)
}

private func basics(_ film: Film) {
  var pet = scriptPet()
  var start = pet.x
  pet.walking = true
  shot(film, pet, 45, .sea, "IT WALKS.", "mostly in front of what you need", showCursor: true, act: { t in
    NSPoint(x: start + 85 - CGFloat(t) * 2.4, y: pet.area.minY + 80)
  })

  pet = scriptPet()
  start = pet.x
  film.play(.love, in: 18)
  shot(film, pet, 45, .plum, "IT LOVES PETS.", "rub the cursor. receive hearts.", showCursor: true, act: { t in
    NSPoint(x: start + pet.width / 2 + sin(Double(t) * 0.55) * 22, y: pet.area.minY + 30)
  })

  pet = scriptPet()
  start = pet.x
  film.play(.blip, in: 8)
  shot(film, pet, 28, .forest, "CLICK = JUMP", showCursor: true, pressed: { (8..<14).contains($0) }, act: { t in
    if t == 8 { pet.click(count: 1) }
    return NSPoint(x: start + pet.width * 0.8, y: pet.area.minY + 24)
  })

  pet = scriptPet()
  start = pet.x
  film.play(.blip, in: 6)
  film.play(.blip, in: 10)
  shot(film, pet, 45, .brick, "DOUBLE CLICK = DISCO", showCursor: true, pressed: { (6..<9).contains($0) || (10..<13).contains($0) }, act: { t in
    if t == 10 { pet.click(count: 2) }
    return NSPoint(x: start + pet.width * 0.9, y: pet.area.minY + 24)
  })

  pet = scriptPet()
  start = pet.x
  film.play(.shake, in: 10)
  let hold = NSPoint(x: start + pet.width / 2, y: pet.area.minY + 30)
  shot(film, pet, 68, .slate, "PLEASE DO NOT SHAKE THE PET", "you shook the pet.", zoom: 4.2, showCursor: true, pressed: { $0 < 45 }, act: { t in
    let point = NSPoint(x: hold.x + (t > 6 && t < 45 ? sin(Double(t) * 1.3) * 40 : 0), y: hold.y + min(CGFloat(t) * 3, 45))
    if t == 1 { pet.grab(at: point) }
    if t > 1 && t < 45 { pet.drag(to: point) }
    if t == 45 {
      pet.vx = 0
      pet.vy = 0
      pet.release()
    }
    return t < 45 ? point : NSPoint(x: hold.x + 60, y: hold.y + 60)
  })

  // Thrown hard: the camera follows.
  pet = scriptPet()
  film.cut()
  film.play(.jet)
  pet.launch()
  pet.vx = 9
  pet.vy = 13
  var focus = NSPoint(x: pet.x, y: pet.area.minY)
  for t in 0..<66 {
    pet.tick(cursor: nowhere, idleSeconds: 5)
    focus.x += (pet.x + pet.width / 2 - focus.x) * 0.35
    focus.y += (max(pet.area.minY, pet.y - 80) - focus.y) * 0.3
    let view = Camera(zoom: 3.6, focus: focus)
    film.add {
      backdrop(.night, scroll: focus.x * 3, floor: view.point(NSPoint(x: 0, y: pet.area.minY)).y)
      drawPet(pet, view)
      caption("THROW IT. IT HAS A JETPACK.", "obviously.", age: t)
    }
  }
}

func fakeWindow(_ rect: CGRect, _ title: String) {
  box(rect.offsetBy(dx: 14, dy: 18), color(0x000000, 0.25), radius: 18)
  box(rect, color(0xF4F1EA), radius: 18)
  box(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 54), color(0xD8D4CB), radius: 18)
  box(CGRect(x: rect.minX, y: rect.minY + 36, width: rect.width, height: 18), color(0xD8D4CB))
  for (i, dot) in [0xFF5F57, 0xFEBC2E, 0x28C840].enumerated() {
    box(CGRect(x: rect.minX + 22 + CGFloat(i) * 32, y: rect.minY + 17, width: 20, height: 20), color(dot), radius: 10)
  }
  text(title, CGPoint(x: rect.midX, y: rect.minY + 27), 24, color(0x55524C))
  let widths: [CGFloat] = [0.62, 0.45, 0.7, 0.3, 0.55, 0.66, 0.4, 0.5]
  for (i, width) in widths.enumerated() where rect.minY + 90 + CGFloat(i) * 40 < rect.maxY - 30 {
    let indent: CGFloat = i % 3 == 0 ? 0 : 40
    box(CGRect(x: rect.minX + 36 + indent, y: rect.minY + 90 + CGFloat(i) * 40, width: rect.width * width - indent, height: 16), color(0xC9C4B8), radius: 8)
  }
}

private func windows(_ film: Film) {
  let pet = scriptPet()
  let area = pet.area
  let frame = NSRect(x: area.midX - 150, y: area.minY - 110, width: 440, height: 240)
  let desk = FakeDesk([DeskWindow(id: 1, frame: frame, isActive: true)])
  desk.connect(pet)
  pet.x = frame.minX - 50
  for _ in 0..<40 { pet.tick(cursor: nowhere, idleSeconds: 5) }
  let view = Camera(zoom: 3.3, focus: NSPoint(x: area.midX, y: area.minY))
  func part(_ length: Int, _ title: String, _ subtitle: String, _ act: (Int) -> Void) {
    film.cut()
    for t in 0..<length {
      act(t)
      pet.tick(cursor: nowhere, idleSeconds: 5)
      film.add {
        backdrop(.sea)
        fakeWindow(view.rect(frame), "important_work.swift")
        drawPet(pet, view)
        caption(title, subtitle, age: t)
      }
    }
  }
  film.play(.jump, in: 8)
  part(78, "IT SITS ON YOUR WINDOWS", "supervising. from above.") { t in
    if t == 8, let ledge = pet.roaming.ledges.first { pet.leap(to: ledge) }
  }
  film.play(.blip, in: 4)
  part(90, "THEN HIDES BEHIND THEM", "very stealthy. 10/10.") { t in
    if t == 1 { pet.hideBehind() }
  }
}

private func toys(_ film: Film) {
  let pet = scriptPet()
  pet.x = pet.area.midX - 60
  let cursor = NSPoint(x: pet.area.midX + 90, y: pet.area.minY + 40)
  let view = Camera(zoom: 3.3, focus: NSPoint(x: pet.area.midX, y: pet.area.minY))
  film.cut()
  pet.bring(.ball)
  for t in 0..<135 {
    if t == 20, let toy = pet.toy {
      toy.grab(at: NSPoint(x: toy.x, y: toy.y))
      toy.vx = -5
      toy.vy = 8
      toy.release()
      film.play(.jump)
    }
    // No hitting it back: the catch and the way back fit into the shot.
    pet.game?.hits = Game.maxHits
    pet.tick(cursor: cursor, idleSeconds: 5)
    film.add {
      backdrop(.forest)
      dock()
      drawPet(pet, view)
      if let window = pet.toy?.window, let toyView = window.contentView {
        draw(snapshot(toyView, scale: view.zoom), in: view.rect(window.frame))
      }
      drawCursor(view.point(cursor))
      caption("IT PLAYS FETCH", "better than your dog. quieter, too.", age: t)
    }
  }
}

private func hobbies(_ film: Film) {
  let card = scriptPet()
  shot(film, card, 36, .plum, "IT HAS 33 HOBBIES", "how many do you have?")
  // What, from which tick, the line, the joke, the colours.
  let reel: [(Activity, Int, String, String, Look)] = [
    (.skate, 180, "SKATEBOARDING", "sometimes it lands", .sea),
    (.guitar, 60, "GUITAR", "only plays wonderwall (probably)", .brick),
    (.coffee, 60, "COFFEE", "coffee.exe", .sand),
    (.laptop, 90, "CODING", "ships to prod", .night),
    (.weights, 128, "LIFTING", "never skips claw day", .slate),
    (.fishing, 80, "FISHING", "catch of the day: a surprise", .sea),
    (.cook, 120, "COOKING", "chef's claw", .forest),
    (.rubik, 110, "RUBIK'S CUBE", "really solves it", .plum),
    (.telescope, 100, "STARGAZING", "found: a star", .night),
    (.paint, 130, "ART", "it's called 'abstract'", .sand),
    (.campfire, 90, "CAMPING", "indoors", .forest),
    (.dj, 100, "DJ SET", "drop the bass. not the Mac.", .brick),
  ]
  for (i, entry) in reel.enumerated() {
    let pet = scriptPet()
    pet.start(entry.0)
    pet.style = Style()
    if entry.0 == .skate { pet.seed = 242 }
    for _ in 0..<entry.1 { pet.tick(cursor: nowhere, idleSeconds: 5) }
    let view = Camera(zoom: 5, focus: NSPoint(x: pet.x + pet.width / 2, y: pet.area.minY))
    film.play(.tick)
    // The music speeds the cuts up: the later ones are shorter.
    shot(film, pet, i < 4 ? 28 : 22, entry.4, entry.2, entry.3, view: view)
  }
}

func terminal(_ lines: [(String, Int)]) {
  let rect = CGRect(x: 110, y: 340, width: 800, height: 470)
  box(rect, color(0x101114, 0.96), radius: 22)
  for (i, dot) in [0xFF5F57, 0xFEBC2E, 0x28C840].enumerated() {
    box(CGRect(x: rect.minX + 24 + CGFloat(i) * 34, y: rect.minY + 22, width: 22, height: 22), color(dot), radius: 11)
  }
  text("Claude Code", CGPoint(x: rect.midX, y: rect.minY + 33), 26, color(0x8A8F98))
  for (i, line) in lines.suffix(7).enumerated() {
    NSAttributedString(string: line.0, attributes: [.font: font(30), .foregroundColor: color(line.1)])
      .draw(at: CGPoint(x: rect.minX + 36, y: rect.minY + 84 + CGFloat(i) * 52))
  }
}

private func claudeCode(_ film: Film) {
  let white = 0xE8E6E3, grey = 0x8A8F98, green = 0x6FD68F, red = 0xFF7A70, orange = 0xF0A37F
  var lines: [(String, Int)] = []
  let steps: [(Moment, Int, Int, [(String, Int)], String, String, Sound)] = [
    (.readFile, 20, 42, [("> fix the bug", white), ("⏺ Reading App.swift", orange)], "IT WATCHES CLAUDE CODE", "Claude reads. it reads.", .tick),
    (.writeCode, 40, 36, [("⏺ Editing App.swift", orange)], "CLAUDE CODES. IT CODES.", "moral support, typed", .tick),
    (.runTests, 60, 42, [("⏺ Running tests...", grey)], "RUNNING TESTS", "it brought a lab", .tick),
    (.testsFail, 30, 45, [("✘ 3 tests failed", red)], "TESTS FAIL", "it takes it personally", .fail),
    (.testsPass, 20, 45, [("⏺ Fixing...", orange), ("✔ all tests passed", green)], "TESTS PASS", "it takes full credit", .win),
    (.deploy, 50, 45, [("> deploy it. it's friday", white), ("⏺ Deploying...", orange)], "FRIDAY DEPLOY", "bold.", .jet),
  ]
  for step in steps {
    let pet = scriptPet()
    pet.start(step.0)
    pet.style = Style(accessory: step.0.accessory ?? .none)
    for _ in 0..<step.1 { pet.tick(cursor: nowhere, idleSeconds: 5) }
    lines += step.3
    let view = Camera(zoom: 4.7, focus: NSPoint(x: pet.x + pet.width / 2 - 95, y: pet.area.minY))
    let shown = lines
    film.play(step.6)
    shot(film, pet, step.2, .slate, step.4, step.5, view: view, over: { _, _ in terminal(shown) })
  }

  permissionShot(film, 84, lines, "ALLOW? RIGHT FROM THE PET", "one click. no window hunting.")
}

func permissionShot(_ film: Film, _ length: Int, _ lines: [(String, Int)], _ title: String, _ subtitle: String) {
  // The question in the bubble, with the real buttons.
  let pet = scriptPet()
  pet.start(.permission)
  pet.style = Style()
  for _ in 0..<30 { pet.tick(cursor: nowhere, idleSeconds: 5) }
  let chat = Chat(pet: pet, store: Store(file: nil), health: Health(file: nil))
  chat.showNews(
    Chat.News(
      text: "Claude wants to run:\ngit status", isPlain: true,
      choices: [Chat.Choice(title: "Allow"), Chat.Choice(title: "Deny", isPrimary: false), Chat.Choice(title: "Go to chat", isPrimary: false)]))
  chat.reveal()
  let bubble = snapshot(chat.bubble, scale: 3)
  let shown = lines + [("⏸ waiting for you", 0x8A8F98)]
  let view = Camera(zoom: 4.2, focus: NSPoint(x: pet.x + pet.width / 2 - 110, y: pet.area.minY))
  let size = CGSize(width: chat.bubble.bounds.width * 2.3, height: chat.bubble.bounds.height * 2.3)
  let spot = CGRect(x: 1422 - size.width / 2, y: 660 - size.height, width: size.width, height: size.height)
  // The buttons are under the text: Allow is the first one.
  let allow = chat.buttons[0].frame
  let target = CGPoint(x: spot.minX + allow.midX * 2.3, y: spot.minY + allow.midY * 2.3)
  film.play(.ask)
  let click = length * 3 / 4
  film.play(.blip, in: click)
  shot(film, pet, length, .slate, title, subtitle, view: view, over: { t, _ in
    terminal(shown)
    draw(bubble, in: spot)
    let part = min(1, CGFloat(t) / CGFloat(click - 6))
    drawCursor(CGPoint(x: 1800 - (1800 - target.x) * part, y: 960 - (960 - target.y) * part), pressed: (click..<click + 8).contains(t))
  })
}

func talk(_ film: Film, _ length: Int, _ question: String, _ answer: String, _ mood: Mood, _ title: String, _ subtitle: String, _ look: Look) {
  let pet = scriptPet()
  pet.setMood(mood)
  pet.isSpeaking = true
  let chat = Chat(pet: pet, store: Store(file: nil), health: Health(file: nil))
  chat.show(answer)
  let scale: CGFloat = 2.4
  let view = Camera(zoom: 4.2, focus: NSPoint(x: pet.x + pet.width / 2 - 90, y: pet.area.minY))
  let head = view.point(NSPoint(x: pet.x + pet.width / 2, y: pet.y + 24 * pixel))
  film.play(.ask)
  var picture = NSImage()
  shot(film, pet, length, look, title, subtitle, view: view, over: { t, _ in
    // The question of the user, then the answer typed letter by letter.
    box(CGRect(x: 150, y: 420, width: 640, height: 130), color(0xFFF6E8), radius: 30)
    text(question, CGPoint(x: 470, y: 485), 38, color(0x141414), limit: 590)
    guard t > 14 else { return }
    chat.shown = min(chat.fullText.length, (t - 14) * 3)
    chat.renderShown()
    picture = snapshot(chat.bubble, scale: scale)
    let size = chat.bubble.bounds.size
    draw(picture, in: CGRect(x: head.x - size.width * scale / 2, y: head.y - size.height * scale, width: size.width * scale, height: size.height * scale))
  })
}

private func talking(_ film: Film) {
  talk(film, 82, "⌥Space  can you fix my life?", "I can juggle. Your life is above my pay grade. Water first?", .laugh, "YOU CAN TALK TO IT", "it answers. with feelings.", .plum)
  talk(film, 82, "remind me to stretch in 20 min", "Done! In 20 minutes I will stare at you until you do.", .happy, "REMINDERS, NOTES, POMODORO", "also water. it is very into water.", .forest)

  let pet = scriptPet()
  pet.start(.exercise)
  pet.style = Style()
  film.play(.win)
  shot(film, pet, 40, .sand, "STAND UP. STRETCH.", "it will demonstrate.")
}

func runnerShot(_ film: Film, _ length: Int, _ title: String, _ subtitle: String) {
  let pet = scriptPet()
  // Towards the side with room for the whole track.
  pet.x = pet.area.midX - 130
  pet.tick(cursor: nowhere, idleSeconds: 5)
  film.cut()
  pet.startCactusRun()
  for _ in 0..<200 where pet.cactus?.run == nil { pet.tick(cursor: nowhere, idleSeconds: 5) }
  let view = Camera(zoom: 3.5, focus: NSPoint(x: pet.x + 210, y: pet.area.minY - 20))
  pet.cactus?.run?.obstacles = [Obstacle(kind: .small, x: 45), Obstacle(kind: .tall, x: 85), Obstacle(kind: .pair, x: 130)]
  pet.pressCactusRun()
  var random = SystemRandomNumberGenerator()
  for t in 0..<length {
    // Looks a few steps ahead and jumps in time.
    if var next = pet.cactus?.run, next.phase == .running, !next.isInAir {
      for _ in 0..<5 { next.step(using: &random) }
      if next.phase != .running {
        pet.pressCactusRun()
        film.play(.jump)
      }
    }
    pet.tick(cursor: nowhere, idleSeconds: 5)
    film.add {
      backdrop(.sea)
      if let track = pet.cactus?.track {
        draw(snapshot(track.view, scale: view.zoom), in: view.rect(track.window.frame))
      }
      drawPet(pet, view)
      caption(title, subtitle, age: t)
    }
  }
  pet.endCactusRun()
}

private func secrets(_ film: Film) {
  runnerShot(film, 125, "THERE IS A SECRET GAME", "stroke it, double click, ignore your deadline")
  var pet: Pet

  let rare: [(Moment, Int, String, String, Look, Int)] = [
    (.hideBox, 100, "CLICK IT 8 TIMES", "it has had enough of you", .slate, 60),
    (.ufo, 110, "RARE VISITORS", "yes, that is a UFO", .night, 48),
    (.ghost, 80, "GHOSTS", "not a bug", .night, 36),
    (.clone, 80, "A CLONE", "now two pay no rent", .plum, 36),
  ]
  for entry in rare {
    pet = scriptPet()
    pet.start(entry.0, aim: 1)
    pet.style = Style()
    for _ in 0..<entry.1 { pet.tick(cursor: nowhere, idleSeconds: 5) }
    film.play(.magic)
    shot(film, pet, entry.5, entry.4, entry.2, entry.3, zoom: 4.6)
  }

  // Do not disturb: the pet fades away when the camera turns on.
  pet = scriptPet()
  film.play(.fail, in: 24)
  shot(film, pet, 55, .slate, "IN A CALL? IT VANISHES.", "unlike your coworkers", alpha: { max(0, 1 - CGFloat($0 - 18) / 18) }, over: { t, _ in
    guard t > 12 else { return }
    box(CGRect(x: 1760, y: 40, width: 34, height: 34), color(0x28C840), radius: 17)
    text("camera on", CGPoint(x: 1650, y: 58), 28, color(0x28C840))
  })
}

private func outro(_ film: Film) {
  let pet = scriptPet()
  pet.start(.ball)
  pet.style = Style()
  film.cut()
  film.play(.win)
  let view = Camera(zoom: 4.2, focus: NSPoint(x: pet.x + pet.width / 2, y: pet.area.minY))
  for t in 0..<105 {
    pet.tick(cursor: nowhere, idleSeconds: 5)
    film.add {
      backdrop(.brick)
      drawPet(pet, view)
      caption("CLAUDE PET", "plain Swift. no libraries. no purpose. (some purpose.)", age: t)
      if t > 25 {
        box(CGRect(x: 660, y: 920, width: 600, height: 90), color(0x101114), radius: 18)
        text("$ ./install.sh", CGPoint(x: 960, y: 965), 46, color(0x6FD68F))
      }
      if t > 45 { text("a fan-made mascot, not an official Anthropic product", CGPoint(x: 960, y: 1048), 24, color(0xFFF6E8, 0.7)) }
    }
  }
}
