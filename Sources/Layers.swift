import Cocoa
import IOKit.ps
import Network

// MARK: - The world around the pet: time, season, battery, network

enum Season { case winter, spring, summer, autumn }

final class World {
  static let shared = World()

  private(set) var hour = 12
  private(set) var weekday = 2
  private(set) var month = 6
  private(set) var day = 1
  private(set) var onBattery = false
  private(set) var battery = 100
  private(set) var online = true
  private var offlineSince: Date?
  private let monitor = NWPathMonitor()
  private var installDate: Date

  init() {
    let saved = Settings.defaults.object(forKey: "installDate") as? Date
    installDate = saved ?? Date()
    if saved == nil { Settings.defaults.set(installDate, forKey: "installDate") }
    monitor.pathUpdateHandler = { [weak self] path in
      DispatchQueue.main.async {
        guard let self else { return }
        let now = path.status == .satisfied
        if !now && self.online { self.offlineSince = Date() }
        if now { self.offlineSince = nil }
        self.online = now
      }
    }
    monitor.start(queue: DispatchQueue(label: "krabik.network"))
    refresh()
  }

  func refresh() {
    let parts = Calendar.current.dateComponents([.hour, .weekday, .month, .day], from: Date())
    hour = parts.hour ?? 12
    weekday = parts.weekday ?? 2
    month = parts.month ?? 6
    day = parts.day ?? 1
    readBattery()
  }

  private func readBattery() {
    onBattery = false
    battery = 100
    guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
      let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
    else { return }
    for source in list {
      guard
        let found = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue()
          as? [String: Any],
        let capacity = found[kIOPSCurrentCapacityKey] as? Int
      else { continue }
      battery = capacity
      onBattery = (found[kIOPSPowerSourceStateKey] as? String) == kIOPSBatteryPowerValue
    }
  }

  var isNight: Bool { hour >= 22 || hour < 6 }
  var isMorning: Bool { (6..<10).contains(hour) }
  var isFridayEvening: Bool { weekday == 6 && (17..<23).contains(hour) }
  var lowBattery: Bool { onBattery && battery <= 20 }
  var isOffline: Bool { offlineSince.map { Date().timeIntervalSince($0) > 20 } ?? false }

  var season: Season {
    switch month {
    case 12, 1, 2: return .winter
    case 3, 4, 5: return .spring
    case 6, 7, 8: return .summer
    default: return .autumn
    }
  }

  /// True on the yearly anniversary of the day the app was first started, once per year.
  var isBirthday: Bool {
    let parts = Calendar.current.dateComponents([.year, .month, .day], from: installDate)
    let year = Calendar.current.component(.year, from: Date())
    guard parts.month == month, parts.day == day, let first = parts.year, year > first
    else { return false }
    return Settings.defaults.integer(forKey: "birthdayYear") != year
  }

  var age: Int {
    Calendar.current.component(.year, from: Date())
      - Calendar.current.component(.year, from: installDate)
  }

  func markBirthday() {
    Settings.defaults.set(Calendar.current.component(.year, from: Date()), forKey: "birthdayYear")
  }
}

// MARK: - Three layers: pose + accessory + effect

enum Pose: CaseIterable { case normal, sleepy, happy, angry, thoughtful }

enum Accessory: CaseIterable {
  case none, glasses, headphones, scarf, nightcap, detective, helmet, goggles, cup, headband, pencil
}

enum Effect: CaseIterable {
  case none, steam, smoke, notes, dust, sparkles, fireflies, rain, snow, leaves, hearts, bubbles
}

struct Style {
  var pose: Pose = .normal
  var accessory: Accessory = .none
  var effect: Effect = .none

  /// A random mix of the three layers. The world nudges the odds: night, winter, autumn, Friday.
  static func roll(_ world: World = .shared) -> Style {
    var style = Style()
    if Int.random(in: 0..<100) < 55 {
      style.pose = [Pose.sleepy, .happy, .angry, .thoughtful].randomElement()!
    }
    if Int.random(in: 0..<100) < 50 {
      style.accessory = [Accessory.glasses, .headphones, .scarf, .cup, .headband].randomElement()!
    }
    if Int.random(in: 0..<100) < 55 {
      style.effect = [Effect.steam, .smoke, .notes, .dust, .sparkles, .hearts].randomElement()!
    }
    if world.isNight {
      if Int.random(in: 0..<100) < 60 { style.accessory = .nightcap }
      if Int.random(in: 0..<100) < 35 { style.effect = .fireflies }
      if Int.random(in: 0..<100) < 40 { style.pose = .sleepy }
    }
    switch world.season {
    case .winter:
      if Int.random(in: 0..<100) < 65 { style.accessory = .scarf }
      if Settings.snow && Int.random(in: 0..<100) < 30 { style.effect = .snow }
    case .autumn:
      if Int.random(in: 0..<100) < 35 { style.effect = .leaves }
    default: break
    }
    if world.isFridayEvening && Int.random(in: 0..<100) < 50 { style.accessory = .headphones }
    return style
  }
}

/// What the pet wears when it is just walking around.
func ambientAccessory(_ world: World = .shared) -> Accessory {
  if world.isNight { return .nightcap }
  if world.season == .winter { return .scarf }
  return .none
}

func applyPose(_ pose: Pose, to scene: inout Scene, ticks: Int) {
  guard scene.eyes == .open else { return }
  switch pose {
  case .normal: break
  case .sleepy: scene.eyes = (ticks / 45) % 3 == 0 ? .closed : .blink
  case .happy: scene.eyes = .happy
  case .angry: scene.eyes = .angry
  case .thoughtful:
    scene.lookY = -1
    scene.lookX = (ticks / 50) % 2 == 0 ? -1 : 1
  }
}

