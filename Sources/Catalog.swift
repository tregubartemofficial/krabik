import Cocoa

// Pictures of every animation with its name, one file for each group.
// Run: ClaudePet --catalog docs/animations

/// Frames of a usual scene. A story can have more.
private let frameCount = 6
private let unit: CGFloat = 3

private struct Strip {
  var title: String
  var frames: [Canvas]
}

func writeCatalog(to folder: String) {
  let url = URL(fileURLWithPath: folder, isDirectory: true)
  do { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true) } catch {
    print(error.localizedDescription)
    exit(1)
  }
  var pages: [(file: String, strips: [Strip])] = [
    ("1-activities", Activity.allCases.map(strip)),
  ]
  for (i, group) in MomentGroup.allCases.enumerated() {
    let name = group.rawValue.lowercased().replacingOccurrences(of: " ", with: "-")
    pages.append(("\(i + 2)-\(name)", Moment.allCases.filter { $0.group == group }.map(strip)))
  }
  pages.append(("7-moods", Mood.allCases.map(strip)))
  // The scenes of the menu are on the other pages.
  pages.append(("8-moves", Pet.moves.filter { !["Snus", "Bulbulator"].contains($0) }.map(strip)))
  for page in pages {
    let file = url.appendingPathComponent(page.file + ".png")
    write(page.strips, to: file)
    print("\(file.path): \(page.strips.count)")
  }
}

private func quietPet() -> Pet {
  let pet = Pet(progress: Progress(store: nil))
  pet.nextActivity = .max
  pet.nextMicro = .max
  pet.roaming.nextMove = .max
  pet.nextChange = .max
  pet.walking = false
  pet.dir = 1
  return pet
}

private let far = NSPoint(x: -9999, y: -9999)
private let arrowArt = ["E.....", "EE....", "EXE...", "EXXE..", "EXXXE.", "EXXEEE", "EEXE..", "..EE.."]

/// The frames that tell the story, where equal distances would miss them.
private let storyMoments: [Moment: [Int]] = [
  .grabCursor: [10, 34, 49, 80, 137, 170, 220], .jumpForCursor: [6, 11, 15, 23, 41, 60],
  .laserPlay: [4, 30, 60, 80, 100, 125], .leanSleep: [60, 120, 180, 208, 220, 235],
  .hideBox: [8, 34, 47, 54, 90, 130, 226, 252],
  .highFive: [10, 20, 45, 50, 56, 70],
]
private let storyActivities: [Activity: [Int]] = [
  .skate: [20, 34, 50, 190, 280, 372, 420, 434], .weights: [112, 128, 145, 158, 175, 195],
  .fishing: [44, 58, 78, 88, 97, 125],
]
private let storyMoves = ["Jump": [2, 7, 14, 21, 30, 37]]

/// Where a person would hold the cursor in this game, in points from the corner of the pet.
private func playedCursor(_ moment: Moment, _ t: Int, _ pet: Pet, _ start: NSPoint) -> NSPoint {
  func at(_ col: Double, _ row: Double) -> NSPoint {
    NSPoint(x: start.x + CGFloat(col) * pixel, y: start.y + CGFloat(row) * pixel)
  }
  switch moment {
  case .grabCursor:
    // Is caught, pulls away, and is free after a while.
    if pet.momentFreed != nil { return at(32, 12) }
    return at(27 + (pet.momentHit == nil ? 0 : sin(Double(t) * 0.5) * 3), 7)
  case .jumpForCursor: return at(8, t < 45 ? 31 : 22)
  case .leanSleep: return t < 200 ? at(21, 6) : at(30, 22)
  case .laserPlay: return at(t < 50 ? 14 + sin(Double(t) * 0.2) * 14 : 14, 1)
  case .highFive: return t < 40 ? at(60, 10) : at(21, 13)
  default: return at(27, 10)
  }
}

/// `times` are the frames to show. The cursor is drawn when a scene needs one.
private func film(
  _ pet: Pet, _ length: Int, _ times: [Int]? = nil, cursor: ((Int) -> NSPoint)? = nil,
  _ fix: (Int, Scene) -> Scene = { $1 }
) -> [Canvas] {
  let times = times ?? (0..<frameCount).map { length * (2 * $0 + 1) / (2 * frameCount) }
  var frames: [Canvas] = []
  for t in 0..<length {
    let point = cursor?(t)
    pet.tick(cursor: point ?? far, idleSeconds: 5)
    guard times.contains(t) else { continue }
    var scene = fix(t, pet.currentScene)
    scene.moon = false
    // The hat of the night and the scarf of the winter would be on every picture.
    if scene.prop == nil && scene.moment == nil { scene.accessory = .none }
    scene.worn = .none
    scene.scarf = Scarf()
    var canvas = render(scene)
    if let point {
      canvas.stamp(
        arrowArt, mascotLeft + Int((point.x - pet.x) / pixel), groundRow - Int((point.y - pet.y) / pixel))
    }
    frames.append(canvas)
  }
  return frames
}

