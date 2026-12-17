import XCTest

@testable import Krabik

final class ArchiveTests: FolderTestCase {
  private let now = date("2026-03-10 12:00")

  private func filled() -> (Store, Health) {
    let store = Store(file: nil)
    store.remember("Likes tea")
    _ = store.addReminder(due: now.addingTimeInterval(3600), text: "later")
    _ = store.addReminder(due: now.addingTimeInterval(-3600), text: "past")
    let health = Health(file: nil)
    health.setProfile(HealthProfile())
    health.drink(250, now: now)
    return (store, health)
  }

  func testExportAndImport() throws {
    let (store, health) = filled()
    let url = try file("export.json")
    try Archive.write(Archive(created: now, memory: store.state, health: health.state), to: url)
    let archive = try Archive.read(url).get()

    let newStore = Store(file: nil)
    let newHealth = Health(file: nil)
    let backups = Backups(folder: folder.appendingPathComponent("Backups"))
    XCTAssertTrue(backups.restore(archive, to: newStore, newHealth, now: now))
    XCTAssertEqual(newStore.facts, ["Likes tea"])
    XCTAssertEqual(newStore.reminders.map(\.text), ["later"], "a missed reminder must not fire")
    XCTAssertEqual(newHealth.profile, HealthProfile())
    XCTAssertEqual(newHealth.today(now).water, 250)
  }

  func testRefusesOtherAndNewerFiles() {
    func problem(_ text: String) -> Archive.Problem? {
      if case .failure(let problem) = Archive.parse(Data(text.utf8)) { return problem }
      return nil
    }
    XCTAssertEqual(problem("hello"), .notAnArchive)
    XCTAssertEqual(problem(#"{"format":"other","version":1}"#), .notAnArchive)
    XCTAssertEqual(problem(#"{"format":"krabik","version":1}"#), .notAnArchive)
    XCTAssertEqual(problem(#"{"format":"krabik","version":99}"#), .tooNew)
    // Exports and backups from before the new name are still read.
    XCTAssertEqual(problem(#"{"format":"claude-pet","version":99}"#), .tooNew)
  }

  func testDailyBackupOncePerDayAndOldOnesGoAway() {
    let (store, health) = filled()
    let backups = Backups(folder: folder)
    let days = (0..<Backups.kept + 3).map {
      Calendar.current.date(byAdding: .day, value: $0, to: now)!
    }
    for day in days {
      backups.saveDaily(store, health, now: day)
      backups.saveDaily(store, health, now: day.addingTimeInterval(60))
    }
    XCTAssertEqual(backups.list.map(\.date), Array(days.suffix(Backups.kept).reversed()))
  }

  func testNothingIsBackedUpWhenThereIsNoData() {
    let backups = Backups(folder: folder)
    backups.saveDaily(Store(file: nil), Health(file: nil), now: now)
    XCTAssertEqual(backups.list, [])
  }

  func testRestoreKeepsTheReplacedData() throws {
    let (store, health) = filled()
    let backups = Backups(folder: folder)
    let other = Archive(created: now, memory: Store.State(facts: ["other"]), health: Health.State())
    XCTAssertTrue(backups.restore(other, to: store, health, now: now))
    XCTAssertEqual(store.facts, ["other"])
    XCTAssertEqual(backups.newest()?.memory.facts, ["Likes tea"])
  }

  func testDamagedBackupIsSkipped() throws {
    let (store, health) = filled()
    let backups = Backups(folder: folder)
    backups.save(store, health, now: now)
    _ = try file("2026-03-11-120000.json", "{oops")
    XCTAssertEqual(backups.list.count, 2)
    XCTAssertEqual(backups.newest()?.memory.facts, ["Likes tea"])
  }

  func testForgetEverythingErasesFactsInBackups() {
    let (store, health) = filled()
    let backups = Backups(folder: folder)
    backups.save(store, health, now: now)
    backups.eraseFacts()
    XCTAssertEqual(backups.newest()?.memory.facts, [])
    XCTAssertEqual(backups.newest()?.memory.reminders.count, 2)
  }

  func testEditedRemindersGetNewNumbers() {
    let store = Store(file: nil)
    let due = now.addingTimeInterval(60)
    let reminders = ["a", "b"].map { Reminder(id: .max, due: due, text: $0) }
    store.replace(with: Store.State(reminders: reminders), now: now)
    XCTAssertTrue(store.addReminder(due: due, text: "c"))
    XCTAssertEqual(store.reminders.map(\.id), [1, 2, 3])
  }
}
