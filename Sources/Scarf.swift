import Foundation

// The scarf is put on, not switched on. With free hands the pet takes it out from behind its back,
// stretches it over the head, pulls it down to the neck and throws the loose end over.
// With busy hands it only winds itself around the neck. Taking it off is the same, backwards.

struct Scarf: Equatable {
  /// The hand is behind the back, then the scarf hangs from it.
  static let shown = 6
  /// Both hands stretch it above the head.
  static let raised = 13
  /// It goes down over the face.
  static let lowered = 24
  /// It is around the neck, and the loose end is thrown over.
  static let around = 33
  static let thrown = 43
  static let done = 56
  static let offSpeed = 2

  /// 0: not there. `done`: worn.
  var at = 0
  /// The hands do the work, so the scarf travels over the head.
  var byHand = false
  private var isComingOff = false

  var isMoving: Bool { at > 0 && at < Scarf.done }

  /// `isFree`: the hands are empty. `canStart`: it is a good moment to begin putting it on.
  mutating func step(wanted: Bool, isFree: Bool, canStart: Bool) {
    isComingOff = !wanted
    if wanted {
      guard at < Scarf.done, at > 0 || canStart else { return }
      if at == 0 { byHand = isFree }
      // The hands got another job: what is above the head falls down by itself.
      let start = byHand ? (isFree ? 0 : Scarf.lowered) : Scarf.lowered
      at = min(Scarf.done, max(at, start) + 1)
    } else if at > 0 {
      if at == Scarf.done { byHand = isFree }
      at = max(0, at - Scarf.offSpeed)
      if at <= Scarf.lowered && !(byHand && isFree) { at = 0 }
    }
  }

  /// The hands and the eyes that go with the scarf.
  func pose(_ scene: inout Scene) {
    guard byHand, isMoving else { return }
    scene.turn = 0
    scene.lookY = 0
    // Posed before the step, so the hands aim at where the scarf is about to be.
    switch isComingOff ? at - Scarf.offSpeed : at + 1 {
    case ..<Scarf.shown:
      scene.rightArm = .hidden
      scene.lookX = 1
    case ..<Scarf.raised:
      scene.lookX = 1
      scene.lookY = 1
    case ..<Scarf.lowered:
      scene.leftArm = .up
      scene.rightArm = .up
      scene.lookX = 0
      scene.lookY = -1
    case ..<Scarf.around:
      let isHigh = at < Scarf.lowered + 4
      scene.leftArm = isHigh ? .half : .side
      scene.rightArm = isHigh ? .half : .side
      scene.eyes = .closed
    case ..<Scarf.thrown:
      scene.rightArm = at < Scarf.around + 5 ? .half : .side
      scene.lookX = at < Scarf.around + 5 ? 1 : 0
    default: scene.eyes = .happy
    }
  }

  func draw(on canvas: inout Canvas, left: Int, top: Int) {
    guard at > 0 else { return }
    guard isMoving else { return drawAccessory(.scarf, on: &canvas, left: left, top: top, turn: 0) }

    /// The checks move together with the cloth. `isOver`: in front of the eyes too.
    func cloth(_ col: Int, _ row: Int, _ width: Int, _ height: Int, isOver: Bool = false) {
      for r in 0..<max(0, height) {
        for c in 0..<max(0, width) {
          let check = [(r + c) % 2 == 0 ? "R" : "C"]
          if isOver {
            canvas.stamp(check, left + col + c, top + row + r)
          } else {
            canvas.overlay(check, left + col + c, top + row + r)
          }
        }
      }
    }

    switch at {
    case ..<Scarf.shown where byHand: break
    case ..<Scarf.raised where byHand:
      // Hangs from the right hand.
      cloth(16, 6, 2, min(6, at - Scarf.shown + 1))
    case ..<Scarf.lowered where byHand:
      // Unrolls to the other hand, up together with them, and sags in the middle.
      let width = min(18, (at - Scarf.raised + 1) * 5)
      let row = at == Scarf.raised ? -2 : -5
      for c in (18 - width)..<18 {
        let sag = width == 18 && (4...13).contains(c) ? 1 : 0
        for r in 0..<2 {
          canvas.stamp([(r + c) % 2 == 0 ? "R" : "C"], left + c, top + row + r + sag)
        }
      }
    default:
      let t = at - Scarf.lowered
      if byHand && at < Scarf.around {
        let row = [-3, -2, 0, 1, 3, 4, 6, 7, 6][min(8, t)]
        // Wider than the head until it reaches the neck.
        let wide = row < 5 ? 1 : 0
        cloth(3 - wide, row, 12 + wide * 2, 2, isOver: true)
      } else {
        // Winds from the side where the loose end stays.
        let width = byHand ? 12 : min(12, (t * 3 + 1) / 2)
        cloth(15 - width, 6, width, 2)
      }
      // The loose end: hangs at the side, swings past its place, and comes back.
      let swing = at - Scarf.around
      if byHand ? at >= Scarf.around - 2 : at >= Scarf.around {
        switch swing {
        case ..<2: cloth(15, 7, 2, 4)
        case ..<5: cloth(15, 5, 4, 2)
        case ..<7: cloth(13, 5, 4, 2)
        case ..<9: cloth(11, 7, 3, 2)
        case ..<12: cloth(7, 8, 2, 3)
        case ..<15: cloth(8, 8, 2, 4)
        case ..<18: cloth(10, 8, 2, 3)
        default: cloth(9, 8, 2, 4)
        }
      }
    }
  }
}

extension Pet {
  /// Nothing in the hands, and nowhere to hurry.
  private func isFreeToDress(_ kind: SceneKind) -> Bool {
    kind == .idle && transition.leaving == 0 && cactus == nil
  }

  /// Before the transition, so that the arms move smoothly. The pet stops to do it.
  func poseScarf(_ scene: inout Scene) {
    guard scarf.byHand, scarf.isMoving, isFreeToDress(kind(of: scene)) else { return }
    walking = false
    nextChange = max(nextChange, ticks + 15)
    scarf.pose(&scene)
  }

  /// After the transition: takes the scarf out of the accessories, which only dissolve.
  func stepScarf(_ scene: inout Scene) {
    let kind = kind(of: scene)
    let worn = transition.leaving > 0 ? scene.worn : scene.accessory
    let isCalm = !kind.isUrgent && kind != .sleep && !scene.hidden && cactus == nil
    scarf.step(
      wanted: worn == .scarf, isFree: isFreeToDress(kind),
      canStart: isCalm && transition.leaving == 0)
    if scene.accessory == .scarf { scene.accessory = .none }
    if scene.worn == .scarf { scene.worn = .none }
    scene.scarf = scarf
  }
}
