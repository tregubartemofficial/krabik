import Cocoa

// Scenes are drawn independently of each other, so a plain switch makes props pop in and limbs
// jump. This layer sits between the scene and the view: the old prop is put away, the pet returns
// to a neutral stance and blinks, then the next prop appears while the pose eases in.

/// What the pet is doing, as far as transitions care.
enum SceneKind: Equatable {
  case idle, behind, sleep, love, dance, wave, held, landed, dizzy, run
  case air(Gear)
  case activity(Activity)
  case moment(Moment)
  case mood(Mood)

  /// Physical reactions must follow the hand at once, so they skip the farewell to the old scene.
  var isUrgent: Bool {
    switch self {
    case .held, .landed, .dizzy, .run, .air: return true
    default: return false
    }
  }
}

struct Transition {
  static let leaveTicks = 9
  static let enterTicks = 12
  /// Things in the hand travel behind the back, which takes longer than dissolving.
  static let carryTicks = 22
  static let settleTicks = 16
  static let blinkTicks = 4
  static let drowsyTicks = 24
  static let wakeTicks = 12

  private(set) var leaving = 0
  private var entering = 0
  private var leaveLength = Transition.leaveTicks
  private var enterLength = Transition.enterTicks
  private var settling = 0
  private var blinking = 0
  private var kind = SceneKind.idle
  /// The last scene shown in full: it is the one to put away.
  private var last = Scene()
  /// The accessory that stays on through the change.
  private var worn = Accessory.none

  private var lift = 0
  private var shift = 0
  private var sink = 0
  private var sinkWait = 0
  private var turn = 0
  private var turnWait = 0
  private var leftArm = Arm.side
  private var rightArm = Arm.side

  /// Returns the scene to show. `dropped` gets the old scene when its prop was interrupted.
  mutating func apply(_ target: Scene, kind next: SceneKind, dropped: inout Scene?) -> Scene {
    if leaving > 0 {
      if !next.isUrgent { return leave() }
      dropped = last
      leaving = 0
      enter(next, target)
    } else if next != kind {
      let hasProp = last.prop != nil || last.moment != nil || last.mood != nil
      worn = last.accessory
      if hasProp && next.isUrgent { dropped = last }
      if hasProp && !next.isUrgent {
        if target.accessory != worn { worn = .none }
        // A scene that was still appearing needs less time to go away.
        leaveLength = carriedSide(last) == nil ? Transition.leaveTicks : Transition.carryTicks
        leaving = max(1, leaveLength * (enterLength - entering) / enterLength)
        settling = Transition.settleTicks
        return leave()
      }
      enter(next, target)
    }

    last = target
    var scene = target
    if entering > 0 {
      entering -= 1
      scene.reveal = 1 - Double(entering) / Double(enterLength)
      scene.worn = worn
      reach(&scene)
    }
    if blinking > 0 {
      blinking -= 1
      if scene.eyes != .dizzy { scene.eyes = .blink }
    }
    ease(&scene)
    return scene
  }

  private mutating func enter(_ next: SceneKind, _ target: Scene) {
    let wasAsleep = kind == .sleep
    kind = next
    enterLength = carriedSide(target) == nil ? Transition.enterTicks : Transition.carryTicks
    entering = enterLength
    settling = Transition.settleTicks
    blinking =
      next.isUrgent ? 0
      : next == .sleep ? Transition.drowsyTicks
      : wasAsleep ? Transition.wakeTicks : Transition.blinkTicks
  }

  private mutating func leave() -> Scene {
    leaving -= 1
    var scene = last
    scene.reveal = Double(leaving) / Double(leaveLength)
    scene.worn = worn
    scene.lift = 0
    scene.shift = 0
    scene.legs = .stand
    scene.leftArm = .side
    scene.rightArm = .side
    scene.hidden = false
    scene.turn = 0
    scene.typing = 0
    scene.stretch = 0
    scene.lean = 0
    reach(&scene)
    if leaving < Transition.blinkTicks { scene.eyes = .blink }
    ease(&scene)
    if leaving == 0 {
      // Forces `apply` to start the next scene, whatever it turns out to be.
      last = Scene(accessory: worn)
      kind = .landed
    }
    return scene
  }

  private func carriedSide(_ scene: Scene) -> Int? { carriedItem(scene, left: 0, top: 0)?.side }

  /// The hand goes behind the back together with the thing, and the eyes follow it.
  private func reach(_ scene: inout Scene) {
    guard let side = carriedSide(scene) else { return }
    if scene.reveal < 0.45 {
      if side > 0 { scene.rightArm = .hidden } else { scene.leftArm = .hidden }
    }
    scene.lookX = side
    scene.lookY = 0
  }

