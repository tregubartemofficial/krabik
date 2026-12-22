import Cocoa

// The simulation: 30 steps a second, each ends with one scene to draw.

extension Pet {
  func emit(
    _ art: [String], _ px: CGFloat, _ py: CGFloat, _ pvx: CGFloat, _ pvy: CGFloat, _ life: Int
  ) {
    particles.append(Particle(art: art, x: px + CGFloat(mascotLeft - 9), y: py, vx: pvx, vy: pvy, life: life))
  }

  func tick(cursor newCursor: NSPoint, idleSeconds: Double) {
    ticks += 1
    let origin = NSPoint(x: shownX ?? x, y: shownY ?? y)
    if ticks % 30 == 0, let unlocked = progress.addSecond(), cactus == nil, !isStill { celebrate(unlocked) }
    particles = particles.compactMap { p in
      guard p.life > 1 else { return nil }
      var next = p
      next.x += p.vx
      next.y += p.vy
      next.life -= 1
      return next
    }

    let moved = hypot(newCursor.x - cursor.x, newCursor.y - cursor.y)
    lastCursor = cursor
    cursor = newCursor
    let hovering = NSRect(x: x, y: y, width: width, height: height).contains(cursor)

    stepToy()
    stepSnowball()
    stepPaperPlane()
    if cactus == nil { roam() }
    stepCactusRun()
    var scene = Scene()
    if dragging {
      scene = heldScene()
    } else if cactus != nil {
      scene = cactusScene()
    } else if let leap = roaming.leap {
      scene = leapScene(leap)
    } else if roaming.hide != nil {
      scene = hideScene()
    } else if y > floor + 0.5 || vy > 0 {
      scene = airborneScene()
    } else {
      scene = groundScene(hovering: hovering, moved: moved, idleSeconds: idleSeconds)
    }

    let styled = scene.prop != nil || scene.moment != nil
    if styled {
      applyPose(style.pose, to: &scene, ticks: ticks)
      emitStyle(style, ticks)
      // A worn scarf would blend with the one being knitted.
      let hidesScarf = scene.prop == .knit && style.accessory == .scarf
      // Headphones of a DJ stay on, whatever the style is.
      if scene.accessory == .none && !hidesScarf { scene.accessory = style.accessory }
    } else {
      scene.accessory = ambientAccessory()
    }
    scene.moon = World.shared.isNight && !dragging && cactus == nil && roaming.hide == nil
    if ticks % 300 == 0 { World.shared.refresh() }
    if ticks == 240 && World.shared.isBirthday && Activity.cake.isOn && !isStill {
      World.shared.markBirthday()
      start(.cake)
      seed = -1
    }
    checkLongOperation()

    if scene.eyes == .open {
      let dx = cursor.x - (x + width / 2)
      let dy = cursor.y - (y + height / 2)
      if scene.prop == nil && scene.mood == nil && scene.moment == nil && hypot(dx, dy) < Pet.lookRadius {
        scene.lookX = dx > 30 ? 1 : dx < -30 ? -1 : 0
        scene.lookY = dy > 40 ? -1 : 0
        // Turns the whole body to a cursor that is off to the side.
        if sceneKind == .idle && scene.turn == 0 && abs(dx) > width { scene.turn = dx > 0 ? 2 : -2 }
      }
      if ticks % 150 < 4 { scene.eyes = .blink }
    }
    if dizzyTicks > 0 {
      dizzyTicks -= 1
      scene.eyes = .dizzy
      if ticks % 14 == 0 {
        emit(starArt, CGFloat.random(in: 11...22), 12, CGFloat.random(in: -0.2...0.2), -0.15, 24)
      }
    }

    scene.flicker = ticks / 2
    poseScarf(&scene)
    let wasLeaving = transition.leaving > 0
    var dropped: Scene?
    scene = transition.apply(scene, kind: kind(of: scene), dropped: &dropped)
    if let dropped { scatter(dropped) }
    stepScarf(&scene)
    if transition.leaving > 0 && !wasLeaving {
      // Take a breath after a scene before walking on.
      walking = false
      nextChange = max(nextChange, ticks + Int.random(in: 40...90))
    }
    scene.particles = particles
    frameStart = origin
    previousScene = currentScene
    currentScene = scene
    carryToy()
    shownX = x
    shownY = y
    needsInBetween = isFastMotion
    present(isSmooth && needsInBetween ? 0.5 : 1)
  }

