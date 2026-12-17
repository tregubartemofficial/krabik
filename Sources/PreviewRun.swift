import Cocoa

/// The hidden game: day and night, to the right and to the left, drawn from the rules.
/// Run: ClaudePet --preview-run out.png
func writeRunPreview(to path: String) {
  let room = NSSize(width: CGFloat(Int(CactusTrack.length) + CactusTrack.back) * pixel, height: CGFloat(CactusTrack.rows) * pixel)
  func shot(side: Int, isNight: Bool, jumps: Bool) -> NSImage {
    let pet = Pet(progress: Progress(store: nil))
    pet.x = side > 0 ? pet.area.minX + 100 : pet.area.maxX - 100 - pet.width
    pet.startCactusRun()
    let cursor = NSPoint(x: pet.area.midX, y: pet.area.maxY)
    for _ in 0..<5 { pet.tick(cursor: cursor, idleSeconds: 5) }
    guard var run = pet.cactus?.run else { exit(1) }
    run.obstacles = [
      Obstacle(kind: .small, x: 30), Obstacle(kind: .tall, x: 60), Obstacle(kind: .lowBird, x: 84),
      Obstacle(kind: .pair, x: 108), Obstacle(kind: .highBird, x: 135),
    ]
    pet.cactus?.run = run
    if jumps { pet.pressCactusRun() }
    for _ in 0..<7 { pet.tick(cursor: cursor, idleSeconds: 5) }
    guard let run = pet.cactus?.run else { exit(1) }
    let track = CactusTrack(x: pet.x, ground: pet.area.minY, side: side, run: run, isNight: isNight)
    track.show(run, record: 1234, part: 1)
    let picture = NSImage(size: room, flipped: false) { _ in
      track.view.draw(track.view.bounds)
      let image = NSImage(size: pet.view.bounds.size, flipped: true) { _ in
        pet.view.draw(pet.view.bounds)
        return true
      }
      image.draw(
        at: NSPoint(
          x: pet.window.frame.minX - track.window.frame.minX,
          y: pet.window.frame.minY - track.window.frame.minY),
        from: .zero, operation: .sourceOver, fraction: 1)
      return true
    }
    guard let data = picture.tiffRepresentation, let still = NSImage(data: data) else { exit(1) }
    return still
  }
  let shots = [
    shot(side: 1, isNight: false, jumps: false), shot(side: 1, isNight: true, jumps: true),
    shot(side: -1, isNight: false, jumps: true), shot(side: -1, isNight: true, jumps: false),
  ]
  let sheet = NSImage(size: NSSize(width: room.width, height: (room.height + 8) * 4), flipped: false) { rect in
    NSColor(srgbRed: 0.36, green: 0.5, blue: 0.62, alpha: 1).setFill()
    rect.fill()
    for (i, shot) in shots.enumerated() {
      shot.draw(at: NSPoint(x: 0, y: rect.height - CGFloat(i + 1) * (room.height + 8)), from: .zero, operation: .sourceOver, fraction: 1)
    }
    return true
  }
  guard let tiff = sheet.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
    let png = bitmap.representation(using: .png, properties: [:])
  else { exit(1) }
  do { try png.write(to: URL(fileURLWithPath: path)) } catch { exit(1) }
}
