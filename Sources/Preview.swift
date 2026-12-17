import Cocoa

/// A contact sheet of the moments of one group: three frames each.
/// Run: Krabik --preview-moments out.png  (GROUP=micro|cursor|code|rare|world, STYLE=1 for random layers)
func writeMomentPreview(to path: String) {
  let environment = ProcessInfo.processInfo.environment
  let wanted = environment["GROUP"] ?? "micro"
  let moments = Moment.allCases.filter { $0.group.rawValue.lowercased().hasPrefix(wanted) || "\($0.group)" == wanted }
  var shots: [Canvas] = []
  for m in moments {
    let length = m.isLoop ? 400 : m.duration
    for fraction in [0.25, 0.55, 0.85] {
      let t = Int(Double(length) * fraction)
      var scene = momentScene(m, MomentCtx(t: t, dir: 1, aim: 1, aimUp: false, hit: m == .highFive ? 30 : nil))
      if environment["STYLE"] != nil {
        let style = Style.roll()
        applyPose(style.pose, to: &scene, ticks: t)
        scene.accessory = m.accessory ?? style.accessory
      } else if let forced = m.accessory {
        scene.accessory = forced
      }
      shots.append(render(scene))
    }
  }
  sheet(shots, columns: 6, to: path)
}

func writeActivityPreview(to path: String) {
  let environment = ProcessInfo.processInfo.environment
  let wanted = environment["ACTIVITY"]
  var shots: [Canvas] = []
  for activity in Activity.allCases where wanted == nil || activity.rawValue.lowercased().contains(wanted!.lowercased()) {
    let seeds = Int(environment["SEEDS"] ?? "1") ?? 1
    for seed in 0..<seeds {
      for fraction in [0.1, 0.3, 0.5, 0.7, 0.9, 0.97] {
        let t = Int(Double(activity.duration) * fraction)
        var scene = activityScene(activity, t: t, dir: 1, seed: seed * 7 + 1)
        scene.variant = seed * 7 + 1
        shots.append(render(scene))
      }
    }
  }
  sheet(shots, columns: 6, to: path)
}

func sheet(_ shots: [Canvas], columns: Int, to path: String) {
  let cell = NSSize(width: CGFloat(canvasCols) * pixel, height: CGFloat(canvasRows) * pixel)
  let rows = (shots.count + columns - 1) / columns
  let image = NSImage(
    size: NSSize(width: cell.width * CGFloat(columns), height: cell.height * CGFloat(rows)),
    flipped: true
  ) { rect in
    NSColor(white: 0.15, alpha: 1).setFill()
    rect.fill()
    NSColor(white: 0.3, alpha: 1).setFill()
    for (i, shot) in shots.enumerated() {
      let origin = NSPoint(x: CGFloat(i % columns) * cell.width, y: CGFloat(i / columns) * cell.height)
      NSRect(x: origin.x, y: origin.y + CGFloat(groundRow) * pixel, width: cell.width, height: pixel).fill()
      paint(shot, at: origin)
    }
    return true
  }
  guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
    let png = bitmap.representation(using: .png, properties: [:])
  else { exit(1) }
  do { try png.write(to: URL(fileURLWithPath: path)) } catch { exit(1) }
}

/// Frames of one scene at equal steps.
/// Run: Krabik --preview-scene out.png  (SCENE=bulbulator or SCENE="Take a photo", STEP=12, SEED=1)
func writeScenePreview(to path: String) {
  let environment = ProcessInfo.processInfo.environment
  let name = environment["SCENE"] ?? "bulbulator"
  let step = max(1, Int(environment["STEP"] ?? "") ?? 12)
  let pet = Pet(progress: Progress(store: nil))
  pet.nextActivity = .max
  pet.nextMicro = .max
  pet.roaming.nextMove = .max
  let length: Int
  if let moment = Moment(rawValue: name) {
    pet.start(moment, aim: 1)
    length = moment.duration
  } else {
    let activity = Activity(rawValue: name) ?? .hookah
    pet.start(activity)
    length = activity.duration
  }
  pet.style = Style()
  if let seed = environment["SEED"].flatMap(Int.init) { pet.seed = seed }
  var shots: [Canvas] = []
  for i in 0..<(length + Transition.carryTicks + 4) {
    pet.tick(cursor: NSPoint(x: -9999, y: -9999), idleSeconds: 5)
    // The way out of the back and the way in are short, so they get more frames.
    if i % step == 0 || ((i < 24 || i > length) && i % 4 == 0) { shots.append(render(pet.view.scene)) }
  }
  sheet(shots, columns: 8, to: path)
}

