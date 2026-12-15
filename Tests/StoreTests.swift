import XCTest

@testable import ClaudePet

final class DueDateTests: XCTestCase {
  private let now = date("2026-03-10 12:00")

  func testMinutesFromNow() {
    XCTAssertEqual(Store.dueDate("+20", now: now), date("2026-03-10 12:20"))
    XCTAssertEqual(Store.dueDate("+0.5", now: now), now.addingTimeInterval(30))
  }

  func testLocalTime() {
    XCTAssertEqual(Store.dueDate("2026-03-11T09:30", now: now), date("2026-03-11 09:30"))
  }

  func testRejectsThePastAndNonsense() {
    for raw in ["+0", "+-5", "+abc", "+nan", "+9999999", "2026-03-10T11:59", "tomorrow", ""] {
      XCTAssertNil(Store.dueDate(raw, now: now), raw)
    }
  }
}

final class StoreTests: FolderTestCase {
  private let now = date("2026-03-10 12:00")

  func testRemindersAreSortedAndTakenOnce() {
    let store = Store(file: nil)
    XCTAssertTrue(store.addReminder(due: now.addingTimeInterval(120), text: "second"))
    XCTAssertTrue(store.addReminder(due: now.addingTimeInterval(60), text: "first"))
    XCTAssertEqual(store.reminders.map(\.text), ["first", "second"])
    XCTAssertEqual(store.takeDue(now: now), [])
    XCTAssertEqual(store.takeDue(now: now.addingTimeInterval(60)).map(\.text), ["first"])
    XCTAssertEqual(store.takeDue(now: now.addingTimeInterval(60)), [])
    XCTAssertEqual(store.reminders.map(\.text), ["second"])
  }

  func testReminderLimit() {
    let store = Store(file: nil)
    for _ in 0..<Store.maxReminders { XCTAssertTrue(store.addReminder(due: now, text: "x")) }
    XCTAssertFalse(store.addReminder(due: now, text: "one too many"))
  }

  func testReplyReportsAReminderThatCanNotBeSet() {
    let store = Store(file: nil)
    let reply = Reply(text: "", reminders: [("+5", "tea"), ("yesterday", "late")])
    let changes = reply.apply(to: store, now: now)
    XCTAssertEqual(store.reminders.map(\.text), ["tea"])
    XCTAssertEqual(changes.last, "⚠️ Reminder not set: late")
  }

  func testSurvivesARestart() throws {
    let url = try file("state.json")
    let store = Store(file: url)
    store.remember("Lives in Lviv")
    XCTAssertTrue(store.addReminder(due: now, text: "call"))
    let again = Store(file: url)
    XCTAssertEqual(again.facts, ["Lives in Lviv"])
    XCTAssertEqual(again.reminders, [Reminder(id: 1, due: now, text: "call")])
    XCTAssertFalse(again.wasDamaged)
    let mode = try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions]
    XCTAssertEqual(mode as? Int, 0o600)
  }

  func testReadsAFileFromBeforeVersionsAndAddsTheVersion() throws {
    let url = try file("state.json", #"{"facts":["old"],"reminders":[]}"#)
    let store = Store(file: url)
    XCTAssertEqual(store.facts, ["old"])
    store.remember("new")
    XCTAssertTrue(try String(contentsOf: url, encoding: .utf8).contains(#""version" : 1"#))
  }

  func testKeepsACopyOfAFileFromANewerApp() throws {
    let text = #"{"version":99,"facts":["a"],"reminders":[],"extra":1}"#
    let store = Store(file: try file("state.json", text))
    XCTAssertEqual(store.facts, ["a"])
    store.remember("b")
    let copy = try XCTUnwrap(fileNames.first { $0.contains("newer-v99") })
    XCTAssertEqual(try String(contentsOf: file(copy), encoding: .utf8), text)
  }

  func testDamagedFileIsKeptAndTheBackupIsUsed() throws {
    let url = try file("state.json", "{oops")
    let store = Store(file: url, backup: { Store.State(facts: ["saved"]) })
    XCTAssertTrue(store.wasDamaged)
    XCTAssertEqual(store.facts, ["saved"])
    XCTAssertTrue(fileNames.contains { $0.contains("broken") })
    XCTAssertEqual(Store(file: url).facts, ["saved"])
  }
}