// MARK: - Drawing accessories

extension Canvas {
  /// Draws only over empty cells and the body, so eyes and props stay visible.
  mutating func overlay(_ art: [String], _ col: Int, _ row: Int) {
    for (r, line) in art.enumerated() {
      for (c, ch) in line.enumerated() where ch != "." {
        guard cells.indices.contains(row + r), cells[row + r].indices.contains(col + c) else {
          continue
        }
        let old = cells[row + r][col + c]
        if old == "." || old == "O" || old == "S" { cells[row + r][col + c] = ch }
      }
    }
  }
}

/// A hard hat: light from the left, a ridge along the middle, and a brim wider than the head.
private let helmetArt = [
  ".....hYYg.....",
  "...hYhYYgYg...",
  "..hYYhYYgYYg..",
  "..YYYhYYgYYg..",
  "hhYYYYYYYYYYYg",
  "..gggggggggg..",
]

func drawAccessory(
  _ accessory: Accessory, on canvas: inout Canvas, left: Int, top: Int, turn: Int
) {
  switch accessory {
  case .none: break
  case .glasses:
    let eyes = eyeColumns(turn, left: left)
    for eye in eyes {
      canvas.overlay([".DDD.", "D...D", "D...D", ".DDD."], eye - 2, top + 1)
    }
    canvas.overlay(["DD"], eyes[0] + 3, top + 2)
  case .goggles:
    canvas.fill((left + 3)...(left + 14), (top + 1)...(top + 1), "D")
    for eye in eyeColumns(turn, left: left) {
      canvas.overlay(["ZZZZZ", "Z...Z", "Z...Z", "ZZZZZ"], eye - 2, top + 1)
    }
  case .headphones:
    canvas.overlay(["...DDDDDDDD...", "..D........D.."], left + 2, top - 2)
    canvas.overlay(["DD", "DR", "DR", "DD"], left + 1, top + 2)
    canvas.overlay(["DD", "RD", "RD", "DD"], left + 15, top + 2)
  case .scarf:
    canvas.overlay(["RCRCRCRCRCRC", "CRCRCRCRCRCR"], left + 3, top + 6)
    canvas.overlay(["RC", "CR", "RC", "CR"], left + 9, top + 8)
  case .nightcap:
    canvas.overlay(
      [".....NN.....", "...NNNNNN...", ".NNNNNNNNNNN", "CCCCCCCCCCCC"], left + 3, top - 3)
    canvas.overlay(["CC", "CC"], left + 13, top + 1)
  case .detective:
    canvas.overlay(["...WWWWWW...", "...WPPPPW...", "WWWWWWWWWWWWWW"], left + 3, top - 3)
  case .helmet:
    canvas.overlay(helmetArt, left + 2, top - 4)
  case .cup:
    canvas.stamp(["MMM.", "MMMM", "MMM.", "MMM."], left - 3, top + 3)
  case .pencil:
    canvas.overlay(["H....", ".YY..", "...YC"], left + 1, top - 2)
  case .headband:
    canvas.overlay(["HHHHHHHHHHHH"], left + 3, top)
    canvas.overlay(["HH", "H."], left + 13, top + 1)
  }
}

// MARK: - Effects of the style

extension Pet {
  /// A particle placed relative to the mascot: `c` columns from its left, `r` rows from its top.
  func fx(
    _ art: [String], _ c: CGFloat, _ r: CGFloat, _ vx: CGFloat, _ vy: CGFloat, _ life: Int
  ) {
    particles.append(
      Particle(
        art: art, x: CGFloat(mascotLeft) + c, y: CGFloat(groundRow - 12) + r, vx: vx, vy: vy,
        life: life))
  }

  func emitStyle(_ style: Style, _ t: Int) {
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    switch style.effect {
    case .none: break
    case .steam:
      if t % 16 == 0 {
        let cup = style.accessory == .cup
        fx(steamArt, cup ? -2 : random(4...12), cup ? 1 : -2, random(-0.04...0.04), -0.2, 26)
      }
    case .smoke:
      if t % 14 == 0 { fx(smokeArt, random(5...12), -3, random(-0.1...0.1), -0.25, 24) }
    case .notes:
      if t % 24 == 0 { fx(noteArt, random(-2...18), -3, random(-0.1...0.1), -0.25, 30) }
    case .dust:
      if t % 18 == 0 { fx(dustArt, random(2...16), 11, random(-0.3...0.3), -0.1, 10) }
    case .sparkles:
      if t % 16 == 0 { fx(sparkleArt, random(-2...20), random(-4...10), 0, -0.05, 14) }
    case .fireflies:
      if t % 12 == 0 {
        fx(["Y"], random(-14...32), random(-8...12), random(-0.12...0.12), random(-0.1...0.1), 60)
      }
    case .rain:
      if t % 2 == 0 { fx(["Z", "Z"], random(-14...32), -15, 0, 1.1, 24) }
    case .snow:
      if t % 6 == 0 { fx(["C"], random(-14...32), -15, random(-0.1...0.1), 0.3, 90) }
    case .leaves:
      if t % 14 == 0 {
        fx([["F"], ["Y"], ["R"], ["W"]].randomElement()!, random(-14...32), -15,
          random(0.05...0.2), 0.3, 90)
      }
    case .hearts:
      if t % 30 == 0 { fx(heartArt, random(4...12), -2, random(-0.1...0.1), -0.25, 30) }
    case .bubbles:
      if t % 20 == 0 { fx(bubbleArts.randomElement()!, random(0...16), -2, random(0...0.2), -0.2, 50) }
    }
  }
}
