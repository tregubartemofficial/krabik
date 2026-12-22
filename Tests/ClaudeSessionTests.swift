import XCTest

@testable import Krabik

final class ClaudeSessionTests: FolderTestCase {
  private let now = Date().timeIntervalSince1970
  private let id = UUID().uuidString

  private func event(
    _ name: String, _ time: Double, _ action: CodeAction? = nil, key: String? = nil,
    transcript: String? = nil
  ) -> ClaudeEvent {
    ClaudeEvent(
      event: name, project: "krabik", session: id, time: time, transcript: transcript,
      codeAction: action, toolKey: key)
  }

  func testStatusSaysWhatAndHowLong() {
    let events = ClaudeEvents()
    events.track(event("UserPromptSubmit", now - 200, .promptStarted))
    events.track(event("PreToolUse", now - 30, .testStarted))
    XCTAssertEqual(events.list.first?.status(at: now), "running tests, 3 min")
    events.track(event("PermissionRequest", now - 10, .permission))
    XCTAssertEqual(events.list.first?.status(at: now), "waits for you")
    events.track(event("PostToolUse", now - 5))
    XCTAssertEqual(events.list.first?.status(at: now), "running tests, 3 min", "the same work")
    events.track(event("Stop", now - 4, .done))
    events.track(event("UserPromptSubmit", now, .promptStarted))
    XCTAssertEqual(events.list.first?.status(at: now + 3700), "quiet, 1 h 1 min")
  }

  func testAChatGoesQuietButALongCommandHasMoreTime() {
    func state(_ name: String, minutesAgo: Double) -> ClaudeSession.State {
      ClaudeSession(state: .working, last: event(name, now - minutesAgo * 60)).state(at: now)
    }
    XCTAssertEqual(state("PostToolUse", minutesAgo: 15), .working)
    XCTAssertEqual(state("PostToolUse", minutesAgo: 25), .quiet)
    XCTAssertEqual(state("PreToolUse", minutesAgo: 60), .working)
    XCTAssertEqual(state("PreToolUse", minutesAgo: 700), .quiet)
  }

  func testOldSavedSessionsCanBeRead() throws {
    let old = #"{"state":"working","last":{"event":"Stop","project":"a","session":"b","time":1}}"#
    let session = try JSONDecoder().decode(ClaudeSession.self, from: Data(old.utf8))
    XCTAssertNil(session.since)
  }

  private func line(_ type: String, _ text: String, _ time: Double) -> String {
    let stamp = Date(timeIntervalSince1970: time).formatted(
      Date.ISO8601FormatStyle(includingFractionalSeconds: true))
    return #"{"type":"\#(type)","timestamp":"\#(stamp)","message":{"content":[{"type":"text","text":"\#(text)"}]}}"#
  }

  func testEscEndsTheWork() throws {
    let stopped = "[Request interrupted by user for tool use]"
    let file = try file(
      "a.jsonl", line("assistant", "Hi", now - 60) + "\n" + line("user", stopped, now - 20) + "\n"
        + #"{"type":"ai-title","aiTitle":"T"}"#)
    XCTAssertTrue(Transcript.isInterrupted(file.path, after: now - 30))
    XCTAssertFalse(Transcript.isInterrupted(file.path, after: now - 10), "a new prompt came later")
    let events = ClaudeEvents()
    events.track(event("PreToolUse", now - 30, .code, transcript: file.path))
    events.dropInterrupted()
    XCTAssertEqual(events.list.first?.state, .done)
    let going = try self.file(
      "b.jsonl", line("user", stopped, now - 20) + "\n" + line("user", "Go on", now - 5))
    XCTAssertFalse(Transcript.isInterrupted(going.path, after: now - 30))
  }

  func testAnAnswerInTheTerminalClosesTheBubble() {
    let json: [String: Any] = ["tool_name": "Bash", "tool_input": ["command": "git status", "b": 1]]
    let key = ClaudeEvents.toolKey(json)
    XCTAssertNotNil(key)
    XCTAssertEqual(key, ClaudeEvents.toolKey(json))
    let events = ClaudeEvents()
    let request = event("PermissionRequest", now - 10, .permission, key: key)
    events.track(request)
    events.track(event("PostToolUse", now - 5, key: "another tool"))
    XCTAssertFalse(events.isAnswered(request))
    events.track(event("PostToolUse", now - 4, key: key))
    XCTAssertTrue(events.isAnswered(request))
  }

  func testOnlyPromptsThatStayOpenAreAnsweredByThePet() {
    XCTAssertTrue(ClaudeEvents.askingEntrypoints.contains("cli"))
    XCTAssertFalse(ClaudeEvents.askingEntrypoints.contains("sdk-cli"), "claude -p would hang")
  }

  func testWindowOfAModel() {
    for model in ["claude-haiku-4-5-20251001", "claude-opus-4-5", "claude-3-5-sonnet-20241022",
      "claude-sonnet-4-20250514"]
    { XCTAssertEqual(Transcript.window(of: model), 200_000, model) }
    for model in ["claude-opus-5-5", "claude-sonnet-4-6", "claude-haiku-5-5", "claude-fable-5",
      "claude-opus-6-20270101"]
    { XCTAssertEqual(Transcript.window(of: model), 1_000_000, model) }
  }

  func testContextPercentDependsOnTheModel() throws {
    func percent(_ model: String, _ tokens: Int) throws -> Int? {
      let text = #"{"type":"assistant","message":{"model":"\#(model)","usage":{"input_tokens":\#(tokens)}}}"#
      return Transcript.contextPercent(try file("\(model)-\(tokens).jsonl", text).path)
    }
    XCTAssertEqual(try percent("claude-opus-5-5", 140_000), 14)
    XCTAssertEqual(try percent("claude-haiku-4-5", 140_000), 70)
    XCTAssertEqual(try percent("claude-sonnet-4-5", 300_000), 30, "it had a big window too")
  }

  func testWhichChatsAreShown() {
    let chats = [ClaudeSession.State.waiting, .working, .quiet, .done].map {
      ClaudeSession(state: $0, last: event("Stop", now))
    }
    XCTAssertEqual(ChatStatus.several.pick(chats).count, 2)
    XCTAssertEqual(ChatStatus.several.pick(Array(chats.dropFirst())).count, 0)
    XCTAssertEqual(ChatStatus.always.pick(Array(chats.dropFirst())).count, 1)
    XCTAssertEqual(ChatStatus.hover.pick(Array(chats.dropFirst())).count, 1)
    XCTAssertEqual(ChatStatus.never.pick(chats).count, 0)
  }
}
