import XCTest

@testable import ClaudePet

final class MeetingsTests: XCTestCase {
  private let start = date("2026-12-16 15:00")

  func testFindsCallLinks() {
    for (text, link) in [
      ("Join: https://meet.google.com/abc-defg-hij.", "https://meet.google.com/abc-defg-hij"),
      (
        "<a href=\"https://us02web.zoom.us/j/123?pwd=a&amp;b=1\">Zoom</a>",
        "https://us02web.zoom.us/j/123?pwd=a&b=1"
      ),
      (
        "Help https://support.google.com/a/1\nhttps://teams.microsoft.com/l/meetup-join/19%3a/0",
        "https://teams.microsoft.com/l/meetup-join/19%3a/0"
      ),
    ] { XCTAssertEqual(Meetings.link(in: [nil, "Room 5", text])?.absoluteString, link) }
  }

  func testIgnoresOtherLinks() {
    for text in [
      "", "https://example.com/meet.google.com", "http://meet.google.com/abc",
      "https://meet.google.com.example.com/abc", "https://meet.google.com@example.com/abc",
      "https://evilzoom.us/j/1", "https://meet.google.com/", "https://zoom.us/pricing",
    ] { XCTAssertNil(Meetings.link(in: [text]), text) }
  }

  func testAlertsOnceTenMinutesAndOneMinuteBefore() {
    let meetings = Meetings()
    let daily = Meeting(title: "Daily", start: start)
    func due(_ left: TimeInterval) -> [MeetingAlert] {
      meetings.due([daily], now: start.addingTimeInterval(-left))
    }
    XCTAssertEqual(due(601), [])
    XCTAssertEqual(due(600), [.soon(daily)])
    XCTAssertEqual(due(300), [])
    XCTAssertEqual(due(60), [.now(daily)])
    XCTAssertEqual(due(0), [])
  }

  func testTheLinkCanBeOpenedFromBothAlerts() {
    let call = Meeting(title: "Daily", start: start, link: URL(string: "https://meet.google.com/abc"))
    let bare = Meeting(title: "Daily", start: start)
    XCTAssertEqual(MeetingAlert.soon(call).news.choices.map(\.title), ["Join", "Dismiss"])
    XCTAssertEqual(MeetingAlert.now(call).news.choices.map(\.title), ["Join", "Dismiss"])
    XCTAssertTrue(MeetingAlert.soon(call).news.text.hasSuffix("meet.google.com/abc"))
    XCTAssertEqual(MeetingAlert.soon(bare).news.choices.map(\.title), ["Dismiss"])
  }

  func testLateAndMovedMeetings() {
    let meetings = Meetings()
    let daily = Meeting(title: "Daily", start: start)
    XCTAssertEqual(meetings.due([daily], now: start.addingTimeInterval(300)), [])
    XCTAssertEqual(meetings.due([daily], now: start.addingTimeInterval(120)), [.now(daily)])
    let moved = Meeting(title: "Daily", start: start.addingTimeInterval(3600))
    XCTAssertEqual(
      meetings.due([moved], now: moved.start.addingTimeInterval(-500)), [.soon(moved)])
  }

  func testCopyWithALinkWins() {
    let bare = Meeting(title: "Daily", start: start)
    let full = Meeting(
      title: "Daily", start: start, link: URL(string: "https://meet.google.com/abc"))
    XCTAssertEqual(Meetings.unique([bare, full]), [full])
    XCTAssertEqual(Meetings.unique([full, bare]), [full])
  }

  func testUrgentNewsAppearsDuringACallAndStays() {
    let chat = Chat(
      pet: Pet(progress: Progress(store: nil)), store: Store(file: nil), health: Health(file: nil))
    chat.status = { .ready }
    chat.isQuiet = { true }
    defer { chat.close() }
    chat.announce(Chat.News(text: "Ordinary"))
    chat.tick()
    XCTAssertFalse(chat.isOpen)
    chat.announce(Chat.News(text: "Join now", isSticky: true, isPlain: true, isUrgent: true))
    chat.isHidden = { true }
    chat.tick()
    XCTAssertFalse(chat.isOpen, "Do not disturb wins")
    chat.isHidden = { false }
    chat.tick()
    XCTAssertEqual(chat.fullText.string, "Join now")
    chat.isQuiet = { false }
    for _ in 0..<200 { chat.tick() }
    XCTAssertEqual(chat.fullText.string, "Join now", "other news waits")
  }
}
