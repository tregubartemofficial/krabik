import Cocoa
import EventKit

struct Meeting: Equatable {
  let title: String
  let start: Date
  var link: URL?

  /// The same meeting can be in two calendars, so its name and time identify it.
  var key: String { "\(title)|\(start.timeIntervalSince1970)" }
  var time: String { start.formatted(date: .omitted, time: .shortened) }
}

enum MeetingAlert: Equatable {
  case soon(Meeting)
  case now(Meeting)

  var news: Chat.News {
    switch self {
    case .soon(let meeting):
      return Chat.News(
        text: "Meeting soon: \(meeting.title) at \(meeting.time).\(address(meeting))",
        isPlain: true, choices: choices(meeting),
        isStale: { meeting.start.timeIntervalSinceNow <= Meetings.now })
    case .now(let meeting):
      return Chat.News(
        text: "Time for \(meeting.title) (\(meeting.time))!\(address(meeting))", isSticky: true,
        isPlain: true, isUrgent: true, choices: choices(meeting),
        isStale: { meeting.start.timeIntervalSinceNow <= -Meetings.late })
    }
  }

  private func choices(_ meeting: Meeting) -> [Chat.Choice] {
    let open = meeting.link.map { link in
      Chat.Choice(title: "Join") { NSWorkspace.shared.open(link) }
    }
    return [open, .dismiss].compactMap { $0 }
  }

  /// Shows where the button leads.
  private func address(_ meeting: Meeting) -> String {
    meeting.link.map { "\n\n\($0.host() ?? "")\($0.path())" } ?? ""
  }
}

/// Reads the calendars of the Mac. A Google account shows up there once it is added in
/// System Settings → Internet Accounts, so the pet needs no Google sign-in of its own.
final class Meetings {
  static let soon: TimeInterval = 10 * 60
  static let now: TimeInterval = 60
  /// How long after the start the link is still worth showing.
  static let late: TimeInterval = 5 * 60

  private let calendar = EKEventStore()
  private var didAsk = false
  private var said: Set<String> = []
  private(set) var list: [Meeting] = []

  var isAllowed: Bool { EKEventStore.authorizationStatus(for: .event) == .fullAccess }

  /// For a button: asks, or opens System Settings when macOS would not show its question again.
  func askNow() {
    didAsk = false
    if EKEventStore.authorizationStatus(for: .event) == .notDetermined {
      ask()
    } else {
      Meetings.openSystemSettings()
    }
  }

  /// Asks for access once per start, if the user has not answered yet.
  func ask() {
    guard !didAsk, EKEventStore.authorizationStatus(for: .event) == .notDetermined else { return }
    didAsk = true
    calendar.requestFullAccessToEvents { [weak self] allowed, _ in
      DispatchQueue.main.async {
        guard allowed, let self else { return }
        self.calendar.reset()
        self.refresh()
      }
    }
  }

  /// Asks the calendar accounts to download changes, if macOS thinks it is time.
  func sync() {
    if isAllowed { calendar.refreshSourcesIfNecessary() }
  }

  func refresh(now date: Date = Date()) {
    guard isAllowed else { return list = [] }
    let range = calendar.predicateForEvents(
      withStart: date.addingTimeInterval(-Meetings.late),
      end: date.addingTimeInterval(24 * 3600), calendars: nil)
    list = Meetings.unique(calendar.events(matching: range).compactMap(Meetings.meeting))
      .filter { $0.start > date.addingTimeInterval(-Meetings.late) }
  }

  private static func meeting(_ event: EKEvent) -> Meeting? {
    guard !event.isAllDay, event.status != .canceled, let start = event.startDate else { return nil }
    let people = event.attendees ?? []
    if people.contains(where: { $0.isCurrentUser && $0.participantStatus == .declined }) {
      return nil
    }
    let link = link(in: [event.url?.absoluteString, event.location, event.notes])
    // Without a link or other people it is a personal entry, not a meeting.
    guard link != nil || people.contains(where: { !$0.isCurrentUser }) else { return nil }
    let title = event.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    return Meeting(title: title.isEmpty ? "Meeting" : title, start: start, link: link)
  }

