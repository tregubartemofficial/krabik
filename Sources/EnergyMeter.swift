import Cocoa

/// Measures what the animation costs. It covers this process only, not the window server.
/// Run: ClaudePet --energy 20  (SCENE=rest|walk|sleep|laptop, FPS=auto|60|30)
enum EnergyMeter {
  struct Usage {
    var cpu = 0.0
    var joules = 0.0
    var wakeups = 0.0
  }

  private static func read() -> Usage {
    var info = rusage_info_v6()
    let status = withUnsafeMutablePointer(to: &info) {
      $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
        proc_pid_rusage(getpid(), RUSAGE_INFO_V6, $0)
      }
    }
    guard status == 0 else { return Usage() }
    var base = mach_timebase_info()
    mach_timebase_info(&base)
    let ticks = Double(info.ri_user_time + info.ri_system_time)
    return Usage(
      cpu: ticks * Double(base.numer) / Double(base.denom) / 1e9,
      joules: Double(info.ri_energy_nj) / 1e9,
      wakeups: Double(info.ri_pkg_idle_wkups + info.ri_interrupt_wkups))
  }

  static func run(seconds: Double) {
    let environment = ProcessInfo.processInfo.environment
    let modes: [String: FrameMode] = ["auto": .auto, "60": .smooth, "30": .saving]
    let mode = modes[environment["FPS"] ?? "auto"] ?? .auto
    let place = environment["SCENE"] ?? "rest"
    let pet = Pet(progress: Progress(store: nil))
    pet.window.orderFrontRegardless()
    var steps = 0
    var inBetween = 0
    let clock = FrameClock(
      onStep: {
        steps += 1
        // Keeps the pet in the chosen scene: nothing else starts by itself.
        pet.nextChange = .max
        pet.nextActivity = .max
        pet.nextMicro = .max
        pet.nextRare = .max
        pet.nextVeryRare = .max
        pet.walking = place == "walk"
        if place == "laptop" && pet.activity == nil { pet.start(.laptop) }
        pet.isSmooth = mode != .saving
        pet.tick(
          cursor: NSPoint(x: -9999, y: -9999), idleSeconds: place == "sleep" ? 100 : 5)
        return mode == .smooth || (mode == .auto && pet.needsInBetween)
      },
      onInBetween: {
        inBetween += 1
        pet.present(1)
      })
    clock.start()
    // The first two seconds are the start of the app, not the animation.
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
      let before = read()
      (steps, inBetween) = (0, 0)
      DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
        let after = read()
        print(
          String(
            format: "%@, %@: %.1f steps/s, %.1f FPS, CPU %.2f%%, %.1f mW, %.0f wake-ups/s", place,
            environment["FPS"] ?? "auto", Double(steps) / seconds,
            Double(steps + inBetween) / seconds, (after.cpu - before.cpu) / seconds * 100,
            (after.joules - before.joules) / seconds * 1000,
            (after.wakeups - before.wakeups) / seconds))
        exit(0)
      }
    }
    RunLoop.main.run()
  }
}
