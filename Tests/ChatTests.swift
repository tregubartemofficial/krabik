import XCTest

@testable import Krabik

final class ChatTests: PetTestCase {
  private func makeChat(_ status: @escaping () -> ClaudeStatus) -> Chat {
    let chat = Chat(
      pet: Pet(progress: Progress(store: nil)), store: Store(file: nil), health: Health(file: nil))
    chat.status = status
    return chat
  }

  func testWithoutClaudeItOffersHelpInsteadOfAnInput() {
    let chat = makeChat { .notInstalled }
    chat.open()
    defer { chat.close() }
    XCTAssertTrue(chat.fullText.string.contains("not installed"))
    XCTAssertTrue(chat.input.isHidden)
    XCTAssertEqual(chat.buttons.map(\.title), ["Connect", "Read more", "Dismiss"])
  }

  func testOfflineIsShownAndGoesAway() {
    var status = ClaudeStatus.offline
    let chat = makeChat { status }
    chat.open()
    defer { chat.close() }
    XCTAssertTrue(chat.fullText.string.contains("offline"))
    XCTAssertEqual(chat.input.placeholderAttributedString?.string, "Offline: no internet")
    status = .ready
    for _ in 0..<30 { chat.tick() }
    XCTAssertTrue(chat.fullText.string.contains("back online"))
    XCTAssertEqual(chat.input.placeholderAttributedString?.string, "Type and press Enter")
  }

  func testLosingTheConnectionKeepsTheAnswer() {
    var status = ClaudeStatus.ready
    let chat = makeChat { status }
    chat.open()
    defer { chat.close() }
    chat.show("An answer")
    status = .offline
    for _ in 0..<30 { chat.tick() }
    XCTAssertEqual(chat.fullText.string, "An answer")
    XCTAssertEqual(chat.input.placeholderAttributedString?.string, "Offline: no internet")
  }

  func testNothingIsStreamedWithoutAQuestion() {
    let chat = makeChat { .ready }
    chat.stream("Too early", mood: .happy)
    XCTAssertFalse(chat.isStreaming, "nothing was asked")
    XCTAssertEqual(chat.fullText.string, "")
  }

  func testOnlyLongAnswersOfferAWindow() {
    let chat = makeChat { .ready }
    chat.show("Short")
    XCTAssertTrue(chat.windowButton.isHidden)
    chat.show(String(repeating: "A long answer. ", count: 60))
    XCTAssertFalse(chat.windowButton.isHidden)
    chat.show("Short again")
    XCTAssertTrue(chat.windowButton.isHidden)
  }
}