  static func unique(_ meetings: [Meeting]) -> [Meeting] {
    var best: [String: Meeting] = [:]
    for meeting in meetings where best[meeting.key]?.link == nil { best[meeting.key] = meeting }
    return best.values.sorted { ($0.start, $0.title) < ($1.start, $1.title) }
  }

  /// Each meeting gives at most one alert of each kind.
  func due(_ meetings: [Meeting], now date: Date) -> [MeetingAlert] {
    meetings.compactMap { meeting in
      let left = meeting.start.timeIntervalSince(date)
      guard left <= Meetings.soon, left > -Meetings.late else { return nil }
      let isNow = left <= Meetings.now
      guard said.insert("\(isNow)|\(meeting.key)").inserted else { return nil }
      return isNow ? .now(meeting) : .soon(meeting)
    }
  }

  // MARK: Links

  /// Anyone can send an invitation, so only links of known call services are offered.
  static func link(in texts: [String?]) -> URL? {
    for text in texts.compactMap({ $0 }) {
      let plain = text.replacingOccurrences(of: "&amp;", with: "&")
      var rest = plain[...]
      while let found = rest.range(of: #"https://[^\s<>"'\\]+"#, options: .regularExpression) {
        let address = rest[found].trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!)]}"))
        if let url = URL(string: address), isCall(url) { return url }
        rest = rest[found.upperBound...]
      }
    }
    return nil
  }

  static func isCall(_ url: URL) -> Bool {
    guard url.scheme == "https", url.user == nil, url.port == nil,
      let host = url.host()?.lowercased()
    else { return false }
    let path = url.path()
    func starts(_ prefixes: String...) -> Bool { prefixes.contains { path.hasPrefix($0) } }
    func belongs(to domain: String) -> Bool { host == domain || host.hasSuffix("." + domain) }
    if host == "teams.microsoft.com" || host == "teams.live.com" {
      return starts("/l/meetup-join/", "/meet/")
    }
    if belongs(to: "zoom.us") { return starts("/j/", "/my/", "/w/", "/s/", "/wc/") }
    let others = ["meet.google.com", "whereby.com", "meet.jit.si"]
    return path.count > 1 && (others.contains(host) || belongs(to: "webex.com"))
  }

  static func openSystemSettings() {
    let page = "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars"
    NSWorkspace.shared.open(URL(string: page)!)
  }
}

extension AppDelegate {
  func checkMeetings(_ seconds: Int) {
    guard Settings.watchMeetings else { return }
    // On the first start the tour has a button for it, so nobody gets a question out of nowhere.
    if seconds % 30 == 1, !isFirstStart { meetings.ask() }
    if seconds % 300 == 2 { meetings.sync() }
    if seconds % 30 == 3 { meetings.refresh() }
    for alert in meetings.due(meetings.list, now: Date()) { chat.announce(alert.news) }
  }

  func meetingItems() -> [NSMenuItem] {
    guard Settings.watchMeetings else {
      return [
        ActionItem("Turned off. Open Settings...") { [weak self] in self?.showSettings(.general) }
      ]
    }
    guard meetings.isAllowed else {
      return [
        caption("I need access to your calendar"),
        ActionItem("Allow calendar...") { [meetings] in meetings.askNow() },
      ]
    }
    guard !meetings.list.isEmpty else { return [caption("No meetings in the next 24 hours")] }
    return meetings.list.prefix(15).map { meeting in
      let title = "\(meeting.time)  \(meeting.title.prefix(50))"
      guard let link = meeting.link else { return caption(title) }
      return ActionItem("\(title)  🔗") { NSWorkspace.shared.open(link) }
    }
  }
}
