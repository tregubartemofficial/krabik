// The short video, cut to "Just Can't Get Enough". Every cut is on a beat of the song.
// Run: demo/make.sh path/to/song.mp3
import Cocoa

private let bpm = 127.7
/// The first beat of the riff in the file, in seconds.
let songStart = 1.34
/// The drums come in here, in beats of the video.
private let drop = 16

private func frame(_ beat: Int) -> Int { Int((Double(beat) * 60 / bpm * Double(fps)).rounded()) }
/// How many frames lie between two beats.
private func span(_ from: Int, _ to: Int) -> Int { frame(to) - frame(from) }

func shortStory(_ film: Film) {
  // After the drop the picture kicks on every beat, and flashes at the start of every four bars.
  film.beat = { now in
    let beats = Double(now) / Double(fps) * bpm / 60
    guard beats >= Double(drop) - 0.02 else { return (1, 0) }
    let since = max(0, beats - beats.rounded(.down))
    let section = (beats - Double(drop)).truncatingRemainder(dividingBy: 16)
    return (1 + 0.025 * CGFloat(exp(-since * 7)), section < 0.5 ? CGFloat(0.7 - section * 1.4) : 0)
  }

  // The riff: say hello.
  var pet = scriptPet()
  pet.parachute()
  pet.y = pet.area.minY + CGFloat(span(0, 6)) * Pet.chuteFallSpeed
  pet.vx = 0
  shot(film, pet, span(0, 8), .night, "MEET CLAUDE PET", "lives on your Dock. pays no rent.", zoom: 4)

  pet = scriptPet()
  var start = pet.x
  pet.walking = true
  shot(film, pet, span(8, 12), .sea, "IT WALKS.", "right in front of your work", showCursor: true, act: { t in
    NSPoint(x: start + 85 - CGFloat(t) * 2.4, y: pet.area.minY + 80)
  })

  pet = scriptPet()
  start = pet.x
  let hold = NSPoint(x: start + pet.width / 2, y: pet.area.minY + 40)
  shot(film, pet, span(12, 16), .slate, "PLEASE DON'T SHAKE IT", "", zoom: 4.2, showCursor: true, pressed: { _ in true }, act: { t in
    let point = NSPoint(x: hold.x + sin(Double(t) * 1.3) * 40, y: hold.y + min(CGFloat(t) * 3, 45))
    if t == 1 { pet.grab(at: point) }
    if t > 1 { pet.drag(to: point) }
    return point
  })

  // The drop.
  pet = scriptPet()
  film.cut()
  pet.launch()
  pet.vx = 9
  pet.vy = 13
  var focus = NSPoint(x: pet.x, y: pet.area.minY)
  var opened: Int?
  for t in 0..<span(16, 24) {
    pet.tick(cursor: nowhere, idleSeconds: 5)
    focus.x += (pet.x + pet.width / 2 - focus.x) * 0.35
    focus.y += (max(pet.area.minY, pet.y - 40) - focus.y) * 0.3
    let view = Camera(zoom: 3.6, focus: focus)
    if pet.gear == .chute && opened == nil { opened = t }
    film.add {
      backdrop(.night, scroll: focus.x * 3, floor: view.point(NSPoint(x: 0, y: pet.area.minY)).y)
      drawPet(pet, view)
      if let opened {
        caption("AND A PARACHUTE", "obviously.", age: t - opened)
      } else {
        caption("IT HAS A JETPACK", "obviously.", age: t)
      }
    }
  }

  onWindows(film)
  hobbyReel(film)
  withClaude(film)

  talk(film, span(64, 72), "⌥Space  can you fix my life?", "I can juggle. Your life is above my pay grade. Water first?", .laugh, "TALK TO IT", "it answers. with feelings.", .plum)
  runnerShot(film, span(72, 76), "SECRET GAME", "ignore your deadline")

  for (moment, skip, from, title, look) in [
    (Moment.hideBox, 100, 76, "CARDBOARD BOX", Look.slate), (.ufo, 66, 78, "UFOs", Look.night),
  ] {
    pet = scriptPet()
    pet.start(moment, aim: 1)
    pet.style = Style()
    for _ in 0..<skip { pet.tick(cursor: nowhere, idleSeconds: 5) }
    shot(film, pet, span(from, from + 2), look, title, "", zoom: 4.6)
  }

  ending(film, span(80, 88))
}

