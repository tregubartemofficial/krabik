import Cocoa

/// A pretend desktop: the real simulation runs on it, without looking at the user's windows.
final class FakeDesk {
  var windows: [DeskWindow]

  init(_ windows: [DeskWindow]) { self.windows = windows }

  func connect(_ pet: Pet) {
    pet.roaming.read = { [unowned self] in self.windows }
    pet.roaming.frame = { [unowned self] id in self.windows.first { $0.id == id }?.frame }
    pet.roaming.nextMove = .max
  }
}

/// The pet on and behind windows: sitting, leaping, ducking, peeking, calling the user.
/// Run: Krabik --preview-windows out.png
func writeWindowPreview(to path: String) {
  let far = NSPoint(x: -9999, y: -9999)
  let area = (NSScreen.main ?? NSScreen.screens[0]).visibleFrame
  let room = NSSize(width: 260, height: 170)
  var shots: [NSImage] = []

  func shoot(_ pet: Pet, _ desk: FakeDesk) {
    let view = pet.view
    let frame = pet.window.frame
    let corner = NSPoint(x: frame.midX - room.width / 2, y: frame.midY - room.height / 2)
    let windows = desk.windows
    // Drawn at once: the pet and the windows move on before the sheet is made.
    let sprite = NSImage(size: frame.size, flipped: true) { _ in
      view.draw(view.bounds)
      return true
    }
    guard let data = sprite.tiffRepresentation, let still = NSImage(data: data) else { exit(1) }
    shots.append(
      NSImage(size: room, flipped: false) { rect in
        NSColor(srgbRed: 0.36, green: 0.5, blue: 0.62, alpha: 1).setFill()
        rect.fill()
        NSColor(white: 0.1, alpha: 1).setFill()
        for side in [NSRect(x: area.minX - 900, y: -900, width: 900, height: 9000),
          NSRect(x: area.maxX, y: -900, width: 900, height: 9000)] {
          side.offsetBy(dx: -corner.x, dy: -corner.y).fill()
        }
        for window in windows.reversed() {
          let shape = window.frame.offsetBy(dx: -corner.x, dy: -corner.y)
          NSColor(white: window.isActive ? 0.95 : 0.75, alpha: 1).setFill()
          shape.fill()
          NSColor(white: window.isActive ? 0.8 : 0.65, alpha: 1).setFill()
          NSRect(x: shape.minX, y: shape.maxY - 28, width: shape.width, height: 28).fill()
        }
        still.draw(
          in: NSRect(
            origin: NSPoint(x: frame.minX - corner.x, y: frame.minY - corner.y), size: frame.size))
        return true
      })
  }
  func run(_ pet: Pet, _ count: Int) { for _ in 0..<count { pet.tick(cursor: far, idleSeconds: 5) } }

  let first = NSRect(x: area.minX + 200, y: area.minY + 200, width: 420, height: 300)
  let second = NSRect(x: area.maxX - 620, y: area.minY + 120, width: 420, height: 260)
  let desk = FakeDesk([
    DeskWindow(id: 1, frame: first, isActive: true), DeskWindow(id: 2, frame: second),
  ])
  let pet = Pet(progress: Progress(store: nil))
  desk.connect(pet)
  run(pet, 2)
  pet.leap(to: pet.roaming.ledges[0])
  run(pet, 16); shoot(pet, desk)
  run(pet, 80); shoot(pet, desk)
  pet.hideBehind()
  run(pet, 30); shoot(pet, desk)
  for _ in 0..<200 where pet.roaming.hide?.side == .top { run(pet, 1) }
  for _ in 0..<200 where pet.roaming.hide?.out != 11 { run(pet, 1) }
  run(pet, 2); shoot(pet, desk)
  for _ in 0..<600 where pet.roaming.perch == nil { run(pet, 1) }
  pet.roaming.isClaudeWaiting = true
  for _ in 0..<600 where !pet.isSettled { run(pet, 1) }
  run(pet, 40); shoot(pet, desk)
  pet.setMood(.reminding)
  run(pet, 40); shoot(pet, desk)
  pet.endTalk()
  pet.roaming.isClaudeWaiting = false
  for _ in 0..<600 where pet.roaming.perch == nil { run(pet, 1) }
  run(pet, 30); shoot(pet, desk)

  // A window that fills the screen: the pet looks in from the side of the screen.
  desk.windows = [DeskWindow(id: 3, frame: area, isActive: true)]
  run(pet, 400)
  pet.roaming.isClaudeWaiting = true
  for _ in 0..<600 where !pet.isSettled { run(pet, 1) }
  run(pet, 40); shoot(pet, desk)

  let columns = 4
  let rows = (shots.count + columns - 1) / columns
  let sheet = NSImage(
    size: NSSize(width: room.width * CGFloat(columns), height: room.height * CGFloat(rows)),
    flipped: false
  ) { rect in
    for (i, shot) in shots.enumerated() {
      shot.draw(
        in: NSRect(
          x: CGFloat(i % columns) * room.width,
          y: rect.height - CGFloat(i / columns + 1) * room.height,
          width: room.width - 4, height: room.height - 4))
    }
    return true
  }
  guard let tiff = sheet.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
    let png = bitmap.representation(using: .png, properties: [:])
  else { exit(1) }
  do { try png.write(to: URL(fileURLWithPath: path)) } catch { exit(1) }
}

/// The sign with the Claude Code chats. Run: Krabik --preview-status out.png
func writeStatusPreview(to path: String) {
  let now = Date().timeIntervalSince1970
  func chat(_ project: String, _ state: ClaudeSession.State, _ action: CodeAction, _ minutes: Double)
    -> ClaudeSession
  {
    let time = now - minutes * 60
    let event = ClaudeEvent(event: "Preview", project: project, session: project, time: time)
    return ClaudeSession(state: state, last: event, since: time, action: action)
  }
  let strip = StatusStrip(pet: Pet(progress: Progress(store: nil)))
  strip.show(
    [
      chat("web-shop", .waiting, .code, 2), chat("krabik", .working, .testStarted, 3),
      chat("api", .working, .planning, 0), chat("docs", .working, .read, 12),
      chat("infra", .working, .deployStarted, 1),
    ], now: now)
  savePicture(of: strip.bubble, to: path)
}
