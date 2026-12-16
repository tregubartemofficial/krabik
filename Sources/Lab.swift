import Cocoa

// The laboratory of the scene "run tests". Tests can take long, so the pet does one small
// experiment after another, and every run starts with a different one.

private let flaskArt = [".CC.", ".CC.", "CZZC", "CZZC", "CCCC"]
private let pouringArt = ["CCC..", "CZZCC", "CZZCC", "CCC.."]
private let liquids: [Character] = ["V", "H", "N", "Y", "Z"]

enum Experiment: Int, CaseIterable { case shake, pour, swap, boil, sniff }

struct Lab {
  static let length = 120

  let experiment: Experiment
  /// Ticks since the experiment began.
  let t: Int
  /// The flask in use, and the second one where it needs two.
  let main: Int
  let other: Int
  /// The liquids on the table when the experiment began.
  private(set) var colors: [Character] = ["V", "H", "N"]

  init(_ ticks: Int, start: Int) {
    let number = ticks / Lab.length
    for past in 0..<number { colors = Lab.result(start + past, colors) }
    t = ticks % Lab.length
    (experiment, main, other) = Lab.plan(start + number)
  }

  private static func plan(_ number: Int) -> (Experiment, Int, Int) {
    let count = Experiment.allCases.count
    // The order shifts after each round. Neighbours always differ.
    let experiment = Experiment(rawValue: (number + number / count * 2) % count)!
    // Pouring goes to the right, away from the pet.
    let main = experiment == .pour ? 0 : scramble(number, 3) % 3
    return (experiment, main, (main + 1 + scramble(number, 7) % 2) % 3)
  }

  private static func changed(_ color: Character) -> Character {
    liquids[(liquids.firstIndex(of: color)! + 1) % liquids.count]
  }

  private static func result(_ number: Int, _ colors: [Character]) -> [Character] {
    let (experiment, main, other) = plan(number)
    var colors = colors
    switch experiment {
    case .shake, .boil: colors[main] = changed(colors[main])
    case .pour: colors[other] = changed(colors[other])
    case .swap: colors.swapAt(main, other)
    case .sniff: break
    }
    return colors
  }

  /// 0: on the table, 1: in the hand.
  private var taken: Double { min(1, max(0, min(Double(t - 8), Double(112 - t)) / 14)) }
  private var isBusy: Bool { taken == 1 }

  func pose(_ s: inout Scene) {
    s.lookX = 1
    s.rightArm = taken > 0 ? .up : .side
    switch experiment {
    case .shake:
      if isBusy {
        s.shift = (t / 5) % 2
        s.lookY = -1
      }
      if t > 98 { s.eyes = .happy }
    case .pour:
      if (46..<84).contains(t) { s.eyes = .blink }
      if t > 88 { s.eyes = .happy }
    case .swap:
      let beat = (t / 8) % 2 == 0
      s.leftArm = beat ? .up : .side
      s.rightArm = beat ? .side : .up
      s.eyes = t > 96 ? .happy : .open
    case .boil:
      s.rightArm = .side
      if t < 80 {
        s.lookY = 1
        s.legs = (t / 16) % 2 == 0 ? .stand : .short
      } else if t < 100 {
        s.eyes = .wide
        s.leftArm = .up
        s.rightArm = .up
        s.lift = ClaudePet.lift(t, from: 80, length: 12, height: 3)
      } else {
        s.eyes = .happy
      }
    case .sniff:
      if isBusy { s.rightArm = .hidden }
      if (40..<62).contains(t) { s.eyes = .closed }
      if (62..<96).contains(t) {
        s.eyes = .squeeze
        s.shift = (t / 3) % 2 == 0 ? -1 : 0
      }
    }
  }

