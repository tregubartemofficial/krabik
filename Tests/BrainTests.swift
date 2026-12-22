import XCTest

@testable import Krabik

final class BrainParseTests: XCTestCase {
  private func parse(_ text: String) -> Reply { Brain.parse(text, actions: ["Dance", "Play guitar"]) }

  func testPlainTextIsNeutral() {
    let reply = parse("Hello there")
    XCTAssertEqual(reply.text, "Hello there")
    XCTAssertEqual(reply.mood, .neutral)
    XCTAssertNil(reply.action)
    XCTAssertNil(reply.note)
  }

  func testMoodAndActionAreTakenOutOfTheText() {
    let reply = parse("[mood:Happy] [do:dance] Let's go!")
    XCTAssertEqual(reply.mood, .happy)
    XCTAssertEqual(reply.action, "Dance")
    XCTAssertEqual(reply.text, "Let's go!")
  }

  func testUnknownOrInternalMoodIsIgnored() {
    XCTAssertEqual(parse("[mood:grumpy] Hi").mood, .neutral)
    XCTAssertEqual(parse("[mood:thinking] Hi").mood, .neutral)
    XCTAssertEqual(parse("[mood:grumpy] Hi").text, "Hi")
  }

  func testActionMustBeInTheList() {
    XCTAssertNil(parse("[do:Fly to the moon] Hi").action)
    XCTAssertEqual(parse("[do:start pomodoro] Hi").action, "Start pomodoro")
  }

  func testRememberAddsEachFactOnce() {
    let reply = parse("[mood:shy][remember:Lives in Lviv][remember:Likes tea] Noted!")
    XCTAssertEqual(reply.remembered, ["Lives in Lviv", "Likes tea"])
    XCTAssertEqual(reply.forgotten, [])
    XCTAssertEqual(reply.text, "Noted!")
  }

  func testForgetIsNotRemember() {
    let reply = parse("[forget:Likes tea] Gone.")
    XCTAssertEqual(reply.forgotten, ["Likes tea"])
    XCTAssertEqual(reply.remembered, [])
  }

  func testReminders() {
    let reply = parse("[remind:+20|Call | mum][remind:no text][unremind:3][unremind:x] Ok")
    XCTAssertEqual(reply.reminders.count, 1)
    XCTAssertEqual(reply.reminders.first?.when, "+20")
    XCTAssertEqual(reply.reminders.first?.text, "Call | mum")
    XCTAssertEqual(reply.cancelled, [3])
  }

  func testWaterExerciseAndNotesToRead() {
    let reply = parse("[water:300][water:lots][exercise:done][read:a.md, b.md] Nice")
    XCTAssertEqual(reply.water, [300])
    XCTAssertEqual(reply.exercises, 1)
    XCTAssertEqual(reply.reads, ["a.md", "b.md"])
  }

  func testNoteKeepsItsMarkdownAndTags() {
    let reply = parse("[mood:proud] Saved.\n[file:tea.md]\n# Tea\n[mood:sad] is text\n[/file]")
    XCTAssertEqual(reply.note?.name, "tea.md")
    XCTAssertEqual(reply.note?.body, "# Tea\n[mood:sad] is text")
    XCTAssertEqual(reply.mood, .proud)
    XCTAssertEqual(reply.text, "Saved.")
  }

  func testNoteWithoutAnEndIsStillSaved() {
    XCTAssertEqual(parse("Ok [file:a.md]\n# A\nbody").note?.body, "# A\nbody")
  }

  func testOnlyTagsGiveDots() { XCTAssertEqual(parse("[mood:happy]").text, "...") }

  func testLinksAreNotTags() {
    let text = "See [Apple](https://apple.com)"
    XCTAssertEqual(parse(text).text, text)
  }
}

final class BrainStreamTests: XCTestCase {
  func testTagsAreNeverShown() {
    XCTAssertEqual(Brain.visible("[mo"), "")
    XCTAssertEqual(Brain.visible("[mood:happy]"), "")
    XCTAssertEqual(Brain.visible("[mood:happy] Hi the"), "Hi the")
    XCTAssertEqual(Brain.visible("[mood:happy] Hi [remind:+20|Ca"), "Hi")
    XCTAssertEqual(Brain.visible("Hi [remember:Likes tea] there"), "Hi there")
  }

  func testAnUnfinishedLinkWaits() {
    for text in ["See [Ap", "See [Apple]", "See [Apple](https://app"] {
      XCTAssertEqual(Brain.visible(text), "See", text)
    }
    XCTAssertEqual(
      Brain.visible("See [Apple](https://apple.com) now"), "See [Apple](https://apple.com) now")
  }

  func testNotesAreNotShown() {
    XCTAssertEqual(Brain.visible("Saved. [file:a.md]\n# A\nbo"), "Saved.")
    XCTAssertEqual(Brain.visible("[mood:happy] [read:a.md]"), "")
  }

  func testPiecesOfTheStream() {
    func event(_ inner: [String: Any]) -> [String: Any] { ["type": "stream_event", "event": inner] }
    XCTAssertEqual(Brain.piece(of: event(["type": "message_start"])), "")
    let text: [String: Any] = ["type": "text_delta", "text": "Hi"]
    XCTAssertEqual(Brain.piece(of: event(["type": "content_block_delta", "delta": text])), "Hi")
    let thinking: [String: Any] = ["type": "thinking_delta", "thinking": "Hm"]
    XCTAssertNil(Brain.piece(of: event(["type": "content_block_delta", "delta": thinking])))
    XCTAssertNil(Brain.piece(of: ["type": "assistant"]))
  }
}

final class ChatErrorTests: XCTestCase {
  func testCauses() {
    XCTAssertEqual(
      ChatError.cause(of: "Not logged in · Please run /login", isOnline: true), .notSignedIn)
    XCTAssertEqual(ChatError.cause(of: "API Error: Connection error.", isOnline: true), .offline)
    XCTAssertEqual(ChatError.cause(of: "no answer", isOnline: false), .offline)
    XCTAssertEqual(ChatError.cause(of: "Overloaded", isOnline: true), .failed("Overloaded"))
  }
}
