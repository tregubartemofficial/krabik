import Foundation

enum BodyPart: String, Codable, CaseIterable {
  case knees = "Knees"
  case back = "Back"
  case wrists = "Wrists"
}

struct HealthProfile: Codable, Equatable {
  enum Activity: String, Codable, CaseIterable {
    case low, medium, high
    var title: String {
      switch self {
      case .low: return "Mostly sitting"
      case .medium: return "Training 1-3 times a week"
      case .high: return "Training 4+ times a week"
      }
    }
    var extraWater: Double {
      switch self {
      case .low: return 0
      case .medium: return 250
      case .high: return 500
      }
    }
  }

  enum Level: String, Codable, CaseIterable {
    case easy, medium, hard
    var title: String { rawValue.capitalized }
    var factor: Double {
      switch self {
      case .easy: return 1
      case .medium: return 1.5
      case .hard: return 2.5
      }
    }
  }

  static let goalRange = 800...4000
  static let waterPerKilogram = 30.0

  var weight: Double?
  var customGoal: Int?
  var activity: Activity = .medium
  var glass = 250
  var wake = 9
  var sleep = 23
  var level: Level = .easy
  var careful: [BodyPart] = []
  var breakEvery = 60
  var remindsWater = true
  var remindsBreaks = true

  var goal: Int {
    if let customGoal { return customGoal }
    let amount = (weight ?? 70) * HealthProfile.waterPerKilogram + activity.extraWater
    let rounded = Int((amount / 50).rounded()) * 50
    return min(3500, max(1500, rounded))
  }

  /// False for numbers the form can not produce: they come from an edited file.
  var isValid: Bool {
    (0..<24).contains(wake) && (0..<24).contains(sleep) && wake != sleep
      && Health.drinkRange.contains(glass) && (1...1440).contains(breakEvery)
      && customGoal.map(HealthProfile.goalRange.contains) ?? true
      && weight.map((30.0...250.0).contains) ?? true
  }

  var awakeHours: Double { Double((sleep - wake + 24) % 24) }
}

struct Exercise {
  let name: String
  let count: Int
  let unit: String
  var loads: [BodyPart] = []

  static let all = [
    Exercise(name: "squats", count: 10, unit: "", loads: [.knees]),
    Exercise(name: "desk push-ups", count: 8, unit: "", loads: [.wrists]),
    Exercise(name: "calf raises", count: 15, unit: ""),
    Exercise(name: "lunges on each leg", count: 6, unit: "", loads: [.knees]),
    Exercise(name: "side bends on each side", count: 8, unit: "", loads: [.back]),
    Exercise(name: "shoulder rolls back", count: 12, unit: ""),
    Exercise(name: "marching in place", count: 40, unit: "seconds of "),
    Exercise(name: "walking around the room", count: 60, unit: "seconds of "),
    Exercise(name: "slow neck turns", count: 8, unit: ""),
    Exercise(name: "stretching your arms up", count: 20, unit: "seconds of "),
  ]

  static func pick(for profile: HealthProfile, avoiding last: String?) -> (name: String, text: String)
  {
    let fitting = all.filter { exercise in
      !exercise.loads.contains(where: profile.careful.contains) && exercise.name != last
    }
    let exercise = fitting.randomElement() ?? all[2]
    let count = Int((Double(exercise.count) * profile.level.factor).rounded())
    return (exercise.name, "\(count) \(exercise.unit)\(exercise.name)")
  }
}

final class Health {
  struct Day: Codable {
    var drinks: [Int] = []
    var breaks = 0
    var goal = 0
    var water: Int { drinks.reduce(0, +) }
  }

  struct State: VersionedState {
    static let currentVersion = 1
    var version: Int?
    var profile: HealthProfile?
    var days: [String: Day] = [:]
    var wasInvited = false

    var isEmpty: Bool { profile == nil && days.isEmpty }
  }

  static let waterPause: Double = 60 * 60
  static let keptDays = 90
  static let drinkRange = 1...2000
  static let awayAfter: Double = 5 * 60

  private let file: StateFile<State>?
  private(set) var state = State()
  /// The file was damaged at the start, so the data comes from a backup or is empty.
  let wasDamaged: Bool
  private var lastWater: Date? = Date().addingTimeInterval(-50 * 60)
  private var activeSeconds: Double = 0
  private var lastExercise: String?

  var profile: HealthProfile? { state.profile }

  init(file url: URL?, backup: () -> State? = { nil }) {
    file = url.map(StateFile.init)
    switch file?.load() {
    case .ok(let saved):
      state = saved
      wasDamaged = false
    case .damaged:
      wasDamaged = true
      if let saved = backup() { replace(with: saved) }
    case .missing, nil: wasDamaged = false
    }
  }

  private func save() { file?.save(state) }