private func onWindows(_ film: Film) {
  let pet = scriptPet()
  let area = pet.area
  let window = NSRect(x: area.midX - 150, y: area.minY - 125, width: 440, height: 240)
  let desk = FakeDesk([DeskWindow(id: 1, frame: window, isActive: true)])
  desk.connect(pet)
  pet.x = window.minX - 50
  for _ in 0..<40 { pet.tick(cursor: nowhere, idleSeconds: 5) }
  let view = Camera(zoom: 3.3, focus: NSPoint(x: area.midX, y: area.minY))
  for (from, title) in [(24, "SITS ON YOUR WINDOWS"), (28, "HIDES BEHIND THEM")] {
    film.cut()
    for t in 0..<span(from, from + 4) {
      if from == 24, t == 2, let ledge = pet.roaming.ledges.first { pet.leap(to: ledge) }
      if from == 28, t == 1 { pet.hideBehind() }
      pet.tick(cursor: nowhere, idleSeconds: 5)
      film.add {
        backdrop(.sea)
        fakeWindow(view.rect(window), "important_work.swift")
        drawPet(pet, view)
        caption(title, "", age: t)
      }
    }
  }
}

/// Two beats for each hobby.
private func hobbyReel(_ film: Film) {
  let reel: [(Activity, Int, String, Look)] = [
    (.skate, 180, "SKATES", .sea), (.guitar, 60, "SHREDS", .brick),
    (.coffee, 60, "DRINKS COFFEE", .sand), (.laptop, 90, "SHIPS TO PROD", .night),
    (.weights, 128, "LIFTS", .slate), (.fishing, 80, "FISHES", .sea),
    (.rubik, 110, "SOLVES CUBES", .plum), (.dj, 100, "DROPS THE BASS", .brick),
  ]
  for (i, entry) in reel.enumerated() {
    let pet = scriptPet()
    pet.start(entry.0)
    pet.style = Style()
    if entry.0 == .skate { pet.seed = 242 }
    for _ in 0..<entry.1 { pet.tick(cursor: nowhere, idleSeconds: 5) }
    let view = Camera(zoom: 5, focus: NSPoint(x: pet.x + pet.width / 2, y: pet.area.minY))
    let from = 32 + i * 2
    shot(film, pet, span(from, from + 2), entry.3, entry.2, "33 hobbies. how many do you have?", view: view)
  }
}

/// One bar for each thing that happens in Claude Code.
private func withClaude(_ film: Film) {
  var lines: [(String, Int)] = [("> fix the bug", 0xE8E6E3)]
  let steps: [(Moment, Int, (String, Int), String, String)] = [
    (.writeCode, 40, ("⏺ Editing App.swift", 0xF0A37F), "CODES WITH CLAUDE", "moral support, typed"),
    (.testsFail, 30, ("✘ 3 tests failed", 0xFF7A70), "TESTS FAIL", "it takes it personally"),
    (.testsPass, 20, ("✔ all tests passed", 0x6FD68F), "TESTS PASS", "it takes full credit"),
  ]
  for (i, step) in steps.enumerated() {
    let pet = scriptPet()
    pet.start(step.0)
    pet.style = Style(accessory: step.0.accessory ?? .none)
    for _ in 0..<step.1 { pet.tick(cursor: nowhere, idleSeconds: 5) }
    lines.append(step.2)
    let view = Camera(zoom: 4.7, focus: NSPoint(x: pet.x + pet.width / 2 - 95, y: pet.area.minY))
    let shown = lines
    let from = 48 + i * 4
    shot(film, pet, span(from, from + 4), .slate, step.3, step.4, view: view, over: { _, _ in terminal(shown) })
  }
  permissionShot(film, span(60, 64), lines, "ALLOW? ONE CLICK.", "right from the pet")
}

private func ending(_ film: Film, _ length: Int) {
  let pet = scriptPet()
  pet.start(.ball)
  pet.style = Style()
  film.cut()
  let view = Camera(zoom: 4.2, focus: NSPoint(x: pet.x + pet.width / 2, y: pet.area.minY))
  for t in 0..<length {
    pet.tick(cursor: nowhere, idleSeconds: 5)
    film.add {
      backdrop(.brick)
      drawPet(pet, view)
      caption("CLAUDE PET", "get one. it can't get enough of you.", age: t)
      box(CGRect(x: 660, y: 920, width: 600, height: 90), color(0x101114), radius: 18)
      text("$ ./install.sh", CGPoint(x: 960, y: 965), 46, color(0x6FD68F))
      text("a fan-made mascot, not an official Anthropic product", CGPoint(x: 960, y: 1048), 24, color(0xFFF6E8, 0.7))
    }
  }
}