  /// Moves the shown pose towards the scene's pose. After the change settles only the arms and
  /// the crouch keep one in-between frame, so fast animations stay in time.
  private mutating func ease(_ scene: inout Scene) {
    if settling > 0 {
      settling -= 1
      lift = approach(lift, scene.lift)
      shift = approach(shift, scene.shift)
    } else {
      lift = scene.lift
      shift = scene.shift
    }
    scene.lift = lift
    scene.shift = shift

    leftArm = between(leftArm, scene.leftArm)
    rightArm = between(rightArm, scene.rightArm)
    scene.leftArm = leftArm
    scene.rightArm = rightArm

    // The body rotates through every angle, so a turn reads as a solid shape moving.
    turnWait -= 1
    if turn == scene.turn {
      turnWait = 0
    } else if turnWait <= 0 {
      turn += (scene.turn - turn).signum()
      turnWait = 2
    }
    scene.turn = turn

    let goal = scene.legs.sink
    if sink != goal {
      sinkWait -= 1
      if sinkWait <= 0 {
        sink += goal > sink ? 1 : -1
        sinkWait = kind == .sleep ? 6 : settling > 0 ? 2 : 1
      }
    }
    if sink != goal { scene.legs = [.stand, .crouch, .short, .tucked][sink] }
    if sink == goal { sinkWait = 0 }
  }

  private func approach(_ value: Int, _ goal: Int) -> Int {
    let gap = goal - value
    return value + gap.signum() * min(abs(gap), max(1, abs(gap) / 3))
  }

  private func between(_ arm: Arm, _ goal: Arm) -> Arm {
    (arm == .side && goal == .up) || (arm == .up && goal == .side) ? .half : goal
  }
}

extension Scene {
  /// The same pet in the same pose, without anything that belongs to the scene.
  var bare: Scene {
    var scene = self
    scene.prop = nil
    scene.moment = nil
    scene.mood = nil
    scene.gear = .none
    scene.mouthOpen = false
    scene.glitch = 0
    scene.accessory = worn
    scene.reveal = 1
    return scene
  }
}

/// Builds the scene's props up from the ground, with a slightly ragged edge.
func blend(_ bare: Canvas, _ full: Canvas, reveal: Double) -> Canvas {
  var changed: [(row: Int, col: Int)] = []
  for row in 0..<canvasRows {
    for col in 0..<canvasCols where bare.cells[row][col] != full.cells[row][col] {
      changed.append((row, col))
    }
  }
  guard let top = changed.first?.row, let bottom = changed.last?.row else { return full }
  var canvas = bare
  for (row, col) in changed {
    let height = Double(bottom - row) / Double(max(1, bottom - top))
    let noise = Double(scramble(col, row) % 100) / 100
    if height * 0.7 + noise * 0.3 < reveal { canvas.cells[row][col] = full.cells[row][col] }
  }
  return canvas
}

extension Pet {
  var sceneKind: SceneKind {
    if dragging { return .held }
    if roaming.leap != nil { return .air(.none) }
    if roaming.hide != nil { return .behind }
    if y > floor + 0.5 || vy > 0 { return .air(gear) }
    if squashTicks > 0 || windup > 0 { return .landed }
    if dizzyTicks > 0 { return .dizzy }
    if asleep { return .sleep }
    if loveTicks > 0 { return .love }
    if danceTicks > 0 { return .dance }
    if waveTicks > 0 { return .wave }
    if runTarget != nil { return .run }
    return .idle
  }

  func kind(of scene: Scene) -> SceneKind {
    if let activity = scene.prop { return .activity(activity) }
    if let moment = scene.moment { return .moment(moment) }
    if let mood = scene.mood { return .mood(mood) }
    return sceneKind
  }

  /// The prop of an interrupted scene falls apart instead of vanishing.
  func scatter(_ scene: Scene) {
    var whole = scene
    whole.particles = []
    whole.reveal = 1
    whole.worn = whole.accessory
    let full = render(whole)
    let bare = render(whole.bare)
    var cells: [(Int, Int, Character)] = []
    for row in 0..<canvasRows {
      for col in 0..<canvasCols where full.cells[row][col] != bare.cells[row][col] {
        let ch = full.cells[row][col]
        if ch != "." { cells.append((row - whole.drop, col, ch)) }
      }
    }
    for (row, col, ch) in cells.shuffled().prefix(36) {
      let fall = CGFloat.random(in: 0.1...0.6)
      let untilGround = Int(CGFloat(max(0, groundRow - 1 - row)) / fall)
      particles.append(
        Particle(
          art: [String(ch)], x: CGFloat(col), y: CGFloat(row),
          vx: CGFloat.random(in: -0.4...0.4), vy: fall,
          life: min(Int.random(in: 6...14), untilGround + 2)))
    }
  }
}
