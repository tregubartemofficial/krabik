import Cocoa

/// The toys, and the pet that waits, runs, carries and gives back, taken from the real simulation.
/// Run: ClaudePet --preview-toys out.png
func writeToyPreview(to path: String) {
  let room = NSSize(width: 260, height: 170)
  var shots: [NSImage] = []
  for kind in ToyKind.allCases {
    let pet = Pet(progress: Progress(store: nil))
    let area = pet.area
    pet.nextActivity = .max
    pet.nextMicro = .max
    pet.roaming.nextMove = .max
    let cursor = NSPoint(x: area.midX - 300, y: area.minY + 60)
    func run(_ count: Int) { for _ in 0..<count { pet.tick(cursor: cursor, idleSeconds: 5) } }
    func shoot() {
      guard let toy = pet.toy else { exit(1) }
      let frame = pet.window.frame
      let corner = NSPoint(x: frame.midX - room.width / 2, y: frame.midY - room.height / 2)
      // Drawn at once, because the simulation goes on.
      let picture = NSImage(size: room, flipped: false) { rect in
        NSColor(srgbRed: 0.36, green: 0.5, blue: 0.62, alpha: 1).setFill()
        rect.fill()
        for window in [pet.window, toy.window] {
          let view = window.contentView!
          let image = NSImage(size: view.bounds.size, flipped: true) { _ in
            view.draw(view.bounds)
            return true
          }
          image.draw(
            at: NSPoint(x: window.frame.minX - corner.x, y: window.frame.minY - corner.y),
            from: .zero, operation: .sourceOver, fraction: 1)
        }
        return true
      }
      guard let data = picture.tiffRepresentation, let still = NSImage(data: data) else { exit(1) }
      shots.append(still)
    }
    run(2)
    pet.bring(kind)
    run(14); shoot()
    run(60)
    guard let toy = pet.toy else { exit(1) }
    toy.grab(at: NSPoint(x: toy.x, y: toy.y))
    toy.vx = 9
    toy.vy = 9
    toy.release()
    run(12); shoot()
    for _ in 0..<600 where !toy.isCarried { run(1) }
    run(14); shoot()
    for _ in 0..<600 where toy.isCarried { run(1) }
    run(20); shoot()
  }
  let sheet = NSImage(size: NSSize(width: room.width * 4, height: room.height * 3), flipped: false) {
    rect in
    for (i, shot) in shots.enumerated() {
      shot.draw(
        in: NSRect(
          x: CGFloat(i % 4) * room.width, y: rect.height - CGFloat(i / 4 + 1) * room.height,
          width: room.width - 4, height: room.height - 4))
    }
    return true
  }
  guard let tiff = sheet.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
    let png = bitmap.representation(using: .png, properties: [:])
  else { exit(1) }
  do { try png.write(to: URL(fileURLWithPath: path)) } catch { exit(1) }
}