private func strip(_ activity: Activity) -> Strip {
  let pet = quietPet()
  pet.start(activity)
  pet.style = Style()
  // A ride with a manual, a kickflip and a shove-it.
  pet.seed = activity == .skate ? 242 : 1
  return Strip(title: activity.menuTitle, frames: film(pet, activity.duration, storyActivities[activity]))
}

private func strip(_ moment: Moment) -> Strip {
  let pet = quietPet()
  pet.start(moment, aim: 1)
  pet.style = Style(accessory: moment.accessory ?? (moment == .tossCup ? .cup : .none))
  let length = moment.isLoop ? 400 : moment.duration
  let start = NSPoint(x: pet.x, y: pet.floor)
  let cursor = moment.group == .cursor ? { (t: Int) in playedCursor(moment, t, pet, start) } : nil
  if let cursor { pet.cursorMemory.anchor = cursor(0) }
  let frames = film(pet, length, storyMoments[moment], cursor: cursor) { t, scene in
    if scene.moment == moment { return scene }
    // Games with the cursor stop without one, so the rest is drawn directly.
    let hit = moment == .highFive ? 30 : nil
    var still = momentScene(moment, MomentCtx(t: t, dir: 1, aim: 1, aimUp: false, hit: hit))
    still.accessory = moment.accessory ?? .none
    return still
  }
  return Strip(title: moment.menuTitle, frames: frames)
}

private func strip(_ mood: Mood) -> Strip {
  let pet = quietPet()
  pet.setMood(mood)
  pet.isSpeaking = true
  return Strip(title: "\(mood)".prefix(1).uppercased() + "\(mood)".dropFirst(), frames: film(pet, 150))
}

private func strip(_ move: String) -> Strip {
  let pet = quietPet()
  for _ in 0..<5 { pet.tick(cursor: NSPoint(x: -9999, y: -9999), idleSeconds: 5) }
  pet.perform(move)
  return Strip(title: move, frames: film(pet, ["Jump": 45, "Wave": 60, "Jetpack": 60][move] ?? 120, storyMoves[move]))
}

private func write(_ strips: [Strip], to url: URL) {
  let columns = 2
  let cell = NSSize(width: CGFloat(canvasCols) * unit, height: CGFloat(canvasRows) * unit)
  let gap: CGFloat = 16
  let title: CGFloat = 26
  let card = NSSize(width: cell.width * CGFloat(strips.map(\.frames.count).max() ?? frameCount), height: cell.height + title)
  let rows = (strips.count + columns - 1) / columns
  let width = Int(CGFloat(columns) * (card.width + gap) + gap)
  let height = Int(CGFloat(rows) * (card.height + gap) + gap)
  // A bitmap of its own keeps the size the same on every display.
  guard
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0),
    let base = NSGraphicsContext(bitmapImageRep: bitmap)
  else { exit(1) }
  base.cgContext.translateBy(x: 0, y: CGFloat(height))
  base.cgContext.scaleBy(x: 1, y: -1)
  NSGraphicsContext.current = NSGraphicsContext(cgContext: base.cgContext, flipped: true)
  NSColor(white: 0.12, alpha: 1).setFill()
  NSRect(x: 0, y: 0, width: width, height: height).fill()
  for (i, strip) in strips.enumerated() {
    let x = gap + CGFloat(i % columns) * (card.width + gap)
    let y = gap + CGFloat(i / columns) * (card.height + gap)
    NSColor(white: 0.2, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(origin: NSPoint(x: x, y: y), size: card), xRadius: 8, yRadius: 8).fill()
    NSAttributedString(
      string: strip.title,
      attributes: [.font: NSFont.boldSystemFont(ofSize: 16), .foregroundColor: NSColor.white]
    ).draw(at: NSPoint(x: x + 10, y: y + 5))
    for (k, frame) in strip.frames.enumerated() {
      let origin = NSPoint(x: x + CGFloat(k) * cell.width, y: y + title)
      NSColor(white: 0.32, alpha: 1).setFill()
      NSRect(x: origin.x, y: origin.y + CGFloat(groundRow) * unit, width: cell.width, height: 1).fill()
      paint(frame, at: origin, unit: unit)
    }
  }
  NSGraphicsContext.current = nil
  guard let png = bitmap.representation(using: .png, properties: [:]) else { exit(1) }
  do { try png.write(to: url) } catch { exit(1) }
}
