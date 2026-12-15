import XCTest

@testable import ClaudePet

final class HealthTests: FolderTestCase {
  private let noon = date("2026-03-10 12:00")

  func testGoalComesFromWeightUnlessItIsSet() {
    var profile = HealthProfile()
    profile.weight = 80
    profile.activity = .low
    XCTAssertEqual(profile.goal, 2400)
    profile.customGoal = 1800
    XCTAssertEqual(profile.goal, 1800)
  }

  func testSurvivesARestart() throws {
    let url = try file("health.json")
    let health = Health(file: url)
    var profile = HealthProfile()
    profile.weight = 70
    profile.careful = [.knees]
    health.setProfile(profile)
    health.drink(250, now: noon)
    health.drink(300, now: noon)
    health.undoDrink(now: noon)
    health.finishBreak(now: noon)

    let again = Health(file: url)
    XCTAssertEqual(again.profile, profile)
    XCTAssertEqual(again.today(noon).drinks, [250])
    XCTAssertEqual(again.today(noon).breaks, 1)
    XCTAssertEqual(again.today(noon).goal, profile.goal)
    XCTAssertTrue(try String(contentsOf: url, encoding: .utf8).contains(#""version" : 1"#))
    let mode = try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions]
    XCTAssertEqual(mode as? Int, 0o600)
  }

  func testReadsAFileFromBeforeVersions() throws {
    let day = #""2026-03-10":{"drinks":[200],"breaks":2,"goal":2000}"#
    let url = try file("health.json", #"{"days":{\#(day)},"wasInvited":true}"#)
    let health = Health(file: url)
    XCTAssertFalse(health.wasDamaged)
    XCTAssertEqual(health.today(noon).water, 200)
    XCTAssertFalse(health.takeInvitation())
  }

  func testImpossibleDrinksAreIgnored() {
    let health = Health(file: nil)
    health.drink(0, now: noon)
    health.drink(5000, now: noon)
    XCTAssertEqual(health.today(noon).water, 0)
  }

  func testGoalIsReachedOnceAndCountsForTheStreak() {
    let health = Health(file: nil)
    var profile = HealthProfile()
    profile.customGoal = 800
    health.setProfile(profile)
    XCTAssertTrue(health.drink(800, now: date("2026-03-09 12:00")))
    XCTAssertFalse(health.drink(500, now: noon))
    XCTAssertEqual(health.streak(noon), 1)
    XCTAssertTrue(health.drink(300, now: noon))
    XCTAssertFalse(health.drink(300, now: noon))
    XCTAssertEqual(health.streak(noon), 2)
  }

  func testDamagedFileFallsBackToTheBackup() throws {
    var saved = Health.State()
    saved.profile = HealthProfile()
    let health = Health(file: try file("health.json", "[]"), backup: { saved })
    XCTAssertTrue(health.wasDamaged)
    XCTAssertNotNil(health.profile)
  }

  func testImpossibleNumbersFromAnEditedFileAreDropped() {
    let health = Health(file: nil)
    var state = Health.State()
    var profile = HealthProfile()
    profile.wake = 99
    state.profile = profile
    state.days["2026-03-10"] = Health.Day(drinks: [250, .max, -5], breaks: -1, goal: 2000)
    health.replace(with: state)
    XCTAssertNil(health.profile)
    XCTAssertEqual(health.today(noon).drinks, [250])
    XCTAssertEqual(health.today(noon).breaks, 0)
  }
}