  /// Whether a frame in the middle of this step would look different from its end.
  private var isFastMotion: Bool {
    let old = previousScene
    let new = currentScene
    return dragging || toy?.isMoving == true || snowball?.isMoving == true
      || paperPlane?.toy.isMoving == true || cactus?.run?.phase == .running
      || hypot(x - frameStart.x, y - frameStart.y) > 0.1
      || abs(new.lift - old.lift) > 1 || abs(new.shift - old.shift) > 1
      || particles.contains { max(abs($0.vx), abs($0.vy)) >= Pet.fastParticle }
  }

  /// The simulation runs 30 times a second. While the pet moves, the screen gets a frame in the
  /// middle of each step too, so the movement is drawn at 60 frames per second.
  func present(_ part: CGFloat) {
    var scene = currentScene
    var position = NSPoint(x: x, y: y)
    let isJump = hypot(x - frameStart.x, y - frameStart.y) > 60
    if part < 1 && !dragging && !isJump {
      position.x = frameStart.x + (x - frameStart.x) * part
      position.y = frameStart.y + (y - frameStart.y) * part
    }
    if part < 1 {
      scene.lift = (scene.lift + previousScene.lift) / 2
      scene.shift = (scene.shift + previousScene.shift) / 2
      for i in scene.particles.indices {
        scene.particles[i].x -= scene.particles[i].vx * (1 - part)
        scene.particles[i].y -= scene.particles[i].vy * (1 - part)
      }
    }
    if isOnScreen() { view.scene = scene }
    moveWindow(to: position)
    toy?.present(part)
    snowball?.present(part)
    paperPlane?.toy.present(part)
    if let run = cactus?.run { cactus?.track?.show(run, record: Settings.runRecord, part: part) }
  }

  private func heldScene() -> Scene {
    let dx = x - previous.x
    vx = vx * 0.5 + dx * 0.5
    vy = vy * 0.5 + (y - previous.y) * 0.5
    previous = NSPoint(x: x, y: y)
    shakes = max(0, shakes - 0.04)
    if abs(dx) > 6 {
      let sign: CGFloat = dx > 0 ? 1 : -1
      if shakeSign != 0 && sign != shakeSign { shakes += 1 }
      shakeSign = sign
    }
    if shakes >= CGFloat(Pet.shakesToDizzy) {
      shakes = 0
      dizzyTicks = 110
    }
    if swinging && shakes < 1 {
      let swing = sin(Double(ticks) * 0.12)
      return Scene(
        leftArm: .up, rightArm: .hidden, legs: swing > 0 ? .kick : .stand, eyes: .happy,
        shift: Int((swing * 2).rounded()))
    }
    return Scene(leftArm: .up, rightArm: .up, legs: (ticks / 6) % 2 == 0 ? .stepA : .stepB)
  }

  private func airborneScene() -> Scene {
    roaming.perch = nil
    if gear == .jet {
      jetTicks -= 1
      if jetTicks <= 0 { gear = .none }
    }
    vy -= gear == .jet ? Pet.jetGravity : Pet.gravity
    if gear == .none && vy < -Pet.chuteMinFallSpeed && y - area.minY > Pet.chuteMinHeight {
      gear = .chute
    }
    if gear == .chute {
      vy = max(vy, -Pet.chuteFallSpeed)
      vx *= 0.98
      x += sin(CGFloat(ticks) * 0.12) * 1.2
    }
    x += vx
    let before = y
    y += vy
    if gear == .jet && ticks % 3 == 0 {
      for col: CGFloat in [8, 26] {
        emit(
          smokeArt, col + CGFloat.random(in: -1...1), 27,
          -vx / pixel * 0.3, 0.5 + max(0, vy / pixel * 0.3), 12)
      }
    }

    let bounds = area
    keepInside(bounds)
    if y + height > bounds.maxY {
      y = bounds.maxY - height
      vy = min(vy, 0)
    }
    if y <= bounds.minY + 0.5 {
      land(on: bounds.minY)
    } else if vy < 0, let ledge = ledge(from: before, to: y) {
      land(on: ledge.y)
      stand(on: ledge)
    }

    // Flat from the first moment on the ground.
    if squashTicks > 0 && vy == 0 { return Scene(legs: .short, eyes: .squeeze, stretch: -2) }
    switch gear {
    case .jet: return Scene(legs: .stepA, gear: .jet)
    case .chute:
      return Scene(
        leftArm: .up, rightArm: .up, eyes: .happy, gear: .chute,
        drop: chuteHeight - (groundRow - 12))
    case .none:
      // Long on the way up, round at the top, with the feet out for the ground on the way down.
      return Scene(
        leftArm: .up, rightArm: .up, legs: abs(vy) < 2.5 ? .short : .stand,
        eyes: vy > 0 ? .happy : .open, lookY: vy < -2 ? 1 : 0,
        stretch: vy > 5 ? 2 : vy > 2.5 || vy < -5 ? 1 : 0)
    }
  }

