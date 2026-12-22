import XCTest

@testable import Krabik

final class CarryTests: PetTestCase {
  private let far = NSPoint(x: -9999, y: -9999)

  private func quietPet() -> Pet {
    let pet = Pet(progress: Progress(store: nil))
    pet.nextActivity = .max
    pet.nextMicro = .max
    pet.roaming.nextMove = .max
    return pet
  }

  func testEveryThingIsFullyHiddenBehindTheBack() {
    var scenes = Activity.allCases.map { activity in
      (0..<activity.duration).map { activityScene(activity, t: $0, dir: 1, seed: 3) }
    }
    scenes += [Moment.magnifier, .mirror, .sweep, .pocketWatch, .bulbulator].flatMap { moment in
      [1, -1].map { aim in
        (0..<moment.duration).map {
          momentScene(moment, MomentCtx(t: $0, dir: 1, aim: aim, aimUp: false, hit: nil))
        }
      }
    }
    var carried = 0
    for frames in scenes {
      for target in frames where target.t % 7 == 0 {
        var scene = target.bare
        scene.prop = target.prop
        scene.moment = target.moment
        let top = groundRow - 12 + scene.legs.sink - scene.lift
        guard let item = carriedItem(scene, left: mascotLeft + scene.shift, top: top) else { continue }
        carried += 1
        let empty = render(scene.bare)
        var canvas = empty
        canvas.carry(item, reveal: 0.001, left: mascotLeft + scene.shift, top: top)
        XCTAssertEqual(canvas, empty, "\(target.prop?.rawValue ?? target.moment?.rawValue ?? "")")
      }
    }
    XCTAssertGreaterThan(carried, 100)
  }

  func testTheMagnifierGoesBehindTheBackAtTheEnd() {
    let pet = quietPet()
    pet.start(.magnifier, aim: 1)
    pet.style = Style()
    for _ in 0..<Moment.magnifier.duration { pet.tick(cursor: far, idleSeconds: 5) }
    XCTAssertNil(pet.moment)
    var glass: [Int] = []
    for _ in 0..<Transition.carryTicks {
      pet.tick(cursor: far, idleSeconds: 5)
      glass.append(render(pet.currentScene).cells.joined().filter { $0 == "Z" }.count)
    }
    // All of the glass is seen at first, and less and less of it later.
    XCTAssertGreaterThan(glass[0], 15)
    XCTAssertEqual(glass, glass.sorted(by: >))
    XCTAssertEqual(glass.last, 0)
  }

  func testTheHandHoldsTheBroomThroughTheWholeStroke() {
    for side in [1, -1] {
      for t in 0..<Moment.sweep.duration {
        let item = broomItem(t, side: side, left: 0, top: 0)
        // The handle passes through the outer edge of the hand, and the bristles stay above the ground.
        let hand = Array(item.art[5 - item.row])
        let near = (side > 0 ? 16...18 : -1...1).contains { col in
          hand.indices.contains(col - item.col) && hand[col - item.col] == "W"
        }
        XCTAssertTrue(near, "t \(t), side \(side)")
        XCTAssertLessThanOrEqual(item.row + item.art.count, 12)
      }
    }
  }

  func testTheCheckMarkIsWholeWhileThePetJumps() {
    let marks = (12..<Moment.testsPass.duration).map { t in
      render(momentScene(.testsPass, MomentCtx(t: t, dir: 1, aim: 1, aimUp: false, hit: nil)))
        .cells.joined().filter { $0 == "V" }.count
    }
    XCTAssertEqual(Set(marks).count, 1)
  }

  func testTheCubeIsSolvedByItsTurns() {
    for seed in 0..<20 {
      let solved = RubikCube()
      let first = RubikCube.scrambled(seed, undone: 0)
      XCTAssertNotEqual(first.front + first.up + first.right, solved.front + solved.up + solved.right)
      XCTAssertEqual(Set(solved.front.joined()).count, 1)
      let last = RubikCube.scrambled(seed, undone: RubikCube.scramble(seed).count)
      XCTAssertEqual(last.front + last.up + last.right, solved.front + solved.up + solved.right)
    }
    XCTAssertLessThan(rubikSolved, Activity.rubik.duration)
  }

  func testALayerOfTheCubeSlidesIntoPlaceWithoutAJump() {
    // The last frame of every turn already shows the next state.
    for seed in 0..<20 {
      for t in 1..<rubikSolved where isRubikTurning(t - 1) && !isRubikTurning(t) {
        XCTAssertEqual(rubikArt(seed, t - 1), rubikArt(seed, t))
      }
      for t in 1..<rubikSolved where isRubikTurning(t) && isRubikTurning(t - 1) {
        let before = rubikArt(seed, t - 1).map(Array.init)
        let after = rubikArt(seed, t).map(Array.init)
        // Only one layer of the front moves at a time.
        let changed = (3..<9).flatMap { r in (1..<7).filter { before[r][$0] != after[r][$0] }.map { (r, $0) } }
        let rows = Set(changed.map { ($0.0 - 3) / 3 })
        let cols = Set(changed.map { ($0.1 - 1) / 3 })
        XCTAssertTrue(rows.count <= 1 || cols.count <= 1)
      }
    }
  }

  func testTheGlassStaysOnTheGroundAndInThePicture() {
    for t in 0..<Moment.bulbulator.duration {
      let art = bulbulatorArt(t)
      XCTAssertEqual(art.count, bulbulatorHeight)
      XCTAssertLessThanOrEqual(mascotLeft + bulbulatorCol(t) + art[0].count, canvasCols)
      // Nothing of the scene goes below the ground.
      let scene = momentScene(.bulbulator, MomentCtx(t: t, dir: 1, aim: 1, aimUp: false, hit: nil))
      XCTAssertTrue(render(scene).cells[groundRow].allSatisfy { $0 == "." })
    }
  }

  func testEverySceneCanBeDrawnInEveryPoseOfATransition() {
    // A pose eases in from standing, so a prop must cope with any height of the body.
    for activity in Activity.allCases {
      for t in stride(from: 0, to: activity.duration, by: 5) {
        for legs in [Legs.stand, .crouch, .short, .tucked] {
          for lift in 0...6 {
            var scene = activityScene(activity, t: t, dir: 1, seed: 3)
            scene.legs = legs
            scene.lift = lift
            XCTAssertNotEqual(render(scene), Canvas())
          }
        }
      }
    }
  }

  func testThePictureIsFinishedBeforeTheEnd() {
    XCTAssertLessThan(paintingDone, Activity.paint.duration - 30)
  }

  func testTheMenuStartsTheBulbulatorAndItEnds() {
    let pet = quietPet()
    XCTAssertTrue(pet.actionNames.contains("Bulbulator"))
    pet.perform("Bulbulator")
    pet.nextMicro = .max
    XCTAssertEqual(pet.moment, .bulbulator)
    for _ in 0..<(Moment.bulbulator.duration + 60) { pet.tick(cursor: far, idleSeconds: 5) }
    XCTAssertNil(pet.moment)
  }
}
