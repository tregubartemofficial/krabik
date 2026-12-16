import XCTest

@testable import ClaudePet

final class LabTests: XCTestCase {
  func testEveryRunShowsAllExperimentsWithoutRepeatingOne() {
    for start in 0..<Experiment.allCases.count {
      let list = (0..<15).map { Lab($0 * Lab.length, start: start).experiment }
      XCTAssertEqual(Set(list).count, Experiment.allCases.count)
      for (one, next) in zip(list, list.dropFirst()) { XCTAssertNotEqual(one, next) }
    }
  }

  func testTheTableStaysTheSameBetweenExperiments() {
    func table(_ ticks: Int, _ start: Int) -> Canvas {
      var canvas = Canvas()
      Lab(ticks, start: start).draw(on: &canvas, left: mascotLeft, top: groundRow - 12)
      return canvas
    }
    for start in 0..<5 {
      for end in stride(from: Lab.length, to: 1800, by: Lab.length) {
        XCTAssertEqual(table(end - 1, start), table(end, start), "start \(start), tick \(end)")
      }
    }
  }

  func testSnowFallsOnlyWhenSwitchedOn() {
    XCTAssertFalse(Settings.snow)
    XCTAssertFalse((0..<500).contains { _ in Style.roll().effect == .snow })
  }
}
