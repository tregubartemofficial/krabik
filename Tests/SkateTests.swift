import XCTest

@testable import ClaudePet

final class SkateTests: XCTestCase {
  private let far = NSPoint(x: -9999, y: -9999)

  /// The first seed that does this trick, and the cycle it is in.
  private func find(_ trick: Trick) -> (seed: Int, cycle: Int) {
    for seed in 0..<1000 {
      for cycle in 0..<skateCycles where skateTrick(seed, cycle: cycle) == trick { return (seed, cycle) }
    }
    XCTFail("No \(trick)")
    return (0, 0)
  }

  func testNothingIsCutOffByTheEdgesOfThePicture() {
    for trick in Trick.allCases {
      let seed = find(trick).seed
      for t in 0..<Activity.skate.duration {
        for dir in [1, -1] as [CGFloat] {
          for accessory in [Accessory.none, .headphones, .nightcap, .headband] {
            var scene = activityScene(.skate, t: t, dir: dir, seed: seed)
            scene.accessory = accessory
            let cells = render(scene).cells
            XCTAssertTrue(cells[0].allSatisfy { $0 == "." }, "\(trick) \(t): top")
            XCTAssertTrue(cells.allSatisfy { $0[0] == "." && $0[canvasCols - 1] == "." }, "\(trick) \(t): side")
            XCTAssertTrue(cells[groundRow].allSatisfy { $0 == "." }, "\(trick) \(t): ground")
          }
        }
      }
    }
  }

  func testTricksAreRare() {
    let all = (0..<2000).flatMap { seed in (0..<skateCycles).map { skateTrick(seed, cycle: $0) } }
    let share = Double(all.filter { $0 != .cruise }.count) / Double(all.count)
    XCTAssertGreaterThan(share, 0.2)
    XCTAssertLessThan(share, 0.4)
    for trick in Trick.allCases { XCTAssertTrue(all.contains(trick)) }
  }

  func testTheBoardIsPutAwayBehindTheBackAtTheEnd() {
    let pet = Pet(progress: Progress(store: nil))
    pet.nextActivity = .max
    pet.nextMicro = .max
    pet.roaming.nextMove = .max
    pet.start(.skate)
    pet.style = Style()
    for _ in 0..<Activity.skate.duration { pet.tick(cursor: far, idleSeconds: 5) }
    XCTAssertNil(pet.activity)
    var board: [Int] = []
    for _ in 0..<Transition.carryTicks {
      pet.tick(cursor: far, idleSeconds: 5)
      var scene = pet.currentScene
      scene.particles = []
      board.append(render(scene).cells.joined().filter { "PYF".contains($0) }.count)
    }
    XCTAssertGreaterThan(board[0], 15)
    XCTAssertEqual(board, board.sorted(by: >))
    XCTAssertEqual(board.last, 0)
  }

  func testThePetStandsStillWithTheBoardInItsHand() {
    for t in 0..<skateMount { XCTAssertEqual(skatePace(1, t), 0) }
    for t in (Activity.skate.duration - 30)..<Activity.skate.duration { XCTAssertEqual(skatePace(1, t), 0) }
    XCTAssertEqual(skatePace(1, skateMount + skateCycle), 1)
  }

  func testEveryActivityIsInOneShortGroupOfTheMenu() {
    let groups = ActivityGroup.allCases.map { group in Activity.allCases.filter { $0.group == group } }
    XCTAssertEqual(groups.map(\.count).reduce(0, +), Activity.allCases.count)
    XCTAssertTrue(groups.allSatisfy { (1...10).contains($0.count) })
  }
}
