import Foundation

enum FrameMode: String, CaseIterable {
  case auto = "Auto (60 in motion, 30 at rest)"
  case smooth = "Always 60 FPS"
  case saving = "Always 30 FPS"

  /// Whether a frame may be drawn in the middle of a simulation step.
  func allowsInBetween(lowPower: Bool, isHot: Bool) -> Bool {
    switch self {
    case .auto: return !lowPower && !isHot
    case .smooth: return true
    case .saving: return false
    }
  }

  static var isInBetweenAllowed: Bool {
    if Settings.motion.isReduced() { return false }
    let process = ProcessInfo.processInfo
    return Settings.frameMode.allowsInBetween(
      lowPower: process.isLowPowerModeEnabled,
      isHot: process.thermalState == .serious || process.thermalState == .critical)
  }
}

/// Runs the simulation 30 times a second. While something moves fast it fires twice as often, so
/// the pet can draw a frame in between. At rest that frame would look the same, so it is skipped.
final class FrameClock {
  static let step = 1.0 / 30.0
  /// Short stops do not switch the timer back and forth.
  static let calmSteps = 15

  private let onStep: () -> Bool
  private let onInBetween: () -> Void
  private var timer: Timer?
  private var calm = 0
  private var isBetween = false
  private(set) var isFast = false

  /// `onStep` returns whether a frame in between is needed after this step.
  init(onStep: @escaping () -> Bool, onInBetween: @escaping () -> Void) {
    self.onStep = onStep
    self.onInBetween = onInBetween
  }

  func start() { schedule() }

  func stop() {
    timer?.invalidate()
    timer = nil
  }

  private func schedule() {
    timer?.invalidate()
    let interval = isFast ? FrameClock.step / 2 : FrameClock.step
    let next = Timer(timeInterval: interval, repeats: true) { [weak self] _ in self?.fire() }
    // Lets macOS group the wake-ups with those of other apps.
    next.tolerance = isFast ? 0 : interval / 10
    RunLoop.main.add(next, forMode: .common)
    timer = next
  }

  func fire() {
    if isBetween {
      isBetween = false
      if calm == 0 { onInBetween() }
      return
    }
    calm = onStep() ? 0 : calm + 1
    let shouldBeFast = calm == 0 || (isFast && calm < FrameClock.calmSteps)
    isBetween = shouldBeFast
    if shouldBeFast != isFast {
      isFast = shouldBeFast
      if timer != nil { schedule() }
    }
  }
}