  private func land(on floor: CGFloat) {
    let impact = -vy
    y = floor
    vy = 0
    gear = .none
    roaming.isPassing = false
    if impact > 6 && Int.random(in: 0..<100) < 45 { pendingMoment = .sweep }
    if impact > 4 { thud() }
  }

  func thud() {
    squashTicks = 7
    for i in 0..<4 {
      let side: CGFloat = i % 2 == 0 ? -1 : 1
      emit(
        dustArt, 17.5 + side * 8, 26, side * CGFloat.random(in: 0.3...0.7),
        CGFloat.random(in: -0.3 ... -0.05), 12)
    }
  }

  func keepInside(_ bounds: NSRect) {
    // The free part of an edge can shrink at any moment: the pet steps aside, it does not jump.
    if roaming.perch != nil {
      let goal = max(bounds.minX, min(bounds.maxX - width, x))
      guard goal != x else { return }
      dir = goal > x ? 1 : -1
      vx = 0
      x += max(-8, min(8, goal - x))
      return
    }
    if x < bounds.minX {
      x = bounds.minX
      vx = abs(vx) * 0.6
      dir = 1
    }
    if x + width > bounds.maxX {
      x = bounds.maxX - width
      vx = -abs(vx) * 0.6
      dir = -1
    }
  }