/// Consecutive frames of one change of scene: walk, start an activity, get interrupted or stop.
/// Run: Krabik --preview-change out.png  (ACTIVITY=Coffee)
func writeChangePreview(to path: String) {
  let wanted = ProcessInfo.processInfo.environment["ACTIVITY"] ?? "Code on a laptop"
  let pet = Pet(progress: Progress(store: nil))
  let far = NSPoint(x: -9999, y: -9999)
  var shots: [Canvas] = []
  func run(_ count: Int, every step: Int) {
    for i in 0..<count {
      pet.tick(cursor: far, idleSeconds: 5)
      if i % step == 0 { shots.append(render(pet.view.scene)) }
    }
  }
  pet.nextChange = 9999
  pet.dir = 1
  run(24, every: 2)
  let activity = Activity(rawValue: wanted) ?? .laptop
  pet.start(activity)
  run(36, every: 2)
  pet.stopActivity()
  run(24, every: 2)
  pet.start(activity)
  run(40, every: 10)
  pet.jump()
  run(16, every: 2)
  sheet(shots, columns: 6, to: path)
}

/// Every second frame of the scarf: put on and taken off by hand, then with busy hands.
/// Run: Krabik --preview-scarf out.png
func writeScarfPreview(to path: String) {
  var shots: [Canvas] = []
  for isFree in [true, false] {
    var scarf = Scarf()
    var transition = Transition()
    var dropped: Scene?
    for i in 0..<96 {
      var scene = Scene()
      if isFree { scarf.pose(&scene) }
      scene = transition.apply(scene, kind: .idle, dropped: &dropped)
      scarf.step(wanted: i < 64, isFree: isFree, canStart: true)
      scene.scarf = scarf
      if i % 2 == 0 { shots.append(render(scene)) }
    }
  }
  sheet(shots, columns: 8, to: path)
}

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

func writeChatPreview(to path: String) {
  let environment = ProcessInfo.processInfo.environment
  let chat = Chat(pet: Pet(progress: Progress(store: nil)), store: Store(file: nil),
    health: Health(file: nil))
  chat.show(environment["REPLY"] ?? "Привіт! Я тут клацаю клешнями по твоєму Dock.")
  if let draft = environment["DRAFT"] { chat.input.stringValue = draft }
  if let note = environment["NOTE"] { chat.noteURL = URL(fileURLWithPath: note) }
  if let news = environment["NEWS"] {
    let titles = (environment["BUTTONS"] ?? "Dismiss").components(separatedBy: ",")
    chat.showNews(
      Chat.News(
        text: news, isPlain: true,
        choices: titles.enumerated().map { Chat.Choice(title: $1, isPrimary: $0 == 0) }))
  }
  if environment["BELOW"] != nil { chat.pet.y = chat.pet.area.maxY - chat.pet.height }
  chat.reveal()
  savePicture(of: chat.bubble, to: path)
}

func writeFormPreview(to path: String) {
  var profile = HealthProfile()
  profile.weight = 75
  savePicture(of: HealthForm(profile) { _ in }.content, to: path)
}

func writeReaderPreview(to path: String) {
  let reader = Reader()
  let text = "A long answer with [a link](https://example.com).\n\n"
  reader.fill(RichText.make(String(repeating: text, count: 20)))
  savePicture(of: reader.window.contentView!, to: path)
}

/// One picture for each page: out.png gives out-1.png, out-2.png...
@MainActor func writeTourPreview(to path: String) {
  let pages = Main.delegate.tourPages()
  let tour = Tour(pages)
  let base = (path as NSString).deletingPathExtension
  for page in pages.indices {
    tour.turn(to: page)
    savePicture(of: tour.window.contentView!, to: "\(base)-\(page + 1).png")
  }
}

/// One picture for each tab: out.png gives out-general.png, out-scenes.png...
@MainActor func writeSettingsPreview(to path: String) {
  let settings = SettingsWindow(Main.delegate)
  let base = (path as NSString).deletingPathExtension
  for tab in SettingsTab.allCases {
    settings.select(tab)
    // SwiftUI lays out its views on the next turns of the run loop.
    RunLoop.main.run(until: Date().addingTimeInterval(0.3))
    savePicture(of: settings.window.contentView!, to: "\(base)-\(tab.rawValue.lowercased()).png")
  }
}