  /// Takes data from a backup or an import: it may be old or edited by hand.
  func replace(with other: State) {
    var next = State()
    next.wasInvited = other.wasInvited || other.profile != nil
    next.profile = other.profile?.isValid == true ? other.profile : nil
    for key in other.days.keys.sorted().suffix(Health.keptDays) {
      guard var day = other.days[key] else { continue }
      day.drinks = day.drinks.filter(Health.drinkRange.contains)
      day.breaks = min(1000, max(0, day.breaks))
      next.days[key] = day
    }
    state = next
    activeSeconds = 0
    save()
  }

  func setProfile(_ profile: HealthProfile) {
    state.profile = profile
    activeSeconds = 0
    save()
  }

  func takeInvitation() -> Bool {
    guard state.profile == nil, !state.wasInvited else { return false }
    state.wasInvited = true
    save()
    return true
  }

  // MARK: Days

  private static func key(_ date: Date) -> String {
    let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
  }

  private func dayStart(_ now: Date) -> Date {
    let profile = state.profile ?? HealthProfile()
    let boundary = Double(profile.wake) - (24 - profile.awakeHours) / 2
    return now.addingTimeInterval(-boundary * 3600)
  }

  func today(_ now: Date = Date()) -> Day { state.days[Health.key(dayStart(now))] ?? Day() }

  private func change(_ now: Date, _ edit: (inout Day) -> Void) {
    var day = today(now)
    edit(&day)
    day.goal = state.profile?.goal ?? 0
    state.days[Health.key(dayStart(now))] = day
    for old in state.days.keys.sorted().dropLast(Health.keptDays) { state.days[old] = nil }
    save()
  }

  @discardableResult
  func drink(_ amount: Int, now: Date = Date()) -> Bool {
    guard Health.drinkRange.contains(amount) else { return false }
    lastWater = now
    let before = today(now).water
    change(now) { $0.drinks.append(amount) }
    guard let goal = state.profile?.goal else { return false }
    return before < goal && before + amount >= goal
  }

  func undoDrink(now: Date = Date()) { change(now) { _ = $0.drinks.popLast() } }

  func finishBreak(now: Date = Date()) { change(now) { $0.breaks += 1 } }

  func streak(_ now: Date = Date()) -> Int {
    func isDone(_ date: Date) -> Bool {
      let day = state.days[Health.key(date)]
      return day.map { $0.goal > 0 && $0.water >= $0.goal } ?? false
    }
    var date = dayStart(now)
    var count = isDone(date) ? 1 : 0
    while let previous = Calendar.current.date(byAdding: .day, value: -1, to: date),
      isDone(previous), count < Health.keptDays
    {
      count += 1
      date = previous
    }
    return count
  }

  // MARK: Reminders

  private func hoursAwake(_ now: Date, _ profile: HealthProfile) -> Double? {
    let parts = Calendar.current.dateComponents([.hour, .minute], from: now)
    let hour = Double(parts.hour!) + Double(parts.minute!) / 60
    let passed = (hour - Double(profile.wake) + 24).truncatingRemainder(dividingBy: 24)
    return passed < profile.awakeHours ? passed : nil
  }

  func expectedWater(_ now: Date = Date()) -> Int? {
    guard let profile, let hours = hoursAwake(now, profile) else { return nil }
    let share = min(1, hours / max(1, profile.awakeHours - 1.5))
    return Int(Double(profile.goal) * share)
  }

  func waterReminder(now: Date = Date()) -> String? {
    guard let profile, profile.remindsWater, let expected = expectedWater(now) else { return nil }
    let water = today(now).water
    if let lastWater, now.timeIntervalSince(lastWater) < Health.waterPause { return nil }
    guard water < profile.goal, expected - water >= profile.glass else { return nil }
    lastWater = now
    return "Time for some water! Today: \(water) of \(profile.goal) ml."
  }

  func exerciseText() -> String {
    let next = Exercise.pick(for: state.profile ?? HealthProfile(), avoiding: lastExercise)
    lastExercise = next.name
    return next.text
  }

  func breakReminder(now: Date = Date(), seconds: Double, idle: Double, isFocused: Bool) -> String? {
    guard let profile, profile.remindsBreaks, hoursAwake(now, profile) != nil else { return nil }
    if idle >= Health.awayAfter {
      activeSeconds = 0
      return nil
    }
    activeSeconds += seconds
    guard activeSeconds >= Double(profile.breakEvery) * 60, !isFocused else { return nil }
    activeSeconds = 0
    return "You have been sitting for a while. Let's do \(exerciseText())!"
  }

  var chatSummary: String? {
    guard let profile else { return nil }
    let day = today()
    return "\(day.water) of \(profile.goal) ml of water today, \(day.breaks) exercise breaks"
  }
}