  private func groundScene(hovering: Bool, moved: CGFloat, idleSeconds: Double) -> Scene {
    y = floor
    x += vx
    vx *= 0.8
    defer { keepInside(walkBounds) }
    if windup > 0 {
      windup -= 1
      if windup == 0 { vy = 9 }
      return Scene(legs: .short, lookY: -1, stretch: windup > 2 ? -1 : -2)
    }
    // The old scene is being put away: the next one waits.
    if transition.leaving > 0 { return Scene() }

    if squashTicks > 0 {
      squashTicks -= 1
      // Flat at first, then springs back.
      return Scene(legs: .short, eyes: squashTicks > 3 ? .squeeze : .blink, stretch: squashTicks > 3 ? -2 : -1)
    }
    if dizzyTicks > 0 {
      return Scene(shift: (ticks / 8) % 2)
    }

    if isCatching {
      wake()
      return Scene(leftArm: .up, rightArm: .up, eyes: .happy)
    }

    // In a game the cursor is a toy, not a hand that strokes.
    // The way to the pet is not a stroke: only a move that begins on it counts.
    let wasOver = NSRect(x: x, y: y, width: width, height: height).contains(lastCursor)
    stroke = hovering && moment?.group != .cursor ? stroke * 0.97 + (wasOver ? moved : 0) : 0
    if stroke > Pet.strokeDistance {
      stroke = 0
      loveTicks = 50
      wake()
    }

    if asleep && !napping && idleSeconds < 1 {
      wake()
      if Bool.random() { pendingMoment = .stretch }
    }
    if napping || (activity == nil && mood == nil && idleSeconds > Pet.sleepAfterSeconds) { asleep = true }
    if asleep {
      if ticks % 40 == 0 && !isStill { emit(sleepArt, 24, 15, 0.08, -0.2, 55) }
      return Scene(legs: .tucked, eyes: .closed)
    }

    if loveTicks > 0 {
      loveTicks -= 1
      if loveTicks % 12 == 0 {
        emit(heartArt, CGFloat.random(in: 9...22), 11, CGFloat.random(in: -0.1...0.1), -0.3, 30)
      }
      return Scene(eyes: .happy)
    }
    if danceTicks > 0 {
      danceTicks -= 1
      let beat = (danceTicks / 8) % 2 == 0
      if danceTicks % 24 == 0 { emit(noteArt, beat ? 5 : 27, 12, 0, -0.25, 28) }
      return Scene(
        leftArm: beat ? .up : .side, rightArm: beat ? .side : .up,
        legs: beat ? .stepA : .stepB, eyes: .happy, shift: beat ? -1 : 1)
    }
    if waveTicks > 0 {
      waveTicks -= 1
      return Scene(rightArm: (waveTicks / 8) % 2 == 0 ? .up : .side, eyes: .happy)
    }

    if let scene = gameScene() { return scene }
    if let target = runTarget {
      let bounds = walkBounds
      let goal = max(bounds.minX, min(bounds.maxX - width, target - width / 2))
      let distance = goal - x
      runTicks -= 1
      if abs(distance) < 2 || runTicks <= 0 {
        runTarget = nil
        if chasing {
          chasing = false
          if Moment.grabCursor.isOn { start(.grabCursor, aim: cursor.x > x + width / 2 ? 1 : -1) }
        }
      } else {
        dir = distance > 0 ? 1 : -1
        let pace = dir * min(Pet.runSpeed, max(1.5, abs(distance) * 0.25))
        stride += (pace - stride) * 0.3
        x += abs(stride) > abs(distance) && stride * distance > 0 ? distance : stride
        if ticks % 5 == 0 { emit(dustArt, dir > 0 ? 8 : 26, 26, -dir * 0.3, -0.1, 10) }
        return Scene(
          leftArm: .up, rightArm: .up, legs: (ticks / 2) % 2 == 0 ? .stepA : .stepB,
          t: ticks * 2, turn: dir > 0 ? 3 : -3)
      }
    }
    if moment != nil || activity != nil || mood != nil { stride = 0 }
    if let moment { return stepMoment(moment) }
    if let activity { return stepActivity(activity) }
    if let mood {
      moodTicks += 1
      emitMood(mood, moodTicks)
      return moodScene(mood, t: moodTicks, speaking: isSpeaking)
    }
    if energy == .empty && waveTicks == 0 {
      energyTicks += 1
      emitMood(.exhausted, energyTicks)
      return moodScene(.exhausted, t: energyTicks, speaking: false)
    }
    if energy == .low {
      energyTicks += 1
      if energyTicks % 600 < 220 {
        return moodScene(.tired, t: energyTicks % 600, speaking: false)
      }
    }
    // Everything below this line is something that the pet begins by itself.
    if isStill {
      stride = 0
      pendingMoment = nil
      return Scene()
    }
    if mood == nil && energy == .full {
      watchCursor(moved: moved, hovering: hovering)
      if let moment { return stepMoment(moment) }
      if let pending = pendingMoment {
        pendingMoment = nil
        if pending.isOn {
          start(pending)
          return Scene()
        }
      }
      if !hovering && ticks < nextActivity && maybeStartMoment() { return Scene() }
    }
    if energy == .full && !hovering && maybeMove() { return Scene() }
    if ticks > nextActivity && !hovering {
      startRandomActivity()
      return Scene()
    }

    if ticks > nextChange {
      let roll = Int.random(in: 0..<10)
      walking = roll < 6
      if roll == 9 { waveTicks = 60 }
      roaming.isSitting = !walking && roll != 9
      if roaming.perch != nil && roll >= 3 {
        walking = false
        roaming.isSitting = true
      }
      if Bool.random() { dir = -dir }
      nextChange = ticks + Int.random(in: 60...180)
    }
    if roaming.perch != nil && roaming.isSitting {
      stride = 0
      return Scene(legs: (ticks / 20) % 2 == 0 ? .dangleA : .dangleB)
    }
    let pace = walking && !hovering ? dir * Pet.walkSpeed * (energy == .low ? 0.5 : 1) : 0
    stride += (pace - stride) * 0.15
    if abs(stride) < 0.15 && pace == 0 { stride = 0 }
    guard stride != 0 else { return Scene() }
    x += stride
    return Scene(legs: .stepA, t: energy == .low ? ticks / 2 : ticks, turn: stride > 0 ? 2 : -2)
  }
}