  func draw(on canvas: inout Canvas, left: Int, top: Int) {
    let ground = groundRow
    canvas.fill((left + 18)...(left + 33), (ground - 5)...(ground - 5), "W")
    for col in [left + 19, left + 32] { canvas.fill(col...col, (ground - 4)...(ground - 1), "W") }
    func slot(_ index: Int) -> (Int, Int) { (left + 19 + index * 5, ground - 10) }
    func stamp(_ art: [String], _ color: Character, _ place: (Int, Int)) {
      canvas.stamp(
        art.map { $0.replacingOccurrences(of: "Z", with: String(color)) }, place.0, place.1)
    }
    /// The flask on its way from the table to a place above it, or back.
    func between(_ index: Int, _ goal: (Int, Int)) -> (Int, Int) {
      let (col, row) = slot(index)
      return (
        col + Int((Double(goal.0 - col) * taken).rounded()),
        row + Int((Double(goal.1 - row) * taken).rounded())
      )
    }
    var now = colors
    let hand = (left + 15, top - 7)
    let isDone = t >= 84
    if isDone && (experiment == .shake || experiment == .boil) { now[main] = Lab.changed(now[main]) }
    if isDone && experiment == .pour { now[other] = Lab.changed(now[other]) }

    for index in 0..<3 where index != main && !(experiment == .swap && index == other) {
      stamp(flaskArt, now[index], slot(index))
    }
    switch experiment {
    case .shake:
      var art = flaskArt
      if isBusy { art[2] = (t / 5) % 2 == 0 ? "CZCC" : "CCZC" }
      stamp(art, now[main], between(main, hand))
    case .pour:
      let goal = (slot(other).0 - 4, ground - 17)
      let place = between(main, goal)
      let isPouring = (40..<84).contains(t)
      stamp(isPouring ? pouringArt : flaskArt, now[main], place)
      if isPouring {
        let end = min(ground - 10, goal.1 + 2 + (t - 40))
        canvas.fill((goal.0 + 5)...(goal.0 + 5), (goal.1 + 2)...end, now[main])
      }
    case .swap:
      // The two flasks fly over each other, one higher than the other.
      let u = min(1, max(0, Double(t - 20) / 70))
      let smooth = u * u * (3 - 2 * u)
      for (index, goal, height) in [(main, other, 12.0), (other, main, 6.0)] {
        let (from, row) = slot(index)
        let col = Double(from) + Double(slot(goal).0 - from) * smooth
        stamp(flaskArt, now[index], (Int(col.rounded()), row - Int((arc(u) * height).rounded())))
      }
    case .boil:
      let isHot = (12..<84).contains(t)
      let (col, row) = slot(main)
      let shake = isHot && t > 50 ? (t / 2) % 2 : 0
      stamp(flaskArt, now[main], (col + shake, row - (isHot ? 3 : 0)))
      if isHot {
        canvas.stamp((t / 3) % 2 == 0 ? [".Y..", ".YF.", "FYYF"] : ["..Y.", ".FY.", "FYYF"], col, row + 2)
      }
    case .sniff:
      stamp(flaskArt, now[main], between(main, (left + 14, top + 1)))
    }
  }

  func emit(_ pet: Pet) {
    func random(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range) }
    func column(_ index: Int) -> CGFloat { CGFloat(20 + index * 5) }
    let color = String(colors[main])
    switch experiment {
    case .shake where isBusy && t % 7 == 0:
      pet.fx([color], random(16...18), -8, random(-0.15...0.15), -0.25, 14)
    case .pour where t == 84:
      for _ in 0..<5 { pet.fx(smokeArt, column(other), 0, random(-0.2...0.2), random(-0.35 ... -0.15), 22) }
    case .swap where t == 92:
      for index in [main, other] { pet.fx(sparkleArt, column(index), -1, 0, -0.1, 14) }
    case .boil where (30..<80).contains(t) && t % 6 == 0:
      pet.fx([color], column(main) + random(0...1), -2, random(-0.1...0.1), -0.3, 14)
    case .boil where t == 80:
      for _ in 0..<10 { pet.fx([color], column(main), -2, random(-0.7...0.7), random(-0.8 ... -0.2), 16) }
    case .sniff where (30..<62).contains(t) && t % 8 == 0:
      pet.fx(["Q"], 15, 0, random(-0.15...0), -0.2, 16)
    case .sniff where t == 64 || t == 80:
      for _ in 0..<6 { pet.fx(["Q"], 14, 5, random(0.3...0.9), random(-0.3...0.1), 12) }
    default: break
    }
  }
}