/// For check.sh: the file is a picture and has something drawn on it.
func isPicture(at path: String) -> Bool {
  guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
    let bitmap = NSBitmapImageRep(data: data), bitmap.pixelsWide > 1, bitmap.pixelsHigh > 1
  else { return false }
  let first = bitmap.colorAt(x: 0, y: 0)
  for y in stride(from: 0, to: bitmap.pixelsHigh, by: 3) {
    for x in stride(from: 0, to: bitmap.pixelsWide, by: 3)
    where bitmap.colorAt(x: x, y: y) != first { return true }
  }
  return false
}

private func savePicture(of view: NSView, to path: String) {
  view.layoutSubtreeIfNeeded()
  guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { exit(1) }
  view.cacheDisplay(in: view.bounds, to: bitmap)
  guard let png = bitmap.representation(using: .png, properties: [:]) else { exit(1) }
  do { try png.write(to: URL(fileURLWithPath: path)) } catch { exit(1) }
}

/// The window of the disk image, 600 x 380 points at double size: the pet shows where to drag.
func writeDiskImageBackground(to path: String) {
  let size = NSSize(width: 600, height: 380)
  let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: 1200, pixelsHigh: 760, bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
    bytesPerRow: 0, bitsPerPixel: 0)!
  bitmap.size = size
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
  NSColor(srgbRed: 0.98, green: 0.96, blue: 0.93, alpha: 1).setFill()
  NSRect(origin: .zero, size: size).fill()
  let ink = NSColor(srgbRed: 0.24, green: 0.2, blue: 0.18, alpha: 1)
  func write(_ text: String, size points: CGFloat, weight: NSFont.Weight, y: CGFloat) {
    let line = NSAttributedString(
      string: text,
      attributes: [.font: NSFont.systemFont(ofSize: points, weight: weight), .foregroundColor: ink])
    line.draw(at: NSPoint(x: (size.width - line.size().width) / 2, y: y))
  }
  write("Drag me to Applications", size: 22, weight: .bold, y: 322)
  write("Then open Krabik from there", size: 13, weight: .regular, y: 298)
  // Without an Apple developer account macOS blocks the first start, so the window says what to do.
  if ProcessInfo.processInfo.environment["NOTARY_KEY"] == nil {
    write("macOS blocks the first start? Click Done, then open", size: 12, weight: .regular, y: 50)
    write(
      "System Settings → Privacy & Security → Open Anyway", size: 12, weight: .semibold, y: 32)
  }
  // A pixel arrow between the two icons.
  ink.withAlphaComponent(0.55).setFill()
  for step in 0..<10 where step % 2 == 0 {
    NSRect(x: 252 + CGFloat(step) * 8, y: 186, width: 8, height: 8).fill()
  }
  for step in -2...2 {
    NSRect(x: 340 - CGFloat(abs(step)) * 8, y: 186 + CGFloat(step) * 8, width: 8, height: 8).fill()
  }
  NSGraphicsContext.restoreGraphicsState()
  guard let png = bitmap.representation(using: .png, properties: [:]),
    (try? png.write(to: URL(fileURLWithPath: path))) != nil
  else { exit(1) }
}

func writeIcon(to folder: String) {
  let canvas = render(Scene())
  for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
      let side = size * scale
      let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
      NSGraphicsContext.saveGraphicsState()
      NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
      let full = CGFloat(side)
      let plate = NSRect(x: 0, y: 0, width: full, height: full).insetBy(
        dx: full * 0.1, dy: full * 0.1)
      palette["C"]!.setFill()
      NSBezierPath(roundedRect: plate, xRadius: full * 0.18, yRadius: full * 0.18).fill()
      let cell = max(0.5, (full * 0.64 / CGFloat(mascotCols) * 2).rounded(.down) / 2)
      let left = (full - cell * CGFloat(mascotCols)) / 2
      let bottom = (full - cell * 12) / 2
      for row in (groundRow - 12)..<groundRow {
        for col in 0..<mascotCols {
          guard let color = palette[canvas.cells[row][mascotLeft + col]] else { continue }
          color.setFill()
          NSRect(
            x: left + CGFloat(col) * cell, y: bottom + CGFloat(groundRow - 1 - row) * cell,
            width: cell, height: cell
          ).fill()
        }
      }
      NSGraphicsContext.restoreGraphicsState()
      let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
      try? bitmap.representation(using: .png, properties: [:])?
        .write(to: URL(fileURLWithPath: folder).appendingPathComponent(name))
    }
  }
}
